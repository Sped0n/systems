{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  secrets,
  vars,
  ...
}:
let
  hostname = config.networking.hostName;
  my-docker = config.services.my-docker;
  my-runner = config.services.my-runner;
  tokenFilePath = config.age.secrets."forgejo-runner-token".path;

  runnerImage = "ghcr.io/sped0n/forgejo-runner@sha256:ad55139c667660542d6a4513a4f659e3c97f1c43a2b41f0e3d45eff0f57f8c16";
  cacheSecretPath = "/run/acs-credentials/cache-secret";
  cacheSocketPath = "/run/acs/stats.sock";
in
{
  options.services.my-runner = {
    enable = lib.mkEnableOption "Whether to enable the custom Forgejo Runner module.";

    labels = lib.mkOption {
      type = lib.types.listOf (lib.types.strMatching "[^:[:space:]]+");
      default = [ "docker" ];
      description = "Forgejo label names. Each label uses the shared Docker runner image.";
    };

    capacity = lib.mkOption {
      type = lib.types.int;
      default = 1;
      description = "Maximum concurrent jobs.";
    };

    dockerOptions = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "--memory=4g"
        "--memory-swap=8g"
        "--cpus=3"
      ];
      description = "Extra docker run options.";
    };

    cacheMaxSizeInGib = lib.mkOption {
      type = lib.types.ints.positive;
      default = 20;
      description = ''
        ACS archive capacity in GiB, excluding database and filesystem overhead.
        Writes evict least recently used archives as needed.
      '';
      example = 50;
    };
  };

  config = lib.mkIf my-runner.enable {
    assertions = [
      {
        assertion = (!my-runner.enable) || my-docker.enable;
        message = "services.my-runner.enable requires services.my-docker.enable = true";
      }
    ];

    age.secrets."forgejo-runner-token" = {
      file = "${secrets}/ages/${hostname}-forgejo-runner-token.age";
      owner = "root";
      mode = "0400";
    };

    services.forgejo-runner = {
      package = pkgs-unstable.forgejo-runner;
      instances.default = {
        enable = true;
        secrets.server.connections.default.token_url = tokenFilePath;
        secrets.cache.secret_url = cacheSecretPath;
        settings = {
          cache.external_server = "http://127.0.0.1:8085";
          server.connections.default = {
            url = "http://${vars.meshServerPrefix}.${vars.srv-de-0.meshId}:4300/";
            uuid = vars.${hostname}.forgejoRunnerUuid;
          };
          runner = {
            labels = map (label: "${label}:docker://${runnerImage}") my-runner.labels;
            capacity = my-runner.capacity;
            fetch_interval = "10s";
          };
          container = {
            docker_host = "automount";
            options = lib.concatStringsSep " " (
              my-runner.dockerOptions
              ++ [
                "--volume=/tmp"
                "--security-opt=seccomp=${
                  pkgs.runCommand "forgejo-runner-seccomp.json"
                    {
                      nativeBuildInputs = [ pkgs.jq ];
                    }
                    ''
                      jq --slurpfile overrides ${./seccomp-overrides.json} \
                        '.syscalls += $overrides[0].syscalls' \
                        ${pkgs.docker-seccomp} > "$out"
                    ''
                }"
              ]
            );
            force_pull = true;
          };
        };
      };
    };

    environment.systemPackages = [
      (pkgs.writeShellScriptBin "acsctl" ''
        case "$1" in
          stats|clear) set -- "$1" -socket ${cacheSocketPath} "''${@:2}" ;;
        esac
        exec ${lib.getExe' pkgs.acs "acsctl"} "$@"
      '')
    ];

    networking.firewall.trustedInterfaces = [ "br-+" ];

    systemd.services = {
      acs-credentials = {
        description = "Generate the Forgejo runner cache secret";
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          RuntimeDirectory = "acs-credentials";
          RuntimeDirectoryMode = "0700";
          RuntimeDirectoryPreserve = "yes";
          UMask = "0077";
        };
        script = ''
          set -eu
          cd "$RUNTIME_DIRECTORY"
          if [ -f cache-secret ]; then exit 0; fi

          tmp=$(mktemp .cache-secret.XXXXXXXX)
          trap 'rm -f -- "$tmp"' EXIT
          ${lib.getExe pkgs.openssl} rand -hex 32 > "$tmp"
          chmod 0400 "$tmp"
          mv -T -- "$tmp" cache-secret
        '';
      };

      forgejo-runner-default = {
        wants = [
          "acs.service"
          "wg-quick-mesh0.service"
        ];
        requires = [ "acs-credentials.service" ];
        after = [
          "acs-credentials.service"
          "acs.service"
          "wg-quick-mesh0.service"
        ];
      };

      acs = {
        description = "Forgejo Runner cache server";
        requires = [ "acs-credentials.service" ];
        after = [ "acs-credentials.service" ];
        serviceConfig = {
          Type = "exec";
          DynamicUser = true;
          RuntimeDirectory = "acs";
          RuntimeDirectoryMode = "0700";
          CacheDirectory = "acs";
          CacheDirectoryMode = "0700";
          LoadCredential = "cache-secret:${cacheSecretPath}";
          ExecStart = "${lib.getExe pkgs.acs} -dir /var/cache/acs -max-gib ${toString my-runner.cacheMaxSizeInGib} -secret-file %d/cache-secret -stats-socket ${cacheSocketPath}";
          Restart = "on-failure";
          RestartSec = "5s";
        };
      };
    };
  };
}

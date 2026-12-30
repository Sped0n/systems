{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.docker-cleanup;
in
{
  options.services.docker-cleanup = {
    enable = lib.mkEnableOption "automatic image and build cache cleanup for Ubuntu's local Docker daemon";

    imageMaxGiB = lib.mkOption {
      type = lib.types.ints.positive;
      default = 50;
      description = "Docuum's image usage target in GiB. Images younger than seven days are spared.";
    };

    buildCacheMaxGiB = lib.mkOption {
      type = lib.types.ints.positive;
      default = 100;
      description = "Build cache usage target in GiB for daily pruning of the default builder.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.user.services.docuum = {
      Unit = {
        Description = "Evict least recently used Docker images";
        ConditionFileIsExecutable = "/usr/bin/docker";
      };
      Service = {
        ExecCondition = "${pkgs.coreutils}/bin/test -w /run/docker.sock";
        Environment = [
          "DOCKER_CONTEXT=default"
          "PATH=/usr/bin:/bin"
          "LOG_LEVEL=info"
        ];
        UnsetEnvironment = "DOCKER_HOST";
        ExecStart = ''${lib.getExe pkgs.docuum} --threshold "${toString cfg.imageMaxGiB} GiB" --min-age 7d'';
        Restart = "on-failure";
        RestartSec = "30s";
      };
      Install.WantedBy = [ "default.target" ];
    };

    systemd.user.services.docker-build-cache-prune = {
      Unit = {
        Description = "Prune unused Docker build cache";
        ConditionFileIsExecutable = "/usr/bin/docker";
      };
      Service = {
        Type = "oneshot";
        ExecCondition = "${pkgs.coreutils}/bin/test -w /run/docker.sock";
        ExecStart = "/usr/bin/docker --context default buildx prune --builder default --max-used-space ${toString cfg.buildCacheMaxGiB}GiB --force";
      };
    };

    systemd.user.timers.docker-build-cache-prune = {
      Unit.Description = "Prune unused Docker build cache daily";
      Timer = {
        OnCalendar = "daily";
        Persistent = true;
      };
      Install.WantedBy = [ "timers.target" ];
    };
  };
}

{
  config,
  lib,
  pkgs,
  secrets,
  vars,
  ...
}:
let
  inherit (config.services.my-ladder) relay exit;

  certPath = "/var/lib/ladder/disguise.crt";
  keyPath = "/var/lib/ladder/disguise.key";
  configPath = "/run/ladder/sing-box.json";

  template = pkgs.writeText "ladder.json" (
    builtins.toJSON (
      import ./sing-box.nix {
        inherit
          lib
          relay
          certPath
          keyPath
          ;
        ports = vars.ladderPorts;
      }
    )
  );
in
{
  imports = [
    ./exit.nix
    ./relay.nix
  ];

  config = lib.mkIf (relay.enable || exit.enable) {
    users = {
      users.ladder = {
        isSystemUser = true;
        group = "ladder";
      };
      groups.ladder = { };
    };

    age.secrets."ladder-password" = {
      file = "${secrets}/ages/ladder-password.age";
      owner = "ladder";
      group = "ladder";
      mode = "0400";
    };

    boot.kernel.sysctl = {
      "net.ipv4.tcp_keepalive_time" = 300;
      "net.ipv4.tcp_keepalive_intvl" = 30;
      "net.ipv4.tcp_keepalive_probes" = 3;
      "net.ipv4.tcp_tw_reuse" = 1;
    };

    networking.firewall.allowedTCPPorts = [
      vars.ladderPorts.anytls
      vars.ladderPorts.snell.exit
    ]
    ++ lib.optional relay.enable vars.ladderPorts.snell.relay;

    systemd.services.ladder = {
      description = if relay.enable then "Ladder relay node" else "Ladder exit node";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      preStart = ''
        if [[ ! -f ${certPath} || ! -f ${keyPath} ]]; then
          ${lib.getExe pkgs.openssl} req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
            -noenc -days 36500 -subj /CN=cname.vercel-dns.com \
            -keyout ${keyPath}.new -out ${certPath}.new
          mv ${keyPath}.new ${keyPath}
          mv ${certPath}.new ${certPath}
        fi

        ${lib.getExe pkgs.jq} --rawfile secret ${config.age.secrets.ladder-password.path} '
          ($secret | rtrimstr("\n") | rtrimstr("\r")) as $password
          | if ($password | utf8bytelength | . < 12 or . > 255) then
              error("Snell v6 requires a 12–255 byte PSK")
            else . end
          | (.inbounds[] | select(.type == "anytls").users[].password) = $password
          | ((.inbounds[], .outbounds[]) | select(.type == "snell").psk) = $password
        ' ${template} > ${configPath}

        ${lib.getExe pkgs.sing-box} check -c ${configPath}

        fingerprint=$(${lib.getExe pkgs.openssl} x509 -in ${certPath} -noout -sha256 -fingerprint)
        fingerprint="''${fingerprint#*=}"
        echo "AnyTLS server-cert-fingerprint-sha256=''${fingerprint//:/}"
      '';

      serviceConfig = {
        ExecStart = "${lib.getExe pkgs.sing-box} run -c ${configPath}";

        RuntimeDirectory = "ladder";
        RuntimeDirectoryMode = "0700";

        Type = "simple";
        User = "ladder";
        Group = "ladder";

        StateDirectory = "ladder";
        StateDirectoryMode = "0750";
        UMask = "0077";

        LimitNOFILE = 262144;
        TasksMax = "infinity";

        Restart = "on-failure";
        RestartSec = 3;
        TimeoutStopSec = 5;
        KillMode = "mixed";

        ProtectSystem = "strict";
        ProtectHome = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        PrivateTmp = true;
        PrivateDevices = true;
        NoNewPrivileges = true;
        LockPersonality = true;
        RestrictSUIDSGID = true;
        RestrictNamespaces = true;
        RestrictRealtime = true;
        MemoryDenyWriteExecute = true;
        SystemCallArchitectures = "native";

        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
          "AF_NETLINK"
        ];

        CapabilityBoundingSet = [
          "CAP_NET_BIND_SERVICE"
        ];
        AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
      };
    };

    services.fail2ban.jails.ladder = {
      filter.Definition.failregex =
        "^.*process connection from <HOST>:\\d+: "
        + "(unknown user password"
        + "|TLS handshake: tls:"
        + "|TLS handshake: remote error:)";
      settings = {
        backend = "systemd";
        journalmatch = "_SYSTEMD_UNIT=ladder.service";
        findtime = "1d";
      };
    };
  };
}

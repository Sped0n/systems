{
  config,
  lib,
  pkgs-unstable,
  secrets,
  vars,
  ...
}:
let
  cfg = config.services.my-cloudflared;
  hostname = config.networking.hostName;

  tunnelId = vars.${hostname}.cfTunnelId;
in
{
  options.services.my-cloudflared.enable = lib.mkEnableOption "Enable Cloudflare Tunnel";

  config = lib.mkIf cfg.enable {
    age.secrets."${hostname}-cf-tunnel-json" = {
      file = "${secrets}/ages/${hostname}-cf-tunnel-json.age";
      owner = "root";
      mode = "0400";
    };

    services.cloudflared = {
      enable = true;
      package = pkgs-unstable.cloudflared;
      tunnels = {
        "${tunnelId}" = {
          default = "http_status:404";
          credentialsFile = config.age.secrets."${hostname}-cf-tunnel-json".path;
          edgeIPVersion = "auto";
        };
      };
    };

    systemd.services."cloudflared-tunnel-${tunnelId}".environment.TUNNEL_POST_QUANTUM = "true";
  };
}

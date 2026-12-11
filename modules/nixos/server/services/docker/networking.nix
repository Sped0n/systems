{
  config,
  lib,
  pkgs,
  ...
}:
let
  my-docker = config.services.my-docker;
  dockerSubnet = "172.16.0.0/12";
in
{
  config = lib.mkIf my-docker.enable {
    virtualisation.docker.daemon.settings = {
      iptables = false;
      default-address-pools = [
        {
          base = dockerSubnet;
          size = 24;
        }
      ];
    };

    networking.firewall = {
      extraCommands =
        # for docker.host.internal
        ''
          ${pkgs.iptables}/bin/iptables -I nixos-fw 1 -i br+ -j ACCEPT
        ''
        +
        # Docker cannot install its own NAT rules with iptables disabled.
        ''
          for interface in eth0 mesh0; do
            ${pkgs.iptables}/bin/iptables -t nat -A POSTROUTING -s ${dockerSubnet} -o "$interface" -j MASQUERADE
          done
        '';
      extraStopCommands =
        # for docker.host.internal
        ''
          ${pkgs.iptables}/bin/iptables -D nixos-fw -i br+ -j ACCEPT || true
        ''
        + ''
          for interface in eth0 mesh0; do
            ${pkgs.iptables}/bin/iptables -t nat -D POSTROUTING -s ${dockerSubnet} -o "$interface" -j MASQUERADE || true
          done
        '';
      trustedInterfaces = [ "docker0" ];
    };
  };
}

{
  config,
  lib,
  secrets,
  vars,
  ...
}:
let
  hostname = config.networking.hostName;
  meshPskFile = config.age.secrets."mesh-psk".path;

  hub = "srv-sg-0";
  isHub = hostname == hub;
  port = 51821;
  serverCidr = name: "${vars.meshServerPrefix}.${toString vars.${name}.meshId}/32";
in
{
  age.secrets = {
    "mesh-key" = {
      file = "${secrets}/ages/${hostname}-mesh-key.age";
      owner = "root";
      mode = "0400";
    };
    "mesh-psk" = {
      file = "${secrets}/ages/mesh-psk.age";
      owner = "root";
      mode = "0400";
    };
  };

  boot = {
    # The roaming hub, Docker bridges, and torrent VPN route IPv4 traffic.
    kernel.sysctl."net.ipv4.ip_forward" = 1;
    kernelModules = [ "wireguard" ];
  };

  services.fail2ban.ignoreIP = map serverCidr vars.serverHostnames;

  networking = {
    wg-quick.interfaces.mesh0 = {
      address = [ (serverCidr hostname) ];
      listenPort = port;
      mtu = 1380;
      privateKeyFile = config.age.secrets."mesh-key".path;
      peers =
        map (name: {
          publicKey = vars.${name}.meshPublicKey;
          presharedKeyFile = meshPskFile;
          endpoint = "${vars.${name}.ipv4}:${toString port}";
          # Only the hub routes the roaming client subnet.
          allowedIPs = [ (serverCidr name) ] ++ lib.optional (name == hub) "${vars.meshRoamingPrefix}.0/24";
        }) (lib.remove hostname vars.serverHostnames)
        ++ lib.optionals isHub (
          map (peer: {
            inherit (peer) publicKey;
            presharedKeyFile = meshPskFile;
            allowedIPs = [ "${vars.meshRoamingPrefix}.${toString peer.id}/32" ];
          }) (builtins.attrValues vars.meshRoamingPeers)
        );
    };

    firewall = {
      allowedUDPPorts = [ port ];
      trustedInterfaces = [ "mesh0" ];
    };
  };
}

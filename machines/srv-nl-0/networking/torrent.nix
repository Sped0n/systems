{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:
let
  my-telegraf = config.services.my-telegraf;

  iptables = "${pkgs.iptables}/bin/iptables -w";
  torrentPeerCidr = "10.8.0.2/32";
in
{
  age.secrets = {
    "torrent-key" = {
      file = "${secrets}/ages/srv-nl-0-torrent-key.age";
      owner = "root";
      mode = "0400";
    };
    "torrent-psk" = {
      file = "${secrets}/ages/srv-nl-0-torrent-psk.age";
      owner = "root";
      mode = "0400";
    };
  };

  networking = {
    wg-quick.interfaces."torrent0" = {
      autostart = true;
      address = [ "10.8.0.1/32" ];
      listenPort = 51820;
      mtu = 1380;
      privateKeyFile = config.age.secrets."torrent-key".path;
      # Block forwarding to and from other interfaces before the tunnel comes up.
      preUp = ''
        set -e
        ${iptables} -I FORWARD -i torrent0 ! -o eth0 -j DROP
        ${iptables} -I FORWARD ! -i eth0 -o torrent0 -j DROP
        ${iptables} -A FORWARD -i torrent0 -o eth0 -j ACCEPT
        ${iptables} -t nat -A POSTROUTING -s ${torrentPeerCidr} -o eth0 -j MASQUERADE
      '';
      postDown = ''
        ${iptables} -t nat -D POSTROUTING -s ${torrentPeerCidr} -o eth0 -j MASQUERADE
        ${iptables} -D FORWARD -i torrent0 -o eth0 -j ACCEPT
        ${iptables} -D FORWARD ! -i eth0 -o torrent0 -j DROP
        ${iptables} -D FORWARD -i torrent0 ! -o eth0 -j DROP
      '';
      peers = [
        {
          publicKey = "GHPtArq9Vns3/KgZc+Kd3xg2kmvafcCX1HXNK6rMpmg=";
          presharedKeyFile = config.age.secrets."torrent-psk".path;
          allowedIPs = [ torrentPeerCidr ];
        }
      ];
    };

    firewall = {
      allowedTCPPorts = [ 55555 ];
      allowedUDPPorts = [
        55555
        51820
      ];
    };
  };

  services.my-telegraf.extraConfig = lib.mkIf my-telegraf.enable {
    inputs.wireguard.devices = [ "torrent0" ];
  };
}

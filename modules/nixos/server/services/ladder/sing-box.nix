{
  lib,
  ports,
  relay,
  certPath,
  keyPath,
}:
let
  snellInbound = tag: port: {
    type = "snell";
    inherit tag;
    listen = "::";
    listen_port = port;
    tcp_multi_path = true;
    version = 6;
  };

  exits = lib.imap0 (index: server: {
    type = "snell";
    tag = "snell-out-${toString index}";
    inherit server;
    server_port = ports.snell.exit;
    version = 6;
    tcp_multi_path = true;
    bind_interface = "eth0";
  }) relay.exits;
in
{
  log.level = "warn";

  dns.servers = [
    {
      type = "local";
      tag = "local";
    }
  ];

  inbounds = [
    {
      type = "anytls";
      tag = "anytls-in";
      listen = "::";
      listen_port = ports.anytls;
      tcp_multi_path = true;
      users = [ { name = "default"; } ];
      padding_scheme = [
        "stop=8"
        "0=380-620"
        "1=600-950"
        "2=1200-1400,c,200-500,c,400-800"
        "3=64-128,c,1100-1400"
        "4=1100-1400"
        "5=80-200,c,1100-1400"
        "6=1100-1400"
        "7=1100-1400"
      ];
      tls = {
        enabled = true;
        certificate_path = certPath;
        key_path = keyPath;
      };
    }
    (snellInbound "snell-direct-in" ports.snell.exit)
  ]
  ++ lib.optional relay.enable (snellInbound "snell-relay-in" ports.snell.relay);

  outbounds = [
    {
      type = "direct";
      tag = "direct";
      tcp_multi_path = true;
    }
  ]
  ++ lib.optionals relay.enable (
    exits
    ++ [
      {
        type = "urltest";
        tag = "snell-auto";
        outbounds = map (exit: exit.tag) exits;
        url = "https://www.gstatic.com/generate_204";
        interval = "30s";
        tolerance = 50;
      }
    ]
  );

  route = {
    default_domain_resolver = {
      server = "local";
      strategy = "prefer_ipv6";
    };
    auto_detect_interface = relay.enable;

    rules = [
      { action = "sniff"; }
      {
        protocol = [ "bittorrent" ];
        action = "reject";
      }
    ]
    ++ lib.optional relay.enable {
      inbound = "snell-direct-in";
      action = "route";
      outbound = "direct";
    };

    final = if relay.enable then "snell-auto" else "direct";
  };
}

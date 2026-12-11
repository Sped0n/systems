{ vars, ... }:
{
  # Keep learning on-link prefixes from RAs, but use only the static default gateway.
  boot.kernel.sysctl."net.ipv6.conf.eth0.accept_ra_defrtr" = 0;

  networking = rec {
    hostName = "srv-sg-1";
    interfaces.eth0 = {
      ipv4.addresses = [
        {
          address = "10.0.0.93";
          prefixLength = 24;
        }
      ];
      ipv6.addresses = [
        {
          address = vars."${hostName}".ipv6;
          prefixLength = 128;
        }
      ];
    };

    defaultGateway = {
      address = vars."${hostName}".ipv4Gateway;
      interface = "eth0";
    };
    defaultGateway6 = {
      address = vars."${hostName}".ipv6Gateway;
      interface = "eth0";
    };
  };
}

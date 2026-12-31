{ config, lib, ... }:
let
  relay = config.services.my-ladder.relay;
in
{
  options.services.my-ladder.relay = {
    enable = lib.mkEnableOption "ladder relay node";

    exits = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "1.2.3.4"
        "5.6.7.8"
      ];
      description = "Exit node IPs for Snell URLTest selection.";
    };
  };

  config = lib.mkIf relay.enable {
    assertions = [
      {
        assertion = relay.exits != [ ];
        message = "services.my-ladder.relay.exits must contain at least one exit IP.";
      }
      {
        assertion = !config.services.my-ladder.exit.enable;
        message = "services.my-ladder.relay and services.my-ladder.exit cannot both be enabled.";
      }
    ];
  };
}

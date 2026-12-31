{ lib, ... }:
{
  options.services.my-ladder.exit.enable = lib.mkEnableOption "ladder exit node";
}

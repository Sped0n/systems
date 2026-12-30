{ functions, ... }:
{
  imports = [
    (functions.fromRoot "/hm/nixos/desktop")

    ./programs
    ./services
    ./setup

    ./packages.nix
    ./power.nix
  ];

  services.standalone.enable = true;
}

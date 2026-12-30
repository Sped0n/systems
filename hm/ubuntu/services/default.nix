{ lib, ... }:
{
  imports = [
    ./docker-cleanup.nix
  ];

  services.docker-cleanup.enable = lib.mkDefault true;
}

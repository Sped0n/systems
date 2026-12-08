{ ... }:
{
  imports = [
    ./copyparty.nix
  ];

  services.my-docker = {
    enable = true;
    docuumThreshold = "20GB";
  };
}

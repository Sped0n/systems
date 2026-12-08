{ ... }:
{
  services.my-builder = {
    enable = true;
    gcDates = "*-01/2-01 00:00";
    gcOptions = "--delete-older-than 60d";
    deployees = [ "srv-sg-1" ];
  };
}

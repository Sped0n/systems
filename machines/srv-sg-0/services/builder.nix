{ ... }:
{
  services.my-builder = {
    enable = true;
    gcDates = "weekly";
    gcOptions = "--delete-older-than 14d";
    deployees = [
      "srv-de-0"
      "srv-jp-0"
      "srv-nl-0"
      "srv-sg-0"
      "srv-us-0"
    ];
  };
}

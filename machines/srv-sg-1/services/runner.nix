{ ... }:
{
  services.my-runner = {
    enable = true;
    labels = [
      "docker"
      "docker-aarch64"
    ];
    capacity = 2;
    dockerOptions = [
      "--memory=6g"
      "--memory-swap=9g"
      "--cpus=2"
    ];
    cacheMaxSizeInGib = 25;
  };
}

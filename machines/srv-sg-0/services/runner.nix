{ ... }:
{
  services.my-runner = {
    enable = true;
    labels = [
      "docker"
      "docker-x86_64"
    ];
    capacity = 1;
    dockerOptions = [
      "--memory=4g"
      "--memory-swap=6g"
      "--cpus=3"
    ];
    cacheMaxSizeInGib = 10;
  };
}

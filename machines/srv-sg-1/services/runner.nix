{ ... }:
{
  services.my-runner = {
    enable = true;
    uuid = "39c3dda4-bdfc-4e3b-a487-b75ebe29f596";
    labels = [
      "docker:docker://ghcr.io/catthehacker/ubuntu:runner-latest"
      "docker-aarch64:docker://ghcr.io/catthehacker/ubuntu:runner-latest"
    ];
    capacity = 2;
    dockerOptions = [
      "--memory=6g"
      "--memory-swap=9g"
      "--cpus=2"
    ];
    cacheMaxSizeInGib = 20;
  };
}

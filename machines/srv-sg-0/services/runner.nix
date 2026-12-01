{ ... }:
{
  services.my-runner = {
    enable = true;
    uuid = "7c09d709-7525-4bf4-82cf-7c8f64aabdd3";
    labels = [
      "docker:docker://ghcr.io/catthehacker/ubuntu:runner-latest"
      "docker-x86_64:docker://ghcr.io/catthehacker/ubuntu:runner-latest"
    ];
    capacity = 1;
    dockerOptions = [
      "--memory=4g"
      "--memory-swap=6g"
      "--cpus=3"
    ];
    cacheMaxSizeInGib = 5;
  };
}

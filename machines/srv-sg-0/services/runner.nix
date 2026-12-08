{ ... }:
let
  runnerImage = "ghcr.io/catthehacker/ubuntu:runner-latest@sha256:dafd4e866a92bd72224bbb99643c43a30e2eacdee9535412cd3249aee42186c8";
in
{
  services.my-runner = {
    enable = true;
    labels = [
      "docker:docker://${runnerImage}"
      "docker-x86_64:docker://${runnerImage}"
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

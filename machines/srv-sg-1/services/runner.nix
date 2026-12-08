{ ... }:
let
  runnerImage = "ghcr.io/catthehacker/ubuntu:runner-latest@sha256:dafd4e866a92bd72224bbb99643c43a30e2eacdee9535412cd3249aee42186c8";
in
{
  services.my-runner = {
    enable = true;
    labels = [
      "docker:docker://${runnerImage}"
      "docker-aarch64:docker://${runnerImage}"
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

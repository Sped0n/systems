{ inputs, ... }:
final: prev: {
  acs = inputs.acs.packages.${prev.stdenv.hostPlatform.system}.default;
}

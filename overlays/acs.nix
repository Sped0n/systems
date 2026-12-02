{ ... }:
final: prev: {
  acs = final.callPackage ../packages/acs.nix { };
}

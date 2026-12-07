{
  config,
  lib,
  pkgs,
  secrets,
  vars,
  ...
}:
let
  nix-cache-push = config.programs.nix-cache-push;
  signingKeyPath = config.age.secrets."niche-signing-key".path;
  secretKeyPath = config.age.secrets."niche-secret-access-key".path;
in
{
  options.programs.nix-cache-push.enable = lib.mkEnableOption "MinIO-backed Nix cache push helper";

  config = lib.mkIf nix-cache-push.enable {
    age.secrets = {
      "niche-signing-key" = {
        file = "${secrets}/ages/niche-signing-key.age";
        mode = "0400";
      };
      "niche-secret-access-key" = {
        file = "${secrets}/ages/niche-secret-access-key.age";
        mode = "0400";
      };
    };

    home.packages = [ pkgs.nix-cache-push ];

    xdg.configFile."nix-cache-push/config.json".text = builtins.toJSON {
      inherit signingKeyPath secretKeyPath;
      endpoint = "niche.sped0n.com";
      bucket = "default";
      region = "us-east-1";
      accessKeyId = vars.nixCachePushCliAccessKeyId;
    };
  };
}

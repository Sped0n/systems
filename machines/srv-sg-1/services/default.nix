{ vars, ... }:
{
  imports = [
    ./docker

    ./builder.nix
    ./cloudflared.nix
    ./ladder.nix
    ./restic.nix
    ./runner.nix
    ./telegraf.nix
    ./traefik.nix
  ];

  systemd.tmpfiles.rules = with vars; [
    "d ${home}/others 0755 ${username} users -"
    "d ${home}/storage 0755 ${username} users -"
  ];
}

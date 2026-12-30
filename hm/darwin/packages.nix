{ pkgs, pkgs-unstable, ... }:
{
  home.packages =
    (with pkgs; [
      cdecl
      docker
    ])
    ++ (with pkgs-unstable; [
      tio
      repomix
      hyperfine
      ast-grep

      restic
      pandoc
      smartmontools

      ffmpeg
      imagemagick
    ]);
}

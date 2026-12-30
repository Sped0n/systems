{ pkgs, pkgs-unstable, ... }:
{
  home.packages =
    (with pkgs; [
      cdecl
    ])
    ++ (with pkgs-unstable; [
      repomix
      hyperfine
      ast-grep
      tio

      ffmpeg
      imagemagick
      pandoc
      restic

      peazip
      httpie-desktop
      obsidian
      gimp3-with-plugins
      onlyoffice-desktopeditors
    ]);
}

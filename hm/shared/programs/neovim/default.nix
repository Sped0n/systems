{
  config,
  pkgs,
  pkgs-unstable,
  vars,
  ...
}:
{
  programs.neovim = {
    enable = true;
    package = pkgs-unstable.neovim-unwrapped;
    extraPackages =
      (with pkgs; [
        (if stdenv.hostPlatform.isDarwin then llvmPackages.clang else gcc)
        clice
        tree-sitter
      ])
      ++ (with pkgs-unstable; [
        nixd
        nixfmt

        lua-language-server
        stylua
        selene

        pyrefly
        ruff
        python313Packages.debugpy

        bash-language-server
        shellcheck
        shfmt

        taplo
        yaml-language-server
        vscode-langservers-extracted
        rumdl
        prettierd
      ]);
    defaultEditor = true;
    vimAlias = false;
    sideloadInitLua = true;
  };

  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${vars.home}/.config/systems/hm/shared/programs/neovim/config";
}

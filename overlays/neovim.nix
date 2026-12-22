{ inputs, ... }: final: prev: {
  # TODO: Remove this overlay once stable Nixpkgs ships Neovim 0.13+ and its
  # wrapper handles org.neovim.nvim.desktop instead of nvim.desktop.
  inherit (inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system})
    neovim-unwrapped
    wrapNeovimUnstable
    ;
}

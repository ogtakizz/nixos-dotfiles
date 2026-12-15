{ config, pkgs, ...}:

{
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "nvr" ''
      export NVIM_APPNAME=nvim-rust
      export PATH=${pkgs.lib.makeBinPath (with pkgs; [
        rust-analyzer
        rustc
        cargo
        clippy
        rustfmt
        gcc
        git
        ripgrep
        tree-sitter
        nodejs
      ])}:$PATH
      exec ${pkgs.neovim}/bin/nvim "$@"
    '')

    (pkgs.writeShellScriptBin "nvim-reload-theme" ''
      for sock in "$XDG_RUNTIME_DIR"/nvim.*.0 "$XDG_RUNTIME_DIR"/nvim-rust.*.0; do
        [ -S "$sock" ] || continue
        ${pkgs.neovim}/bin/nvim --server "$sock" --remote-send '<Cmd>luafile ~/.config/nvim-theme/reload.lua<CR>' >/dev/null 2>&1
      done
  '')
  ];
}

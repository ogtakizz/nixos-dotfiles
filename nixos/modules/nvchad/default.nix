{ inputs, config, pkgs, ... }:

{
  imports = [
    inputs.nix4nvchad.homeManagerModules.default
  ];

  programs.nvchad = {
    enable = true;
    backup = false;
    chadrcConfig = ''
      ---@type ChadrcConfig
      local M = {}

      M.base46 = {
        theme = "matugen",
        transparency = true,
      }

      return M
    '';
    extraConfig = ''
      local theme_path = vim.fn.expand("~/.cache/matugen/nvchad.lua")
      local w = vim.uv.new_fs_event()

      local function reload_matugen()
        package.loaded["themes.matugen"] = nil
        require("nvconfi").base46.theme = "matugen"
        require("base46").load_all_highlights()
      end 
      
      if w and vim.uv.fs_stat(theme_path) then
        w:start(theme_path, {}, vim.schedule_wrap(function()
          reload_matugen()
        end))
      end

      vim.opt.rtp:append(vim.fn.expand("~/.local/share/matugen-nvim"))
    '';

    extraPackages = with pkgs; [
      bash-language-server
      docker-compose-language-service
      dockerfile-language-server
      emmet-language-server
      nixd
      (python3.withPackages(ps: with ps; [
        python-lsp-server
        flake8
      ]))
    ];
    hm-activation = true;
  };
}

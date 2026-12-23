local ok, base46 = pcall(require, "base46")

if ok then
  -- NvChad
  package.loaded["themes.matugen"] = nil
  require("nvconfig").base46.theme = "matugen"
  base46.load_all_highlights()
else
  -- AstroNvim
  local ok2, palette = pcall(dofile, vim.fn.expand("~/.cache/matugen/nvim-base16.lua"))
  if ok2 then
    require("base16-colorscheme").setup(palette)
    vim.api.nvim_exec_autocmds("ColorScheme", { pattern = vim.g.colors_name or "*" })

    -- garante o fundo transparente mesmo se o AstroUI não reaplicar
    for _, g in ipairs({
      "Normal", "NormalNC", "NormalFloat", "FloatBorder", "SignColumn", "LineNr",
      "CursorLineNr", "FoldColumn", "EndOfBuffer", "NeoTreeNormal", "NeoTreeNormalNC",
      "TelescopeNormal", "TelescopeBorder", "CursorLine", "CursorColumn",
    }) do
      local hl = vim.api.nvim_get_hl(0, { name = g, link = false })
      hl.bg = nil
      hl.ctermbg = nil
      vim.api.nvim_set_hl(0, g, hl)
    end
  end
end

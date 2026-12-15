local ok, base46 = pcall(require, "base46")
if ok then
  -- NvChad
  package.loaded["themes.matugen"] = nil
  require("nvconfig").base46.theme = "matugen"
  base46.load_all_highlights()
else
  -- AstroNvim
  local ok2, palette = pcall(dofile, vim.fn.expand("~/.cache/matugen/nvim-base16.lua"))
  if ok2 then require("base16-colorscheme").setup(palette) end
end

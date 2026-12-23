return {
  "RRethy/base16-nvim",
  lazy = false,
  priority = 1000,
  config = function()
    local ok, palette = pcall(dofile, vim.fn.expand("~/.cache/matugen/base16-nvim.lua"))
    if ok then 
      require("base16-colorscheme").setup(palette) 
      vim.api.nvim_exec_autocmds("ColorScheme", { pattern = vim.g.colors_name or "*" })
    end
  end,
}

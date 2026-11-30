-- ========================================================================== --
--                        VIMTEX PRE-LOAD CONFIGURATION                       --
-- ========================================================================== --
-- Must be set BEFORE VimTeX is added to runtimepath
vim.g.tex_flavor = "latex"
vim.g.vimtex_view_method = "zathura"
vim.g.vimtex_compiler_method = "latexmk"
vim.g.vimtex_quickfix_mode = 0    -- Don't auto-open quickfix on warnings

vim.g.vimtex_compiler_latexmk = {
  callback = 1,
  continuous = 1,
  executable = "latexmk",
  options = {
    "-verbose",
    "-file-line-error",
    "-synctex=1",
    "-interaction=nonstopmode",
  },
}


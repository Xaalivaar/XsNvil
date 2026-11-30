-- Load modules in the original initialization order.
-- loadfile deliberately re-executes modules on :source $MYVIMRC (Space qr).
local root = vim.fn.stdpath("config") .. "/lua/"
local function load_module(name, ...)
  local chunk = assert(loadfile(root .. name .. ".lua"))
  return chunk(...)
end

load_module("config/options")
load_module("config/vimtex")
local uv = load_module("config/plugins")
local ok_wk, wk = load_module("config/which_key")
load_module("config/snippets")
load_module("config/keymaps")
local augroup = load_module("config/autocmds")
local format_latex = load_module("academic/formatter")
load_module("academic/latex", augroup, ok_wk, wk, format_latex)
load_module("academic/inkscape", uv, augroup)

-- texlab LSP
load_module("academic/texlab", uv, augroup)
dofile(vim.fn.stdpath("config") .. "/lua/academic/texlab.lua")

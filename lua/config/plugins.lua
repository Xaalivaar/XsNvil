-- ========================================================================== --
--                            STANDALONE PLUGINS                              --
-- ========================================================================== --
local uv = vim.uv or vim.loop
local data_dir = vim.fn.stdpath("data") .. "/site/pack/plugins/start/"

local function ensure_plugin(repo, dir_name)
  local install_path = data_dir .. dir_name
  if not uv.fs_stat(install_path) then
    vim.fn.system({
      "git",
      "clone",
      "--filter=blob:none",
      "https://github.com/" .. repo .. ".git",
      install_path,
    })
  end
  vim.opt.rtp:prepend(install_path)
end

-- Bootstrap plugins
ensure_plugin("folke/which-key.nvim", "which-key.nvim")
ensure_plugin("christoomey/vim-tmux-navigator", "vim-tmux-navigator")
ensure_plugin("lervag/vimtex", "vimtex")
ensure_plugin("L3MON4D3/LuaSnip", "LuaSnip")
ensure_plugin("iurimateus/luasnip-latex-snippets.nvim", "luasnip-latex-snippets.nvim")

return uv

-- ========================================================================== --
--                           DOOM EMACS KEYBINDINGS                           --
-- ========================================================================== --

-- File operations (<leader>f)
vim.keymap.set("n", "<leader>ff", ":find ", { desc = "Find file in path" })
vim.keymap.set("n", "<leader>fs", "<cmd>w<CR>", { desc = "Save file" })
vim.keymap.set("n", "<leader>fS", "<cmd>wa<CR>", { desc = "Save all files" })
vim.keymap.set("n", "<leader>fr", "<cmd>oldfiles<CR>", { desc = "Recent files" })
vim.keymap.set("n", "<leader>fR", "<cmd>edit!<CR>", { desc = "Revert buffer" })
vim.keymap.set("n", "<leader>fp", "<cmd>edit $MYVIMRC<CR>", { desc = "Open config (init.lua)" })

-- Buffer operations (<leader>b)
vim.keymap.set("n", "<leader>bb", "<cmd>buffers<CR>:buffer<Space>", { desc = "Switch buffer" })
vim.keymap.set("n", "<leader>bn", "<cmd>bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bp", "<cmd>bprevious<CR>", { desc = "Previous buffer" })
vim.keymap.set("n", "<leader>bd", "<cmd>bdelete<CR>", { desc = "Delete buffer" })
vim.keymap.set("n", "<leader>bD", "<cmd>bdelete!<CR>", { desc = "Force delete buffer" })
vim.keymap.set("n", "<leader>br", "<cmd>b#<CR>", { desc = "Alternate buffer" })

-- Window operations (<leader>w)
vim.keymap.set("n", "<leader>ws", "<cmd>split<CR>", { desc = "Horizontal split" })
vim.keymap.set("n", "<leader>wv", "<cmd>vsplit<CR>", { desc = "Vertical split" })
vim.keymap.set("n", "<leader>wc", "<cmd>close<CR>", { desc = "Close current window" })
vim.keymap.set("n", "<leader>wo", "<cmd>only<CR>", { desc = "Close other windows" })
vim.keymap.set("n", "<leader>w=", "<C-w>=", { desc = "Balance windows" })

-- Window navigation under <leader>w (synced with Tmux)
vim.keymap.set("n", "<leader>wh", "<cmd>TmuxNavigateLeft<CR>", { desc = "Focus left window/pane" })
vim.keymap.set("n", "<leader>wj", "<cmd>TmuxNavigateDown<CR>", { desc = "Focus window/pane below" })
vim.keymap.set("n", "<leader>wk", "<cmd>TmuxNavigateUp<CR>", { desc = "Focus window/pane above" })
vim.keymap.set("n", "<leader>wl", "<cmd>TmuxNavigateRight<CR>", { desc = "Focus right window/pane" })

-- Direct Neovim <-> Tmux navigation (Ctrl + hjkl / \)
vim.keymap.set("n", "<C-h>", "<cmd>TmuxNavigateLeft<CR>", { desc = "Window/Pane left" })
vim.keymap.set("n", "<C-j>", "<cmd>TmuxNavigateDown<CR>", { desc = "Window/Pane down" })
vim.keymap.set("n", "<C-k>", "<cmd>TmuxNavigateUp<CR>", { desc = "Window/Pane up" })
vim.keymap.set("n", "<C-l>", "<cmd>TmuxNavigateRight<CR>", { desc = "Window/Pane right" })
vim.keymap.set("n", "<C-\\>", "<cmd>TmuxNavigatePrevious<CR>", { desc = "Window/Pane previous" })

-- Open / Toggle (<leader>o)
vim.keymap.set("n", "<leader>op", "<cmd>Explore<CR>", { desc = "Open file tree (Netrw)" })
vim.keymap.set("n", "<leader>ot", function()
  vim.cmd("botright 12split | terminal")
  vim.cmd("startinsert")
end, { desc = "Open bottom terminal" })

-- Quit & Reload (<leader>q)
vim.keymap.set("n", "<leader>qq", "<cmd>qa<CR>", { desc = "Quit Neovim" })
vim.keymap.set("n", "<leader>qQ", "<cmd>qa!<CR>", { desc = "Force quit all" })
vim.keymap.set("n", "<leader>qr", "<cmd>source $MYVIMRC<CR>", { desc = "Reload init.lua" })

-- Buffer switcher shortcut & clear search
vim.keymap.set("n", "<leader><space>", "<cmd>buffers<CR>:buffer<Space>", { desc = "Find buffer" })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- ========================================================================== --
--                         TEXT EDITING & UTILITIES                           --
-- ========================================================================== --

-- Visual line moving with auto-indent
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move line down" })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move line up" })

-- Centered scrolling & searching
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Half page down and center" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Half page up and center" })
vim.keymap.set("n", "n", "nzzzv", { desc = "Next match (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Previous match (centered)" })

-- Paste over selection without replacing clipboard contents
vim.keymap.set("x", "<leader>p", [["_dP]], { desc = "Paste without overwriting register" })

-- Terminal mode quick-exit
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })


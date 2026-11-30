-- ========================================================================== --
--                           LEADER & ESSENTIALS                              --
-- ========================================================================== --
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Core UI & Editor Feel
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"
vim.opt.cursorline = true
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8
vim.opt.signcolumn = "yes"
vim.opt.termguicolors = true
vim.opt.showmode = false          -- Hide native mode indicator (cleaner statusline)
vim.opt.splitright = true         -- Vertical splits open to the right
vim.opt.splitbelow = true         -- Horizontal splits open below
vim.opt.virtualedit = "block"     -- Allow cursor anywhere in visual block mode

-- Search & Timing
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.incsearch = true
vim.opt.updatetime = 200
vim.opt.timeoutlen = 300

-- Indentation & Formatting
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.smartindent = true
vim.opt.wrap = false

-- Backup, History & Undo
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undofile = true

-- Clipboard & Completion
vim.opt.clipboard = "unnamedplus"
vim.opt.completeopt = { "menu", "menuone", "noselect" }
vim.opt.wildmode = "longest:full,full"
vim.opt.path:append("**")
vim.opt.wildignore:append({ "*/.git/*", "*.aux", "*.fls", "*.fdb_latexmk", "*.synctex.gz", "*.pdf" })

-- Fast netrw setup (clean tree look without extra file managers)
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.g.netrw_winsize = 25


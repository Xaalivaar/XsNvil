# Installation Guide

This guide walks you through installing the system tools, placing the configuration files, and verifying that every component works smoothly.

## Core Requirements

Ensure the following software is installed and available in your `PATH`:

- **Neovim 0.11 or newer**: Required for native `vim.lsp.config` and `vim.lsp.completion` support in `lua/academic/texlab.lua`, as well as `vim.fn.matchfuzzy` in the Inkscape picker.
- **Git**: Used on first launch by `lua/config/plugins.lua` to clone plugins automatically.
- **TeX Live (or equivalent TeX distribution)**: Must include `latexmk`, `pdflatex` (plus `lualatex` or `xelatex` if you use `fontspec`), and standard packages (`graphicx`, `color`, `transparent`, `standalone`).
- **Zathura**: Configured as the default PDF viewer in `lua/config/vimtex.lua` with SyncTeX forward and inverse search.
- **TexLab**: The LaTeX language server used for definitions, references, hover documentation, and diagnostics.

## Optional Recommended Tools

- **Inkscape 1.x**: Required if you plan to use the `<Space>i` diagramming workflow.
- **Ghostscript (`gs`) and `pdfcrop`**: Used during `<Space>ip` publishing to tightly crop standalone PDFs.
- **`tex-fmt` or `latexindent`**: Used by `<Space>lf` to format `.tex` and `.bib` files asynchronously. `tex-fmt` is preferred if both are installed.
- **Tmux**: Seamless pane navigation works out of the box when running inside Tmux.

## Installation Steps

1. Back up any existing Neovim configuration directory:
   ```sh
   mv ~/.config/nvim ~/.config/nvim.bak
   ```

2. Place `init.lua` and the `lua/` directory into `~/.config/nvim/` so the tree matches:
   ```text
   ~/.config/nvim/
   ├── init.lua
   └── lua/
       ├── academic/
       │   ├── formatter.lua
       │   ├── inkscape.lua
       │   ├── latex.lua
       │   └── texlab.lua
       └── config/
           ├── autocmds.lua
           ├── keymaps.lua
           ├── options.lua
           ├── plugins.lua
           ├── snippets.lua
           ├── vimtex.lua
           └── which_key.lua
   ```

3. Launch Neovim:
   ```sh
   nvim
   ```
   On first startup, `lua/config/plugins.lua` will automatically clone `which-key.nvim`, `vim-tmux-navigator`, `vimtex`, `LuaSnip`, and `luasnip-latex-snippets.nvim` into `~/.local/share/nvim/site/pack/plugins/start/`. Wait a few seconds for the clones to complete.

4. Restart Neovim once all plugins have finished downloading so runtime paths and filetype autocmds initialize cleanly.

## Optional Customization Directories

- **Custom Inkscape Templates**: Place `.svg` files inside `~/.config/nvim/templates/inkscape/` to make them selectable under `<Space>it`.
- **Custom Standalone Preamble**: Place a `standalone_preamble.tex` file inside your project's `./figures/` directory if you want complete control over packages compiled during `<Space>ip`.

## Post-Install Verification

Open any `.tex` file in a project folder and check the following:

- Press `<Space>` and pause briefly to verify the Which-Key menu appears at the bottom of the screen.
- Run `:checkhealth vim.lsp` and `:VimtexInfo` to confirm TexLab and VimTeX detect your TeX tools.
- Type `@a` inside math mode (`$ ... $`) and press `<Tab>` to verify it expands to `\alpha`.
- Note that if you reload your config mid-session with `<Space>qr`, you may need to reopen existing `.tex` buffers (`:e`) for buffer-local filetype mappings to reattach.
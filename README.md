# Modular Neovim Configuration for LaTeX

Welcome to your modular Neovim configuration, tailored for academic writing, LaTeX typesetting, and rapid vector diagramming. It combines Doom Emacs-style leader keybindings, VimTeX compilation, TexLab language intelligence, manual Gilles Castel-style snippets, and a built-in Inkscape diagram workflow.

## Architecture and File Layout

The entry point (`init.lua`) uses `loadfile` rather than cached `require` calls so that pressing `<Space>qr` cleanly re-executes your modules on the fly without restarting Neovim.

- `init.lua`: Loads modules in order and supports live configuration reloading.
- `lua/config/options.lua`: Sets `<Space>` as both leader and localleader, configures relative line numbers, indentation, undo history, system clipboard integration, and netrw.
- `lua/config/vimtex.lua`: Configures VimTeX with `latexmk` and Zathura before plugins load.
- `lua/config/plugins.lua`: Bootstraps standalone plugins directly via Git without needing an external plugin manager.
- `lua/config/which_key.lua`: Sets up `which-key.nvim` with the Helix preset to display interactive keybinding hints.
- `lua/config/snippets.lua`: Configures LuaSnip, converts Gilles Castel autosnippets to explicit `<Tab>` triggers, and defines `@`-prefixed Greek math snippets.
- `lua/config/keymaps.lua`: Defines Doom-inspired mappings for files, buffers, windows, terminals, and Tmux navigation.
- `lua/config/autocmds.lua`: Manages the shared augroup and restores your cursor to its last edit position upon reopening a file.
- `lua/academic/formatter.lua`: Runs asynchronous formatting using `tex-fmt` (preferred) or `latexindent`.
- `lua/academic/latex.lua`: Configures buffer-local wrapping, formatting shortcuts, and Which-Key hints for LaTeX and BibTeX files.
- `lua/academic/inkscape.lua`: Provides native libuv file watching, SVG creation, template selection, PDF+LaTeX exporting, and standalone PDF flattening.
- `lua/academic/texlab.lua`: Configures Neovim's native LSP client for `texlab` with on-demand completion and diagnostics.

## Documentation Index

- `installation.md`: System prerequisites, step-by-step setup, and verification instructions.
- `keybinds.md`: Complete reference for global, navigation, LaTeX, TexLab, and Inkscape shortcuts.
- `snippet.md`: Guide to manual snippet expansion, Greek triggers, and Gilles Castel LaTeX snippets.
- `inkscape.md`: Walkthrough of creating, live-exporting, converting, and publishing Inkscape figures.
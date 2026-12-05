# Keybindings Reference

Both `<leader>` and `<localleader>` are mapped to `<Space>`. Pressing `<Space>` and waiting 200ms opens the Which-Key popup with interactive hints.

## File and Buffer Operations

- `<Space>ff`: Find file in path (`:find `)
- `<Space>fs`: Save current file (`:w`)
- `<Space>fS`: Save all open files (`:wa`)
- `<Space>fr`: Browse recent files (`:oldfiles`)
- `<Space>fR`: Revert buffer from disk (`:edit!`)
- `<Space>fp`: Open `init.lua` for editing
- `<Space><Space>` or `<Space>bb`: List buffers and prompt to switch
- `<Space>bn`: Switch to next buffer
- `<Space>bp`: Switch to previous buffer
- `<Space>br`: Switch to alternate (previously active) buffer
- `<Space>bd`: Delete current buffer
- `<Space>bD`: Force delete current buffer

## Windows, Tmux, and Sessions

- `<Space>ws`: Horizontal split
- `<Space>wv`: Vertical split
- `<Space>wc`: Close current window
- `<Space>wo`: Close all other windows
- `<Space>w=`: Balance window sizes
- `<Space>wh` / `<C-h>`: Focus left window or Tmux pane
- `<Space>wj` / `<C-j>`: Focus window or Tmux pane below
- `<Space>wk` / `<C-k>`: Focus window or Tmux pane above
- `<Space>wl` / `<C-l>`: Focus right window or Tmux pane
- `<C-\>`: Focus previous window or Tmux pane
- `<Space>op`: Open Netrw file tree
- `<Space>ot`: Open a 12-line terminal split at the bottom
- `<Esc><Esc>` (Terminal mode): Exit terminal mode back to Normal mode
- `<Space>qr`: Reload `init.lua` live
- `<Space>qq`: Quit Neovim (`:qa`)
- `<Space>qQ`: Force quit all (`:qa!`)

## General Text Editing

- `J` (Visual mode): Move selected lines down and re-indent
- `K` (Visual mode): Move selected lines up and re-indent
- `<C-d>` / `<C-u>`: Scroll half-page down or up and center cursor
- `n` / `N`: Jump to next or previous search match and center cursor
- `<Esc>`: Clear active search highlights
- `<Space>p` (Visual mode): Paste over selection without overwriting your clipboard register

## Snippets and Completion

- `<Tab>` (Insert / Select mode): Expand snippet or jump to the next placeholder
- `<S-Tab>` (Insert / Select mode): Jump to the previous snippet placeholder
- `<C-e>` (Insert / Select mode): Cycle through snippet choice nodes (falls back to default `<C-e>` when no choice is active)
- `<C-Space>` (Insert mode, LaTeX/BibTeX): Trigger on-demand TexLab LSP completion

## LaTeX Compilation and Formatting (VimTeX)

Available in `tex`, `plaintex`, and `bib` buffers:

- `<Space>lf`: Format buffer asynchronously with `tex-fmt` or `latexindent`
- `<Space>ll`: Toggle continuous compilation with `latexmk`
- `<Space>lL`: Compile selected text
- `<Space>lv`: View PDF or trigger SyncTeX forward search in Zathura
- `<Space>lr`: Trigger reverse search
- `<Space>lk`: Stop compilation for current project
- `<Space>lK`: Stop all running compilations
- `<Space>lc`: Clean auxiliary files
- `<Space>lC`: Clean auxiliary files and compiled PDF
- `<Space>le`: Open Quickfix error list
- `<Space>lo`: Show compiler output
- `<Space>lt` / `<Space>lT`: Open or toggle Table of Contents
- `<Space>li` / `<Space>lI`: Show VimTeX info or full info
- `<Space>lg` / `<Space>lG`: Show compilation status or full status
- `<Space>lq`: Show VimTeX message log
- `<Space>ls`: Toggle main file
- `<Space>la`: Open VimTeX context menu
- `<Space>lm`: List VimTeX insert-mode mappings
- `<Space>lx`: Reload VimTeX

## LaTeX Structural Surroundings (VimTeX)

- `cse` / `dse` / `tse`: Change, delete, or toggle starred environment (`\begin{...}`)
- `csc` / `dsc` / `tsc`: Change, delete, or toggle starred command (`\cmd{...}`)
- `cs$` / `ds$` / `ts$`: Change, delete, or toggle inline and display math delimiters
- `csd` / `dsd` / `tsd`: Change, delete, or toggle `\left` and `\right` delimiters
- `tsf`: Toggle fraction style (`\frac` vs inline slash)

## Language Intelligence (TexLab LSP)

Available in `tex`, `plaintex`, and `bib` buffers:

- `<Space>gd`: Go to definition (labels, citations, macros, files)
- `<Space>gr`: Find references
- `<Space>gh`: Show hover documentation
- `<Space>gs`: List document symbols
- `<Space>gn`: Rename symbol across files
- `<Space>ge`: Open floating diagnostic message under cursor
- `<Space>gj` / `<Space>gk`: Jump to next or previous diagnostic with float
- `<Space>gq`: Populate location list with all buffer diagnostics

## Inkscape Diagramming

Available in `tex` and `plaintex` buffers:

- `<Space>ib`: Insert required graphics packages (`graphicx`, `color`, `transparent`) below cursor
- `<Space>id`: Create a new SVG in `./figures/`, insert its LaTeX figure block, and open Inkscape
- `<Space>it`: Create and insert a diagram from a blank size preset or custom template
- `<Space>ie`: Edit the diagram referenced under the cursor or inside the enclosing `figure` environment
- `<Space>ix`: Force re-export the diagram under the cursor to `.pdf` and `.pdf_tex`
- `<Space>if`: Fuzzy-find and open an existing SVG from `./figures/`
- `<Space>ic`: Fuzzy-find an existing SVG, copy it to a new name, and open the copy in Inkscape
- `<Space>ia`: Batch-export all outdated SVGs in `./figures/`
- `<Space>ir`: Convert a standalone `\includesvg` line under the cursor to a PDF+LaTeX `\input` block
- `<Space>ip`: Publish workflow—compile all `pdf_tex` figures into self-contained standalone PDFs and update `.tex` references
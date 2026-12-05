# Inkscape Integration Guide

This configuration includes a self-contained Inkscape diagram manager in `lua/academic/inkscape.lua` inspired by Gilles Castel's figure workflow. It uses Neovim's built-in `libuv` filesystem watcher, meaning no external shell scripts or `inotify-tools` daemons are required.

## How the Workflow Works

1. **Project Root**: Always launch Neovim from your LaTeX project root (verify with `:pwd`). All diagrams are stored under `./figures/`.
2. **Preamble Setup**: Press `<Space>ib` in your main `.tex` file's preamble to insert the three required packages:
   ```latex
   \usepackage{graphicx}
   \usepackage{color}
   \usepackage{transparent}
   ```
3. **Live Watching**: Whenever you create or open a diagram through the `<Space>i` shortcuts, Neovim attaches a `libuv` directory watcher to that SVG. Every time you press `Ctrl+S` in Inkscape, Neovim debounces the event (450ms) and asynchronously runs:
   ```sh
   inkscape <file>.svg --export-area-drawing --export-type=pdf --export-latex --export-filename=<file>.pdf
   ```
   This produces a split `.pdf` (vector graphics) and `.pdf_tex` (LaTeX text overlays) pair that inherits your document's exact fonts and math macros.
4. **VimTeX Recompilation**: With continuous compilation active (`<Space>ll`), saving in Inkscape updates `.pdf_tex`, which triggers `latexmk` to recompile your PDF and refresh Zathura automatically.

## Creating and Editing Figures

- **Create a New Figure (`<Space>id`)**: Prompts for a relative diagram name such as `mechanics/pendulum`. Creates `./figures/mechanics/pendulum.svg`, inserts a properly scoped `\begin{figure}` block at your cursor, and opens Inkscape. Note that a completely blank SVG has no drawing area to export—draw at least one object before saving.
- **Create from Template (`<Space>it`)**: Lets you choose between three blank canvas presets (`160 x 100 mm`, `200 x 100 mm`, `120 x 120 mm`) or any custom `.svg` template stored in `~/.config/nvim/templates/inkscape/`.
- **Edit Diagram Under Cursor (`<Space>ie`)**: Place your cursor on an `\input{figures/...pdf_tex}` line, a flattened `\includegraphics{figures/...pdf}` line, or anywhere inside a single-figure `figure` environment, and press `<Space>ie` to reopen the source SVG in Inkscape with live watching enabled.
- **Fuzzy Find and Open (`<Space>if`)**: Uses native `vim.fn.matchfuzzy` to search all SVGs under `./figures/` and opens the selected file in Inkscape.
- **Copy an Existing Diagram (`<Space>ic`)**: Fuzzy-finds an existing SVG, prompts for a new relative destination name (without overwriting existing files), copies it, and opens the copy in Inkscape without inserting a LaTeX block.

## Exporting and Converting References

- **Force Export Under Cursor (`<Space>ix`)**: Manually triggers an immediate PDF+LaTeX export for the figure under your cursor. Useful if you edited an SVG outside Neovim or want to retry a failed export.
- **Export All Outdated Figures (`<Space>ia`)**: Scans `./figures/` recursively and sequentially exports any SVG whose modification time is newer than its `.pdf` or `.pdf_tex` outputs.
- **Convert `\includesvg` (`<Space>ir`)**: Place your cursor on a standalone single-line `\includesvg[width=...]{figures/name.svg}` command and press `<Space>ir`. Once the export succeeds, Neovim replaces the line with the scoped `\begingroup ... \input{figures/name.pdf_tex} \endgroup` block.

## Publishing for Journals and Submissions

Many conference and journal build systems (such as arXiv, IEEE, or AAAI) either disallow `\input` inside graphics paths, reject the `transparent` package, or struggle with split `.pdf_tex` files. Pressing `<Space>ip` runs a safe flattening workflow:

1. **Preamble Extraction**: Inspects your main `.tex` file (or `./figures/standalone_preamble.tex` if present) to detect document font size, single-column vs. two-column widths, TeX engine (`pdflatex`, `lualatex`, or `xelatex`), safe math/font packages, and your custom `\newcommand` / `\definecolor` macros.
2. **Standalone Compilation**: Compiles each `pdf_tex` figure inside an isolated temporary directory using the `standalone` document class, optionally running `pdfcrop` and Ghostscript to trim margins tightly.
3. **Atomic Replacement**: Replaces `./figures/<name>.pdf` with the self-contained flattened PDF (containing all rendered LaTeX text) and removes `./figures/<name>.pdf_tex`.
4. **Reference Rewriting**: Rewrites matching `\begingroup ... \input{figures/<name>.pdf_tex} \endgroup` blocks across your project `.tex` files into clean `\includegraphics[width=...]{figures/<name>.pdf}` commands, and comments out `\usepackage{transparent}` if no `pdf_tex` files remain. Keep your `.svg` source files backed up in Git so you can still edit them later with `<Space>ie`.
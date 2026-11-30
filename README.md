# Modular Neovim configuration



- lua/config/options.lua: leaders, editor options, netrw
- lua/config/vimtex.lua: VimTeX settings before plugin bootstrap
- lua/config/plugins.lua: original Git bootstrap
- lua/config/which_key.lua: Which-key setup
- lua/config/snippets.lua: manual Castel and Greek snippets, navigation
- lua/config/keymaps.lua: Doom-style mappings and editing shortcuts
- lua/config/autocmds.lua: shared augroup and cursor restoration
- lua/academic/formatter.lua: asynchronous tex-fmt / latexindent formatter
- lua/academic/latex.lua: LaTeX buffer settings and Which-key hints
- lua/academic/inkscape.lua: original figure creation, copy, editing, watching and export

The entry point uses loadfile instead of cached require calls to preserve the
original Space qr reload behavior. The shared augroup, plugin state and formatter
are passed explicitly. Restart Neovim after installation; existing buffers may
need reopening after a config reload, as with the original FileType callbacks.
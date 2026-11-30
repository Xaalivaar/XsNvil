-- ========================================================================== --
--                          WHICH-KEY CONFIGURATION                           --
-- ========================================================================== --
local ok_wk, wk = pcall(require, "which-key")
if ok_wk then
  wk.setup({
    preset = "helix",
    delay = 200,
  })

  wk.add({
    -- Core Doom-style leader groups
    { "<leader>b", group = "Buffer" },
    { "<leader>f", group = "File" },
    { "<leader>i", group = "Inkscape diagrams" },
    { "<leader>o", group = "Open / Toggle" },
    { "<leader>q", group = "Quit / Session" },
    { "<leader>w", group = "Window" },

    -- Standalone leader & visual shortcuts
    { "<leader><space>", desc = "Switch buffer" },
    { "<leader>p", desc = "Paste without overwriting register", mode = "x" },

    -- Navigation & editing hints
    { "J", desc = "Move selection down", mode = "v" },
    { "K", desc = "Move selection up", mode = "v" },
  })
end

return ok_wk, wk

local augroup, ok_wk, wk, format_latex = ...

-- Buffer-local LaTeX settings & Which-Key entries
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "tex", "plaintex", "bib" },
  callback = function(ev)
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true

    vim.keymap.set("n", "<localleader>lf", function()
      format_latex(ev.buf)
    end, { buffer = ev.buf, desc = "Format LaTeX" })

    if ok_wk then
      wk.add({
        -- VimTeX <localleader>l commands (<Space>l)
        { "<localleader>l",  group = "LaTeX (VimTeX)", buffer = ev.buf },
        { "<localleader>lf", desc = "Format LaTeX", buffer = ev.buf },
        { "<localleader>ll", desc = "Compile (toggle continuous)", buffer = ev.buf },
        { "<localleader>lL", desc = "Compile selected", buffer = ev.buf },
        { "<localleader>lv", desc = "View PDF / Forward search", buffer = ev.buf },
        { "<localleader>lr", desc = "Reverse search", buffer = ev.buf },
        { "<localleader>lk", desc = "Stop compilation", buffer = ev.buf },
        { "<localleader>lK", desc = "Stop all compilations", buffer = ev.buf },
        { "<localleader>lc", desc = "Clean aux files", buffer = ev.buf },
        { "<localleader>lC", desc = "Clean all (incl. PDF)", buffer = ev.buf },
        { "<localleader>le", desc = "Show errors (Quickfix)", buffer = ev.buf },
        { "<localleader>lo", desc = "Show compiler output", buffer = ev.buf },
        { "<localleader>lt", desc = "Open Table of Contents", buffer = ev.buf },
        { "<localleader>lT", desc = "Toggle Table of Contents", buffer = ev.buf },
        { "<localleader>li", desc = "VimTeX info", buffer = ev.buf },
        { "<localleader>lI", desc = "VimTeX full info", buffer = ev.buf },
        { "<localleader>lg", desc = "Compilation status", buffer = ev.buf },
        { "<localleader>lG", desc = "Full compilation status", buffer = ev.buf },
        { "<localleader>lq", desc = "Show VimTeX log", buffer = ev.buf },
        { "<localleader>ls", desc = "Toggle main file", buffer = ev.buf },
        { "<localleader>la", desc = "Context menu", buffer = ev.buf },
        { "<localleader>lm", desc = "List insert-mode mappings", buffer = ev.buf },
        { "<localleader>lx", desc = "Reload VimTeX", buffer = ev.buf },

        -- VimTeX structural surround edits
        { "cs",  group = "Change surrounding (LaTeX)", buffer = ev.buf },
        { "cse", desc = "Change environment", buffer = ev.buf },
        { "csc", desc = "Change command", buffer = ev.buf },
        { "cs$", desc = "Change math zone", buffer = ev.buf },
        { "csd", desc = "Change delimiter", buffer = ev.buf },

        { "ds",  group = "Delete surrounding (LaTeX)", buffer = ev.buf },
        { "dse", desc = "Delete environment", buffer = ev.buf },
        { "dsc", desc = "Delete command", buffer = ev.buf },
        { "ds$", desc = "Delete math zone", buffer = ev.buf },
        { "dsd", desc = "Delete delimiter", buffer = ev.buf },

        { "ts",  group = "Toggle surrounding (LaTeX)", buffer = ev.buf },
        { "tse", desc = "Toggle starred environment", buffer = ev.buf },
        { "tsc", desc = "Toggle starred command", buffer = ev.buf },
        { "ts$", desc = "Toggle inline/display math", buffer = ev.buf },
        { "tsd", desc = "Toggle \\left/\\right delimiters", buffer = ev.buf },
        { "tsf", desc = "Toggle fraction style", buffer = ev.buf },
      })
    end
  end,
})



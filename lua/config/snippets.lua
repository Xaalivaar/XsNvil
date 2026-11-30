-- ========================================================================== --
--                      LUASNIP & LATEX SNIPPETS SETUP                        --
-- ========================================================================== --
local ok_ls, ls = pcall(require, "luasnip")
if ok_ls then
  ls.config.setup({
    history = true,
    updateevents = "TextChanged,TextChangedI",
    enable_autosnippets = false,
  })

  local ok_latex_snip, latex_snip = pcall(require, "luasnip-latex-snippets")
  if ok_latex_snip then
    -- The Gilles Castel collection registers many triggers as "autosnippets".
    -- Convert those registrations into ordinary snippets so EVERY trigger
    -- requires an explicit <Tab> press. Keep the original snippet definitions,
    -- conditions, captures, priorities, and placeholder behavior unchanged.
    -- The plugin registers snippets lazily in FileType callbacks, hence the
    -- wrapper must surround setup_tex/setup_markdown, not just setup().
    local unpack_fn = table.unpack or unpack
    local function manualize_registration(register)
      return function(...)
        local original_add = ls.add_snippets
        ls.add_snippets = function(filetype, snippets, opts)
          if opts and opts.type == "autosnippets" then
            opts = vim.tbl_extend("force", {}, opts, { type = "snippets" })
          end
          return original_add(filetype, snippets, opts)
        end
        local result = { pcall(register, ...) }
        ls.add_snippets = original_add
        if not result[1] then error(result[2]) end
        return unpack_fn(result, 2)
      end
    end

    if not latex_snip.__manualized then
      latex_snip.setup_tex = manualize_registration(latex_snip.setup_tex)
      latex_snip.setup_markdown = manualize_registration(latex_snip.setup_markdown)
      latex_snip.__manualized = true
    end
    latex_snip.setup({
      use_treesitter = false,     -- Uses VimTeX syntax detection instead of Tree-sitter
      allow_on_markdown = true,
    })
  end

  -- Custom @-prefixed Greek letter snippets (manual <Tab> expansion in math mode)
  local s = ls.snippet
  local t = ls.text_node

  local function in_mathzone()
    return vim.fn["vimtex#syntax#in_mathzone"]() == 1
  end

  local greek_map = {
    -- Lowercase
    ["@a"]  = "\\alpha",
    ["@b"]  = "\\beta",
    ["@g"]  = "\\gamma",
    ["@d"]  = "\\delta",
    ["@e"]  = "\\epsilon",
    ["@ve"] = "\\varepsilon",
    ["@z"]  = "\\zeta",
    ["@h"]  = "\\eta",
    ["@q"]  = "\\theta",
    ["@vq"] = "\\vartheta",
    ["@i"]  = "\\iota",
    ["@k"]  = "\\kappa",
    ["@vk"] = "\\varkappa",
    ["@l"]  = "\\lambda",
    ["@m"]  = "\\mu",
    ["@n"]  = "\\nu",
    ["@x"]  = "\\xi",
    ["@p"]  = "\\pi",
    ["@vp"] = "\\varpi",
    ["@r"]  = "\\rho",
    ["@vr"] = "\\varrho",
    ["@s"]  = "\\sigma",
    ["@vs"] = "\\varsigma",
    ["@t"]  = "\\tau",
    ["@u"]  = "\\upsilon",
    ["@f"]  = "\\phi",
    ["@vf"] = "\\varphi",
    ["@c"]  = "\\chi",
    ["@y"]  = "\\psi",
    ["@w"]  = "\\omega",
    -- Uppercase (letters identical to Latin like Alpha/Beta are omitted)
    ["@G"]  = "\\Gamma",
    ["@D"]  = "\\Delta",
    ["@Q"]  = "\\Theta",
    ["@L"]  = "\\Lambda",
    ["@X"]  = "\\Xi",
    ["@P"]  = "\\Pi",
    ["@S"]  = "\\Sigma",
    ["@U"]  = "\\Upsilon",
    ["@F"]  = "\\Phi",
    ["@Y"]  = "\\Psi",
    ["@W"]  = "\\Omega",
  }

  local greek_snippets = {}
  for trig, tex_cmd in pairs(greek_map) do
    table.insert(
      greek_snippets,
      s({ trig = trig, wordTrig = false, snippetType = "snippet" }, { t(tex_cmd) }, { condition = in_mathzone })
    )
  end

  ls.add_snippets("tex", greek_snippets)
  ls.add_snippets("markdown", greek_snippets)

  -- Expand snippet or jump forward within current snippet
  vim.keymap.set({ "i", "s" }, "<Tab>", function()
    if ls.expand_or_locally_jumpable() then
      ls.expand_or_jump()
    else
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Tab>", true, false, true), "n", false)
    end
  end, { silent = true, desc = "LuaSnip expand or jump forward" })

  -- Jump backward within current snippet
  vim.keymap.set({ "i", "s" }, "<S-Tab>", function()
    if ls.locally_jumpable(-1) then
      ls.jump(-1)
    else
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<S-Tab>", true, false, true), "n", false)
    end
  end, { silent = true, desc = "LuaSnip jump backward" })

  -- Cycle choice nodes, but preserve Neovim's regular <C-e> outside choices
  vim.keymap.set({ "i", "s" }, "<C-e>", function()
    if ls.choice_active() then
      ls.change_choice(1)
    else
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-e>", true, false, true), "n", false)
    end
  end, { silent = true, desc = "LuaSnip next choice / regular Ctrl-E" })
end


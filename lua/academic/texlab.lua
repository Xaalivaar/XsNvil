-- TexLab: native LSP, on-demand completion, and semantic navigation.
-- VimTeX owns compilation and PDF search; LuaSnip owns Tab expansion.

if vim.fn.has("nvim-0.11") ~= 1 then
  vim.notify("TexLab requires Neovim 0.11+", vim.log.levels.WARN)
  return
end

if vim.fn.executable("texlab") ~= 1 then
  vim.notify("TexLab executable not found", vim.log.levels.WARN)
  return
end

local group = vim.api.nvim_create_augroup("UserTexLab", { clear = true })

vim.lsp.config("texlab", {
  cmd = { "texlab" },
  filetypes = { "tex", "plaintex", "bib" },
  root_markers = {
    ".texlabroot", "texlabroot", ".latexmkrc",
    "latexmkrc", "Tectonic.toml", ".git",
  },

  capabilities = {
    textDocument = {
      completion = {
        completionItem = {
          snippetSupport = false,
        },
      },
    },
  },

  settings = {
    texlab = {
      build = {
        onSave = false,
        forwardSearchAfter = false,
      },
      chktex = {
        onOpenAndSave = false,
        onEdit = false,
      },
      completion = {
        matcher = "prefix",
      },
      diagnosticsDelay = 500,
    },
  },
})

-- Native completion menu height (global Neovim option).
vim.opt.pumheight = 5

local function configure_buffer(client, buf)
  if client.name ~= "texlab" then return end

  -- Keep the custom LaTeX formatter in charge.
  client.server_capabilities.documentFormattingProvider = false
  client.server_capabilities.documentRangeFormattingProvider = false

  -- Apply diagnostic styling only to TexLab's namespaces.
  local function diagnostic_style(pull)
    local ns = vim.lsp.diagnostic.get_namespace(client.id, pull)
    vim.diagnostic.config({
      virtual_text = false,
      signs = true,
      underline = true,
      update_in_insert = false,
      severity_sort = true,
      float = { border = "rounded", source = true },
    }, ns)
  end
  diagnostic_style(false)
  diagnostic_style(true)

  -- No automatic selection or extra documentation popup.
  vim.bo[buf].completeopt = "menu,menuone,noselect"

  if client:supports_method("textDocument/completion") then
    vim.lsp.completion.enable(false, client.id, buf)
    vim.lsp.completion.enable(true, client.id, buf, {
      autotrigger = false,
    })

    vim.keymap.set("i", "<C-Space>", function()
      vim.lsp.completion.get()
    end, { buffer = buf, desc = "TexLab completion" })
  end

  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, {
      buffer = buf, silent = true, desc = desc,
    })
  end

  map("<leader>gd", vim.lsp.buf.definition, "Go to definition")
  map("<leader>gr", vim.lsp.buf.references, "Find references")
  map("<leader>gh", vim.lsp.buf.hover, "Hover documentation")
  map("<leader>gs", vim.lsp.buf.document_symbol, "Document symbols")
  map("<leader>gn", vim.lsp.buf.rename, "Rename symbol")
  map("<leader>ge", vim.diagnostic.open_float, "Show diagnostic")
  map("<leader>gj", function()
    vim.diagnostic.jump({ count = 1, float = true })
  end, "Next diagnostic")
  map("<leader>gk", function()
    vim.diagnostic.jump({ count = -1, float = true })
  end, "Previous diagnostic")
  map("<leader>gq", vim.diagnostic.setloclist, "List diagnostics")

  local ok, wk = pcall(require, "which-key")
  if ok then
    wk.add({ { "<leader>g", group = "Language intelligence", buffer = buf } })
  end
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client then configure_buffer(client, ev.buf) end
  end,
})

vim.lsp.enable("texlab")

-- Reapply buffer settings when reloading the modular configuration.
-- A full restart is still necessary for new server capabilities.
for _, client in ipairs(vim.lsp.get_clients({ name = "texlab" })) do
  for buf in pairs(client.attached_buffers) do
    if vim.api.nvim_buf_is_valid(buf) then
      configure_buffer(client, buf)
    end
  end
end

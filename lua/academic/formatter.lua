-- LaTeX formatter settings (applied to both tex-fmt and latexindent)
local latex_fmt = {
  indent = 2,     -- spaces per indent level
  wrap = true,    -- set to false to disable hard line wrapping
  wrap_len = 80,  -- target column width when wrap = true
}
local formatting_bufs = {}

-- Format LaTeX/BibTeX buffer asynchronously with tex-fmt (preferred) or latexindent
local function format_latex(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.bo[bufnr].modifiable then
    vim.notify("LaTeX format: buffer is not modifiable", vim.log.levels.WARN)
    return
  end
  if formatting_bufs[bufnr] then
    vim.notify("LaTeX format: already running on this buffer", vim.log.levels.INFO)
    return
  end

  local name, cmd
  if vim.fn.executable("tex-fmt") == 1 then
    name = "tex-fmt"
    cmd = { "tex-fmt", "--stdin", "--tabsize", tostring(latex_fmt.indent) }
    if latex_fmt.wrap then
      vim.list_extend(cmd, { "--wraplen", tostring(latex_fmt.wrap_len) })
    else
      table.insert(cmd, "--nowrap")
    end
  elseif vim.fn.executable("latexindent") == 1 then
    name = "latexindent"
    local indent_str = string.rep(" ", latex_fmt.indent)
    local yaml = string.format("defaultIndent: '%s'", indent_str)
    cmd = { "latexindent", "-g", "/dev/null" }
    if latex_fmt.wrap then
      yaml = yaml .. string.format(";modifyLineBreaks:textWrapOptions:columns: %d", latex_fmt.wrap_len)
      table.insert(cmd, "-m")
    end
    vim.list_extend(cmd, { "-y", yaml, "-" })
  else
    vim.notify(
      "LaTeX format: install `tex-fmt` or `latexindent` and ensure it is in PATH",
      vim.log.levels.ERROR
    )
    return
  end

  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local input = table.concat(lines, "\n") .. "\n"
  local stdout_chunks, stderr_chunks = {}, {}

  formatting_bufs[bufnr] = true
  local job = vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then stdout_chunks = data end
    end,
    on_stderr = function(_, data)
      if data then stderr_chunks = data end
    end,
    on_exit = function(_, code)
      vim.schedule(function()
        formatting_bufs[bufnr] = nil
        if not vim.api.nvim_buf_is_valid(bufnr) then return end
        if code ~= 0 then
          local err = vim.trim(table.concat(stderr_chunks, "\n"))
          vim.notify(
            name .. " failed" .. (err ~= "" and (": " .. err) or ""),
            vim.log.levels.ERROR
          )
          return
        end
        if vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
          vim.notify("LaTeX format skipped: buffer changed while formatting", vim.log.levels.WARN)
          return
        end

        if #stdout_chunks > 0 and stdout_chunks[#stdout_chunks] == "" then
          table.remove(stdout_chunks)
        end
        if #stdout_chunks == 0 then return end

        if vim.deep_equal(lines, stdout_chunks) then
          vim.notify("Already formatted (" .. name .. ")", vim.log.levels.INFO)
          return
        end

        local is_current = (bufnr == vim.api.nvim_get_current_buf())
        local view = is_current and vim.fn.winsaveview() or nil

        vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, stdout_chunks)

        if view then
          view.lnum = math.min(view.lnum, #stdout_chunks)
          view.topline = math.min(view.topline, #stdout_chunks)
          vim.fn.winrestview(view)
        end
        vim.notify("Formatted with " .. name, vim.log.levels.INFO)
      end)
    end,
  })

  if job <= 0 then
    formatting_bufs[bufnr] = nil
    vim.notify("LaTeX format: failed to start " .. name, vim.log.levels.ERROR)
    return
  end

  vim.fn.chansend(job, input)
  vim.fn.chanclose(job, "stdin")
end

return format_latex

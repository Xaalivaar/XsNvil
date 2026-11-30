local uv, augroup = ...
-- Optional user SVG templates: stdpath("config") .. "/templates/inkscape/".
-- Optional publish preamble override: ./figures/standalone_preamble.tex.
-- Requires Neovim 0.10+ for vim.fn.matchfuzzy (no picker plugin needed).

-- ========================================================================== --
--            INKSCAPE DIAGRAMS: <Space>i {d,e,c,x,b,f,t,a,r,p}               --
-- ========================================================================== --
-- Requirements: Inkscape 1.x, a graphical Linux session, and a TeX install.
-- No separate watch_inkscape.sh or inotify-tools needed. While Neovim runs,
-- libuv watches SVG files created/opened with these mappings and exports on save.
--
-- Run Neovim in your LaTeX PROJECT ROOT (check :pwd). A name such as
-- "mechanics/pendulum" becomes ./figures/mechanics/pendulum.svg.
-- Add \usepackage{graphicx}, \usepackage{color}, and \usepackage{transparent}
-- to the LaTeX preamble once. Compile with VimTeX (Space ll).
-- Before journal/conference/thesis submission, run <Space>ip to bake all
-- pdf_tex figures into standalone PDFs and rewrite references to \includegraphics.

-- Close watchers and publish jobs from a previous :source $MYVIMRC.
local previous_diagram_watches = rawget(_G, "__user_inkscape_watches")
if previous_diagram_watches then
  for _, watch in pairs(previous_diagram_watches) do
    watch.closed = true
    if watch.job then pcall(vim.fn.jobstop, watch.job) end
    if watch.timer then
      pcall(function() watch.timer:stop(); watch.timer:close() end)
    end
    if watch.handle then
      pcall(function() watch.handle:stop(); watch.handle:close() end)
    end
  end
end
local previous_publish = rawget(_G, "__user_inkscape_publish")
if previous_publish then
  previous_publish.cancelled = true
  if previous_publish.job then pcall(vim.fn.jobstop, previous_publish.job) end
end

local diagram_watches = {}
local publish_state = { running = false, cancelled = false, job = nil }
local shutting_down = false
_G.__user_inkscape_watches = diagram_watches
_G.__user_inkscape_publish = publish_state

local function diagram_notify(msg, level)
  vim.notify("Inkscape: " .. msg, level or vim.log.levels.INFO)
end

-- A conservative path policy avoids traversal and LaTeX-unfriendly filenames.
-- Relative slashes are accepted for subdirectories, e.g. maths/commutative.
local function valid_name(name)
  return name ~= "" and name:sub(1, 1) ~= "/" and name:sub(-1) ~= "/"
    and not name:find("//", 1, true) and name:match("^[%w_/%-]+$") ~= nil
end

local function diagram_name(input)
  if not input then return nil end
  local name = vim.trim(input):gsub("%.svg$", "")
  if not valid_name(name) then
    diagram_notify("Use a relative name such as geometry/circle (letters, numbers, _ and - only)",
      vim.log.levels.ERROR)
    return nil
  end
  return name
end

local function diagram_paths(root, name)
  local base = root .. "/figures/" .. name
  return base .. ".svg", base .. ".pdf", "figures/" .. name .. ".pdf_tex"
end

local function diagram_signature(path)
  local stat = uv.fs_stat(path)
  if not stat or stat.type ~= "file" then return nil end
  local mt = stat.mtime or {}
  return table.concat({ tostring(mt.sec or 0), tostring(mt.nsec or 0), tostring(stat.size) }, ":")
end

-- Scan recursively, excluding symlinks and unsupported names.
local function figure_names(directory, ext)
  local names = {}
  local suffix_len = #ext
  local function scan(dir, prefix)
    local req = uv.fs_scandir(dir)
    if not req then return end
    while true do
      local name, kind = uv.fs_scandir_next(req)
      if not name then break end
      local relative = prefix .. name
      if kind == "directory" and valid_name(relative) then
        scan(dir .. "/" .. name, relative .. "/")
      elseif kind == "file" and name:sub(-suffix_len) == ext then
        local stem = relative:sub(1, -(suffix_len + 1))
        if valid_name(stem) then names[#names + 1] = stem end
      end
    end
  end
  scan(directory, "")
  table.sort(names)
  return names
end

local function svg_names(directory)
  return figure_names(directory, ".svg")
end

-- Native fuzzy filtering followed by vim.ui.select; works with stock Neovim.
local function fuzzy_pick(names, title, callback)
  if #names == 0 then
    diagram_notify("No matching SVG files found", vim.log.levels.WARN)
    return
  end
  vim.ui.input({ prompt = title .. " (fuzzy query; empty = all): " }, function(query)
    if query == nil then return end
    local matches = query == "" and names or vim.fn.matchfuzzy(names, query)
    if #matches == 0 then
      diagram_notify("No results for " .. query, vim.log.levels.WARN)
      return
    end
    vim.ui.select(matches, { prompt = title }, function(choice)
      if choice then callback(choice) end
    end)
  end)
end

local function outdated(svg, pdf)
  local source = uv.fs_stat(svg)
  if not source then return false end
  local function stale(path)
    local output = uv.fs_stat(path)
    if not output or output.type ~= "file" or output.size == 0 then return true end
    local a, b = source.mtime, output.mtime
    return a.sec > b.sec or (a.sec == b.sec and (a.nsec or 0) > (b.nsec or 0))
  end
  return stale(pdf) or stale(pdf .. "_tex")
end

-- Asynchronous export: no GUI freezes while Inkscape renders PDF+LaTeX.
local function export_diagram(watch, force, done)
  local function finish(status) if done then done(status) end end
  if watch.closed then finish("failed"); return end
  local signature = diagram_signature(watch.svg)
  if not signature then finish("failed"); return end
  if watch.running then
    watch.pending = true
    finish("busy")
    return
  end
  if not force and watch.last_exported == signature and not outdated(watch.svg, watch.pdf) then
    finish("skipped"); return
  end
  if vim.fn.executable("inkscape") ~= 1 then
    diagram_notify("inkscape executable not found", vim.log.levels.ERROR)
    finish("failed")
    return
  end

  watch.running = true
  watch.last_attempted = signature
  watch.last_exported = signature
  local job = vim.fn.jobstart({
    "inkscape", watch.svg,
    "--export-area-drawing",
    "--export-type=pdf",
    "--export-latex",
    "--export-filename=" .. watch.pdf,
  }, {
    on_exit = function(_, code)
      vim.schedule(function()
        if watch.closed then finish("failed"); return end
        watch.running = false
        watch.job = nil
        local changed_during_export = diagram_signature(watch.svg) ~= signature
        if code ~= 0 or vim.fn.filereadable(watch.pdf) ~= 1
          or vim.fn.filereadable(watch.pdf .. "_tex") ~= 1 then
          -- A blank SVG has no drawing area to export; draw something first.
          watch.last_exported = nil
          diagram_notify("Export failed: " .. vim.fn.fnamemodify(watch.svg, ":t") ..
            " (check the drawing and :messages)", vim.log.levels.WARN)
        end
        local succeeded = watch.last_exported ~= nil
        local pending = watch.pending
        watch.pending = false
        if changed_during_export or (pending and succeeded) then
          -- Inkscape can be saved again while an older export is running.
          export_diagram(watch, false, done)
          return
        end
        finish(succeeded and "exported" or "failed")
      end)
    end,
  })
  if job > 0 then watch.job = job end
  if job <= 0 then
    watch.running = false
    watch.last_exported = nil
    diagram_notify("Could not start the Inkscape export command", vim.log.levels.ERROR)
    finish("failed")
  end
end

local function watch_diagram(svg, pdf)
  local existing = diagram_watches[svg]
  if existing and not existing.closed and not existing.temporary then return existing end

  local directory = vim.fn.fnamemodify(svg, ":h")
  local filename = vim.fn.fnamemodify(svg, ":t")
  local watch = existing and not existing.closed and existing or {
    svg = svg,
    pdf = pdf,
    running = false,
    pending = false,
    last_exported = not outdated(svg, pdf) and diagram_signature(svg) or nil,
    last_attempted = diagram_signature(svg),
    closed = false,
  }

  watch.temporary = nil
  watch.last_attempted = watch.last_attempted or diagram_signature(svg)
  local handle = uv.new_fs_event()
  local timer = uv.new_timer()
  if not handle or not timer then
    if handle then handle:close() end
    if timer then timer:close() end
    diagram_notify("Filesystem watcher unavailable; use Space ix to export", vim.log.levels.WARN)
    -- Keep this state for manual export, even if watching is unavailable.
    diagram_watches[svg] = watch
    return watch
  end

  watch.handle = handle
  watch.timer = timer
  local ok, err = handle:start(directory, {}, function(event_err, changed_file)
    if watch.closed or event_err then return end
    -- Directory watching catches both ordinary saves and atomic renames.
    if changed_file and changed_file ~= filename then return end
    timer:stop()
    timer:start(450, 0, vim.schedule_wrap(function()
      -- Ignore notifications caused by our own PDF exports, even on filesystems
      -- that do not report a filename. Retry on a new SVG signature or Space ix.
      if not watch.closed and diagram_signature(watch.svg) ~= watch.last_attempted then
        export_diagram(watch, false)
      end
    end))
  end)
  if not ok then
    handle:close()
    timer:close()
    watch.handle = nil
    watch.timer = nil
    diagram_notify("Could not watch " .. directory .. ": " .. tostring(err) ..
      "; use Space ix to export", vim.log.levels.WARN)
  end

  diagram_watches[svg] = watch
  return watch
end

vim.api.nvim_create_autocmd("VimLeavePre", {
  group = augroup,
  callback = function()
    shutting_down = true
    publish_state.cancelled = true
    if publish_state.job then pcall(vim.fn.jobstop, publish_state.job) end
    for _, watch in pairs(diagram_watches) do
      watch.closed = true
      if watch.timer then
        pcall(function() watch.timer:stop(); watch.timer:close() end)
      end
      if watch.handle then
        pcall(function() watch.handle:stop(); watch.handle:close() end)
      end
    end
  end,
})

local function open_diagram(svg, pdf, refresh)
  if vim.fn.executable("inkscape") ~= 1 then
    diagram_notify("Install Inkscape and ensure it is in PATH", vim.log.levels.ERROR)
    return
  end
  local watch = watch_diagram(svg, pdf)
  if refresh and outdated(svg, pdf) then export_diagram(watch, false) end
  local job = vim.fn.jobstart({ "inkscape", svg }, { detach = true })
  if job <= 0 then
    diagram_notify("Could not open " .. svg, vim.log.levels.ERROR)
  end
end

local svg_blank_template = {
  '<?xml version="1.0" encoding="UTF-8"?>',
  '<svg xmlns="http://www.w3.org/2000/svg"',
  '     width="160mm" height="100mm" viewBox="0 0 160 100">',
  '</svg>',
}

local function context()
  return { buf = vim.api.nvim_get_current_buf(), line = vim.api.nvim_win_get_cursor(0)[1], root = vim.fn.getcwd() }
end

local function insert_diagram(template, ctx)
  ctx = ctx or context()
  local bufnr, cursor_line, root = ctx.buf, ctx.line, ctx.root

  if not vim.api.nvim_buf_is_valid(bufnr) or not vim.bo[bufnr].modifiable then
    diagram_notify("This buffer is not modifiable", vim.log.levels.WARN)
    return
  end
  if vim.fn.executable("inkscape") ~= 1 then
    diagram_notify("Install Inkscape first", vim.log.levels.ERROR)
    return
  end

  vim.ui.input({
    prompt = "Diagram name in ./figures/ (e.g. mechanics/pendulum): ",
  }, function(input)
    local name = diagram_name(input)
    if not name then return end
    if not vim.api.nvim_buf_is_valid(bufnr) then return end

    local svg, pdf, latex_input = diagram_paths(root, name)
    local parent = vim.fn.fnamemodify(svg, ":h")
    vim.fn.mkdir(parent, "p")
    if vim.fn.isdirectory(parent) ~= 1 then
      diagram_notify("Cannot create directory " .. parent, vim.log.levels.ERROR)
      return
    end

    if template and uv.fs_lstat(svg) then
      diagram_notify("Destination already exists: " .. svg, vim.log.levels.ERROR)
      return
    end
    if vim.fn.filereadable(svg) ~= 1 then
      local written, err
      if type(template) == "string" then
        written, err = uv.fs_copyfile(template, svg, uv.constants.COPYFILE_EXCL)
      else
        written = vim.fn.writefile(template or svg_blank_template, svg) == 0
      end
      if not written then
        diagram_notify("Could not create " .. svg .. (err and ": " .. tostring(err) or ""), vim.log.levels.ERROR)
        return
      end
    end

    local name_short = name:match("[^/]+$") or name
    local latex_dir = "figures/" .. (name:match("^(.*)/") or "")
    if latex_dir ~= "figures/" then latex_dir = latex_dir .. "/" end
    local caption = name_short:gsub("[_%-]", " ")
    caption = caption:gsub("^%l", string.upper)

    local block = {
      "\\begin{figure}[htbp]",
      "  \\centering",
      "  \\begingroup",
      "    \\graphicspath{{" .. latex_dir .. "}}",
      "    \\def\\svgwidth{0.8\\linewidth}",
      "    \\input{" .. latex_input .. "}",
      "  \\endgroup",
      "  \\caption{" .. caption .. "}",
      "  \\label{fig:" .. name:gsub("/", "-") .. "}",
      "\\end{figure}",
    }

    local line_count = vim.api.nvim_buf_line_count(bufnr)
    local after_line = math.min(cursor_line, line_count)
    local ok, insert_err = pcall(vim.api.nvim_buf_set_lines,
      bufnr, after_line, after_line, false, block)
    if not ok then
      diagram_notify("Cannot insert LaTeX: " .. tostring(insert_err), vim.log.levels.ERROR)
      return
    end

    open_diagram(svg, pdf, type(template) == "string")
    diagram_notify("Created reference for " .. name .. ". Draw and save with Ctrl+S.")
  end)
end

-- Reopen a figure by placing the cursor on its \input{figures/...pdf_tex}
-- or flattened \includegraphics[...]{figures/...pdf} line (or inside its figure).
local function diagram_under_cursor()
  local line = vim.api.nvim_get_current_line()
  local function extract(text)
    local raw = text:match("\\input%s*{([^{}]+)}")
    if raw then
      local name = vim.trim(raw):gsub("^%./", ""):match("^figures/(.+)%.pdf_tex$")
      if name and valid_name(name) then return name end
    end
    raw = text:match("\\includegraphics%s*%b[]%s*{([^{}]+)}")
      or text:match("\\includegraphics%s*{([^{}]+)}")
    if raw then
      local name = vim.trim(raw):gsub("^%./", ""):match("^figures/(.+)%.pdf$")
      if name and valid_name(name) then return name end
    end
    return nil
  end
  local name = extract(line)
  if not name then
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local first, last
    for i = row, 1, -1 do
      if lines[i]:find("\\begin{figure}", 1, true) or lines[i]:find("\\begin{figure*}", 1, true) then first = i; break end
      if i ~= row and (lines[i]:find("\\end{figure}", 1, true) or lines[i]:find("\\end{figure*}", 1, true)) then break end
    end
    if first then
      for i = first, #lines do
        if lines[i]:find("\\end{figure}", 1, true) or lines[i]:find("\\end{figure*}", 1, true) then last = i; break end
      end
    end
    if last and row <= last then
      local found = {}
      for i = first, last do
        local candidate = extract(lines[i])
        if candidate then found[#found + 1] = candidate end
      end
      if #found == 1 then name = found[1] end
    end
  end
  if not name then
    diagram_notify("Place the cursor on a figures/...pdf_tex or figures/...pdf reference", vim.log.levels.WARN)
    return nil
  end
  local root = vim.fn.getcwd()
  local svg, pdf = diagram_paths(root, name)
  if vim.fn.filereadable(svg) ~= 1 then
    diagram_notify("SVG not found: " .. svg, vim.log.levels.ERROR)
    return nil
  end
  return svg, pdf
end

local function edit_diagram()
  local svg, pdf = diagram_under_cursor()
  if svg then open_diagram(svg, pdf, true) end
end

local function export_diagram_under_cursor()
  local svg, pdf = diagram_under_cursor()
  if svg then export_diagram(watch_diagram(svg, pdf), true) end
end

-- Copy an existing ./figures SVG under a new name, then open the copy.
-- Like <Space>id, names may include subdirectories (e.g. mechanics/pendulum).
-- This intentionally does not insert a LaTeX figure block.
local function copy_diagram()
  local root = vim.fn.getcwd()
  if vim.fn.executable("inkscape") ~= 1 then
    diagram_notify("Install Inkscape first", vim.log.levels.ERROR)
    return
  end

  fuzzy_pick(svg_names(root .. "/figures"), "Copy diagram", function(source_name)
    local source_svg = diagram_paths(root, source_name)
    if vim.fn.filereadable(source_svg) ~= 1 then
      diagram_notify("Source SVG not found: " .. source_svg, vim.log.levels.ERROR)
      return
    end

    vim.ui.input({
      prompt = "New SVG name in ./figures/ (e.g. mechanics/pendulum_copy): ",
    }, function(dest_input)
      if dest_input == nil then return end
      local dest_name = diagram_name(dest_input)
      if not dest_name then return end
      local dest_svg, dest_pdf = diagram_paths(root, dest_name)
      if uv.fs_stat(dest_svg) then
        diagram_notify("Destination already exists: " .. dest_svg, vim.log.levels.ERROR)
        return
      end

      local parent = vim.fn.fnamemodify(dest_svg, ":h")
      vim.fn.mkdir(parent, "p")
      if vim.fn.isdirectory(parent) ~= 1 then
        diagram_notify("Cannot create directory " .. parent, vim.log.levels.ERROR)
        return
      end

      -- Exclusive copy prevents silently overwriting existing work.
      local ok, err = uv.fs_copyfile(source_svg, dest_svg, uv.constants.COPYFILE_EXCL)
      if not ok then
        diagram_notify("Could not copy SVG: " .. tostring(err), vim.log.levels.ERROR)
        return
      end
      open_diagram(dest_svg, dest_pdf, true)
      diagram_notify("Copied " .. source_name .. " to " .. dest_name .. ". Save in Inkscape to export.")
    end)
  end)
end

local function find_diagram()
  local root = vim.fn.getcwd()
  fuzzy_pick(svg_names(root .. "/figures"), "Open diagram", function(name)
    local svg, pdf = diagram_paths(root, name)
    open_diagram(svg, pdf, true)
  end)
end

local function template_diagram()
  local ctx = context()
  local directory = vim.fn.stdpath("config") .. "/templates/inkscape"
  local choices = { { label = "Blank (160 x 100 mm)", data = svg_blank_template },
    { label = "Wide blank (200 x 100 mm)", data = {
      '<?xml version="1.0" encoding="UTF-8"?>',
      '<svg xmlns="http://www.w3.org/2000/svg" width="200mm" height="100mm" viewBox="0 0 200 100"></svg>',
    } },
    { label = "Square blank (120 x 120 mm)", data = {
      '<?xml version="1.0" encoding="UTF-8"?>',
      '<svg xmlns="http://www.w3.org/2000/svg" width="120mm" height="120mm" viewBox="0 0 120 120"></svg>',
    } },
  }
  for _, name in ipairs(svg_names(directory)) do
    choices[#choices + 1] = { label = "Custom: " .. name, data = directory .. "/" .. name .. ".svg" }
  end
  vim.ui.select(choices, { prompt = "SVG template", format_item = function(item) return item.label end }, function(item)
    if item then insert_diagram(item.data, ctx) end
  end)
end

-- Export sequentially to avoid launching many Inkscape processes at once.
-- Temporary state for unopened SVGs does not add persistent filesystem watchers.
local bulk_running = false
local function export_outdated()
  if bulk_running or publish_state.running then
    diagram_notify("Another Inkscape batch job is already running"); return
  end
  if vim.fn.executable("inkscape") ~= 1 then
    diagram_notify("Install Inkscape first", vim.log.levels.ERROR); return
  end
  local root = vim.fn.getcwd()
  local queue = {}
  for _, name in ipairs(svg_names(root .. "/figures")) do
    local svg, pdf = diagram_paths(root, name)
    if outdated(svg, pdf) then queue[#queue + 1] = { svg = svg, pdf = pdf } end
  end
  if #queue == 0 then diagram_notify("All figures are up to date (or no figures found)"); return end
  bulk_running = true
  local index, counts = 0, { exported = 0, failed = 0, busy = 0, skipped = 0 }
  local function next_item()
    -- Stop this queue if the configuration was reloaded.
    if shutting_down or rawget(_G, "__user_inkscape_watches") ~= diagram_watches then bulk_running = false; return end
    index = index + 1
    local item = queue[index]
    if not item then
      bulk_running = false
      diagram_notify(string.format("Bulk export: %d exported, %d failed, %d already running, %d skipped",
        counts.exported, counts.failed, counts.busy, counts.skipped),
        counts.failed > 0 and vim.log.levels.WARN or vim.log.levels.INFO)
      return
    end
    if not outdated(item.svg, item.pdf) then counts.skipped = counts.skipped + 1; vim.schedule(next_item); return end
    local watch = diagram_watches[item.svg] or { svg = item.svg, pdf = item.pdf }
    -- Track temporary jobs for reload cleanup and to prevent concurrent writes.
    local temporary = diagram_watches[item.svg] == nil
    if temporary then watch.temporary = true; diagram_watches[item.svg] = watch end
    export_diagram(watch, true, function(status)
      counts[status] = counts[status] + 1
      if temporary and watch.temporary and not watch.running then diagram_watches[item.svg] = nil end
      vim.schedule(next_item)
    end)
  end
  diagram_notify("Exporting " .. #queue .. " outdated figure(s)")
  next_item()
end

-- Convert a standalone \includesvg command without changing its enclosing figure.
-- Only width is supported: reject other options rather than silently dropping them.
local function parse_svg_reference(line)
  local indent, options, path, tail = line:match(
    "^(%s*)\\includesvg%s*%[([^%]]*)%]%s*{([^{}]+)}(.*)$")
  if not indent then
    indent, path, tail = line:match("^(%s*)\\includesvg%s*{([^{}]+)}(.*)$")
  end
  if not indent or not (tail:match("^%s*$") or tail:match("^%s*%%")) then
    return nil, "Use a standalone, single-line \\includesvg command"
  end
  path = vim.trim(path):gsub("^%./", ""):gsub("%.svg$", "")
  local name = path:match("^figures/(.+)$")
  if not name or not valid_name(name) then
    return nil, "Expected an SVG path under figures/ with a supported filename"
  end
  local width
  if options and vim.trim(options) ~= "" then
    width = options:match("^%s*width%s*=%s*(.-)%s*$")
    if not width then return nil, "Only the width option can be converted automatically" end
    -- Permit common TeX dimensions and relative lengths, optionally braced.
    width = vim.trim(width)
    local unbraced = width:match("^{(.*)}$")
    if unbraced then width = vim.trim(unbraced) end
    local number, unit = width:match("^(%d*%.?%d+)%s*(%a+)$")
    local units = { pt=true, pc=true, in_=true, bp=true, cm=true, mm=true,
      dd=true, cc=true, sp=true, ex=true, em=true }
    local factor, macro = width:match("^(%d*%.?%d*)%s*\\(%a+)$")
    local macros = { linewidth=true, textwidth=true, columnwidth=true,
      paperwidth=true, hsize=true, textheight=true }
    if not ((number and (units[unit] or unit == "in")) or
      (macro and macros[macro] and factor ~= ".")) then
      return nil, "Unsupported width expression; convert this reference manually"
    end
  end
  return { name = name, indent = indent, width = width, tail = tail }
end

local function convert_svg_reference()
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local original = vim.api.nvim_get_current_line()
  local ref, err = parse_svg_reference(original)
  if not ref then diagram_notify(err, vim.log.levels.WARN); return end
  if not vim.bo[buf].modifiable then
    diagram_notify("This buffer is not modifiable", vim.log.levels.WARN); return
  end
  local svg, pdf, latex_input = diagram_paths(vim.fn.getcwd(), ref.name)
  if vim.fn.filereadable(svg) ~= 1 then
    diagram_notify("SVG not found: " .. svg, vim.log.levels.ERROR); return
  end
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local watch = watch_diagram(svg, pdf)
  local function replace(status)
    if status ~= "exported" and status ~= "skipped" then
      diagram_notify("Conversion cancelled: export " .. status .. "; reference unchanged", vim.log.levels.WARN)
      return
    end
    if watch.closed or outdated(svg, pdf) then
      diagram_notify("Conversion cancelled: exports are not current", vim.log.levels.WARN); return
    end
    if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf)
      or not vim.bo[buf].modifiable or vim.api.nvim_buf_get_changedtick(buf) ~= tick then
      diagram_notify("Buffer changed during export; run Space ir again", vim.log.levels.WARN); return
    end
    local dir = "figures/" .. (ref.name:match("^(.*)/") or "")
    if dir ~= "figures/" then dir = dir .. "/" end
    local block = {
      ref.indent .. "\\begingroup",
      ref.indent .. "  \\graphicspath{{" .. dir .. "}}",
    }
    if ref.width then block[#block + 1] = ref.indent .. "  \\def\\svgwidth{" .. ref.width .. "}" end
    block[#block + 1] = ref.indent .. "  \\input{" .. latex_input .. "}"
    block[#block + 1] = ref.indent .. "\\endgroup" .. ref.tail
    local ok, edit_err = pcall(vim.api.nvim_buf_set_lines, buf, row, row + 1, false, block)
    if not ok then diagram_notify(tostring(edit_err), vim.log.levels.ERROR); return end
    diagram_notify("Converted " .. ref.name .. " to PDF+LaTeX; save the document to compile")
  end
  -- Never rewrite the source before successful export; reuse existing fresh output.
  if watch.running then
    diagram_notify("Export already running; try Space ir again after it finishes", vim.log.levels.WARN)
  elseif outdated(svg, pdf) then
    export_diagram(watch, true, replace)
  else
    replace("skipped")
  end
end

-- ========================================================================== --
--         PUBLISH: FLATTEN pdf_tex TO STANDALONE PDFs (<Space>ip)            --
-- ========================================================================== --

local function strip_tex_comment(line)
  local i = 1
  while i <= #line do
    local ch = line:sub(i, i)
    if ch == "\\" then
      i = i + 2
    elseif ch == "%" then
      return line:sub(1, i - 1)
    else
      i = i + 1
    end
  end
  return line
end

-- Recursively collect project .tex files, skipping build/VCS/figures folders.
local function project_tex_files(root)
  local files = {}
  local skip_dirs = {
    [".git"] = true, ["build"] = true, ["out"] = true, ["figures"] = true,
  }
  local function scan(dir)
    local req = uv.fs_scandir(dir)
    if not req then return end
    while true do
      local name, kind = uv.fs_scandir_next(req)
      if not name then break end
      local path = dir .. "/" .. name
      if kind == "directory" then
        if name:sub(1, 1) ~= "." and not skip_dirs[name] and not name:match("^_minted") then
          scan(path)
        end
      elseif kind == "file" and name:sub(-4) == ".tex" then
        files[#files + 1] = path
      end
    end
  end
  scan(root)
  table.sort(files)
  return files
end

local function find_main_tex(root, tex_files)
  local vimtex = vim.b.vimtex
  if type(vimtex) == "table" and type(vimtex.tex) == "string"
    and vim.fn.filereadable(vimtex.tex) == 1 then
    return vimtex.tex
  end
  local candidates = {}
  local current = vim.api.nvim_buf_get_name(0)
  if current ~= "" and current:sub(-4) == ".tex" and vim.fn.filereadable(current) == 1 then
    candidates[#candidates + 1] = current
  end
  if vim.fn.filereadable(root .. "/main.tex") == 1 then
    candidates[#candidates + 1] = root .. "/main.tex"
  end
  for _, f in ipairs(tex_files) do candidates[#candidates + 1] = f end

  local seen = {}
  for _, path in ipairs(candidates) do
    if not seen[path] then
      seen[path] = true
      local ok, lines = pcall(vim.fn.readfile, path)
      if ok then
        for _, line in ipairs(lines) do
          local code = strip_tex_comment(line)
          if code:find("\\documentclass", 1, true) then return path end
          if code:find("\\begin{document}", 1, true) then break end
        end
      end
    end
  end
  return nil
end

-- Safe allowlist of math/font/symbol/color packages that will not clash with
-- standalone or reject transparent.sty (unlike venue .sty files such as aaai).
local standalone_safe_packages = {
  -- Math & symbols
  amsmath = true, amssymb = true, amsfonts = true, amsthm = true,
  mathtools = true, bm = true, dsfont = true, bbm = true, mathrsfs = true,
  stmaryrd = true, wasysym = true, marvosym = true, pifont = true,
  upgreek = true, nicefrac = true, xfrac = true, siunitx = true,
  physics = true, braket = true, esvect = true, cancel = true,
  centernot = true, accents = true, stackrel = true, relsize = true,
  scalerel = true, textcomp = true, eurosym = true, gensymb = true,
  latexsym = true, MnSymbol = true, fdsymbol = true, extarrows = true,
  -- Fonts & encoding
  fontenc = true, inputenc = true, lmodern = true, times = true,
  mathptmx = true, helvet = true, courier = true, newtxtext = true,
  newtxmath = true, newpxtext = true, newpxmath = true, txfonts = true,
  pxfonts = true, palatino = true, mathpazo = true, charter = true,
  mathdesign = true, fourier = true, libertine = true, libertinus = true,
  crimson = true, stix = true, stix2 = true, kpfonts = true, cmbright = true,
  bera = true, inconsolata = true, FiraSans = true, sourcecodepro = true,
  fontspec = true, ["unicode-math"] = true, babel = true,
  -- Graphics, color & macro helpers
  xcolor = true, tikz = true, pgfplots = true, adjustbox = true,
  xspace = true, xparse = true, etoolbox = true, calc = true, ifthen = true,
}

local unsafe_renew_macros = {
  headrulewidth = true, footrulewidth = true, baselinestretch = true,
  arraystretch = true, refname = true, bibsection = true, maketitle = true,
  thepage = true, thesection = true, thesubsection = true, thechapter = true,
  figurename = true, tablename = true, contentsname = true, IEEEQED = true,
}

local function extract_preamble(root, main_tex)
  local info = {
    fontsize = "10pt",
    two_column = false,
    engine = "pdflatex",
    has_xcolor = false,
    lines = {},
  }

  -- Optional project-level override for complete control.
  local custom_path = root .. "/figures/standalone_preamble.tex"
  if vim.fn.filereadable(custom_path) == 1 then
    local ok, custom = pcall(vim.fn.readfile, custom_path)
    if ok then
      info.custom_override = true
      info.lines = custom
      for _, line in ipairs(custom) do
        local code = strip_tex_comment(line)
        if code:find("xcolor", 1, true) then info.has_xcolor = true end
        if code:find("fontspec", 1, true) or code:find("unicode-math", 1, true) then
          info.engine = vim.fn.executable("lualatex") == 1 and "lualatex"
            or (vim.fn.executable("xelatex") == 1 and "xelatex" or "pdflatex")
        end
      end
      return info
    end
  end

  if not main_tex then return info end

  local visited = {}
  local function brace_delta(str)
    local delta, seen = 0, false
    local i = 1
    while i <= #str do
      local ch = str:sub(i, i)
      if ch == "\\" then
        i = i + 2
      elseif ch == "{" then
        delta = delta + 1; seen = true; i = i + 1
      elseif ch == "}" then
        delta = delta - 1; i = i + 1
      else
        i = i + 1
      end
    end
    return delta, seen
  end

  local function is_two_col_name(name)
    local lower = name:lower()
    return lower:find("ieeetran", 1, true) or lower:find("aaai", 1, true)
      or lower:find("ijcai", 1, true) or lower:find("acmart", 1, true)
      or lower:find("sigconf", 1, true) or lower:find("icml", 1, true)
      or lower:find("cvpr", 1, true) or lower:find("aamas", 1, true)
  end

  local function parse_file(filepath, top_level)
    if visited[filepath] then return end
    visited[filepath] = true
    local ok, lines = pcall(vim.fn.readfile, filepath)
    if not ok then return end

    local i = 1
    while i <= #lines do
      local raw = lines[i]
      if top_level and i <= 5 then
        local prog = raw:match("^%s*%%%s*!TeX%s+program%s*=%s*(%a+)")
        if prog then
          prog = prog:lower()
          if prog == "lualatex" or prog == "xelatex" or prog == "pdflatex" then
            info.engine = prog
          end
        end
      end

      local code = strip_tex_comment(raw)
      if top_level and code:find("\\begin%s*{document}") then break end

      -- Document class: detect font size & single/two-column layout.
      local cls_opts, cls_name = code:match("\\documentclass%s*(%b[])%s*{([^{}]+)}")
      if not cls_name then cls_name = code:match("\\documentclass%s*{([^{}]+)}") end
      if cls_name then
        if cls_opts then
          local pt = cls_opts:match("(%d+pt)")
          if pt then info.fontsize = pt end
          if cls_opts:lower():find("twocolumn", 1, true) or cls_opts:lower():find("sigconf", 1, true) then
            info.two_column = true
          end
        end
        if is_two_col_name(cls_name) and not (cls_opts and cls_opts:lower():find("manuscript", 1, true)) then
          info.two_column = true
        end
        i = i + 1
      else
        -- Packages: keep only safe math/font/color/macro packages.
        local pkg_opts, pkg_list = code:match("^%s*\\usepackage%s*(%b[])%s*{([^{}]+)}")
        if not pkg_list then
          pkg_list = code:match("^%s*\\usepackage%s*{([^{}]+)}")
        end
        if pkg_list then
          local kept = {}
          for pkg in pkg_list:gmatch("[^,]+") do
            pkg = vim.trim(pkg)
            if is_two_col_name(pkg) then info.two_column = true end
            if pkg == "fontspec" or pkg == "unicode-math" then
              if info.engine == "pdflatex" then
                info.engine = vim.fn.executable("lualatex") == 1 and "lualatex"
                  or (vim.fn.executable("xelatex") == 1 and "xelatex" or "pdflatex")
              end
            end
            if standalone_safe_packages[pkg] then
              if pkg == "xcolor" then info.has_xcolor = true end
              kept[#kept + 1] = pkg
            end
          end
          if #kept > 0 then
            info.lines[#info.lines + 1] = "\\usepackage" .. (pkg_opts or "") .. "{" .. table.concat(kept, ",") .. "}"
          end
          i = i + 1
        elseif code:match("^%s*\\input%s*{([^{}]+)}") then
          local rel = vim.trim(code:match("^%s*\\input%s*{([^{}]+)}"))
          if not rel:match("%.tex$") then rel = rel .. ".tex" end
          local sub = rel:sub(1, 1) == "/" and rel or (root .. "/" .. rel)
          if vim.fn.filereadable(sub) == 1 then parse_file(sub, false) end
          i = i + 1
        else
          -- User macros & color definitions (supports multi-line definitions).
          local is_macro = code:match("^%s*\\newcommand")
            or code:match("^%s*\\providecommand")
            or code:match("^%s*\\DeclareMathOperator")
            or code:match("^%s*\\DeclarePairedDelimiter")
            or code:match("^%s*\\DeclareMathAlphabet")
            or code:match("^%s*\\NewDocumentCommand")
            or code:match("^%s*\\ProvideDocumentCommand")
            or code:match("^%s*\\definecolor")
            or code:match("^%s*\\colorlet")
            or code:match("^%s*\\usetikzlibrary")
            or code:match("^%s*\\pgfplotsset")
            or code:match("^%s*\\tikzset")
          if not is_macro and code:match("^%s*\\renewcommand") then
            local target = code:match("\\renewcommand%*?%s*{?\\(%a+)")
            if target and not unsafe_renew_macros[target] then is_macro = true end
          end

          if is_macro then
            local block = { raw }
            local depth, seen = brace_delta(code)
            local limit = math.min(#lines, i + 30)
            while (not seen or depth > 0) and i < limit do
              i = i + 1
              local next_raw = lines[i]
              block[#block + 1] = next_raw
              local d, s = brace_delta(strip_tex_comment(next_raw))
              depth = depth + d
              seen = seen or s
            end
            for _, b in ipairs(block) do info.lines[#info.lines + 1] = b end
          end
          i = i + 1
        end
      end
    end
  end

  parse_file(main_tex, true)
  return info
end

local font_size_macros = {
  ["\\tiny"] = true, ["\\scriptsize"] = true, ["\\footnotesize"] = true,
  ["\\small"] = true, ["\\normalsize"] = true, ["\\large"] = true,
  ["\\Large"] = true, ["\\LARGE"] = true, ["\\huge"] = true, ["\\Huge"] = true,
}

local function extract_pdf_tex_input(line)
  local indent, raw_path, tail = line:match("^(%s*)\\input%s*{([^{}]+)}(.*)$")
  if not indent then return nil end
  if not (tail:match("^%s*$") or tail:match("^%s*%%")) then return nil end
  local clean = vim.trim(raw_path):gsub("^%./", "")
  local name = clean:match("^figures/(.+)%.pdf_tex$")
  if not name or not valid_name(name) then return nil end
  return indent, name, tail
end

-- Scan a .tex file's lines for all figures/...pdf_tex references.
local function scan_tex_references(filepath, lines)
  local refs = {}
  local in_figure_star = false
  local i = 1
  while i <= #lines do
    local line = lines[i]
    local code = strip_tex_comment(line)

    if code:find("\\begin%s*{figure%*}") then in_figure_star = true end
    if code:find("\\end%s*{figure%*}") then in_figure_star = false end

    local bg_indent, bg_rest = line:match("^(%s*)\\begingroup(.*)$")
    if bg_indent and (bg_rest:match("^%s*$") or bg_rest:match("^%s*%%")) then
      local end_idx, end_tail
      for j = i + 1, #lines do
        local c = strip_tex_comment(lines[j])
        if c:match("^%s*\\begingroup") or c:find("\\end%s*{figure") then break end
        local _, et = lines[j]:match("^(%s*)\\endgroup(.*)$")
        if et and (et:match("^%s*$") or et:match("^%s*%%")) then
          end_idx, end_tail = j, et
          break
        end
      end

      if end_idx then
        local pure = true
        local name, width, scale, fontsize
        for j = i + 1, end_idx - 1 do
          local inner = lines[j]
          local inner_code = vim.trim(strip_tex_comment(inner))
          if inner_code == "" then
            -- Blank or comment line.
          elseif inner_code:match("^\\graphicspath%s*%b{}$") then
            -- Graphicspath only needed for split pdf_tex.
          elseif inner_code:match("^\\def%s*\\svgwidth%s*{(.+)}$") then
            width = vim.trim(inner_code:match("^\\def%s*\\svgwidth%s*{(.+)}$"))
          elseif inner_code:match("^\\def%s*\\svgscale%s*{(.+)}$") then
            scale = vim.trim(inner_code:match("^\\def%s*\\svgscale%s*{(.+)}$"))
          elseif font_size_macros[inner_code] then
            fontsize = inner_code
          else
            local _, found_name = extract_pdf_tex_input(inner)
            if found_name and not name then
              name = found_name
            else
              pure = false
              break
            end
          end
        end

        if pure and name then
          refs[#refs + 1] = {
            file = filepath,
            start_line = i,
            end_line = end_idx,
            indent = bg_indent,
            tail = end_tail,
            name = name,
            width = width,
            scale = scale,
            fontsize = fontsize,
            star = in_figure_star,
          }
          i = end_idx + 1
        else
          i = i + 1
        end
      else
        i = i + 1
      end
    else
      local indent, name, tail = extract_pdf_tex_input(line)
      if name then
        local start_line = i
        local width, scale
        if i > 1 then
          local prev = vim.trim(strip_tex_comment(lines[i - 1]))
          local prev_w = prev:match("^\\def%s*\\svgwidth%s*{(.+)}$")
          local prev_s = prev:match("^\\def%s*\\svgscale%s*{(.+)}$")
          local last_ref = refs[#refs]
          if (prev_w or prev_s) and (not last_ref or last_ref.end_line < i - 1) then
            start_line = i - 1
            width = prev_w and vim.trim(prev_w) or nil
            scale = prev_s and vim.trim(prev_s) or nil
          end
        end
        refs[#refs + 1] = {
          file = filepath,
          start_line = start_line,
          end_line = i,
          indent = indent,
          tail = tail,
          name = name,
          width = width,
          scale = scale,
          fontsize = nil,
          star = in_figure_star,
        }
      end
      i = i + 1
    end
  end
  return refs
end

local function disable_transparent_package(lines)
  local changed = false
  for i, line in ipairs(lines) do
    local code = strip_tex_comment(line)
    if code:find("transparent", 1, true) then
      local indent, rest = line:match("^(%s*)(\\usepackage%s*%b[]%s*{%s*transparent%s*}.*)$")
      if not indent then
        indent, rest = line:match("^(%s*)(\\usepackage%s*{%s*transparent%s*}.*)$")
      end
      if indent then
        lines[i] = indent .. "% " .. rest .. " % disabled: figures flattened to standalone PDF"
        changed = true
      else
        local prefix, pkgs, suffix = line:match("^(%s*\\usepackage%s*%b[]%s*{)([^{}]+)(}.*)$")
        if not prefix then
          prefix, pkgs, suffix = line:match("^(%s*\\usepackage%s*{)([^{}]+)(}.*)$")
        end
        if prefix and pkgs then
          local kept = {}
          local removed = false
          for pkg in pkgs:gmatch("[^,]+") do
            if vim.trim(pkg) == "transparent" then
              removed = true
            else
              kept[#kept + 1] = pkg
            end
          end
          if removed and #kept > 0 then
            lines[i] = prefix .. table.concat(kept, ",") .. suffix
            changed = true
          end
        end
      end
    end
  end
  return changed
end

local function write_tex_file(filepath, lines)
  local bufnr = vim.fn.bufnr(filepath)
  if bufnr ~= -1 and vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].modifiable then
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
    vim.api.nvim_buf_call(bufnr, function() vim.cmd("silent write") end)
    return true
  end
  return vim.fn.writefile(lines, filepath) == 0
end

local function first_latex_error(log_path)
  local ok, lines = pcall(vim.fn.readfile, log_path)
  if not ok then return nil end
  for idx, line in ipairs(lines) do
    if line:sub(1, 2) == "! " then
      local next_line = lines[idx + 1]
      if next_line and next_line:sub(1, 2) == "l." then
        return line .. " (" .. vim.trim(next_line) .. ")"
      end
      return line
    end
  end
  return nil
end

local function compile_standalone_pdf(root, item, preamble, use_pdfcrop, done)
  local svg, pdf, latex_input = diagram_paths(root, item.name)
  local latex_dir = "figures/" .. (item.name:match("^(.*)/") or "")
  if latex_dir ~= "figures/" then latex_dir = latex_dir .. "/" end

  local tmpdir = vim.fn.tempname()
  vim.fn.mkdir(tmpdir, "p")
  if vim.fn.isdirectory(tmpdir) ~= 1 then
    done(false, "could not create temporary directory")
    return
  end

  local border = use_pdfcrop and "20pt" or "1pt"
  local tw = preamble.two_column and "516pt" or "430pt"
  local cw = preamble.two_column and "252pt" or "430pt"
  local lw = (preamble.two_column and not item.star) and cw or tw

  local tex = {
    "\\documentclass[" .. preamble.fontsize .. ", border=" .. border .. "]{standalone}",
    "\\usepackage{graphicx}",
  }
  if not preamble.has_xcolor then tex[#tex + 1] = "\\usepackage{xcolor}" end
  tex[#tex + 1] = "\\usepackage{transparent}"
  for _, line in ipairs(preamble.lines) do tex[#tex + 1] = line end
  tex[#tex + 1] = "\\begin{document}"
  tex[#tex + 1] = "\\begingroup"
  tex[#tex + 1] = "  \\setlength{\\textwidth}{" .. tw .. "}"
  tex[#tex + 1] = "  \\setlength{\\columnwidth}{" .. cw .. "}"
  tex[#tex + 1] = "  \\setlength{\\linewidth}{" .. lw .. "}"
  tex[#tex + 1] = "  \\graphicspath{{" .. latex_dir .. "}}"
  if item.fontsize then tex[#tex + 1] = "  " .. item.fontsize end
  if item.width then tex[#tex + 1] = "  \\def\\svgwidth{" .. item.width .. "}" end
  if item.scale then tex[#tex + 1] = "  \\def\\svgscale{" .. item.scale .. "}" end
  tex[#tex + 1] = "  \\input{" .. latex_input .. "}"
  tex[#tex + 1] = "\\endgroup"
  tex[#tex + 1] = "\\end{document}"

  local wrapper = tmpdir .. "/figure.tex"
  if vim.fn.writefile(tex, wrapper) ~= 0 then
    vim.fn.delete(tmpdir, "rf")
    done(false, "could not write standalone wrapper")
    return
  end

  local function finalize(source_pdf)
    local stat = uv.fs_stat(source_pdf)
    if not stat or stat.size == 0 then
      vim.fn.delete(tmpdir, "rf")
      done(false, "compiled PDF is empty")
      return
    end
    local staged = pdf .. ".standalone_tmp"
    local ok, copy_err = uv.fs_copyfile(source_pdf, staged)
    if not ok then
      vim.fn.delete(tmpdir, "rf")
      done(false, "copy failed: " .. tostring(copy_err))
      return
    end
    local ren_ok, ren_err = uv.fs_rename(staged, pdf)
    if not ren_ok then
      pcall(uv.fs_unlink, staged)
      vim.fn.delete(tmpdir, "rf")
      done(false, "replace failed: " .. tostring(ren_err))
      return
    end
    pcall(uv.fs_unlink, pdf .. "_tex")
    vim.fn.delete(tmpdir, "rf")
    done(true)
  end

  local function run_latex()
    if publish_state.cancelled or shutting_down then
      vim.fn.delete(tmpdir, "rf")
      done(false, "cancelled")
      return
    end
    local built_pdf = tmpdir .. "/figure.pdf"
    local job = vim.fn.jobstart({
      preamble.engine,
      "-interaction=nonstopmode",
      "-halt-on-error",
      "-output-directory=" .. tmpdir,
      wrapper,
    }, {
      cwd = root,
      on_exit = function(_, code)
        vim.schedule(function()
          publish_state.job = nil
          if publish_state.cancelled or shutting_down then
            vim.fn.delete(tmpdir, "rf")
            done(false, "cancelled")
            return
          end
          if code ~= 0 or vim.fn.filereadable(built_pdf) ~= 1 then
            local err = first_latex_error(tmpdir .. "/figure.log") or ("exit code " .. tostring(code))
            done(false, err .. " (log: " .. tmpdir .. "/figure.log)")
            return
          end
          if use_pdfcrop then
            local cropped_pdf = tmpdir .. "/figure_cropped.pdf"
            local crop_job = vim.fn.jobstart({
              "pdfcrop", "--margins", "1", built_pdf, cropped_pdf,
            }, {
              cwd = root,
              on_exit = function(_, crop_code)
                vim.schedule(function()
                  publish_state.job = nil
                  if publish_state.cancelled or shutting_down then
                    vim.fn.delete(tmpdir, "rf")
                    done(false, "cancelled")
                    return
                  end
                  if crop_code == 0 and vim.fn.filereadable(cropped_pdf) == 1 then
                    finalize(cropped_pdf)
                  else
                    finalize(built_pdf)
                  end
                end)
              end,
            })
            if crop_job > 0 then
              publish_state.job = crop_job
            else
              finalize(built_pdf)
            end
          else
            finalize(built_pdf)
          end
        end)
      end,
    })
    if job > 0 then
      publish_state.job = job
    else
      vim.fn.delete(tmpdir, "rf")
      done(false, "could not start " .. preamble.engine)
    end
  end

  -- Refresh split pdf+pdf_tex from SVG if the SVG exists and is newer (or pdf_tex is missing).
  if vim.fn.filereadable(svg) == 1 and outdated(svg, pdf) then
    local watch = diagram_watches[svg] or { svg = svg, pdf = pdf }
    local temporary = diagram_watches[svg] == nil
    if temporary then watch.temporary = true; diagram_watches[svg] = watch end
    export_diagram(watch, true, function(status)
      if temporary and watch.temporary and not watch.running then diagram_watches[svg] = nil end
      if status ~= "exported" and status ~= "skipped" then
        vim.fn.delete(tmpdir, "rf")
        done(false, "Inkscape export " .. status)
        return
      end
      run_latex()
    end)
  elseif vim.fn.filereadable(pdf .. "_tex") ~= 1 or vim.fn.filereadable(pdf) ~= 1 then
    vim.fn.delete(tmpdir, "rf")
    done(false, "missing split .pdf / .pdf_tex pair")
  else
    run_latex()
  end
end

local function publish_diagrams()
  if publish_state.running or bulk_running then
    diagram_notify("Another Inkscape batch job is already running", vim.log.levels.WARN)
    return
  end

  local root = vim.fn.getcwd()
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].modified then
      local bname = vim.api.nvim_buf_get_name(bufnr)
      if bname:sub(-4) == ".tex" and bname:sub(1, #root + 1) == root .. "/" then
        diagram_notify("Save modified .tex buffers first (:wa) before publishing", vim.log.levels.WARN)
        return
      end
    end
  end

  local tex_files = project_tex_files(root)
  local main_tex = find_main_tex(root, tex_files)
  local preamble = extract_preamble(root, main_tex)

  if vim.fn.executable(preamble.engine) ~= 1 then
    diagram_notify(preamble.engine .. " not found in PATH", vim.log.levels.ERROR)
    return
  end

  local file_lines = {}
  local file_refs = {}
  local targets_by_name = {}
  local total_refs = 0

  for _, filepath in ipairs(tex_files) do
    local ok, lines = pcall(vim.fn.readfile, filepath)
    if ok then
      file_lines[filepath] = lines
      local refs = scan_tex_references(filepath, lines)
      if #refs > 0 then
        file_refs[filepath] = refs
        total_refs = total_refs + #refs
        for _, ref in ipairs(refs) do
          if not targets_by_name[ref.name] then
            targets_by_name[ref.name] = {
              name = ref.name,
              width = ref.width,
              scale = ref.scale,
              fontsize = ref.fontsize,
              star = ref.star,
            }
          end
        end
      end
    end
  end

  -- Also include any pdf_tex files in ./figures/ not directly matched in .tex.
  for _, name in ipairs(figure_names(root .. "/figures", ".pdf_tex")) do
    if not targets_by_name[name] then
      targets_by_name[name] = { name = name }
    end
  end

  local queue = {}
  for _, item in pairs(targets_by_name) do queue[#queue + 1] = item end
  table.sort(queue, function(a, b) return a.name < b.name end)

  if #queue == 0 then
    diagram_notify("No pdf_tex figures found to flatten")
    return
  end

  local prompt = string.format(
    "Flatten %d pdf_tex figure(s) and update %d .tex reference(s) using %s?",
    #queue, total_refs, preamble.engine
  )
  vim.ui.select({ "Yes, flatten to standalone PDFs", "Cancel" }, { prompt = prompt }, function(choice)
    if choice ~= "Yes, flatten to standalone PDFs" then return end

    local use_pdfcrop = vim.fn.executable("pdfcrop") == 1 and vim.fn.executable("gs") == 1
    publish_state.running = true
    publish_state.cancelled = false

    local index = 0
    local succeeded = {}
    local failed = {}

    local function finish_all()
      publish_state.running = false
      publish_state.job = nil

      -- Rewrite .tex references only for figures that compiled cleanly.
      local rewritten_refs = 0
      local rewritten_files = {}
      for filepath, refs in pairs(file_refs) do
        local lines = file_lines[filepath]
        local touched = false
        for r = #refs, 1, -1 do
          local ref = refs[r]
          if succeeded[ref.name] then
            local opt = ""
            if ref.width then
              opt = "[width=" .. ref.width .. "]"
            elseif ref.scale then
              opt = "[scale=" .. ref.scale .. "]"
            end
            local replacement = ref.indent .. "\\includegraphics" .. opt
              .. "{figures/" .. ref.name .. ".pdf}" .. (ref.tail or "")
            local new_lines = {}
            for k = 1, ref.start_line - 1 do new_lines[#new_lines + 1] = lines[k] end
            new_lines[#new_lines + 1] = replacement
            for k = ref.end_line + 1, #lines do new_lines[#new_lines + 1] = lines[k] end
            lines = new_lines
            touched = true
            rewritten_refs = rewritten_refs + 1
          end
        end
        if touched then
          file_lines[filepath] = lines
          rewritten_files[filepath] = true
        end
      end

      -- Disable \usepackage{transparent} only if no pdf_tex files remain.
      local disabled_transparent = false
      if #failed == 0 and #figure_names(root .. "/figures", ".pdf_tex") == 0 then
        for _, filepath in ipairs(tex_files) do
          local lines = file_lines[filepath]
          if lines and disable_transparent_package(lines) then
            rewritten_files[filepath] = true
            disabled_transparent = true
          end
        end
      end

      local write_errors = 0
      for filepath in pairs(rewritten_files) do
        if not write_tex_file(filepath, file_lines[filepath]) then
          write_errors = write_errors + 1
        end
      end

      local ok_count = vim.tbl_count(succeeded)
      local msg = string.format(
        "Published %d/%d figure(s), updated %d reference(s)",
        ok_count, #queue, rewritten_refs
      )
      if disabled_transparent then msg = msg .. ", disabled transparent package" end
      if #failed > 0 then
        msg = msg .. string.format(" (%d failed; see :messages)", #failed)
      end
      if write_errors > 0 then
        msg = msg .. string.format(" (%d file write error(s))", write_errors)
      end
      diagram_notify(msg, (#failed > 0 or write_errors > 0) and vim.log.levels.WARN or vim.log.levels.INFO)
    end

    local function next_item()
      if shutting_down or publish_state.cancelled or rawget(_G, "__user_inkscape_publish") ~= publish_state then
        publish_state.running = false
        return
      end
      index = index + 1
      local item = queue[index]
      if not item then
        finish_all()
        return
      end
      compile_standalone_pdf(root, item, preamble, use_pdfcrop, function(ok, err)
        if ok then
          succeeded[item.name] = true
        else
          failed[#failed + 1] = item.name
          diagram_notify("Failed " .. item.name .. ": " .. tostring(err), vim.log.levels.WARN)
        end
        vim.schedule(next_item)
      end)
    end

    diagram_notify("Flattening " .. #queue .. " figure(s) with " .. preamble.engine .. "...")
    next_item()
  end)
end

-- Buffer-local mappings keep non-LaTeX editing and all your existing keys intact.
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "tex", "plaintex" },
  callback = function(ev)
    -- Insert LaTeX packages required for Inkscape figures
    vim.keymap.set("n", "<leader>ib", function()
      local row = vim.api.nvim_win_get_cursor(0)[1]
      vim.api.nvim_buf_set_lines(0, row, row, false, {
        "\\usepackage{graphicx}",
        "\\usepackage{color}",
        "\\usepackage{transparent}",
      })
    end, {
      buffer = ev.buf,
      desc = "Inkscape Preamble",
    })
    vim.keymap.set("n", "<leader>ic", copy_diagram,
      { buffer = ev.buf, desc = "Fuzzy-find, copy and open diagram" })
    vim.keymap.set("n", "<leader>if", find_diagram,
      { buffer = ev.buf, desc = "Fuzzy-find and open Inkscape diagram" })
    vim.keymap.set("n", "<leader>it", template_diagram,
      { buffer = ev.buf, desc = "Create diagram from template" })
    vim.keymap.set("n", "<leader>ia", export_outdated,
      { buffer = ev.buf, desc = "Export all outdated figures" })
    vim.keymap.set("n", "<leader>id", function() insert_diagram() end,
      { buffer = ev.buf, desc = "Create/insert Inkscape diagram" })
    vim.keymap.set("n", "<leader>ie", edit_diagram,
      { buffer = ev.buf, desc = "Edit diagram under cursor" })
    vim.keymap.set("n", "<leader>ir", convert_svg_reference,
      { buffer = ev.buf, desc = "Convert SVG reference to PDF+LaTeX" })
    vim.keymap.set("n", "<leader>ix", export_diagram_under_cursor,
      { buffer = ev.buf, desc = "Force export diagram under cursor" })
    vim.keymap.set("n", "<leader>ip", publish_diagrams,
      { buffer = ev.buf, desc = "Publish: flatten all pdf_tex to standalone PDFs" })
  end,
})

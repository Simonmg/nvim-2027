-- Visor flotante de Markdown con render-markdown.nvim.
--
--   :MarkdownFloat            alterna el visor del buffer Markdown actual
--   :MarkdownFloat <archivo>  abre un archivo Markdown en el visor flotante
--
-- Dentro del visor: `q` o <Esc> cierran, `r` recarga desde la fuente.

local M = {}

local state = {
  win = nil,
  buf = nil,
  source_buf = nil,
  source_path = nil,
  source_mtime = nil,
  title = nil,
}

local group = vim.api.nvim_create_augroup("MarkdownFloat", { clear = true })

local function file_mtime(path)
  if not path then
    return nil
  end
  local stat = vim.uv.fs_stat(path)
  if not stat or not stat.mtime then
    return nil
  end
  local mtime = stat.mtime
  if type(mtime) == "table" then
    return (mtime.sec or 0) * 1000000000 + (mtime.nsec or 0)
  end
  return mtime
end

local function reset_state()
  vim.api.nvim_clear_autocmds({ group = group })
  state = {
    win = nil,
    buf = nil,
    source_buf = nil,
    source_path = nil,
    source_mtime = nil,
    title = nil,
  }
end

local function close_view()
  local win, buf = state.win, state.buf
  reset_state()
  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_close, win, true)
  end
  if buf and vim.api.nvim_buf_is_valid(buf) then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end
end

local function read_source()
  if state.source_buf and vim.api.nvim_buf_is_valid(state.source_buf) then
    return vim.api.nvim_buf_get_lines(state.source_buf, 0, -1, false)
  end
  if state.source_path then
    local lines = vim.fn.readfile(state.source_path)
    state.source_mtime = file_mtime(state.source_path)
    return lines
  end
  return {}
end

local function render_view()
  if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
    return
  end
  local ok, lines = pcall(read_source)
  if not ok then
    vim.notify("MarkdownFloat: " .. tostring(lines), vim.log.levels.ERROR)
    return
  end

  local saved_view
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    saved_view = vim.fn.winsaveview()
  end

  vim.bo[state.buf].modifiable = true
  vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
  vim.bo[state.buf].modifiable = false

  local ok_rm, rm = pcall(require, "render-markdown")
  if ok_rm then
    pcall(rm.render, { buf = state.buf, win = state.win, force = true })
  end

  if saved_view and state.win and vim.api.nvim_win_is_valid(state.win) then
    pcall(vim.fn.winrestview, saved_view)
  end
end

local function is_markdown_buffer(buf)
  local ft = vim.bo[buf].filetype
  local name = vim.api.nvim_buf_get_name(buf):lower()
  return ft:match("markdown") ~= nil or name:match("%.md$") ~= nil or name:match("%.markdown$") ~= nil
end

function M.refresh()
  if state.source_buf and vim.api.nvim_buf_is_valid(state.source_buf) then
    render_view()
  elseif state.source_path then
    render_view()
  end
end

function M.open(opts)
  opts = opts or {}
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    close_view()
  end

  local lines, source_buf, source_path, title
  if opts.file and opts.file ~= "" then
    local path = vim.fn.fnamemodify(opts.file, ":p")
    if vim.fn.filereadable(path) == 0 then
      vim.notify("MarkdownFloat: no se puede leer " .. path, vim.log.levels.ERROR)
      return
    end
    local ok, data = pcall(vim.fn.readfile, path)
    if not ok then
      vim.notify("MarkdownFloat: error al leer " .. path, vim.log.levels.ERROR)
      return
    end
    lines = data
    source_path = path
    title = vim.fn.fnamemodify(path, ":t")
  else
    local buf = vim.api.nvim_get_current_buf()
    if not is_markdown_buffer(buf) then
      vim.notify(
        "MarkdownFloat: el buffer actual no es Markdown. Usa :MarkdownFloat <archivo>.",
        vim.log.levels.WARN
      )
      return
    end
    lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    source_buf = buf
    local name = vim.api.nvim_buf_get_name(buf)
    if name ~= "" then
      source_path = name
      title = vim.fn.fnamemodify(name, ":t")
    else
      title = "Markdown"
    end
  end

  local view_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[view_buf].buftype = "nofile"
  vim.bo[view_buf].bufhidden = "wipe"
  vim.bo[view_buf].swapfile = false
  vim.api.nvim_buf_set_lines(view_buf, 0, -1, false, lines)
  vim.bo[view_buf].modifiable = false
  vim.bo[view_buf].readonly = true

  local columns = vim.o.columns
  local rows = vim.o.lines
  local width = math.max(40, math.min(columns - 4, math.floor(columns * 0.9)))
  local height = math.max(10, math.min(rows - 4, math.floor(rows * 0.82)))
  local row = math.max(0, math.floor((rows - height) / 2) - 1)
  local col = math.max(0, math.floor((columns - width) / 2))

  local win = vim.api.nvim_open_win(view_buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = " " .. title .. " ",
    title_pos = "center",
    footer = " q cerrar · r recargar · j/k desplazar ",
    footer_pos = "center",
  })

  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"
  vim.wo[win].foldcolumn = "0"
  vim.wo[win].cursorline = false
  vim.wo[win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:Title"

  state.win = win
  state.buf = view_buf
  state.source_buf = source_buf
  state.source_path = source_path
  state.source_mtime = file_mtime(source_path)
  state.title = title

  vim.keymap.set("n", "q", close_view, { buffer = view_buf, silent = true, desc = "Cerrar visor Markdown" })
  vim.keymap.set("n", "<Esc>", close_view, {
    buffer = view_buf,
    silent = true,
    desc = "Cerrar visor Markdown",
  })
  vim.keymap.set("n", "r", M.refresh, { buffer = view_buf, silent = true, desc = "Recargar Markdown" })

  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = view_buf,
    once = true,
    callback = function()
      if state.buf == view_buf then
        reset_state()
      end
    end,
  })

  if source_buf then
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
      group = group,
      buffer = source_buf,
      callback = function()
        if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
          render_view()
        end
      end,
    })
  elseif source_path then
    vim.api.nvim_create_autocmd("FocusGained", {
      group = group,
      callback = function()
        if state.buf and state.source_path and file_mtime(state.source_path) ~= state.source_mtime then
          render_view()
        end
      end,
    })
  end

  vim.bo[view_buf].filetype = "markdown"
  local ok_rm, rm = pcall(require, "render-markdown")
  if ok_rm then
    pcall(rm.buf_enable)
    pcall(rm.render, { buf = view_buf, win = win, force = true })
  end
end

function M.toggle(opts)
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    close_view()
  else
    M.open(opts)
  end
end

function M.setup()
  vim.api.nvim_create_user_command("MarkdownFloat", function(args)
    local file = vim.trim(args.args or "")
    if file ~= "" then
      M.open({ file = file })
    else
      M.toggle()
    end
  end, {
    nargs = "?",
    complete = "file",
    desc = "Visor flotante de Markdown (buffer actual o archivo)",
  })
end

return M

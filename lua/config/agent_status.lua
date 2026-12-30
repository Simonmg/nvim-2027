-- Ventana flotante con el estado de los agentes locales y de Claude Code:
-- paneles de agentes abiertos, sesiones interactivas y trabajos en segundo
-- plano (~/.claude/sessions y ~/.claude/jobs).
--
--   :AgentsStatus   abre/cierra la ventana (<leader>as)

local M = {}

local ns = vim.api.nvim_create_namespace("AgentStatusFloat")
local state = {
  win = nil,
  buf = nil,
  timer = nil,
  width = 80,
}

local function read_json(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local content = f:read("*a")
  f:close()
  local ok, data = pcall(vim.json.decode, content)
  if ok and type(data) == "table" then
    return data
  end
  return nil
end

local function pid_alive(pid)
  if type(pid) ~= "number" then
    return false
  end
  local ok, result = pcall(vim.uv.kill, pid, 0)
  return ok and result == 0
end

local function parse_time(value)
  if type(value) == "number" then
    if value > 100000000000 then
      return math.floor(value / 1000)
    end
    return math.floor(value)
  end
  if type(value) == "string" and #value >= 19 then
    local sec = vim.fn.strptime("%Y-%m-%dT%H:%M:%S", value:sub(1, 19))
    if sec and sec > 0 then
      return sec
    end
  end
  return nil
end

local function relative_age(ts)
  if not ts then
    return "?"
  end
  local diff = math.max(0, os.time() - ts)
  if diff < 60 then
    return "ahora"
  elseif diff < 3600 then
    return ("hace %dm"):format(math.floor(diff / 60))
  elseif diff < 86400 then
    return ("hace %dh"):format(math.floor(diff / 3600))
  elseif diff < 365 * 86400 then
    return ("hace %dd"):format(math.floor(diff / 86400))
  else
    return ("hace %.1fa"):format(diff / (365 * 86400))
  end
end

local function clean_text(value)
  if type(value) ~= "string" then
    return ""
  end
  return vim.trim((value:gsub("%s+", " ")))
end

local function wrap_text(text, width)
  text = clean_text(text)
  if text == "" then
    return {}
  end
  width = math.max(10, width)
  local result, line = {}, ""
  for word in text:gmatch("%S+") do
    local candidate = line == "" and word or (line .. " " .. word)
    if line == "" or vim.fn.strdisplaywidth(candidate) <= width then
      line = candidate
    else
      table.insert(result, line)
      line = word
    end
  end
  if line ~= "" then
    table.insert(result, line)
  end
  return result
end

local function collect_sessions()
  local claude_dir = vim.fn.expand("~/.claude")
  local result = {}
  for _, path in ipairs(vim.fn.glob(claude_dir .. "/sessions/*.json", false, true)) do
    local data = read_json(path)
    if data then
      local pid = type(data.pid) == "number" and data.pid or nil
      table.insert(result, {
        name = clean_text(data.name),
        session_id = clean_text(data.sessionId),
        status = clean_text(data.status),
        cwd = clean_text(data.cwd),
        pid = pid,
        alive = pid_alive(pid),
        tmux = clean_text(data.tmux),
        ts = parse_time(data.updatedAt or data.statusUpdatedAt or data.startedAt),
      })
    end
  end
  table.sort(result, function(a, b)
    return (a.ts or 0) > (b.ts or 0)
  end)
  return result
end

local function collect_jobs()
  local claude_dir = vim.fn.expand("~/.claude")
  local result = {}
  for _, path in ipairs(vim.fn.glob(claude_dir .. "/jobs/*/state.json", false, true)) do
    local data = read_json(path)
    if data then
      table.insert(result, {
        data = data,
        ts = parse_time(data.updatedAt or data.createdAt),
      })
    end
  end
  table.sort(result, function(a, b)
    return (a.ts or 0) > (b.ts or 0)
  end)
  return result
end

local function status_highlight(alive, status)
  if not alive then
    return "AgentStatusMuted"
  end
  if status == "busy" or status == "working" or status == "running" then
    return "AgentStatusWarn"
  elseif status == "idle" or status == "done" or status == "completed" then
    return "AgentStatusOk"
  elseif status == "blocked" or status == "error" or status == "failed" then
    return "AgentStatusError"
  end
  return "AgentStatusInfo"
end

local function build_lines(width)
  local lines, marks = {}, {}
  local text_width = math.max(30, width - 6)

  local function add(text, hl)
    local row = #lines
    table.insert(lines, text)
    if hl and #text > 0 then
      table.insert(marks, { row = row, col = 0, end_col = #text, hl_group = hl })
    end
  end

  local function add_parts(parts)
    local row = #lines
    local text = ""
    for _, part in ipairs(parts) do
      local chunk, hl = part[1], part[2]
      if hl and #chunk > 0 then
        table.insert(marks, { row = row, col = #text, end_col = #text + #chunk, hl_group = hl })
      end
      text = text .. chunk
    end
    table.insert(lines, text)
  end

  local function add_wrapped(text, hl, indent)
    indent = indent or "  "
    for _, line in ipairs(wrap_text(text, text_width - #indent)) do
      add(indent .. line, hl)
    end
  end

  add("Actualizado " .. os.date("%H:%M:%S"), "AgentStatusMuted")
  add("")

  -- Paneles locales de agentes.
  add("Paneles locales", "AgentStatusSection")
  local agent_panels = require("config.agent_panels")
  local panel_status = agent_panels.status()
  if not panel_status.active or #panel_status.panels == 0 then
    add("  Modo agentes desactivado (<leader>aa para activar)", "AgentStatusMuted")
  else
    for _, panel in ipairs(panel_status.panels) do
      local hl = panel.alive and "AgentStatusOk" or "AgentStatusMuted"
      local state_text = panel.alive and ("activo · pid " .. tostring(panel.pid or "?")) or "detenido"
      add_parts({
        { "  ● ", hl },
        { tostring(panel.slot), "AgentStatusInfo" },
        { "  " .. tostring(panel.label) },
        { "  " .. state_text, panel.alive and "AgentStatusOk" or "AgentStatusMuted" },
      })
    end
  end
  add("")

  -- Sesiones interactivas de Claude Code.
  add("Claude Code · sesiones", "AgentStatusSection")
  local sessions = collect_sessions()
  if #sessions == 0 then
    add("  Sin sesiones de Claude Code registradas", "AgentStatusMuted")
  else
    for i, session in ipairs(sessions) do
      if i > 10 then
        add("  … y " .. (#sessions - 10) .. " sesiones más", "AgentStatusMuted")
        break
      end
      local name = session.name ~= "" and session.name or session.session_id:sub(1, 8)
      if name == "" then
        name = "sesión"
      end
      local status_label = session.status ~= "" and session.status or (session.alive and "activo" or "detenido")
      if not session.alive then
        status_label = status_label .. " (proceso terminado)"
      end
      local hl = status_highlight(session.alive, session.status)
      add_parts({
        { "  ● ", hl },
        { name, "AgentStatusInfo" },
        { "  " .. status_label, hl },
        { "  " .. relative_age(session.ts), "AgentStatusMuted" },
      })
      local detail = {}
      if session.cwd ~= "" then
        table.insert(detail, session.cwd)
      end
      if session.pid then
        table.insert(detail, "pid " .. session.pid)
      end
      if session.tmux ~= "" then
        table.insert(detail, "tmux " .. session.tmux)
      end
      if #detail > 0 then
        add_wrapped(table.concat(detail, " · "), "AgentStatusMuted", "    ")
      end
    end
  end
  add("")

  -- Trabajos en segundo plano de Claude Code.
  add("Claude Code · trabajos", "AgentStatusSection")
  local jobs = collect_jobs()
  if #jobs == 0 then
    add("  Sin trabajos en segundo plano registrados", "AgentStatusMuted")
  else
    for i, job in ipairs(jobs) do
      if i > 8 then
        add("  … y " .. (#jobs - 8) .. " trabajos más", "AgentStatusMuted")
        break
      end
      local data = job.data
      local job_name = clean_text(data.name)
      if job_name == "" then
        job_name = clean_text(data.intent)
      end
      if job_name == "" then
        job_name = clean_text(data.daemonShort)
      end
      if job_name == "" then
        job_name = "trabajo"
      end
      local job_state = clean_text(data.state)
      if job_state == "" then
        job_state = "?"
      end
      local hl = status_highlight(true, job_state)
      add_parts({
        { "  ● ", hl },
        { job_name, "AgentStatusInfo" },
        { "  " .. job_state, hl },
        { "  " .. relative_age(job.ts), "AgentStatusMuted" },
      })
      if data.cwd then
        add_wrapped("cwd: " .. clean_text(data.cwd), "AgentStatusMuted", "    ")
      end
      local detail = clean_text(data.detail)
      if detail ~= "" then
        add_wrapped("Estado: " .. detail, "AgentStatusMuted", "    ")
      end
      local needs = clean_text(data.needs)
      if needs ~= "" then
        add_wrapped("Necesita: " .. needs, "AgentStatusMuted", "    ")
      end
      if type(data.inFlight) == "table" then
        local parts = {}
        if type(data.inFlight.tasks) == "number" then
          table.insert(parts, tostring(data.inFlight.tasks) .. " en curso")
        end
        if type(data.inFlight.queued) == "number" then
          table.insert(parts, tostring(data.inFlight.queued) .. " en cola")
        end
        if type(data.inFlight.kinds) == "table" and #data.inFlight.kinds > 0 then
          table.insert(parts, "tipos: " .. table.concat(data.inFlight.kinds, ", "))
        end
        if #parts > 0 then
          add_wrapped("Trabajos: " .. table.concat(parts, " · "), "AgentStatusMuted", "    ")
        end
      end
      if type(data.fan) == "table" and #data.fan > 0 then
        for j, item in ipairs(data.fan) do
          if j > 5 then
            add("    … y " .. (#data.fan - 5) .. " procesos más", "AgentStatusMuted")
            break
          end
          local label = clean_text(item.label)
          if label == "" then
            label = clean_text(item.kind)
          end
          local started = parse_time(item.startedAt)
          add_wrapped("- " .. label .. (started and (" · " .. relative_age(started)) or ""), "AgentStatusMuted", "    ")
        end
      end
      local intent = clean_text(data.intent)
      if intent ~= "" and intent ~= job_name then
        add_wrapped("Intención: " .. intent, "AgentStatusMuted", "    ")
      end
    end
  end

  return lines, marks
end

local function cleanup()
  if state.timer then
    local timer = state.timer
    state.timer = nil
    pcall(function()
      timer:stop()
    end)
    pcall(function()
      timer:close()
    end)
  end
  state.win = nil
  state.buf = nil
end

local function close_window()
  local win, buf = state.win, state.buf
  cleanup()
  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_close, win, true)
  end
  if buf and vim.api.nvim_buf_is_valid(buf) then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end
end

function M.refresh()
  if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
    return
  end
  local lines, marks = build_lines(state.width)
  local saved_view
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    saved_view = vim.fn.winsaveview()
  end
  vim.bo[state.buf].modifiable = true
  vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
  vim.bo[state.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  for _, mark in ipairs(marks) do
    pcall(vim.api.nvim_buf_set_extmark, state.buf, ns, mark.row, mark.col, {
      end_col = mark.end_col,
      hl_group = mark.hl_group,
    })
  end
  if saved_view and state.win and vim.api.nvim_win_is_valid(state.win) then
    pcall(vim.fn.winrestview, saved_view)
  end
end

function M.open()
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    return
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = "agentstatus"

  local columns = vim.o.columns
  local rows = vim.o.lines
  local width = math.max(50, math.min(columns - 4, math.floor(columns * 0.78)))
  local height = math.max(15, math.min(rows - 4, math.floor(rows * 0.78)))
  local row = math.max(0, math.floor((rows - height) / 2) - 1)
  local col = math.max(0, math.floor((columns - width) / 2))

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = " Agentes y trabajos ",
    title_pos = "center",
    footer = " q cerrar · r actualizar ",
    footer_pos = "center",
  })

  state.win = win
  state.buf = buf
  state.width = width

  vim.wo[win].wrap = false
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"
  vim.wo[win].foldcolumn = "0"
  vim.wo[win].cursorline = false
  vim.wo[win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:Title"

  vim.keymap.set("n", "q", close_window, { buffer = buf, silent = true, desc = "Cerrar estado de agentes" })
  vim.keymap.set("n", "<Esc>", close_window, {
    buffer = buf,
    silent = true,
    desc = "Cerrar estado de agentes",
  })
  vim.keymap.set("n", "r", M.refresh, { buffer = buf, silent = true, desc = "Actualizar estado de agentes" })

  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      if state.buf == buf then
        cleanup()
      end
    end,
  })

  M.refresh()

  state.timer = vim.uv.new_timer()
  state.timer:start(
    2000,
    2000,
    vim.schedule_wrap(function()
      if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
        M.refresh()
      end
    end)
  )
end

function M.toggle()
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    close_window()
  else
    M.open()
  end
end

function M.setup()
  vim.api.nvim_set_hl(0, "AgentStatusSection", { link = "Directory", default = true })
  vim.api.nvim_set_hl(0, "AgentStatusMuted", { link = "Comment", default = true })
  vim.api.nvim_set_hl(0, "AgentStatusInfo", { link = "DiagnosticInfo", default = true })
  vim.api.nvim_set_hl(0, "AgentStatusOk", { link = "DiagnosticOk", default = true })
  vim.api.nvim_set_hl(0, "AgentStatusWarn", { link = "DiagnosticWarn", default = true })
  vim.api.nvim_set_hl(0, "AgentStatusError", { link = "DiagnosticError", default = true })

  vim.api.nvim_create_user_command("AgentsStatus", function()
    M.toggle()
  end, { desc = "Abrir/cerrar ventana flotante de estado de agentes y trabajos" })
end

return M

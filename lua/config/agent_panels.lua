-- Layout de dos mitades: editor vertical (1/2 izquierda, toda la altura) y la
-- mitad derecha dividida horizontalmente en dos agentes de IA (1/4 cada uno,
-- uno encima del otro).
--
-- Sin plugins: usa splits nativos y terminales de Neovim, así que funciona
-- igual en Linux y macOS. Los agentes a lanzar se configuran en
-- lua/config/agents.lua (por hostname, por SO o con NVIM_AGENTS).
--
--   :Agents        alterna el layout (<leader>aa)
--   :AgentsClose   cierra los paneles de agentes
--
-- Navegación: <C-h/j/k/l> (también desde el modo terminal). Mientras el modo
-- agentes está activo, <Tab> y <S-Tab> recorren los paneles (editor, agente
-- superior, agente inferior). Desde un panel de agente, <C-\><C-n> vuelve al
-- modo normal y `q` cierra ese panel.

local M = {}

local agents = require("config.agents")

-- Estado por tabpage: { editor = win, panels = { win_top, win_bottom } }
local layouts = {}

local function tab_wins(tab)
  return vim.api.nvim_tabpage_list_wins(tab)
end

local function win_in_tab(win, tab)
  return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_tabpage(win) == tab
end

-- Paneles ordenados de arriba a abajo (ambos comparten la columna derecha).
local function live_panels(tab)
  tab = tab or vim.api.nvim_get_current_tabpage()
  local panels = {}
  for _, win in ipairs(tab_wins(tab)) do
    if vim.w[win].agent_panel ~= nil then
      table.insert(panels, win)
    end
  end
  table.sort(panels, function(a, b)
    return vim.api.nvim_win_get_position(a)[1] < vim.api.nvim_win_get_position(b)[1]
  end)
  return panels
end

-- Orden de navegación con Tab: editor -> agente superior -> agente inferior.
local function panel_order(tab)
  local layout = layouts[tab]
  if not layout then
    return {}
  end
  local order = {}
  if win_in_tab(layout.editor, tab) then
    table.insert(order, layout.editor)
  end
  for _, win in ipairs(live_panels(tab)) do
    table.insert(order, win)
  end
  return order
end

local function cycle_panel(step)
  local tab = vim.api.nvim_get_current_tabpage()
  local order = panel_order(tab)
  if #order < 2 then
    return
  end

  local current = vim.api.nvim_get_current_win()
  local index
  for i, win in ipairs(order) do
    if win == current then
      index = i
      break
    end
  end

  local target
  if index then
    target = order[((index - 1 + step) % #order) + 1]
  else
    target = step > 0 and order[1] or order[#order]
  end
  vim.api.nvim_set_current_win(target)
end

local nav_keymaps_set = false

local function handle_tab(key, step)
  local tab = vim.api.nvim_get_current_tabpage()
  if layouts[tab] then
    cycle_panel(step)
  else
    -- Fuera del modo agentes, deja pasar la tecla original (por ejemplo,
    -- Tab dentro de otro terminal o Ctrl-I en modo normal).
    vim.api.nvim_feedkeys(vim.keycode(key), "n", false)
  end
end

local function set_nav_keymaps()
  if nav_keymaps_set then
    return
  end
  nav_keymaps_set = true
  vim.keymap.set({ "n", "t" }, "<Tab>", function()
    handle_tab("<Tab>", 1)
  end, { desc = "Siguiente panel de agentes" })
  vim.keymap.set({ "n", "t" }, "<S-Tab>", function()
    handle_tab("<S-Tab>", -1)
  end, { desc = "Panel de agentes anterior" })
end

local function clear_nav_keymaps()
  if not nav_keymaps_set or next(layouts) ~= nil then
    return
  end
  for _, mode in ipairs({ "n", "t" }) do
    pcall(vim.keymap.del, mode, "<Tab>")
    pcall(vim.keymap.del, mode, "<S-Tab>")
  end
  nav_keymaps_set = false
end

local function agent_label(agent)
  if type(agent) == "table" then
    return tostring(agent[1] or "agent")
  end
  return tostring(agent)
end

-- Mantiene las proporciones al redimensionar Neovim:
-- editor = 1/2 del ancho y toda la altura; agentes = 1/2 del ancho cada uno
-- con la mitad de la altura (1/4 del total cada uno).
local function apply_sizes(tab)
  local layout = layouts[tab]
  if not layout then
    return
  end
  if not win_in_tab(layout.editor, tab) then
    layouts[tab] = nil
    return
  end

  local panels = layout.panels
  if not (win_in_tab(panels[1], tab) and win_in_tab(panels[2], tab)) then
    return
  end

  -- Only enforce while the layout is exactly our three windows; if the user
  -- added more splits, don't fight their manual layout.
  if #tab_wins(tab) ~= 3 then
    return
  end

  -- Widths: one vertical separator between editor and the agents' column.
  local total_cols = vim.o.columns - 1
  if total_cols >= 24 then
    local w_editor = math.floor(total_cols * 0.5)
    pcall(vim.api.nvim_win_set_width, layout.editor, w_editor)
  end

  -- Heights: the two agent panels share the right column 50/50.
  local h_total = vim.api.nvim_win_get_height(panels[1]) + vim.api.nvim_win_get_height(panels[2])
  if h_total >= 6 then
    local h_top = math.floor(h_total * 0.5)
    pcall(vim.api.nvim_win_set_height, panels[1], h_top)
  end
end

local function close_panels(tab)
  for _, win in ipairs(live_panels(tab)) do
    if vim.api.nvim_win_is_valid(win) then
      local buf = vim.api.nvim_win_get_buf(win)
      vim.w[win].agent_panel = nil
      local ok = pcall(vim.api.nvim_win_close, win, true)
      if not ok then
        -- It was the last window in the tab: keep the tab alive with an
        -- empty buffer and kill the terminal job through its buffer.
        local wins = tab_wins(tab)
        if #wins == 1 then
          vim.api.nvim_set_current_win(win)
          vim.cmd("enew")
        end
      end
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
  layouts[tab] = nil
  clear_nav_keymaps()
end

local function pid_alive(pid)
  if type(pid) ~= "number" then
    return false
  end
  local ok, result = pcall(vim.uv.kill, pid, 0)
  return ok and result == 0
end

--- Información de los paneles de agentes abiertos en la pestaña actual.
function M.status()
  local tab = vim.api.nvim_get_current_tabpage()
  local layout = layouts[tab]
  if not layout then
    return { active = false, panels = {} }
  end

  local slots = { "superior", "inferior" }
  local panels = {}
  for i, win in ipairs(layout.panels) do
    if win_in_tab(win, tab) then
      local data = vim.w[win].agent_panel or {}
      local buf = vim.api.nvim_win_get_buf(win)
      local job_id = vim.b[buf].terminal_job_id
      local pid = job_id and vim.fn.jobpid(job_id) or nil
      table.insert(panels, {
        slot = slots[i] or ("panel " .. i),
        label = agent_label(data.agent or "?"),
        pid = pid,
        alive = pid_alive(pid),
        buf = buf,
      })
    end
  end

  local editor_buf = win_in_tab(layout.editor, tab) and vim.api.nvim_win_get_buf(layout.editor) or nil
  return { active = true, editor_buf = editor_buf, panels = panels }
end

local function close_current_panel()
  local win = vim.api.nvim_get_current_win()
  if vim.w[win].agent_panel == nil then
    return
  end
  local tab = vim.api.nvim_get_current_tabpage()
  local buf = vim.api.nvim_win_get_buf(win)
  local layout = layouts[tab]
  vim.w[win].agent_panel = nil
  local ok = pcall(vim.api.nvim_win_close, win, true)
  if not ok and layout and win_in_tab(layout.editor, tab) then
    vim.api.nvim_set_current_win(layout.editor)
  end
  pcall(vim.api.nvim_buf_delete, buf, { force = true })
  if layout then
    if not (win_in_tab(layout.panels[1], tab) and win_in_tab(layout.panels[2], tab)) then
      layouts[tab] = nil
      clear_nav_keymaps()
    end
  end
end

local function start_panel(win, agent)
  vim.api.nvim_set_current_win(win)
  local buf = vim.api.nvim_get_current_buf()

  local job = vim.fn.termopen(agent)
  if job <= 0 then
    vim.notify("No se pudo lanzar el agente: " .. agent_label(agent), vim.log.levels.ERROR)
    return
  end

  vim.bo[buf].buflisted = false
  vim.w[win].agent_panel = { agent = agent, buf = buf }

  -- In terminal-normal mode, `q` closes this panel cleanly (kills its job).
  vim.keymap.set("n", "q", close_current_panel, { buffer = buf, silent = true, desc = "Cerrar panel de agente" })
end

function M.open()
  local tab = vim.api.nvim_get_current_tabpage()
  if #live_panels(tab) > 0 then
    return
  end

  local editor = vim.api.nvim_get_current_win()

  -- Start from a single window: the current one becomes the editor column.
  if #tab_wins(tab) > 1 then
    vim.cmd("only")
  end

  -- With splitright=true: editor | right column (new empty window on top).
  vim.cmd("vnew")
  local win_top = vim.api.nvim_get_current_win()
  -- With splitbelow=true: top agent over bottom agent in the right column.
  vim.cmd("new")
  local win_bottom = vim.api.nvim_get_current_win()

  local chosen = agents.get()
  local ok, err = pcall(function()
    start_panel(win_top, chosen[1])
    start_panel(win_bottom, chosen[2])
  end)
  if not ok then
    vim.notify("Error al abrir los agentes: " .. tostring(err), vim.log.levels.ERROR)
  end

  layouts[tab] = { editor = editor, panels = { win_top, win_bottom } }
  set_nav_keymaps()
  vim.api.nvim_set_current_win(editor)
  vim.schedule(function()
    apply_sizes(tab)
  end)
end

function M.close()
  local tab = vim.api.nvim_get_current_tabpage()
  local layout = layouts[tab]
  local editor = layout and layout.editor
  close_panels(tab)
  if editor and win_in_tab(editor, tab) then
    vim.api.nvim_set_current_win(editor)
  end
end

function M.toggle()
  local tab = vim.api.nvim_get_current_tabpage()
  if #live_panels(tab) > 0 then
    M.close()
  else
    M.open()
  end
end

function M.setup()
  vim.api.nvim_create_augroup("user_agent_panels", { clear = true })

  vim.api.nvim_create_autocmd("VimResized", {
    group = "user_agent_panels",
    callback = function()
      local tab = vim.api.nvim_get_current_tabpage()
      if layouts[tab] then
        -- Defer so Neovim finishes its own resize first.
        vim.schedule(function()
          apply_sizes(tab)
        end)
      end
    end,
  })

  vim.api.nvim_create_autocmd("TabClosed", {
    group = "user_agent_panels",
    callback = function()
      -- Limpia layouts de pestañas que ya no existen y sus atajos de Tab.
      for tab in pairs(layouts) do
        if not vim.api.nvim_tabpage_is_valid(tab) then
          layouts[tab] = nil
        end
      end
      clear_nav_keymaps()
    end,
  })

  vim.api.nvim_create_user_command("Agents", function()
    M.toggle()
  end, { desc = "Alternar paneles de agentes (editor 1/2 + dos agentes 1/4)" })

  vim.api.nvim_create_user_command("AgentsClose", function()
    M.close()
  end, { desc = "Cerrar paneles de agentes" })
end

return M

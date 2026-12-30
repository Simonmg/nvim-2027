-- Qué agentes de IA abrir en los dos paneles laterales (`:Agents` / <leader>aa).
--
-- Orden: el primer agente va en el panel superior derecho (1/4 de la pantalla)
-- y el segundo en el panel inferior derecho (1/4 de la pantalla). Cada agente
-- puede ser:
--   * un comando en el PATH:            "claude"
--   * comando + argumentos (lista):     { "pi", "--model", "..." }
--
-- Si un host tiene un solo agente, se usa el mismo en ambos paneles.

local M = {}

-- Por máquina (clave = `hostname`, sin distinguir mayúsculas; se acepta
-- también el nombre corto sin .local).
M.by_host = {
  -- Esta computadora de trabajo (Linux / Omarchy).
  ["simon"] = { "claude", "claude" },

  -- MacBook personal: ejecuta `hostname` en el MacBook y pon el resultado aquí.
  -- Si no lo añades, se usa el fallback por sistema operativo de abajo
  -- (Darwin -> pi + opencode).
  -- ["MacBook-de-Simon.local"] = { "pi", "opencode" },
}

-- Fallback cuando el hostname no está en by_host.
M.by_os = {
  Linux = { "claude", "claude" },
  Darwin = { "pi", "opencode" },
}

-- Último recurso.
M.default = { "claude", "claude" }

-- También se puede sobrescribir puntualmente desde la shell, sin tocar este
-- archivo:   NVIM_AGENTS="pi,opencode" nvim
--            NVIM_AGENTS="claude,claude" nvim

local function normalize(agents)
  if type(agents) ~= "table" or #agents == 0 then
    return nil
  end
  local result = {}
  for i = 1, 2 do
    local agent = agents[i] or agents[#agents]
    if agent ~= nil and agent ~= "" then
      table.insert(result, agent)
    end
  end
  if #result == 0 then
    return nil
  end
  return result
end

local function match_host(host)
  local names = { host, (host:gsub("%..*$", "")) }
  for key, value in pairs(M.by_host) do
    local lower = key:lower()
    for _, name in ipairs(names) do
      if lower == name then
        local result = normalize(value)
        if result then
          return result
        end
      end
    end
  end
end

--- Devuelve una lista de exactamente dos agentes (string o lista de argumentos).
function M.get()
  -- 1. Override puntual desde el entorno.
  local env = vim.env.NVIM_AGENTS
  if type(env) == "string" and env ~= "" then
    local list = {}
    for item in env:gmatch("[^,]+") do
      local trimmed = vim.trim(item)
      if trimmed ~= "" then
        table.insert(list, trimmed)
      end
    end
    local result = normalize(list)
    if result then
      return result
    end
  end

  -- 2. Hostname de la máquina.
  local host = (vim.uv.os_gethostname() or ""):lower()
  local result = match_host(host)
  if result then
    return result
  end

  -- 3. Sistema operativo.
  local sysname = (vim.uv.os_uname() or {}).sysname
  result = normalize(M.by_os[sysname or ""] or M.default)
  return result or { "claude", "claude" }
end

return M

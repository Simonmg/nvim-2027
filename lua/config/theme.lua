-- Colorscheme loading compatible with Omarchy's theme switching.
--
-- Omarchy links lua/plugins/theme.lua to the active theme's neovim.lua, which
-- returns a lazy.nvim-style list of specs (e.g. catppuccin opts + colorscheme
-- name, or aether color palette + colorscheme name). Without lazy.nvim nobody
-- consumes that file, so we read it ourselves and apply:
--   1. the `opts` of the colorscheme plugin (calls require(mod).setup(opts))
--   2. `opts.colorscheme` via :colorscheme
-- The file is polled for changes so `omarchy theme set` hot-reloads Neovim 1s
-- later without restarting it.
--
-- Outside Omarchy (e.g. on macOS) the link does not exist or dangles, and
-- DEFAULT_COLORSCHEME is used instead. You can also create a real
-- lua/plugins/theme.lua (or copy one from an Omarchy theme) to pick another.

local M = {}

local DEFAULT_COLORSCHEME = "tokyonight-night"

local function theme_path()
  return vim.fn.stdpath("config") .. "/lua/plugins/theme.lua"
end

local function read_file(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local content = f:read("*a")
  f:close()
  return content
end

local function parse_theme(path)
  local chunk = loadfile(path)
  if not chunk then
    return nil
  end
  local ok, spec = pcall(chunk)
  if not ok or type(spec) ~= "table" then
    return nil
  end

  local colorscheme
  local setups = {}

  for _, entry in ipairs(spec) do
    if type(entry) == "table" and type(entry.opts) == "table" then
      local opts = entry.opts
      if type(opts.colorscheme) == "string" then
        colorscheme = opts.colorscheme
      elseif type(entry[1]) == "string" and not entry[1]:find("LazyVim", 1, true) then
        -- Plugin setup options (catppuccin flavour, aether palette, ...).
        local module = entry.name
        if type(module) ~= "string" then
          module = vim.fn.fnamemodify(entry[1], ":t"):gsub("%.nvim$", "")
        end
        table.insert(setups, { module = module, opts = opts })
      end
    end
  end

  return colorscheme, setups
end

local function source_transparency()
  local path = vim.fn.stdpath("config") .. "/plugin/after/transparency.lua"
  if vim.fn.filereadable(path) == 1 then
    pcall(vim.cmd.source, path)
  end
end

function M.apply()
  local path = theme_path()
  local colorscheme, setups

  -- fs_stat follows the Omarchy symlink; nil means missing or dangling.
  if vim.uv.fs_stat(path) ~= nil then
    colorscheme, setups = parse_theme(path)
  end

  for _, setup in ipairs(setups or {}) do
    local ok, mod = pcall(require, setup.module)
    if ok and type(mod) == "table" and type(mod.setup) == "function" then
      pcall(mod.setup, setup.opts)
    end
  end

  colorscheme = colorscheme or DEFAULT_COLORSCHEME
  local ok = pcall(vim.cmd.colorscheme, colorscheme)
  if not ok then
    pcall(vim.cmd.colorscheme, DEFAULT_COLORSCHEME)
  end

  -- Apply the custom transparency highlights after the colorscheme.
  vim.schedule(source_transparency)
end

function M.setup()
  -- Re-apply transparency on any manual :colorscheme change too.
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("user_transparency", { clear = true }),
    callback = function()
      vim.schedule(source_transparency)
    end,
  })

  M.apply()

  -- Poll the theme file so `omarchy theme set` updates the running Neovim.
  -- Polling (instead of fs_event) also works when Omarchy swaps the
  -- `state/omarchy/current` symlink, and on macOS where there is no Omarchy.
  if vim.g.omarchy_theme_hotreload == false then
    return
  end

  local last = read_file(theme_path()) or ""
  local timer = vim.uv.new_timer()
  timer:start(
    1000,
    1000,
    vim.schedule_wrap(function()
      local content = read_file(theme_path())
      if content == nil or content == "" or content == last then
        return
      end
      last = content
      M.apply()
    end)
  )
end

return M

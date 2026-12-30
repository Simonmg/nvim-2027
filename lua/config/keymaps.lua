-- Keymaps. Leader is Space (set in init.lua). Only portable keys are used so
-- the same config works on Linux and macOS terminals.

local map = vim.keymap.set

-- Files and picker (Snacks explorer / picker).
map("n", "<leader>e", function()
  require("snacks").explorer()
end, { desc = "Explorador de archivos" })

map("n", "<leader>ff", function()
  require("snacks").picker.files()
end, { desc = "Buscar archivos" })
map("n", "<leader>fg", function()
  require("snacks").picker.grep()
end, { desc = "Buscar en el proyecto (grep)" })
map("n", "<leader>fb", function()
  require("snacks").picker.buffers()
end, { desc = "Buffers abiertos" })
map("n", "<leader>fh", function()
  require("snacks").picker.help()
end, { desc = "Ayuda" })
map("n", "<leader>fr", function()
  require("snacks").picker.resume()
end, { desc = "Reabrir última búsqueda" })
map("n", "<leader>fR", function()
  require("snacks").picker.recent()
end, { desc = "Archivos recientes" })

-- Telescope (picker alternativo a Snacks).
map("n", "<leader>fP", function()
  require("telescope.builtin").find_files({
    cwd = vim.fn.stdpath("data") .. "/site/pack/deps",
  })
end, { desc = "Buscar archivos de plugins" })

map("n", ";f", function()
  require("telescope.builtin").find_files({
    no_ignore = false,
    hidden = true,
  })
end, { desc = "Archivos del directorio actual (respeta .gitignore)" })

map("n", ";r", function()
  require("telescope.builtin").live_grep({
    additional_args = { "--hidden" },
  })
end, { desc = "Buscar texto en el proyecto en vivo (respeta .gitignore)" })

map("n", "\\\\", function()
  require("telescope.builtin").buffers()
end, { desc = "Buffers abiertos" })

map("n", ";t", function()
  require("telescope.builtin").help_tags()
end, { desc = "Tags de ayuda" })

map("n", ";;", function()
  require("telescope.builtin").resume()
end, { desc = "Reabrir el último picker de Telescope" })

map("n", ";e", function()
  require("telescope.builtin").diagnostics()
end, { desc = "Diagnósticos de los buffers abiertos" })

map("n", ";s", function()
  require("telescope.builtin").treesitter()
end, { desc = "Funciones y variables (Treesitter)" })

map("n", "sf", function()
  local telescope = require("telescope")

  local function telescope_buffer_dir()
    return vim.fn.expand("%:p:h")
  end

  telescope.extensions.file_browser.file_browser({
    path = "%:p:h",
    cwd = telescope_buffer_dir(),
    respect_gitignore = false,
    hidden = true,
    grouped = true,
    previewer = false,
    initial_mode = "normal",
    layout_config = { height = 40 },
  })
end, { desc = "Explorador de archivos en la ruta del buffer actual" })

-- Gitsigns: mostrar/ocultar el blame inline de la línea actual.
map("n", "<leader>gB", function()
  local gitsigns = require("gitsigns")
  gitsigns.toggle_current_line_blame()
end, { desc = "Git: mostrar/ocultar blame inline" })

-- Markdown: alternar la vista renderizada de este buffer.
map("n", "<leader>mp", function()
  local ok, rm = pcall(require, "render-markdown")
  if ok then
    rm.buf_toggle()
  end
end, { desc = "Markdown: mostrar/ocultar render" })

-- Markdown: visor flotante del buffer actual.
map("n", "<leader>mf", function()
  require("config.markdown_viewer").toggle()
end, { desc = "Markdown: visor flotante" })

-- Agentes: estado de los paneles, sesiones de Claude y trabajos en curso.
map("n", "<leader>as", function()
  require("config.agent_status").toggle()
end, { desc = "Agentes: estado y trabajos" })

-- Window navigation (normal mode).
map("n", "<C-h>", "<C-w>h", { desc = "Ventana izquierda" })
map("n", "<C-j>", "<C-w>j", { desc = "Ventana inferior" })
map("n", "<C-k>", "<C-w>k", { desc = "Ventana superior" })
map("n", "<C-l>", "<C-w>l", { desc = "Ventana derecha" })

-- Window navigation from terminal mode (agent panels).
for _, dir in ipairs({ "h", "j", "k", "l" }) do
  map("t", "<C-" .. dir .. ">", "<C-\\><C-n><C-w>" .. dir, { desc = "Navegar entre ventanas" })
end

-- Agent panels: editor 1/2 + two AI agent terminals 1/4 each.
-- Configure which agents to run in lua/config/agents.lua.
map("n", "<leader>aa", function()
  require("config.agent_panels").toggle()
end, { desc = "Alternar paneles de agentes" })
map("t", "<leader>aa", "<C-\\><C-n><Cmd>lua require('config.agent_panels').toggle()<CR>", {
  desc = "Alternar paneles de agentes",
})

-- Buffers.
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Buffer siguiente" })
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Buffer anterior" })
map("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Cerrar buffer" })

-- Keep the selection indented when tabbing in visual mode.
map("v", "<", "<gv")
map("v", ">", ">gv")

-- LSP keymaps only apply to buffers with an attached server.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("user_lsp_keymaps", { clear = true }),
  callback = function(event)
    local buf = event.buf
    local function bmap(lhs, rhs, desc)
      map("n", lhs, rhs, { buffer = buf, desc = desc })
    end

    bmap("gd", vim.lsp.buf.definition, "Ir a definición")
    bmap("gD", vim.lsp.buf.declaration, "Ir a declaración")
    bmap("gr", vim.lsp.buf.references, "Referencias")
    bmap("gI", vim.lsp.buf.implementation, "Implementaciones")
    bmap("K", vim.lsp.buf.hover, "Documentación")
    bmap("<leader>rn", vim.lsp.buf.rename, "Renombrar símbolo")
    bmap("<leader>ca", vim.lsp.buf.code_action, "Acciones de código")
    bmap("<leader>cd", vim.diagnostic.open_float, "Diagnóstico de la línea")
    bmap("<leader>lf", function()
      vim.lsp.buf.format({ async = true })
    end, "Formatear buffer")
    bmap("[d", function()
      vim.diagnostic.jump({ count = -1 })
    end, "Diagnóstico anterior")
    bmap("]d", function()
      vim.diagnostic.jump({ count = 1 })
    end, "Diagnóstico siguiente")
  end,
})

-- Plugin management: mini.deps (part of mini.nvim).
-- Plugins are installed under stdpath('data')/site/pack/deps.
--   :DepsUpdate          update plugins (with confirmation)
--   :DepsUpdate!         update without confirmation
--   :DepsClean           remove plugins no longer listed here
--   :DepsSnapSave        save installed versions

local mini_path = vim.fn.stdpath("data") .. "/site/pack/deps/start/mini.nvim"
if vim.uv.fs_stat(mini_path) == nil then
  vim.fn.mkdir(vim.fn.fnamemodify(mini_path, ":h"), "p")
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/echasnovski/mini.nvim",
    mini_path,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "No se pudo clonar mini.nvim. Comprueba git y la conexión a red.\n", "ErrorMsg" },
    }, true, {})
    vim.cmd("cq")
  end
end
vim.opt.rtp:prepend(mini_path)
require("mini.deps").setup({})

local add, now = MiniDeps.add, MiniDeps.now

--- HSL to hex, so the hsl() highlighter does not have to pull in a colorscheme
--- module for a pure colour-space conversion.
---@param h number hue in degrees
---@param s number saturation 0-100
---@param l number lightness 0-100
---@return string
local function hsl_to_hex(h, s, l)
  h, s, l = h % 360, s / 100, l / 100

  local c = (1 - math.abs(2 * l - 1)) * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = l - c / 2

  local r, g, b
  if h < 60 then
    r, g, b = c, x, 0
  elseif h < 120 then
    r, g, b = x, c, 0
  elseif h < 180 then
    r, g, b = 0, c, x
  elseif h < 240 then
    r, g, b = 0, x, c
  elseif h < 300 then
    r, g, b = x, 0, c
  else
    r, g, b = c, 0, x
  end

  return ("#%02x%02x%02x"):format(
    math.floor((r + m) * 255 + 0.5),
    math.floor((g + m) * 255 + 0.5),
    math.floor((b + m) * 255 + 0.5)
  )
end

-- mini.nvim itself (already on 'runtimepath'; register it for :DepsUpdate).
add("mini.nvim")

now(function()
  -- Bundled mini.nvim modules: icons and small editing helpers. File
  -- explorer and pickers are provided by Snacks below.
  require("mini.icons").setup()
  require("mini.pairs").setup()
  require("mini.ai").setup()
  require("mini.comment").setup()
  require("mini.surround").setup()
  require("mini.hipatterns").setup({
    highlighters = {
      hsl_color = {
        pattern = "hsl%(%d+,? %d+%%?,? %d+%%?%)",
        group = function(_, match)
          --- @type string, string, string
          local nh, ns, nl = match:match("hsl%((%d+),? (%d+)%%?,? (%d+)%%?%)")
          --- @type number?, number?, number?
          local h, s, l = tonumber(nh), tonumber(ns), tonumber(nl)
          if not (h and s and l) then
            return nil
          end
          return MiniHipatterns.compute_hex_color_group(hsl_to_hex(h, s, l), "bg")
        end,
      },
    },
  })
end)

-- Colorschemes for every stock Omarchy theme, plus a fallback for macOS.
-- This also lets the Omarchy theme symlink (lua/plugins/theme.lua) resolve
-- without lazy.nvim. Adding a colorscheme is cheap: it only joins
-- 'runtimepath'; nothing is loaded until :colorscheme.
now(function()
  add("ribru17/bamboo.nvim")
  add({ source = "omacom/aether.nvim", checkout = "v3", name = "aether" })
  add("bjarneo/ethereal.nvim")
  add("bjarneo/hackerman.nvim")
  add("bjarneo/vantablack.nvim")
  add("bjarneo/white.nvim")
  add({ source = "catppuccin/nvim", name = "catppuccin" })
  add("neanias/everforest-nvim")
  add("kepano/flexoki-neovim")
  add("ellisonleao/gruvbox.nvim")
  add("rebelot/kanagawa.nvim")
  add("tahayvr/matteblack.nvim")
  add("loctvl842/monokai-pro.nvim")
  add("EdenEast/nightfox.nvim")
  add({ source = "rose-pine/neovim", name = "rose-pine" })
  add("ficcdaf/ashen.nvim")
  add("folke/tokyonight.nvim")
  add("OldJobobo/miasma.nvim")
  add("OldJobobo/retro-82.nvim")
  add("omacom-io/lumon.nvim")
end)

-- Treesitter: syntax highlighting and parser installation.
-- On Neovim >= 0.12 use the new main branch; it needs the `tree-sitter` CLI,
-- `curl`, `tar` and a C compiler (on macOS: `xcode-select --install` and
-- `brew install tree-sitter-cli`). Older Neovim (0.11) uses the locked master
-- branch so the same config works on Macs with an older Homebrew Neovim.
now(function()
  local parsers = {
    "bash",
    "css",
    "html",
    "javascript",
    "jsdoc",
    "json",
    "lua",
    "markdown",
    "markdown_inline",
    "php",
    "phpdoc",
    "python",
    "query",
    "sql",
    "tsx",
    "typescript",
    "vim",
    "vimdoc",
    "yaml",
  }

  if vim.fn.has("nvim-0.12") == 1 then
    add({
      source = "nvim-treesitter/nvim-treesitter",
      hooks = {
        post_checkout = function()
          vim.cmd("TSUpdate")
        end,
      },
    })

    require("nvim-treesitter").setup({
      install_dir = vim.fn.stdpath("data") .. "/site",
    })
    require("nvim-treesitter").install(parsers)

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(args.match)
        if lang then
          -- Parser may not be installed yet on first run; pcall ignores that.
          pcall(vim.treesitter.start, args.buf, lang)
        end
      end,
    })
  else
    add({
      source = "nvim-treesitter/nvim-treesitter",
      checkout = "master",
      monitor = "main",
      hooks = {
        post_checkout = function()
          vim.cmd("TSUpdate")
        end,
      },
    })

    require("nvim-treesitter.configs").setup({
      ensure_installed = parsers,
      highlight = { enable = true },
      indent = { enable = true },
    })
  end
end)

-- LSP: Mason installs the servers, nvim-lspconfig provides their configs.
now(function()
  add("mason-org/mason.nvim")
  add({
    source = "mason-org/mason-lspconfig.nvim",
    depends = { "neovim/nvim-lspconfig", "mason-org/mason.nvim" },
  })
  add("neovim/nvim-lspconfig")

  -- Servers installed automatically by Mason.
  local mason_servers = {
    "bashls",
    "intelephense", -- PHP (node-based, no system php needed for the LSP)
    "jsonls",
    "lua_ls",
    "pyright",
    "vtsls", -- TypeScript + JavaScript (+ tsx/jsx)
    "yamlls",
  }

  -- Servers enabled in Neovim. `sqls` is deliberately not in the Mason list:
  -- Mason builds it from source with Go, so it is installed separately and
  -- only needs to be on PATH (see README).
  local enabled_servers = vim.list_extend({ "sqls" }, mason_servers)

  require("mason").setup()
  require("mason-lspconfig").setup({
    ensure_installed = mason_servers,
    -- Enable explicitly below, so servers installed outside Mason (sqls)
    -- work the same and unrelated Mason packages are not auto-started.
    automatic_enable = false,
  })

  -- Make lua_ls aware of Neovim's global `vim`.
  vim.lsp.config("lua_ls", {
    settings = {
      Lua = {
        diagnostics = { globals = { "vim" } },
        telemetry = { enable = false },
        workspace = { checkThirdParty = false },
      },
    },
  })

  -- sqls: without config.yml it still attaches in single-file mode. Allow
  -- plain project folders (git repos) to be used as root so it starts there.
  vim.lsp.config("sqls", {
    root_markers = { "config.yml", ".git", ".sqls.json" },
  })

  vim.lsp.enable(enabled_servers)
end)

-- Markdown reader: renders markdown inside Neovim (headings, lists, tables,
-- code blocks, checkboxes, links) using treesitter + mini.icons.
--   :RenderMarkdown toggle          mostrar/ocultar render (global)
--   :RenderMarkdown buf_toggle      mostrar/ocultar render en este buffer
--   :RenderMarkdown preview         vista renderizada al lado
now(function()
  add("MeanderingProgrammer/render-markdown.nvim")
  require("render-markdown").setup({})
end)

-- Git: blame y abrir archivos/carpetas en el repositorio.
now(function()
  add("dinhhuy258/git.nvim")
  require("git").setup({
    keymaps = {
      blame = "<Leader>gb",
      browse = "<Leader>go",
    },
  })
end)

-- Gitsigns: signos de cambios en el gutter y blame inline de la línea actual
-- (autor, fecha relativa y resumen del commit, al estilo GitLens).
now(function()
  add("lewis6991/gitsigns.nvim")
  require("gitsigns").setup({
    current_line_blame = true,
    current_line_blame_opts = {
      virt_text = true,
      virt_text_pos = "eol",
      delay = 300,
      ignore_whitespace = false,
    },
    current_line_blame_formatter = "   <author>, <author_time:%R> - <summary>",
  })
end)

-- Telescope: pickers y extensión de explorador de archivos.
now(function()
  local function build_fzf_native(args)
    local result = vim.system({ "make" }, { cwd = args.path, text = true }):wait()
    if result.code ~= 0 then
      vim.notify(
        "telescope-fzf-native: make falló\n" .. (result.stderr or ""),
        vim.log.levels.ERROR
      )
    end
  end

  add({
    source = "nvim-telescope/telescope.nvim",
    depends = {
      "nvim-lua/plenary.nvim",
      {
        source = "nvim-telescope/telescope-fzf-native.nvim",
        hooks = {
          post_install = build_fzf_native,
          post_checkout = build_fzf_native,
        },
      },
      "nvim-telescope/telescope-file-browser.nvim",
    },
  })

  local telescope = require("telescope")
  local actions = require("telescope.actions")
  local fb_actions = require("telescope").extensions.file_browser.actions

  local opts = {
    defaults = vim.tbl_deep_extend("force", {}, {
      wrap_results = true,
      layout_strategy = "horizontal",
      layout_config = { prompt_position = "top" },
      sorting_strategy = "ascending",
      winblend = 0,
      mappings = {
        n = {},
      },
    }),
    pickers = {
      diagnostics = {
        theme = "ivy",
        initial_mode = "normal",
        layout_config = {
          preview_cutoff = 9999,
        },
      },
    },
    extensions = {
      file_browser = {
        theme = "dropdown",
        -- disables netrw and use telescope-file-browser in its place
        hijack_netrw = true,
        mappings = {
          -- your custom insert mode mappings
          ["n"] = {
            -- your custom normal mode mappings
            ["N"] = fb_actions.create,
            ["h"] = fb_actions.goto_parent_dir,
            ["/"] = function()
              vim.cmd("startinsert")
            end,
            ["<C-u>"] = function(prompt_bufnr)
              for _ = 1, 10 do
                actions.move_selection_previous(prompt_bufnr)
              end
            end,
            ["<C-d>"] = function(prompt_bufnr)
              for _ = 1, 10 do
                actions.move_selection_next(prompt_bufnr)
              end
            end,
            ["<PageUp>"] = actions.preview_scrolling_up,
            ["<PageDown>"] = actions.preview_scrolling_down,
          },
        },
      },
    },
  }

  telescope.setup(opts)
  telescope.load_extension("fzf")
  telescope.load_extension("file_browser")
end)

-- Snacks: dashboard, picker (búsquedas), explorer (archivos), notificaciones
-- e input. Sustituye a LazyVim para la pantalla de inicio y usa mini.deps.
now(function()
  add("folke/snacks.nvim")
  require("snacks").setup({
    dashboard = {
      enabled = true,
      preset = {
        pick = function(cmd, opts)
          return require("snacks").picker.pick(cmd, opts)
        end,
        header = [[
      ..-+-...                                                   ...-=:...    
      *%*:#@*.                                                  ..%%+=@%:..   
   .-#-.....%%#....                                         ....%%*.....**..  
 .:#*........:%@@:.. ....                            ........+@%*........=#-..
.-#####%%#############%%%%@%+:......       ......=%@%%%%%########%##########+ 
.:#%###%+................:-=*%%%%#-........-#%%%%*=-:................+######+.
 ..-%#%. .......................*%%%%%%%%%%%%*.........................%%#+.. 
   .:%%..........................:%%%%##%%%%-..........................%%=..  
    .%%...........................%%.  ...%%...........................%%..   
    .+%:..........................%*..   .+%:..........................%#.    
    ..#*.........................=%...    .%+.........................=%..    
      =%:.......................:%*        +%:........................%*.     
      .#%.......................%%.       ..%%.......................#%..     
       .#%.....................#%..        ..%%.....................#%.       
        .=%#-................+%%...        ...%%*.................*%*..       
         ..:#%%##+-:::::-+#%%%:.              .:#%%#=-::::::=*#%%#=....       
            ....::-=++++=-:.....               ....:-=****+--:.....           

 ]],
        -- stylua: ignore
        ---@type snacks.dashboard.Item[]
        keys = {
          { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
          { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
          { icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
          { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
          { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
          { icon = "󰚰 ", key = "u", desc = "Update Plugins", action = ":DepsUpdate" },
          { icon = "󰘳 ", key = ":", desc = "All Commands", action = ":Telescope commands" },
          { icon = " ", key = "q", desc = "Quit", action = ":qa" },
        },
      },
      sections = {
        { section = "header" },
        { section = "keys", gap = 1, padding = 1 },
      },
    },
    picker = { enabled = true },
    explorer = { enabled = true },
    notifier = { enabled = true },
    input = { enabled = true },
    quickfile = { enabled = true },
  })
end)

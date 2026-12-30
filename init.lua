-- Minimal Neovim config managed with mini.deps.
-- Works on Linux (including Omarchy theme switching) and macOS.
-- Requires Neovim >= 0.11.3; uses nvim-treesitter main on >= 0.12 and
-- master on 0.11.

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.plugins")
require("config.keymaps")
require("config.agent_panels").setup()
require("config.agent_status").setup()
require("config.markdown_viewer").setup()
require("config.theme").setup()

-- Clipboard over tmux / SSH / herdr and the Omarchy Wayland clipboard.
-- It is a no-op outside those environments (e.g. local macOS).
require("config.remote_clipboard").setup()

local opt = vim.opt

opt.number = true
opt.relativenumber = false
opt.mouse = "a"

-- On macOS use the system clipboard directly (pbcopy/pbpaste). On Linux,
-- local Wayland uses remote_clipboard's provider only under tmux/SSH/herdr;
-- avoid enabling a clipboard provider that may not exist.
if vim.fn.has("mac") == 1 then
  opt.clipboard = "unnamedplus"
end

opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.smartindent = true
opt.wrap = false

opt.undofile = true
opt.swapfile = false
opt.updatetime = 250

opt.ignorecase = true
opt.smartcase = true
opt.signcolumn = "yes"
opt.scrolloff = 4

opt.splitright = true
opt.splitbelow = true
opt.termguicolors = true
opt.backspace = "indent,eol,start"
opt.timeoutlen = 300

-- Keep LazyVim-era user preferences.
vim.g.autoformat = false

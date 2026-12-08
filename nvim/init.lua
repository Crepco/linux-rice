-- Neovim config · Shizuku
-- lua/config/  → options, keymaps, autocmds, plugin manager
-- lua/plugins/ → one file per area (editor, lsp, ui, …)
-- colors/      → shizuku colorscheme (matches the Quickshell theme)

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.lazy")

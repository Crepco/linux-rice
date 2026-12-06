local o = vim.opt

-- ui
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.termguicolors = true
o.showmode = false            -- statusline shows it
o.laststatus = 3              -- one global statusline
o.cmdheight = 1
o.scrolloff = 8
o.sidescrolloff = 8
o.wrap = false
o.linebreak = true
o.pumheight = 12
o.winborder = "rounded"       -- floating windows (hover, signature, …)
o.fillchars = { eob = " ", fold = " ", foldopen = "", foldsep = " ", foldclose = "" }
o.list = true
o.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.smoothscroll = true

-- editing
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = 4
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"        -- live preview of :s
o.virtualedit = "block"
o.clipboard = "unnamedplus"   -- share with the Wayland clipboard (wl-copy)
o.mouse = "a"

-- files
o.undofile = true
o.swapfile = false
o.updatetime = 250
o.timeoutlen = 400
o.confirm = true

-- folds via treesitter, all open by default
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldlevel = 99
o.foldtext = ""

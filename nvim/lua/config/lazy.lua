-- bootstrap lazy.nvim
local path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(path) then
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
        "https://github.com/folke/lazy.nvim.git", path })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({ { "Failed to clone lazy.nvim:\n", "ErrorMsg" }, { out } }, true, {})
        return
    end
end
vim.opt.rtp:prepend(path)

require("lazy").setup({
    spec = { { import = "plugins" } },
    install = { colorscheme = { "shizuku" } },
    checker = { enabled = true, notify = false },   -- check for updates quietly
    change_detection = { notify = false },
    rocks = { enabled = false },                     -- no plugin here needs luarocks
    ui = { border = "rounded" },
    performance = {
        rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin", "netrwPlugin" } },
    },
})

vim.cmd.colorscheme("shizuku")

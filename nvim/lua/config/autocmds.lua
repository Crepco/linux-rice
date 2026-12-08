local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("shizuku", { clear = true })

-- flash yanked text
au("TextYankPost", {
    group = group,
    callback = function() vim.hl.on_yank({ timeout = 180 }) end,
})

-- reopen files at the last cursor position
au("BufReadPost", {
    group = group,
    callback = function(ev)
        local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
        if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
        end
    end,
})

-- equalise splits when the window is resized
au("VimResized", { group = group, command = "tabdo wincmd =" })

-- close helper windows with q
au("FileType", {
    group = group,
    pattern = { "help", "qf", "checkhealth", "man", "lspinfo" },
    callback = function(ev)
        vim.bo[ev.buf].buflisted = false
        vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true })
    end,
})

-- 2-space indent for web/config languages
au("FileType", {
    group = group,
    pattern = { "lua", "javascript", "typescript", "javascriptreact", "typescriptreact", "json", "yaml", "html", "css", "qml", "nix" },
    callback = function() vim.opt_local.shiftwidth = 2; vim.opt_local.tabstop = 2; vim.opt_local.softtabstop = 2 end,
})

-- diagnostics look
vim.diagnostic.config({
    severity_sort = true,
    underline = true,
    update_in_insert = false,
    virtual_text = { spacing = 2, prefix = "●" },
    float = { border = "rounded", source = "if_many" },
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = "",
            [vim.diagnostic.severity.WARN] = "",
            [vim.diagnostic.severity.INFO] = "",
            [vim.diagnostic.severity.HINT] = "󰌵",
        },
    },
})

-- wallpaper changed → quickshell sends SIGUSR1; reload the colours (and lualine's)
au("Signal", {
    group = group,
    pattern = "SIGUSR1",
    callback = function()
        vim.schedule(function()
            vim.cmd.colorscheme("shizuku")
            if package.loaded["lualine"] then pcall(vim.cmd, "Lazy reload lualine.nvim") end
        end)
    end,
})

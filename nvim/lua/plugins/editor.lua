-- Syntax, file explorer, motions, pairs/surround
return {
  {
    -- `main` branch: needs the tree-sitter CLI (pacman -S tree-sitter-cli)
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install({
        "bash", "c", "cpp", "css", "diff", "html", "javascript", "json", "lua", "luadoc",
        "markdown", "markdown_inline", "python", "qmljs", "query", "regex", "rust",
        "toml", "tsx", "typescript", "vim", "vimdoc", "yaml", "hyprlang",
      })
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          if pcall(vim.treesitter.start, ev.buf) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },

  {
    "stevearc/oil.nvim",
    lazy = false,
    opts = {
      default_file_explorer = true,
      view_options = { show_hidden = true },
      float = { padding = 4, max_width = 90, border = "rounded" },
      keymaps = { ["q"] = "actions.close", ["<BS>"] = "actions.parent" },
    },
    keys = {
      { "-", "<cmd>Oil<cr>", desc = "Open parent directory" },
      { "<leader>e", function() require("oil").toggle_float() end, desc = "File explorer (float)" },
    },
  },

  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = { modes = { search = { enabled = false } } },
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
      { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash treesitter" },
    },
  },

  { "nvim-mini/mini.pairs", event = "InsertEnter", opts = {} },
  { "nvim-mini/mini.surround", event = "VeryLazy", opts = {} },   -- sa / sd / sr
  { "nvim-mini/mini.ai", event = "VeryLazy", opts = {} },         -- better a/i textobjects

  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = { signs = false },
    keys = { { "<leader>ft", function() Snacks.picker.todo_comments() end, desc = "Todos" } },
  },
}

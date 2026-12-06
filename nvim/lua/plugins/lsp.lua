-- Language servers (mason), completion (blink.cmp), formatting (conform)
return {
  {
    "mason-org/mason.nvim",
    cmd = "Mason",
    build = ":MasonUpdate",
    opts = { ui = { border = "rounded" } },
    config = function(_, opts)
      require("mason").setup(opts)
      -- formatters/linters that aren't LSPs
      local tools = { "stylua", "shfmt", "prettierd", "ruff" }
      local reg = require("mason-registry")
      reg.refresh(function()
        for _, name in ipairs(tools) do
          local ok, pkg = pcall(reg.get_package, name)
          if ok and not pkg:is_installed() then pkg:install() end
        end
      end)
    end,
  },

  {
    "mason-org/mason-lspconfig.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" },
    opts = {
      ensure_installed = { "lua_ls", "basedpyright", "ts_ls", "bashls", "clangd", "jsonls", "cssls", "html", "rust_analyzer" },
      automatic_enable = { exclude = { "stylua" } },   -- stylua is a formatter here (conform)
    },
    config = function(_, opts)
      vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
      vim.lsp.config("lua_ls", {
        settings = { Lua = { hint = { enable = true }, workspace = { checkThirdParty = false } } },
      })
      require("mason-lspconfig").setup(opts)

      -- QML (Quickshell): qmlls ships with qt6-declarative
      if vim.fn.executable("/usr/lib/qt6/bin/qmlls") == 1 then
        vim.lsp.config("qmlls", { cmd = { "/usr/lib/qt6/bin/qmlls", "-E" } })
        vim.lsp.enable("qmlls")
      end

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local function m(l, f, d) vim.keymap.set("n", l, f, { buffer = ev.buf, desc = d }) end
          m("gd", function() Snacks.picker.lsp_definitions() end, "Goto definition")
          m("gr", function() Snacks.picker.lsp_references() end, "References")
          m("gI", function() Snacks.picker.lsp_implementations() end, "Implementations")
          m("gy", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
          m("<leader>ca", vim.lsp.buf.code_action, "Code action")
          m("<leader>cr", vim.lsp.buf.rename, "Rename")
          m("<leader>uh", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
          end, "Toggle inlay hints")
        end,
      })
    end,
  },

  -- Neovim Lua API completion for this config
  { "folke/lazydev.nvim", ft = "lua", opts = { library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } }, "snacks.nvim" } } },

  {
    "saghen/blink.cmp",
    version = "1.*",
    event = { "InsertEnter", "CmdlineEnter" },
    opts = {
      keymap = { preset = "default", ["<Tab>"] = { "select_and_accept", "snippet_forward", "fallback" } },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        menu = { border = "rounded", draw = { treesitter = { "lsp" }, columns = { { "kind_icon" }, { "label", "label_description", gap = 1 } } } },
        documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
        ghost_text = { enabled = true },
      },
      signature = { enabled = true, window = { border = "rounded" } },
      sources = {
        default = { "lazydev", "lsp", "path", "snippets", "buffer" },
        providers = { lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 } },
      },
    },
  },

  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    keys = { { "<leader>cf", function() require("conform").format({ async = true }) end, desc = "Format" } },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        python = { "ruff_format" },
        sh = { "shfmt" }, bash = { "shfmt" },
        javascript = { "prettierd" }, typescript = { "prettierd" },
        javascriptreact = { "prettierd" }, typescriptreact = { "prettierd" },
        json = { "prettierd" }, css = { "prettierd" }, html = { "prettierd" },
        markdown = { "prettierd" }, yaml = { "prettierd" },
      },
      default_format_opts = { lsp_format = "fallback" },
      -- format on save; toggle with :let g:noformat = 1
      format_on_save = function(buf)
        if vim.g.noformat or vim.b[buf].noformat then return end
        return { timeout_ms = 1000 }
      end,
    },
  },
}

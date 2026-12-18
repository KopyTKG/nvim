return {
  "stevearc/conform.nvim",
  event = { "BufWritePre" },
  cmd = { "ConformInfo" },
  -- This will provide type hinting with LuaLS
  ---@module "conform"
  ---@type conform.setupOpts
  opts = {
    -- Define your formatters
    formatters_by_ft = {
      lua = { "stylua" },
      javascript = { "prettier", "prettierd", stop_after_first = true },
      typescript = { "prettier", "prettierd", stop_after_first = true },
      typescriptreact = { "prettier", "prettierd", stop_after_first = true },
      javascriptreact = { "prettier", "prettierd", stop_after_first = true },
      json = { "prettier", "prettierd", stop_after_first = true },
      css = { "prettier", "prettierd", stop_after_first = true },
      scss = { "prettier", "prettierd", stop_after_first = true },
      html = { "prettier", "prettierd", stop_after_first = true },
      yaml = { "prettier", "prettierd", stop_after_first = true },
      sh = { "shfmt" },
      go = { "goimports" },
      markdown = { "prettier", "prettierd", stop_after_first = true },
      python = { "black", stop_after_first = true },
      svelte = { "prettier", "prettierd", stop_after_first = true },
      cs = { "csharpier", lsp_format = "fallback" },
      tex = { "latexindent" },
      graphql = { "prettier", "prettierd", stop_after_first = true },
      zig = { "zigfmt" },
      odin = { "odinfmt" },
      kotlin = { "ktlint" },
    },
    default_format_opts = {
      lsp_format = "never",
    },
    -- ktlint is a JVM tool: ~1s+ per run just to start, far past the 500ms
    -- sync budget. Kotlin is therefore formatted asynchronously after the
    -- write (conform saves the buffer again once the result is applied);
    -- everything else stays synchronous on save.
    format_on_save = function(bufnr)
      if vim.bo[bufnr].filetype == "kotlin" then return nil end
      return { timeout_ms = 500 }
    end,
    format_after_save = function(bufnr)
      if vim.bo[bufnr].filetype ~= "kotlin" then return nil end
      return {}
    end,
    notify_on_error = false,
    formatters = {
      shfmt = {
        append_args = { "-i", "2" },
      },
      prettier = {
        prepend_args = function(self, ctx)
          local args = {
            "--config",
            vim.fn.expand "~/.config/nvim/formatter/.prettierrc",
            "--config-precedence",
            "cli-override",
          }

          -- Only load svelte plugin for actual Svelte files
          if vim.bo[ctx.buf].filetype == "svelte" then
            table.insert(args, "--plugin")
            table.insert(args, "prettier-plugin-svelte")
          end

          return args
        end,
      },
      stylua = {
        prepend_args = function()
          return {
            "--config-path",
            vim.fn.expand "~/.config/nvim/formatter/stylua.toml",
          }
        end,
      },
    },
  },
  init = function()
    vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
  end,
}

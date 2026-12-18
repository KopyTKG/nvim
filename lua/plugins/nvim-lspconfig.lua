return {
  "hrsh7th/nvim-cmp",
  "hrsh7th/cmp-nvim-lsp",
  {
    "neovim/nvim-lspconfig",
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      local cmp_nvim_lsp = require "cmp_nvim_lsp"
      local capabilities = cmp_nvim_lsp.default_capabilities()
      local languages = require "config.languages"

      -- Configure global defaults for all LSP servers
      vim.lsp.config("*", {
        capabilities = capabilities,
        root_markers = { ".git" },
      })

      -- Custom server configs (applied before enable)
      vim.lsp.config("ts_ls", {
        filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
      })

      vim.lsp.config("eslint", {
        filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
        root_markers = {
          "eslint.config.js", "eslint.config.mjs", "eslint.config.cjs", "eslint.config.ts",
          ".eslintrc", ".eslintrc.js", ".eslintrc.cjs", ".eslintrc.json", ".eslintrc.yml", ".eslintrc.yaml",
        },
      })

      vim.lsp.config("pyright", {
        settings = {
          python = {
            analysis = {
              autoSearchPaths = true,
              useLibraryCodeForTypes = true,
              diagnosticMode = "workspace",
            },
          },
        },
      })

      vim.lsp.config("svelte", {
        filetypes = { "svelte" },
        root_markers = { "svelte.config.js", "svelte.config.cjs", "package.json" },
        settings = {
          svelte = {
            plugin = {
              typescript = { enable = false },
              css = { enable = true, diagnostics = { enable = true } },
              html = { enable = true, completions = { enable = true, emmet = false } },
              svelte = {
                compilerWarnings = {
                  ["a11y-accesskey"] = "ignore",
                  ["a11y-invalid-attribute"] = "ignore",
                },
                defaultScriptLanguage = "ts",
              },
            },
          },
        },
        flags = { debounce_text_changes = 500 },
      })

      vim.lsp.config("graphql", {
        filetypes = { "graphql", "typescriptreact", "javascriptreact", "svelte" },
      })

      -- Kotlin / KMP. Root on settings.gradle(.kts) first, so opening a file in
      -- a submodule (shared/, composeApp/, androidApp/ ...) still attaches to
      -- the whole Gradle build and sees commonMain/androidMain/iosMain source
      -- sets. A lone build.gradle(.kts) / pom.xml is the fallback for
      -- single-module projects.
      --
      -- Kotlin CLI (Amper: project.yaml + module.yaml) projects: kotlin-lsp
      -- can't read those, so it would see no libraries at all. bin/kotlin-workspace
      -- turns the CLI's recorded classpaths into the workspace.json the server
      -- does import; it runs before every server start (it takes ~0.1s), so
      -- the file follows the last `kotlin build`. :KotlinWorkspace redoes it
      -- and restarts the server, after a build that changed dependencies.
      local kotlin_workspace = vim.fn.stdpath "config" .. "/bin/kotlin-workspace"
      local function gen_kotlin_workspace(root)
        if not root or vim.fn.filereadable(root .. "/project.yaml") == 0 then return false end
        local r = vim.system({ kotlin_workspace, root }, { text = true }):wait()
        if r.code ~= 0 then
          vim.notify(vim.trim(r.stderr ~= "" and r.stderr or r.stdout), vim.log.levels.WARN)
        end
        return r.code == 0
      end

      vim.lsp.config("kotlin_lsp", {
        root_markers = {
          { "settings.gradle.kts", "settings.gradle", "project.yaml" },
          { "build.gradle.kts", "build.gradle", "pom.xml", "workspace.json" },
          ".git",
        },
        before_init = function(_, config)
          gen_kotlin_workspace(config.root_dir)
        end,
      })

      vim.api.nvim_create_user_command("KotlinWorkspace", function()
        local clients = vim.lsp.get_clients { name = "kotlin_lsp" }
        local root = clients[1] and clients[1].root_dir or vim.fs.root(0, "project.yaml")
        if not gen_kotlin_workspace(root) then
          vim.notify("KotlinWorkspace: not a Kotlin CLI project (no project.yaml)", vim.log.levels.WARN)
          return
        end
        vim.cmd "lsp restart kotlin_lsp"
      end, { desc = "Regenerate workspace.json for a Kotlin CLI project and restart kotlin-lsp" })

      -- Enable all servers from the central config
      for _, server in ipairs(languages.lsp_servers) do
        vim.lsp.enable(server)
      end

      -- Handle Svelte LSP attach with autocommand
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local client = vim.lsp.get_client_by_id(ev.data.client_id)
          if client and client.name == "svelte" then
            -- Aggressively disable problematic features for Svelte
            client.server_capabilities.semanticTokensProvider = nil
            client.server_capabilities.documentFormattingProvider = false
            client.server_capabilities.documentRangeFormattingProvider = false
            client.server_capabilities.documentHighlightProvider = false
            client.server_capabilities.codeLensProvider = nil
          end
        end,
      })
    end,
  },
}

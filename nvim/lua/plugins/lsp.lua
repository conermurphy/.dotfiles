return {
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      'williamboman/mason.nvim',
      'williamboman/mason-lspconfig.nvim',
      { 'j-hui/fidget.nvim', opts = {} },
    },
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('UserLspConfig', { clear = true }),
        callback = function(event)
          local fzf = require('fzf-lua')
          local map = function(keys, func, desc)
            vim.keymap.set(
              'n',
              keys,
              func,
              { buffer = event.buf, desc = 'LSP: ' .. desc }
            )
          end

          -- Jump to the definition of the word under your cursor.
          --  This is where a variable was first declared, or where a function is defined, etc.
          --  To jump back, press <C-T>.
          map('gd', fzf.lsp_definitions, '[G]oto [D]efinition')

          -- Find references for the word under your cursor.
          map('gr', fzf.lsp_references, '[G]oto [R]eferences')

          -- Jump to the implementation of the word under your cursor.
          --  Useful when your language has ways of declaring types without an actual implementation.
          map('gI', fzf.lsp_implementations, '[G]oto [I]mplementation')

          -- Jump to the type of the word under your cursor.
          --  Useful when you're not sure what type a variable is and you want to see
          --  the definition of its *type*, not where it was *defined*.
          map('<leader>D', fzf.lsp_typedefs, 'Type [D]efinition')

          -- Opens a popup that displays documentation about the word under your cursor
          --  See `:help K` for why this keymap
          map('K', vim.lsp.buf.hover, 'Hover Documentation')

          -- WARN: This is not Goto Definition, this is Goto Declaration.
          --  For example, in C this would take you to the header
          map('gD', fzf.lsp_declarations, '[G]oto [D]eclaration')

          -- TypeScript specific keymaps
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client.name == 'tsc' then
            local source_action = function(kind)
              return function()
                vim.lsp.buf.code_action({
                  context = { only = { kind }, diagnostics = {} },
                  apply = true,
                })
              end
            end

            map(
              '<leader>lo',
              source_action('source.organizeImports'),
              'Organise Imports'
            )

            map(
              '<leader>li',
              source_action('source.removeUnusedImports'),
              'Remove Unused Imports'
            )

            map('<leader>lr', function()
              -- Newer Neovim versions replace :LspRestart with the built-in :lsp
              local has_lsp_cmd = vim.fn.exists(':lsp') == 2
              vim.cmd(has_lsp_cmd and 'lsp restart tsc' or 'LspRestart tsc')
            end, 'Restart LSP server')
          end
        end,
      })

      local capabilities = vim.tbl_deep_extend(
        'force',
        vim.lsp.protocol.make_client_capabilities(),
        require('cmp_nvim_lsp').default_capabilities()
      )

      local servers = {
        lua_ls = {
          settings = {
            Lua = {
              runtime = { version = 'LuaJIT' },
              workspace = {
                checkThirdParty = false,
                library = {
                  '${3rd}/luv/library',
                  unpack(vim.api.nvim_get_runtime_file('', true)),
                },
              },
            },
          },
        },

        -- Astro
        astro = {},

        -- TailwindCSS
        tailwindcss = {},

        -- TypeScript (native server, requires TS 7+)
        tsc = {},
      }

      vim.lsp.config('*', { capabilities = capabilities })
      for name, config in pairs(servers) do
        vim.lsp.config(name, config)
      end

      require('mason').setup()

      local ensure_installed = vim.tbl_keys(servers)

      require('mason-lspconfig').setup({
        ensure_installed = ensure_installed,
        automatic_installation = false,
      })
    end,
  },
}

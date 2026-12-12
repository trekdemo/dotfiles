return { -- LSP Configuration & Plugins
  'neovim/nvim-lspconfig',
  dependencies = {
    {
      'kosayoda/nvim-lightbulb',
      opts = {
        autocmd = { enabled = true },
        sign = { enabled = false },
        virtual_text = { enabled = true },
      }
    },
    { 'j-hui/fidget.nvim', opts = {} },
  },
  opts = {
    capabilities = {
      workspace = {
        fileOperations = {
          didRename = true,
          willRename = true,
        },
      },
    },
  },
  config = function(_, opts)
    vim.lsp.config('*', opts)

    vim.api.nvim_create_autocmd('LspAttach', {
      group = vim.api.nvim_create_augroup('user-lsp-attach', { clear = true }),
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)

        -- When you move your cursor, the highlights will be cleared (the second autocommand).
        if client and client.server_capabilities.documentHighlightProvider then
          vim.api.nvim_create_autocmd({ 'CursorHold' }, {
            buffer = args.buf,
            callback = vim.lsp.buf.document_highlight,
          })

          vim.api.nvim_create_autocmd({ 'CursorMoved' }, {
            buffer = args.buf,
            callback = vim.lsp.buf.clear_references,
          })
        end

        -- Enable inlay hints
        if client and client.server_capabilities.inlayHintProvider then
          vim.lsp.inlay_hint.enable(true)
        end

        -- Enable code lenses
        if client and client.server_capabilities.codeLensProvider then
          vim.lsp.codelens.enable(true, { bufnr = args.buf })
        end
        vim.keymap.set({ 'n', 'v' }, 'grl', vim.lsp.codelens.run, { desc = 'vim.lsp.codelens.run()' })
      end,
    })

    -- The servers are installed by mise (~/.config/mise/config.toml, and
    -- TOOLS in install.sh on Linux).
    vim.lsp.enable 'marksman'
    vim.lsp.enable 'dockerls'
    vim.lsp.enable 'html'
    vim.lsp.enable 'vtsls'
    vim.lsp.enable 'jsonls'
    vim.lsp.enable 'yamlls'
    vim.lsp.enable 'tailwindcss'
    vim.lsp.enable 'bashls'
    vim.lsp.enable 'lua_ls'
    vim.lsp.enable 'herb_ls'
    vim.lsp.enable 'pyright'
    -- gopls and ruby-lsp need their language's toolchain, which machines without
    -- the go or ruby module may not have.
    local runtime = require 'custom.runtime'
    if runtime.available('go', { 'version' }) then
      vim.lsp.enable 'gopls'
    end
    if runtime.available('ruby', { '-v' }) then
      -- Do this to debug https://lsp-devtools.readthedocs.io/en/latest/lsp-devtools/guide/getting-started.html
      -- vim.lsp.config('ruby_lsp', { cmd = { 'lsp-devtools', 'agent', '--', 'ruby-lsp' } })
      vim.lsp.enable 'ruby_lsp' -- the ruby-lsp-rails and ruby-lsp-rspec add-ons come from each project's bundle
    end
  end,
}

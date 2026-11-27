return {
  { 'jlcrochet/vim-crystal', event = 'VeryLazy' },
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    build = ':TSUpdate',
    lazy = false,
    config = function()
      -- Parsers for the languages configured in lua/custom/lsp.lua (crystal has none on main).
      -- Installing requires the tree-sitter CLI and a C compiler; this is a no-op for already installed parsers.
      require('nvim-treesitter').install {
        'bash',
        'eex',
        'elixir',
        'go',
        'gomod',
        'hcl',
        'heex',
        'html',
        'java',
        'javascript',
        'json',
        'python',
        'ruby',
        'rust',
        'terraform',
        'tsx',
        'typescript',
        'yaml',
        'zig',
      }

      -- nvim-treesitter main no longer starts highlighting itself
      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('custom_treesitter_start', { clear = true }),
        callback = function(ev)
          pcall(vim.treesitter.start, ev.buf)
        end,
      })
    end,
  },
}

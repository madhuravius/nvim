return {
  {
    'ai',
    virtual = true,
    main = 'ai',
    dependencies = { 'folke/snacks.nvim' },
    cmd = { 'Ai', 'AiToggle', 'AiProfile' },
    keys = {
      { '<leader>a', '<cmd>AiToggle<cr>', desc = 'AI sidebar' },
      { '<leader>a', ':Ai ', mode = 'x', desc = 'Ask AI about selection' },
    },
    init = function()
      -- :ai -> :Ai
      vim.cmd [[cnoreabbrev <expr> ai (getcmdtype() == ':' && getcmdline() =~# '^\(''<,''>\)\?ai$') ? 'Ai' : 'ai']]
    end,
    opts = {},
  },
}

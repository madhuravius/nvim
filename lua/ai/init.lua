-- :Ai [question], :'<,'>Ai [question], :AiToggle
local M = {}

---@class ai.Opts
---@field cmd string executable to run in the sidebar
---@field width number sidebar width as a fraction of the screen (0-1)
M.opts = {
  cmd = 'ai',
  width = 0.4,
}

---@type snacks.win?
local term

local function width()
  return math.floor(vim.o.columns * M.opts.width)
end

---@param prompt? string
function M.ask(prompt)
  if vim.fn.executable(M.opts.cmd) ~= 1 then
    vim.notify(('ai: `%s` not found on PATH'):format(M.opts.cmd), vim.log.levels.ERROR)
    return
  end
  if term then
    term:close()
  end
  local cmd = { M.opts.cmd }
  if prompt and prompt ~= '' then
    table.insert(cmd, prompt)
  end
  local w = width()
  term = Snacks.terminal.open(cmd, {
    cwd = vim.fn.getcwd(),
    env = { COLUMNS = tostring(w) },
    auto_close = false,
    win = {
      position = 'right',
      width = w,
      stack = false,
      wo = {
        winbar = ' ai: ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'),
        winhighlight = '', -- use the colorscheme's Normal
      },
      keys = {
        open_render = { 'gx', M.open_render, desc = 'Open the answer render' },
      },
    },
  })
end

-- the render link wraps in the sidebar, so rejoin lines before matching
function M.open_render()
  if not (term and term:buf_valid()) then
    return
  end
  local text = table.concat(vim.api.nvim_buf_get_lines(term.buf, 0, -1, false), '')
  local url
  for u in text:gmatch 'render:%s*(file://.-%.html)' do
    url = u:gsub('%s', '') -- keep the last (newest) link; URLs have no literal spaces
  end
  if url then
    vim.ui.open(url)
  else
    vim.notify('No render link in the ai sidebar yet', vim.log.levels.WARN)
  end
end

function M.toggle()
  if term and term:buf_valid() then
    term:toggle()
  else
    M.ask()
  end
end

---@param opts? ai.Opts
function M.setup(opts)
  M.opts = vim.tbl_deep_extend('force', M.opts, opts or {})

  vim.api.nvim_create_user_command('Ai', function(o)
    local prompt = o.args
    if o.range > 0 then
      local file = vim.fn.expand '%:.'
      if file ~= '' then
        prompt = ('%s:%d-%d %s'):format(file, o.line1, o.line2, prompt)
      end
    end
    M.ask(prompt)
  end, { nargs = '*', range = true, desc = 'Ask ai in a right sidebar' })

  vim.api.nvim_create_user_command('AiToggle', M.toggle, { desc = 'Show/hide the ai sidebar' })
end

return M

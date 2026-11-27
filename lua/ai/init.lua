-- :Ai [question], :'<,'>Ai [question], :AiToggle, :AiProfile [name]
local M = {}

---@class ai.Opts
---@field cmd string executable to run in the sidebar
---@field width number sidebar width as a fraction of the screen (0-1)
---@field op_vault string
---@field op_item string 1Password item whose ENV_VAR-named fields are passed to `cmd`
---@field profile? string MRAI_PROFILE
M.opts = {
  cmd = 'ai',
  width = 0.4,
  op_vault = 'Private',
  op_item = 'AI',
}

---@type snacks.win?
local term

---@type table<string, string>?
local secrets

---@param cb fun(env: table<string, string>)
local function load_secrets(cb)
  if secrets or vim.fn.executable 'op' == 0 then
    return cb(secrets or {})
  end
  local cmd = { 'op', 'item', 'get', M.opts.op_item, '--vault', M.opts.op_vault, '--format', 'json', '--reveal' }
  vim.system(
    cmd,
    { text = true },
    vim.schedule_wrap(function(r)
      if r.code ~= 0 then
        return vim.notify('ai: ' .. r.stderr, vim.log.levels.ERROR)
      end
      secrets = {}
      for _, f in ipairs(vim.json.decode(r.stdout).fields or {}) do
        if (f.label or ''):match '^[A-Z][A-Z0-9_]*$' and f.value then
          secrets[f.label] = f.value
        end
      end
      cb(secrets)
    end)
  )
end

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
  load_secrets(function(env)
    M.open(cmd, vim.tbl_extend('force', env, { MRAI_PROFILE = M.opts.profile }))
  end)
end

---@param cmd string[]
---@param env table<string, string>
function M.open(cmd, env)
  local w = width()
  term = Snacks.terminal.open(cmd, {
    cwd = vim.fn.getcwd(),
    env = vim.tbl_extend('force', env, { COLUMNS = tostring(w) }),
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
  vim.api.nvim_create_autocmd('TermClose', {
    buffer = term.buf,
    callback = function(ev)
      vim.schedule(function()
        M.link_renders(ev.buf)
      end)
    end,
  })
end

local ns = vim.api.nvim_create_namespace 'ai'

-- the render path is hard-wrapped to the sidebar width; give each piece the full url (OSC 8)
---@param buf integer
function M.link_renders(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  for i, line in ipairs(lines) do
    local _, e = line:find 'render:%s*'
    if e then
      local url, pieces, row, col = '', {}, i, e + 1
      while lines[row] and row < i + 10 do
        local text = lines[row]:sub(col)
        local stop = text:find '%.html'
        local piece = (stop and text:sub(1, stop + 4) or text):gsub('%s+$', '')
        if piece ~= '' then
          table.insert(pieces, { row - 1, col - 1, col - 1 + #piece })
        end
        url = url .. piece
        if stop then
          break
        end
        row, col = row + 1, 1
      end
      if url:match '^file://%S+%.html$' then
        for _, p in ipairs(pieces) do
          vim.api.nvim_buf_set_extmark(buf, ns, p[1], p[2], { end_col = p[3], url = url })
        end
      end
    end
  end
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

  vim.api.nvim_create_user_command('AiProfile', function(o)
    M.opts.profile = o.args ~= '' and o.args or nil
    if term then
      term:close()
      term = nil
    end
  end, { nargs = '?', desc = 'Set the mrai profile (none: mrai default)' })
end

return M

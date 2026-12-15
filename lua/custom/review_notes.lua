local M = {}
local ns = vim.api.nvim_create_namespace('review-notes')
local signs = vim.api.nvim_create_namespace('review-note-signs')
local colors = { ReviewNoteAI = '#67e8f9', ReviewNoteHuman = '#fbbf24', ReviewNoteMixed = '#e9b8ff' }

local function highlights()
  for group, fg in pairs(colors) do
    vim.api.nvim_set_hl(0, group, { fg = fg, bold = true })
  end
end

highlights()
vim.api.nvim_create_autocmd('ColorScheme', { callback = highlights })

-- One sidecar per worktree, including linked worktrees. Never write to the repo.
local function location(buf)
  if vim.bo[buf].buftype ~= '' then return end
  local path = vim.api.nvim_buf_get_name(buf)
  if path == '' or vim.fn.filereadable(path) ~= 1 then return end
  local root = vim.fs.root(path, '.git')
  if not root then return end
  local sidecar = vim.fs.joinpath(vim.fn.stdpath('state'), 'review-notes', vim.fn.sha256(root) .. '.json')
  return sidecar, vim.fs.relpath(root, path)
end

local function read(sidecar)
  if vim.fn.filereadable(sidecar) ~= 1 then return {} end
  local ok, notes = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(sidecar), '\n'))
  end)
  if not ok or not vim.islist(notes) then
    vim.notify('Invalid review notes: ' .. sidecar, vim.log.levels.WARN)
    return nil
  end
  return notes
end

-- An edited or ambiguous anchor must not place a note on the wrong line.
local function anchor_row(lines, anchor)
  local row
  for i, line in ipairs(lines) do
    if line == anchor then
      if row then return nil end
      row = i - 1
    end
  end
  return row
end

function M.load(buf)
  local sidecar, relative = location(buf)
  if not sidecar then return end
  local diagnostics, by_row = {}, {}
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  for _, note in ipairs(read(sidecar) or {}) do
    if type(note) == 'table' and note.path == relative and type(note.anchor) == 'string'
      and note.anchor ~= '' and type(note.message) == 'string' then
      local row = anchor_row(lines, note.anchor)
      if row then
        -- The original sidecar had no origin field and contained only AI notes.
        local human = note.origin == 'human'
        diagnostics[#diagnostics + 1] = {
          lnum = row, col = 0, severity = vim.diagnostic.severity.INFO,
          source = human and 'My review' or 'AI note', message = note.message,
        }
        by_row[row] = by_row[row] or {}
        by_row[row][human and 'human' or 'ai'] = true
      end
    end
  end
  vim.api.nvim_buf_clear_namespace(buf, signs, 0, -1)
  for row, types in pairs(by_row) do
    local sign = types.ai and (types.human and 'AR' or 'A') or 'R'
    local group = types.ai and (types.human and 'ReviewNoteMixed' or 'ReviewNoteAI') or 'ReviewNoteHuman'
    vim.api.nvim_buf_set_extmark(buf, signs, row, 0, { sign_text = sign, sign_hl_group = group, priority = 30 })
  end
  vim.diagnostic.set(ns, buf, diagnostics, {
    signs = false, virtual_text = false, virtual_lines = false, underline = false,
  })
end

function M.show()
  vim.diagnostic.open_float({ namespace = ns, scope = 'line', source = 'always' })
end

function M.jump(direction)
  vim.diagnostic.jump({ count = direction, namespace = ns, wrap = true })
end

function M.add()
  local buf = vim.api.nvim_get_current_buf()
  local sidecar, relative = location(buf)
  if not sidecar then return end
  local anchor = vim.api.nvim_get_current_line()
  if vim.trim(anchor) == '' or not anchor_row(vim.api.nvim_buf_get_lines(buf, 0, -1, false), anchor) then
    vim.notify('Choose a unique, nonblank source line for the review note', vim.log.levels.WARN)
    return
  end
  vim.ui.input({ prompt = 'My review: ' }, function(message)
    if not message or vim.trim(message) == '' then return end
    local notes = read(sidecar)
    if not notes then return end
    notes[#notes + 1] = { path = relative, anchor = anchor, message = message, origin = 'human' }
    local ok, err = pcall(function()
      vim.fn.mkdir(vim.fs.dirname(sidecar), 'p')
      -- Stage beside the sidecar so the rename stays on the same filesystem.
      local fd, tmp = vim.uv.fs_mkstemp(sidecar .. '.XXXXXX')
      assert(fd, tmp)
      vim.uv.fs_close(fd)
      local saved, save_err = pcall(function()
        assert(vim.fn.writefile({ vim.json.encode(notes) }, tmp) == 0, 'could not write review note')
        local renamed, rename_err = vim.uv.fs_rename(tmp, sidecar)
        assert(renamed, rename_err)
      end)
      if not saved then
        vim.uv.fs_unlink(tmp)
        error(save_err)
      end
    end)
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR)
    elseif vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_is_loaded(buf) then
      M.load(buf)
    end
  end)
end

return M

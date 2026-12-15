-- Alternatively, use `config = function() ... end` for full control over the configuration.
-- If you prefer to call `setup` explicitly, use:
--    {
--        'lewis6991/gitsigns.nvim',
--        config = function()
--            require('gitsigns').setup({
--                -- Your gitsigns configuration here
--            })
--        end,
--    }
--
-- Here is a more advanced example where we pass configuration
-- options to `gitsigns.nvim`.
--
-- See `:help gitsigns` to understand what the configuration keys do
return {
  { -- Adds git related signs to the gutter, as well as utilities for managing changes
    'lewis6991/gitsigns.nvim',
    config = function()
      require('gitsigns').setup {
        signs = {
          add = { text = '█' },
          change = { text = '█' },
          delete = { text = '█' },
          topdelete = { text = '█' },
          changedelete = { text = '█' },
        },
        signs_staged = {
          add = { text = '█' },
          change = { text = '█' },
          delete = { text = '█' },
          topdelete = { text = '█' },
          changedelete = { text = '█' },
        },
        on_attach = function(bufnr)
        local gitsigns = require 'gitsigns'

        local function map(mode, l, r, opts)
          opts = opts or {}
          opts.buffer = bufnr
          vim.keymap.set(mode, l, r, opts)
        end

        -- Navigation
        map('n', ']c', function()
          if vim.wo.diff then
            vim.cmd.normal { ']c', bang = true }
          else
            gitsigns.nav_hunk 'next'
          end
        end, { desc = 'Jump to next git [c]hange' })

        map('n', '[c', function()
          if vim.wo.diff then
            vim.cmd.normal { '[c', bang = true }
          else
            gitsigns.nav_hunk 'prev'
          end
        end, { desc = 'Jump to previous git [c]hange' })

        -- Actions
        -- visual mode
        map('v', '<leader>hs', function()
          gitsigns.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
        end, { desc = 'git [s]tage hunk' })
        map('v', '<leader>hr', function()
          gitsigns.reset_hunk { vim.fn.line '.', vim.fn.line 'v' }
        end, { desc = 'git [r]eset hunk' })
        -- normal mode
        map('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'git [s]tage hunk' })
        map('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'git [r]eset hunk' })
        map('n', '<leader>hS', gitsigns.stage_buffer, { desc = 'git [S]tage buffer' })
        map('n', '<leader>hu', gitsigns.stage_hunk, { desc = 'git [u]ndo stage hunk' })
        map('n', '<leader>hR', gitsigns.reset_buffer, { desc = 'git [R]eset buffer' })
        map('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'git [p]review hunk' })
        map('n', '<leader>hb', gitsigns.blame_line, { desc = 'git [b]lame line' })
        map('n', '<leader>hd', gitsigns.diffthis, { desc = 'git [d]iff against index' })
        map('n', '<leader>hD', function()
          vim.cmd 'tab split'
          local tab = vim.api.nvim_get_current_tabpage()
          gitsigns.diffthis('HEAD', { vertical = true, split = 'leftabove' }, function(err)
            if err or not vim.api.nvim_tabpage_is_valid(tab) then
              return
            end
            for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
              local buf = vim.bo[vim.api.nvim_win_get_buf(win)]
              if vim.wo[win].diff and buf.syntax == '' then
                buf.syntax = buf.filetype
              end
            end
          end)
        end, { desc = 'git [D]iff current file against HEAD in a new tab' })
        -- Toggles
        map('n', '<leader>tb', gitsigns.toggle_current_line_blame, { desc = '[T]oggle git show [b]lame line' })
        map('n', '<leader>tD', gitsigns.preview_hunk_inline, { desc = '[T]oggle git show [D]eleted' })
      end,
      }

      -- Explicit highlight colors for git signs
      local function set_gitsigns_hl()
        vim.api.nvim_set_hl(0, 'GitSignsAdd', { fg = '#22c55e', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsChange', { fg = '#eab308', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsDelete', { fg = '#ef4444', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsTopdelete', { fg = '#ef4444', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsChangedelete', { fg = '#ef4444', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsStagedAdd', { fg = '#16a34a', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsStagedChange', { fg = '#ca8a04', bold = true })
        vim.api.nvim_set_hl(0, 'GitSignsStagedDelete', { fg = '#dc2626', bold = true })
      end

      set_gitsigns_hl()
      -- Re-apply after any colorscheme change
      vim.api.nvim_create_autocmd('ColorScheme', { callback = set_gitsigns_hl })
    end,
  },
}
-- vim: ts=2 sts=2 sw=2 et

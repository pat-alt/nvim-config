return {
  'carlos-algms/agentic.nvim',
  opts = {
    provider = 'hermes',
    acp_providers = {
      hermes = {
        name = 'Hermes Agent',
        command = 'hermes',
        args = { 'acp' },
      },
    },
  },
  keys = {
    {
      '<leader>ah',
      function()
        require('agentic').toggle()
      end,
      desc = 'Hermes: Toggle chat',
    },
    {
      '<leader>aH',
      function()
        require('agentic').add_selection_or_file_to_context()
      end,
      mode = { 'n', 'x' },
      desc = 'Hermes: Add selection or file',
    },
  },
}

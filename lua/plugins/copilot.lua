vim.g.copilot_enabled = false

return {
  "zbirenbaum/copilot.lua",
  cmd = "Copilot",
  keys = {
    {
      "<leader>z",
      function()
        vim.g.copilot_enabled = not vim.g.copilot_enabled
        vim.cmd(vim.g.copilot_enabled and "Copilot enable" or "Copilot disable")
        vim.notify("Copilot " .. (vim.g.copilot_enabled and "enabled" or "disabled"))
      end,
      desc = "Toggle Copilot",
    },
  },
  opts = {
    should_attach = function()
      return vim.g.copilot_enabled
    end,
    suggestion = {
      auto_trigger = true,
      debounce = 600,
      keymap = {
        accept = "<Tab>",
        next = "<M-]>",
        prev = "<M-[>",
        dismiss = "<C-]>",
      },
    },
    panel = { enabled = false },
  },
}

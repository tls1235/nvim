return {
  "rcarriga/nvim-dap-ui",
  init = function()
    -- keep the console scrolled to the newest output, even when it isn't focused
    vim.api.nvim_create_autocmd("FileType", {
      pattern = "dapui_console",
      callback = function(args)
        local buf = args.buf
        vim.api.nvim_buf_attach(buf, false, {
          on_lines = function()
            vim.schedule(function()
              if not vim.api.nvim_buf_is_valid(buf) then
                return
              end
              local last = vim.api.nvim_buf_line_count(buf)
              for _, win in ipairs(vim.fn.win_findbuf(buf)) do
                if win ~= vim.api.nvim_get_current_win() then
                  vim.api.nvim_win_set_cursor(win, { last, 0 })
                end
              end
            end)
          end,
        })
      end,
    })
  end,
  opts = {
    layouts = {
      {
        elements = {
          { id = "scopes", size = 0.4 },
          { id = "breakpoints", size = 0.2 },
          { id = "stacks", size = 0.2 },
          { id = "watches", size = 0.2 },
        },
        position = "left",
        size = 50, -- width in columns
      },
      {
        elements = {
          { id = "repl", size = 0.5 },
          { id = "console", size = 0.5 },
        },
        position = "bottom",
        size = 15, -- height in lines
      },
    },
  },
}

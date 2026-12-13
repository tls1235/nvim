local builtin = require("telescope.builtin")
-- local mark = require("harpoon.mark")
-- local ui = require("harpoon.ui")

vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find files" })
vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope buffers" })
vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope help tags" })
vim.keymap.set("n", "<leader>fs", function()
  builtin.grep_string({ search = vim.fn.input("grep > ") })
end)
vim.keymap.set("n", "<leader>fg", builtin.git_files, { desc = "Telescope .git" })
vim.keymap.set("n", "<leader>au", "<cmd>bufdo e!<cr>", { desc = "Undo all buffer changes" })
vim.keymap.set("n", "<leader>aa", "<cmd>e!<cr>", { desc = "Undo all current buffer changes" })

-- this is for harpoon
-- vim.keymap.set("n", "<leader>a", mark.add_file)
-- vim.keymap.set("n", "<C-e>", ui.toggle_quick_menu)

-- bufferline: jump to buffer by position in the tabline (replaces harpoon nav_file binds)
local buffer_keys = { "1", "2", "3", "q", "w", "e", "a", "s", "d" }
for i, key in ipairs(buffer_keys) do
  vim.keymap.set("n", "<A-" .. key .. ">", function()
    require("bufferline").go_to(i, true)
  end, { desc = "Go to buffer " .. i })
end

-- bufferline: move current buffer left/right in the tabline
vim.keymap.set("n", "<A-x>", "<cmd>BufferLineMovePrev<cr>", { desc = "Move buffer left" })
vim.keymap.set("n", "<A-c>", "<cmd>BufferLineMoveNext<cr>", { desc = "Move buffer right" })
vim.keymap.set("n", "<A-z>", function()
  Snacks.bufdelete()
end, { desc = "Delete current buffer" })

-- fast macro: <count><leader>M<register> (e.g. 9999<leader>Ma)
-- pauses nearly everything that reacts to edits, then restores it afterward
local detach_lsp = false -- set to false if LSP re-attaching ever causes trouble

vim.keymap.set("n", "Q", function()
  local count = vim.v.count1
  local reg = vim.fn.nr2char(vim.fn.getchar())
  local buf = vim.api.nvim_get_current_buf()
  local restore = {}
  local function later(fn)
    table.insert(restore, fn)
  end

  -- plain options
  local opts = {
    hlsearch = false,
    incsearch = false,
    lazyredraw = true,
    cursorline = false,
    cursorcolumn = false,
    showmatch = false,
    wrapscan = false, -- search fails at end of file instead of wrapping
  }
  for opt, val in pairs(opts) do
    local old = vim.o[opt]
    vim.o[opt] = val
    later(function()
      vim.o[opt] = old
    end)
  end

  -- treesitter highlighting
  pcall(vim.treesitter.stop, buf)
  later(function()
    pcall(vim.treesitter.start, buf)
  end)

  -- diagnostics
  if vim.diagnostic.is_enabled({ bufnr = buf }) then
    vim.diagnostic.enable(false, { bufnr = buf })
    later(function()
      vim.diagnostic.enable(true, { bufnr = buf })
    end)
  end

  -- blink.cmp completion for this buffer
  local old_completion = vim.b[buf].completion
  vim.b[buf].completion = false
  later(function()
    vim.b[buf].completion = old_completion
  end)

  -- snacks indent guides and smooth scroll
  for _, name in ipairs({ "indent", "scroll" }) do
    local mod = Snacks and Snacks[name]
    if mod and mod.enabled then
      pcall(mod.disable)
      later(function()
        pcall(mod.enable)
      end)
    end
  end

  -- LSP: stop sending didChange for every edit
  if detach_lsp then
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
      pcall(vim.lsp.buf_detach_client, buf, client.id)
      later(function()
        pcall(vim.lsp.buf_attach_client, buf, client.id)
      end)
    end
  end

  -- autocmds off, run the macro series, autocmds back on
  local old_ei = vim.o.eventignore
  vim.o.eventignore = "all"
  pcall(vim.api.nvim_feedkeys, count .. "@" .. reg, "x", false)
  vim.o.eventignore = old_ei

  for i = #restore, 1, -1 do
    pcall(restore[i])
  end
end, { desc = "Run macro fast" })

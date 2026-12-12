-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Load/unload the devenv environment when Neovim's cwd moves between a
-- devenv project and a non-devenv directory (e.g. on session restore).
-- Blocks until devenv finishes, so LSP servers start with the right env.
local MARKER = "__DEVENV_ENV_START__"
local SKIP = { PWD = true, OLDPWD = true, SHLVL = true, _ = true }
local applied = {} -- key -> { had = bool, old = string|nil }
local loaded_root = nil

local function restart_lsp()
  if #vim.lsp.get_clients() > 0 then
    pcall(vim.cmd, "LspRestart")
  end
end

local function unload()
  for key, prev in pairs(applied) do
    vim.env[key] = prev.had and prev.old or nil
  end
  applied = {}
  loaded_root = nil
end

local function load(root)
  vim.api.nvim_echo({ { "devenv: loading environment...", "Normal" } }, false, {})
  vim.cmd("redraw")

  -- Everything devenv prints on shell entry comes before MARKER, so it can't
  -- corrupt the variable list that follows.
  local ok, res = pcall(function()
    return vim
      .system(
        { "devenv", "shell", "--", "sh", "-c", "echo " .. MARKER .. "; env -0" },
        { cwd = root, text = true }
      )
      :wait(180000)
  end)

  local out = ok and res and res.stdout or ""
  local _, marker_end = out:find(MARKER .. "\n", 1, true)
  if not ok or res.code ~= 0 or not marker_end then
    local err = ok and res and res.stderr or tostring(res)
    vim.notify("devenv: failed to load environment\n" .. (err or ""), vim.log.levels.WARN)
    return false
  end

  for _, entry in ipairs(vim.split(out:sub(marker_end + 1), "\0", { plain = true })) do
    local key, value = entry:match("^([%w_]+)=(.*)$")
    if key and not SKIP[key] and vim.env[key] ~= value then
      if not applied[key] then
        applied[key] = { had = vim.env[key] ~= nil, old = vim.env[key] }
      end
      vim.env[key] = value
    end
  end

  vim.api.nvim_echo({ { "devenv: environment loaded", "Normal" } }, false, {})
  return true
end

local function sync(dir)
  local root = vim.fs.root(dir, "devenv.nix")

  if root == loaded_root then
    return
  end
  -- Neovim was started from a shell that already loaded this devenv.
  if root and not loaded_root and vim.env.DEVENV_ROOT == root then
    return
  end

  local changed = false
  if loaded_root then
    unload()
    changed = true
  end
  if root and load(root) then
    loaded_root = root
    changed = true
  end
  if changed then
    restart_lsp()
  end
end

vim.api.nvim_create_autocmd("DirChanged", {
  group = vim.api.nvim_create_augroup("devenv_autoload", { clear = true }),
  pattern = "global",
  callback = function()
    sync(vim.fn.getcwd())
  end,
})

-- Covers starting Neovim directly inside a devenv project.
sync(vim.fn.getcwd())

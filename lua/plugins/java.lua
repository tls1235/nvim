-- LazyVim generates the debug configs once, the moment jdtls attaches. If the
-- project import isn't finished, nvim-jdtls silently drops them (or keeps only some).
-- So retry until the number of configs stops changing.
local function regenerate_debug_configs(buf)
  local tries, last = 0, -1
  local function step()
    tries = tries + 1
    if tries > 15 or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local settled = false
    vim.api.nvim_buf_call(buf, function()
      require("jdtls.dap").setup_dap_main_class_configs({
        on_ready = function()
          local n = #(require("dap").configurations.java or {})
          if n > 1 and n == last then
            settled = true
          end
          last = n
        end,
      })
    end)
    vim.defer_fn(function()
      if not settled then
        step()
      end
    end, 4000)
  end
  vim.defer_fn(step, 3000)
end

return {
  { import = "lazyvim.plugins.extras.lang.java" },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "java" } },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      -- make sure mason installs the server
      servers = {
        jdtls = {},
      },
      setup = {
        jdtls = function()
          return true -- avoid duplicate servers
        end,
      },
    },
  },
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "java-debug-adapter", "java-test" } },
  },
  {
    "mfussenegger/nvim-jdtls",
    init = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client.name == "jdtls" then
            regenerate_debug_configs(args.buf)
          end
        end,
      })
    end,
    opts = function(_, opts)
      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          project = {
            sourcePaths = { "." },
          },
          completion = {
            maxResults = 120, -- 0 = unlimited (default is 50)
          },
          format = {
            settings = {
              url = vim.fn.stdpath("config") .. "/formatter.xml",
              profile = "NoLimit",
            },
          },
        },
      })
      return opts
    end,
  },
}

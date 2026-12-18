-- %% -------- [bootstrap lazy.nvim] ----------:

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- %% -------- [plugin helpers] ----------:

-- resolve the base branch from origin/HEAD so this works in both main and master repos
local function RESOLVE_BASE_BRANCH()
  local buffer_dir = vim.fn.expand("%:p:h")
  if buffer_dir == "" then
    buffer_dir = vim.fn.getcwd()
  end
  local origin_head =
    vim.fn.systemlist({ "git", "-C", buffer_dir, "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
  if vim.v.shell_error == 0 and origin_head[1] and origin_head[1] ~= "" then
    return origin_head[1]
  end
  return "origin/main"
end

-- the open keys double as close, so there is no separate close binding
local function TOGGLE_DIFFVIEW(build_open_command)
  local lib_loaded, lib = pcall(require, "diffview.lib")
  if lib_loaded and lib.get_current_view() then
    vim.cmd("DiffviewClose")
  else
    vim.cmd(build_open_command())
  end
end

-- %% -------- [plugins] ----------:

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "lazyvim.plugins.extras.lang.java" },
    { import = "lazyvim.plugins.extras.lang.json" },
    { import = "lazyvim.plugins.extras.lang.python" },
    { import = "lazyvim.plugins.extras.lang.typescript" },
    { import = "lazyvim.plugins.extras.lang.yaml" },

    {
      "saghen/blink.cmp",
      opts = {
        enabled = function()
          local ft = vim.bo.filetype
          return ft ~= "text" and ft ~= "markdown"
        end,
      },
    },

    {
      "sindrets/diffview.nvim",
      cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewRefresh", "DiffviewFileHistory" },
      opts = {
        hooks = {
          diff_buf_win_enter = function(_, winid)
            vim.wo[winid].foldenable = false
          end,
        },
      },
      keys = {
        {
          "mgd",
          function()
            TOGGLE_DIFFVIEW(function()
              return "DiffviewOpen"
            end)
          end,
          desc = "Diffview working tree vs HEAD (toggle)",
        },
        {
          "mgD",
          function()
            TOGGLE_DIFFVIEW(function()
              return "DiffviewOpen " .. RESOLVE_BASE_BRANCH() .. "...HEAD"
            end)
          end,
          desc = "Diffview branch vs base (toggle)",
        },
      },
    },

    {
      "neovim/nvim-lspconfig",
      opts = {
        servers = {
          ["*"] = {
            keys = {
              { "K", false },
            },
          },
        },
      },
    },

    {
      "nvim-mini/mini.pairs",
      enabled = false,
    },

    {
      "MeanderingProgrammer/render-markdown.nvim",
      opts = {
        win_options = { conceallevel = { rendered = 0, default = 0 } },
      },
    },

    {
      "jpalardy/vim-slime",
      config = function()
        vim.g.slime_target = "tmux"
        vim.g.slime_python_ipython = 1
        vim.g.slime_default_config = {
          socket_name = "default",
          target_pane = ".0",
        }
        vim.g.slime_dont_ask_default = 1
        vim.g.slime_no_mappings = 1

        vim.keymap.set("n", "msc", ":<C-u>SlimeConfig<CR>")
        vim.keymap.set("x", "mss", "<Plug>SlimeRegionSend", { silent = true })
        vim.keymap.set("n", "mss", "0W<c-k>V<c-j>:SlimeSend<CR>gv<Esc>", { silent = true, remap = true })
      end,
    },

    -- requires nvim 0.11
    -- based on https://github.com/LazyVim/LazyVim/blob/25abbf546d564dc484cf903804661ba12de45507/lua/lazyvim/plugins/extras/lang/java.lua#L4
    {
      "mason-org/mason-lspconfig.nvim",
      dependencies = {
        { "mason-org/mason.nvim", opts = {} },
        "neovim/nvim-lspconfig",
      },
      opts = {
        ensure_installed = {
          "jdtls",
          -- add other LSP servers here, they will automatically get installed by mason-lspconfig
          -- "lua_ls",
          -- "pyright",
        },
        automatic_enable = {
          -- We will enable jdtls ourselves in attach_jdtls()
          exclude = { "jdtls" },
        },
      },
    },
    {
      "mfussenegger/nvim-jdtls",
      ft = "java",
      config = function()
        local attach_jdtls = function()
          local default_config = require("lspconfig.configs.jdtls").default_config
          local cmd = default_config.cmd

          -- lombok support
          local lombok_jar = vim.fn.expand("$MASON/share/jdtls/lombok.jar")
          if vim.uv.fs_stat(lombok_jar) then
            table.insert(cmd, string.format("--jvm-arg=-javaagent:%s", lombok_jar))
          end

          -- setup bemol workspaces
          local root_dir = require("jdtls.setup").find_root({ "packageInfo" }, "Config")
          if root_dir then
            local ws_file = io.open(root_dir .. "/.bemol/ws_root_folders")
            if ws_file then
              for line in ws_file:lines() do
                vim.lsp.buf.add_workspace_folder(line)
              end
              ws_file:close()
            end
          end

          -- keymaps
          vim.keymap.set("n", "<leader>co", require("jdtls").organize_imports, { desc = "Organize Imports" })

          require("jdtls").start_or_attach({
            cmd = cmd,
            root_dir = root_dir,
          })
        end

        vim.api.nvim_create_autocmd("Filetype", {
          pattern = "java",
          callback = attach_jdtls,
        })

        attach_jdtls()
      end,
    },
  },
  defaults = {
    lazy = false,
    version = false,
  },
  install = { colorscheme = { "tokyonight", "habamax" } },
  checker = {
    enabled = true,
    notify = false,
  },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})

-- %% -------- [settings] ----------:

vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.wrap = true
vim.g.autoformat = false
vim.opt.relativenumber = false
vim.g.snacks_animate = false
vim.opt.autoread = true

-- %% -------- [keymaps] ----------:

-- LazyVim sets its keymaps on VeryLazy; this runs after them, so core.lua wins
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  once = true,
  callback = function()
    dofile(vim.fn.expand("~/doc/config/config/vi/nvim/core.lua"))
  end,
})

-- %% -------- [autocmds] ----------:

-- quit after 1 hour without input so idle instances (and their LSPs) don't sit in RAM; stays open if anything is unsaved
if vim.env.BATTERY_SAVING == "true" then
  local idle_quit_timer = vim.uv.new_timer()
  local function IS_ANY_BUFFER_UNSAVED()
    for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[buffer].modified then
        return true
      end
    end
    return false
  end
  local function RESTART_IDLE_QUIT_TIMER()
    idle_quit_timer:start(60 * 60 * 1000, 0, vim.schedule_wrap(function()
      if not IS_ANY_BUFFER_UNSAVED() then
        vim.cmd("qall")
      end
    end))
  end
  vim.on_key(RESTART_IDLE_QUIT_TIMER)
  RESTART_IDLE_QUIT_TIMER()
end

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

return {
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
}

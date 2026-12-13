local M = {}

M.default = "catppuccin"
M.fallback = "tokyonight"

M.available = {
  "onedark",
  "tokyonight",
  "catppuccin",
  "dracula",
  "gruvbox",
  "everforest",
  "cyberdream",
  "rusty",
  "vscode_hc_dark",
}

local plugin_by_theme = {
  catppuccin = "catppuccin",
  cyberdream = "cyberdream.nvim",
  dracula = "dracula.nvim",
  everforest = "everforest-nvim",
  gruvbox = "gruvbox.nvim",
  onedark = "onedark.nvim",
  rusty = "rusty",
  tokyonight = "tokyonight.nvim",
}

local function apply_highlight_overrides()
  vim.api.nvim_set_hl(0, "LeapBackdrop", { link = "Comment" })

  -- 与 iTerm2 (catppuccin-mocha) 保持一致: 选区 #585B70, 光标 #F5E0DC
  vim.api.nvim_set_hl(0, "Visual", { bg = "#585B70" })
  vim.api.nvim_set_hl(0, "VisualNOS", { bg = "#585B70" })

  vim.api.nvim_set_hl(0, "Cursor", { fg = "#1E1E2E", bg = "#F5E0DC", bold = true })
  vim.api.nvim_set_hl(0, "lCursor", { fg = "#1E1E2E", bg = "#F5E0DC", bold = true })
  -- 配对括号必须和光标在视觉上区分开: 光标是实心块 (#F5E0DC),
  -- 配对括号只用 peach 前景 + surface1 背景 + 下划线, 避免两边看起来都像光标
  vim.api.nvim_set_hl(0, "MatchParen", { fg = "#FAB387", bg = "#45475A", bold = true, underline = true })
end

function M.current()
  return vim.g.nvim_theme or os.getenv("NVIM_COLOR") or M.default
end

local function load_theme_plugin(name)
  local plugin = plugin_by_theme[name]
  if not plugin then
    return
  end

  local ok, lazy = pcall(require, "lazy")
  if ok then
    pcall(lazy.load, { plugins = { plugin } })
  end
end

---@param name string?
function M.apply(name)
  name = name or M.current()
  -- 主题插件是 lazy 加载的: 先按名字把它拉起来, 再切换
  load_theme_plugin(name)

  local ok, err = pcall(vim.cmd.colorscheme, name)

  if not ok then
    local message = string.format("colorscheme `%s` failed: %s", name, err)
    if name ~= M.fallback then
      vim.notify(message .. "; fallback to `" .. M.fallback .. "`", vim.log.levels.WARN)
      load_theme_plugin(M.fallback)
      pcall(vim.cmd.colorscheme, M.fallback)
    else
      vim.notify(message, vim.log.levels.ERROR)
    end
  end

  apply_highlight_overrides()
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("LocalThemeHighlightOverrides", { clear = true }),
    callback = apply_highlight_overrides,
    desc = "Keep local selection highlights readable",
  })

  vim.api.nvim_create_user_command("Theme", function(opts)
    local theme = opts.args ~= "" and opts.args or nil
    if theme then
      vim.g.nvim_theme = theme
    end
    M.apply(theme)
  end, {
    nargs = "?",
    force = true,
    complete = function()
      return M.available
    end,
    desc = "Switch colorscheme. Example: :Theme catppuccin",
  })
end

return M

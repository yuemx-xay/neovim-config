local myAutoGroup = vim.api.nvim_create_augroup("LocalGroup", {
  clear = true,
})

-- Clear the old Neo-tree scroll redraw hook when the config is sourced in a live session.
vim.api.nvim_create_augroup("LocalNeoTreeRedraw", {
  clear = true,
})

local auto_cmd = vim.api.nvim_create_autocmd
local prose_filetypes = {
  markdown = true,
}
local responsive_wrap_width = 100

local function isolate_current_window()
  require("utils").IsolateWindow()
end

local function apply_responsive_wrap(win)
  win = win or vim.api.nvim_get_current_win()
  if not vim.api.nvim_win_is_valid(win) or vim.wo[win].diff then
    return
  end

  local buf = vim.api.nvim_win_get_buf(win)
  local buftype = vim.bo[buf].buftype
  if buftype ~= "" then
    return
  end

  local ft = vim.bo[buf].filetype
  local should_wrap = prose_filetypes[ft] or vim.api.nvim_win_get_width(win) < responsive_wrap_width

  if prose_filetypes[ft] then
    vim.wo[win].colorcolumn = ""
  end

  vim.wo[win].wrap = should_wrap
  vim.wo[win].linebreak = should_wrap
  vim.wo[win].breakindent = should_wrap

  if should_wrap then
    require("utils").SetSoftWrapKeymaps(buf)
  end
end

local function apply_all_responsive_wraps()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    apply_responsive_wrap(win)
  end
end

local function new_c_file_header(path)
  return {
    "/*",
    " * File: " .. vim.fn.fnamemodify(path, ":t"),
    " * Created: " .. os.date("%Y-%m-%d %H:%M:%S"),
    " */",
  }
end

local function new_c_header_guard(path)
  local name = vim.fn.fnamemodify(path, ":t")
  local guard = name:gsub("%W", "_"):upper()
  guard = guard:gsub("_+", "_"):gsub("^_", ""):gsub("_$", "")
  return guard ~= "" and guard or "HEADER_H"
end

local function apply_new_c_file_template()
  local path = vim.api.nvim_buf_get_name(0)
  if
    path == ""
    or vim.bo.buftype ~= ""
    or not vim.bo.modifiable
    or vim.fn.filereadable(path) == 1
    or vim.api.nvim_buf_line_count(0) ~= 1
    or vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ""
  then
    return
  end

  local ext = vim.fn.fnamemodify(path, ":e"):lower()
  local lines = new_c_file_header(path)
  local cursor_line = #lines

  if ext == "h" then
    local guard = new_c_header_guard(path)
    vim.list_extend(lines, {
      "",
      "#ifndef " .. guard,
      "#define " .. guard,
      "",
      "",
      "#endif /* " .. guard .. " */",
    })
    cursor_line = 8
  elseif ext == "c" then
    table.insert(lines, "")
    cursor_line = #lines
  else
    return
  end

  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.api.nvim_win_set_cursor(0, { cursor_line, 0 })
end

-- nvim-tree 自动关闭
--autocmd("BufEnter", {
--	nested = true,
--	group = myAutoGroup,
--	callback = function()
--		if #vim.api.nvim_list_wins() == 1 and vim.api.nvim_buf_get_name(0):match("NvimTree_") ~= nil then
--			vim.cmd("quit")
--		end
--	end,
--})

-- 进入Terminal 自动进入插入模式
auto_cmd("TermOpen", {
  group = myAutoGroup,
  command = "startinsert",
})

auto_cmd("BufNewFile", {
  group = myAutoGroup,
  pattern = { "*.c", "*.h" },
  callback = apply_new_c_file_template,
})

-- 自动保存: 只写普通文件 buffer (buftype == "").
-- 不能用 :wall, 它会写入 claudecode 的 diff buffer (buftype=acwrite), 导致 diff 被自动接受.
local autosave_timer = nil

local function autosave()
  autosave_timer = nil
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local bo = vim.bo[buf]
    if
      vim.api.nvim_buf_is_loaded(buf)
      and bo.modified
      and bo.buftype == ""
      and bo.modifiable
      and not bo.readonly
      and vim.api.nvim_buf_get_name(buf) ~= ""
    then
      vim.api.nvim_buf_call(buf, function()
        vim.cmd("silent! update")
      end)
    end
  end
end

-- 合并短时间内的连续 TextChanged, 避免每次按键都遍历所有 buffer 写盘
auto_cmd({ "InsertLeave", "TextChanged", "FocusLost", "BufLeave" }, {
  group = myAutoGroup,
  pattern = { "*" },
  callback = function()
    if autosave_timer then
      autosave_timer:stop()
    end
    autosave_timer = vim.defer_fn(autosave, 400)
  end,
})

auto_cmd("VimLeavePre", {
  group = myAutoGroup,
  callback = autosave,
})

-- 保存时自动格式化由 conform 的 format_on_save 处理, 见 lua/plugins/coding/conform.lua

auto_cmd("BufWritePre", {
  group = myAutoGroup,
  pattern = { "*" },
  callback = function()
    local fn = vim.fn
    local dir = fn.expand("<afile>:p:h")

    -- This handles URLs using netrw. See ':help netrw-transparent' for details.
    if dir:find("%l+://") == 1 then
      return
    end

    if fn.isdirectory(dir) == 0 then
      fn.mkdir(dir, "p")
    end
  end,
})
-- Highlight on yank
--autocmd("TextYankPost", {
--	callback = function()
--		vim.highlight.on_yank()
--	end,
--	group = myAutoGroup,
--	pattern = "*",
--})

-- 用o换行不要延续注释
auto_cmd("BufEnter", {
  group = myAutoGroup,
  pattern = "*",
  callback = function()
    vim.opt_local.formatoptions:remove("o") -- O and o, don't continue comments
    vim.opt_local.formatoptions:append("r") -- But do continue when pressing enter.
  end,
})

-- set rust file space chars
auto_cmd("BufEnter", {
  group = myAutoGroup,
  pattern = "*.rs",
  callback = function()
    -- only for current buffer
    vim.wo.listchars = "eol:\\u21b5,leadmultispace: ,space:.,tab:>-,trail:-"
  end,
})

-- reopen file in the same position
auto_cmd("BufReadPost", {
  callback = function()
    local row, col = unpack(vim.api.nvim_buf_get_mark(0, '"'))
    if { row, col } ~= { 0, 0 } then
      local max_rows = vim.api.nvim_buf_line_count(0)
      if max_rows < row then
        row = max_rows
      end
      vim.api.nvim_win_set_cursor(0, { row, 0 })
    end
  end,
  group = myAutoGroup,
})

-- wrap file according filetype
auto_cmd("FileType", {
  pattern = "*",
  group = myAutoGroup,
  callback = function(opts)
    isolate_current_window()
    apply_responsive_wrap(vim.fn.bufwinid(opts.buf))
  end,
})

auto_cmd({ "WinNew", "WinEnter", "BufWinEnter", "TabEnter" }, {
  group = myAutoGroup,
  callback = function()
    local utils = require("utils")
    utils.IsolateEditorWindows()
    utils.RememberAllWindowViews()
    apply_all_responsive_wraps()
  end,
})

auto_cmd({ "WinResized", "VimResized" }, {
  group = myAutoGroup,
  callback = apply_all_responsive_wraps,
})

auto_cmd("WinScrolled", {
  group = myAutoGroup,
  callback = function()
    require("utils").RestoreNonCurrentWindowViews()
  end,
})

auto_cmd("OptionSet", {
  group = myAutoGroup,
  pattern = { "scrollbind", "cursorbind" },
  callback = function()
    require("utils").IsolateEditorWindows()
  end,
})

-- set tab as 4space for c or cpp
--autocmd("BufEnter", {
--	pattern = { "*.c", "*.cpp" },
--	group = myAutoGroup,
--	callback = function()
--		vim.o.expandtab = true
--	end,
--})

-- Turn off syntax highlighting for large files
auto_cmd("BufEnter", {
  group = myAutoGroup,
  pattern = "*",
  callback = function()
    if vim.api.nvim_buf_line_count(0) > 20000 then
      vim.cmd([[ syntax off ]])
    end
  end,
})

-- set <C-]> to jump to tag in nvim help document
-- because I mapped lsp_definition to <C-]>, it cannot jump to tag in nvim help documents
auto_cmd({ "FileType" }, {
  pattern = { "help" },
  callback = function(opts)
    vim.keymap.set("n", "<C-]>", "<C-]>", { silent = true, buffer = opts.buf })
  end,
})

-- add line number for telescope preview
auto_cmd("User", {
  pattern = "TelescopePreviewerLoaded",
  callback = function()
    vim.cmd([[setlocal number]])
  end,
})

-- cancel all list chars when start, so commnet codes blow
--autocmd({ "BufRead", "BufNewFile" }, {
--  callback = function()
--    vim.opt_local.list = true
--  end,
--})

-- disable buggy anims in completion windows
-- sanck animate conflict with blink
auto_cmd("User", {
  group = myAutoGroup,
  pattern = "BlinkCmpMenuOpen",
  callback = function()
    vim.g.snacks_animate = false
  end,
})

auto_cmd("User", {
  group = myAutoGroup,
  pattern = "BlinkCmpMenuClose",
  callback = function()
    vim.g.snacks_animate = true
  end,
})

-- auto reload the buffer if the file is changed by other tools
auto_cmd({ "FocusGained", "BufEnter" }, {
  group = myAutoGroup,
  command = "checktime",
})

--cmd("BufLeave", {
--  pattern = "*",
--  callback = function()
--    if vim.bo.filetype == "aerial" then
--      vim.cmd("AerialClose")
--    end
--  end,
--})

-- 主动开启 treesitter
vim.api.nvim_create_autocmd("FileType", {
  pattern = {
    "rust",
    "c",
    "cpp",
    "cmake",
    "lua",
    "vim",
    "go",
    "toml",
    "vimdoc",
    "yaml",
    "bash",
    "sql",
    "proto",
    "markdown",
    "json",
  },
  callback = function()
    vim.treesitter.start()
  end,
})

-- clangd 默认打开 inlay hints (参数名 / 推导类型), 可用 <leader>ci 切换
auto_cmd("LspAttach", {
  group = myAutoGroup,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= "clangd" then
      return
    end
    if vim.lsp.inlay_hint.is_enabled({ bufnr = args.buf }) then
      return
    end
    vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
  end,
})

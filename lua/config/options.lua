--vim.opt: behaves like :set
--vim.opt_global: behaves like :setglobal
--vim.opt_local: behaves like :setlocal

--vim.o: behaves like :set
--vim.go: behaves like :setglobal, like let g: in vim script
--vim.bo: for buffer-scoped options
--vim.wo: for window-scoped options (can be double indexed)

vim.g.mapleader = " "

vim.o.mouse = "nvi"

-- 搜索忽略大小写
vim.opt.ignorecase = true

-- 禁止折行
vim.wo.wrap = false
vim.o.fileencoding = "utf-8"

-- 切走的 buffer 保持加载, 配合 undofile 保留撤销历史
vim.o.hidden = true

-- 持久撤销: 关闭文件后仍然可以 u / :UndoTree 回退
vim.o.undofile = true
vim.o.undodir = vim.fn.stdpath("state") .. "/undo"

vim.o.relativenumber = true
vim.o.number = true
vim.o.signcolumn = "yes"
vim.o.tabstop = 4
vim.o.shiftwidth = 4
-- 默认使用 4 个空格缩进 (Go / Makefile 等按语言规范单独覆盖为制表符)
vim.o.expandtab = true
vim.o.autoindent = true
vim.o.smartcase = true
vim.o.scrolloff = 10
vim.o.cursorline = true
vim.o.incsearch = true
vim.o.spelllang = "en"
vim.o.clipboard = "unnamedplus"
-- Set updatetime for CursorHold
-- 300ms of no cursor movement to trigger CursorHold
vim.o.updatetime = 300

vim.o.colorcolumn = "120"
vim.o.fileformats = "unix,dos"

-- 自动补全不自动选中 (这是选项, 不是全局变量)
vim.o.completeopt = "menu,menuone,noselect,noinsert"
-- 样式 使neovim支持 termguicolors
vim.o.termguicolors = true

-- 使用增强状态栏插件后不再需要 vim 的模式提示
vim.o.showmode = false

-- 视图只能通过全局状态栏完全折叠
vim.opt.laststatus = 3

if require("utils").IsWindows() then
  -- use pwsh on windows
  vim.opt.shell = vim.fn.executable("nu") and "nu" or (vim.fn.executable("pwsh") and "pwsh" or "powershell")
  vim.opt.shellcmdflag =
    "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.Encoding]::UTF8;"
  vim.opt.shellredir = "-RedirectStandardOutput %s -NoNewWindow -Wait"
  vim.opt.shellpipe = "2>&1 | Out-File -Encoding UTF8 %s; exit $LastExitCode"
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
end

vim.filetype.add({
  extension = {
    h = "cpp",
    hh = "cpp",
    hpp = "cpp",
    hxx = "cpp",
    rasi = "rasi",
  },
})

-- 默认不执行项目目录下的 .nvim.lua / .exrc (任意代码执行风险).
-- 需要按项目配置时, 打开文件后手动 :set exrc 或改用 NVIM_EXRC=1.
vim.o.exrc = os.getenv("NVIM_EXRC") == "1"

vim.o.autoread = true

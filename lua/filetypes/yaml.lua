local M = {}

function M.setup()
  require("filetypes.common").indent(4)
  vim.opt_local.list = true
end

return M

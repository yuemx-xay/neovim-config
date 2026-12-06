-- clangd 扩展: AST 树 / 类型继承层级 / clangd 内存占用 / 符号信息浮窗
-- clangd 本身由 plugins.lang.lspconfig 启动, 这里只补充额外能力
return {
  {
    "p00f/clangd_extensions.nvim",
    -- 需要在 clangd 启动前注册能力, 所以按文件类型加载而不是 VeryLazy
    ft = { "c", "cpp", "objc", "objcpp", "cuda" },
    opts = {
      ast = {},
      hover = { border = "single" },
      memory_usage = { border = "single" },
      symbol_info = { border = "single" },
    },
    keys = {
      { "<leader>cA", "<cmd>ClangdAST<cr>", desc = "clangd AST", ft = { "c", "cpp" } },
      { "<leader>cT", "<cmd>ClangdTypeHierarchy<cr>", desc = "clangd type hierarchy", ft = { "c", "cpp" } },
      { "<leader>cM", "<cmd>ClangdMemoryUsage<cr>", desc = "clangd memory usage", ft = { "c", "cpp" } },
      { "<leader>cI", "<cmd>ClangdSymbolInfo<cr>", desc = "clangd symbol info", ft = { "c", "cpp" } },
    },
  },
}

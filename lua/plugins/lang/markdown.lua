-- markdown
local M = {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" }, -- if you prefer nvim-web-devicons
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    ft = { "markdown" },
    cmd = { "RenderMarkdown" },
    opts = {
      enabled = true,
      file_types = { "markdown" },
      render_modes = { "n", "i", "c", "t" },
      anti_conceal = {
        enabled = false,
      },
      heading = {
        position = "inline",
      },
      pipe_table = {
        preset = "round",
        border_virtual = false,
      },
    },
    config = function(_, opts)
      require("render-markdown").setup(opts)
    end,
    keys = {
      { "<leader>mr", "<cmd>RenderMarkdown toggle<cr>", ft = "markdown", desc = "toggle markdown render" },
      { "<leader>mp", "<cmd>RenderMarkdown preview<cr>", ft = "markdown", desc = "preview rendered markdown" },
    },
  },
}

return M

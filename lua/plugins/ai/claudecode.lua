-- Claude Code IDE integration: claude CLI connects to nvim via the same protocol as the VS Code extension.
-- Requires the `claude` CLI on PATH (or set terminal_cmd).
return {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    opts = {
      terminal = {
        split_side = "right",
        split_width_percentage = 0.35,
      },
    },
    -- command stubs so :ClaudeCode* work before any keymap is pressed
    cmd = {
      "ClaudeCode",
      "ClaudeCodeFocus",
      "ClaudeCodeSelectModel",
      "ClaudeCodeAdd",
      "ClaudeCodeSend",
      "ClaudeCodeTreeAdd",
      "ClaudeCodeStatus",
      "ClaudeCodeStart",
      "ClaudeCodeStop",
      "ClaudeCodeOpen",
      "ClaudeCodeClose",
      "ClaudeCodeDiffAccept",
      "ClaudeCodeDiffDeny",
      "ClaudeCodeCloseAllDiffs",
    },
    keys = {
      { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "toggle claude" },
      { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "focus claude" },
      { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "resume claude session" },
      { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "continue last claude session" },
      { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "select claude model" },
      { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "add current buffer to claude" },
      { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "send selection to claude" },
      {
        "<leader>as",
        "<cmd>ClaudeCodeTreeAdd<cr>",
        desc = "add file to claude",
        ft = { "neo-tree", "oil" },
      },
      { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "accept claude diff" },
      { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "deny claude diff" },
    },
  },
}

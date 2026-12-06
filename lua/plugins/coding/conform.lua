local function formatter_names(bufnr)
  local names = {}

  for _, formatter in ipairs(require("conform").list_formatters(bufnr)) do
    if formatter.available then
      names[#names + 1] = formatter.name
    end
  end

  return names
end

local clang_format_style = table.concat({
  "BasedOnStyle: LLVM",
  "IndentWidth: 4",
  "TabWidth: 4",
  "UseTab: Never",
  "AccessModifierOffset: -4",
  "NamespaceIndentation: All",
  "ColumnLimit: 120",
}, ", ")

local cpp_header_extensions = {
  h = true,
  hh = true,
  hpp = true,
  hxx = true,
}

local function clang_format_assume_filename(ctx)
  local filename = vim.api.nvim_buf_get_name(ctx.buf)
  local extension = vim.fn.fnamemodify(filename, ":e"):lower()

  if cpp_header_extensions[extension] then
    return filename .. ".cpp"
  end

  return "$FILENAME"
end

-- 项目里存在 .clang-format 时优先使用项目配置, 否则用下面的默认风格.
-- 显式传 --style={...} 会让 clang-format 完全忽略项目的 .clang-format.
local function clang_format_style_args(bufnr)
  local filename = vim.api.nvim_buf_get_name(bufnr)
  local dir = vim.fs.dirname(filename)

  if dir and dir ~= "" then
    local found = vim.fs.find({ ".clang-format", "_clang-format" }, { path = dir, upward = true, type = "file" })
    if #found > 0 then
      return { "--style=file", "--fallback-style=LLVM" }
    end
  end

  return { "--style={" .. clang_format_style .. "}" }
end

local function clang_format_base_args(ctx)
  local args = { "-assume-filename", clang_format_assume_filename(ctx) }
  vim.list_extend(args, clang_format_style_args(ctx.buf))
  return args
end

local function lsp_format_mode(bufnr)
  local ft = vim.bo[bufnr].filetype
  if ft == "c" or ft == "cpp" then
    return "never"
  end

  return "fallback"
end

local function format_buffer(opts)
  opts = opts or {}
  local bufnr = opts.bufnr or 0
  local conform = require("conform")
  local names = formatter_names(bufnr)

  if opts.notify and #names == 0 then
    local ft = vim.bo[bufnr].filetype
    vim.notify("No available formatter for " .. (ft ~= "" and ft or "current buffer"), vim.log.levels.WARN)
    return
  end

  conform.format({
    async = opts.async ~= false,
    bufnr = bufnr,
    formatters = opts.formatters,
    lsp_format = opts.lsp_format or lsp_format_mode(bufnr),
    range = opts.range,
    timeout_ms = 5000,
  }, function(err, did_edit)
    if opts.leave_visual then
      local mode = vim.api.nvim_get_mode().mode
      if vim.startswith(string.lower(mode), "v") then
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", true)
      end
    end

    if not opts.notify then
      return
    end

    vim.schedule(function()
      if err then
        vim.notify("Format failed: " .. tostring(err), vim.log.levels.ERROR)
      elseif did_edit then
        vim.notify("Formatted with " .. table.concat(names, ", "), vim.log.levels.INFO)
      else
        vim.notify("Already formatted", vim.log.levels.INFO)
      end
    end)
  end)
end

local M = {
  "stevearc/conform.nvim",
  event = { "VeryLazy", "BufWritePre" },
  config = function()
    local conform = require("conform")

    -- 保存时自动格式化的文件类型 (对应下面 formatters_by_ft 里真正配置了格式化器的类型)
    local save_format_filetypes = {
      c = true,
      cpp = true,
      go = true,
      json = true,
      lua = true,
      markdown = true,
      proto = true,
      rust = true,
      sh = true,
      sql = true,
      toml = true,
      yaml = true,
    }

    conform.setup({
      log_level = vim.log.levels.DEBUG,
      -- 保存时自动格式化; 只对配置了格式化器的类型生效, 不会碰 diff/terminal 等特殊 buffer
      format_on_save = function(bufnr)
        if vim.bo[bufnr].buftype ~= "" then
          return nil
        end
        if not save_format_filetypes[vim.bo[bufnr].filetype] then
          return nil
        end
        return { timeout_ms = 2000, lsp_format = "never" }
      end,
      formatters_by_ft = {
        lua = { "stylua" },
        -- You can customize some of the format options for the filetype (:help conform.format)
        rust = { "rustfmt", lsp_format = "fallback" },
        markdown = { "prettier", "injected" },
        json = { "jq" },
        yaml = { "prettier" },
        sql = { "sql_formatter" },
        go = { "goimports", "gofumpt" },
        -- Conform will run the first available formatter
        --sh = { "beautysh", "shfmt", stop_after_first = true, lsp_format = "fallback" },
        sh = { "shfmt", stop_after_first = true, lsp_format = "fallback" },
        toml = { "taplo" },
        proto = { "buf" },
        cpp = { "clang-format" },
        c = { "clang-format" },
        ["*"] = { "trim_whitespace", "trim_newlines" },
      },
      formatters = {
        ["clang-format"] = {
          args = function(_, ctx)
            return clang_format_base_args(ctx)
          end,
          range_args = function(_, ctx)
            local util = require("conform.util")
            local start_offset, end_offset = util.get_offsets_from_range(ctx.buf, ctx.range)
            local length = end_offset - start_offset

            local args = clang_format_base_args(ctx)
            vim.list_extend(args, {
              "--offset",
              tostring(start_offset),
              "--length",
              tostring(length),
            })

            return args
          end,
        },
        shfmt = {
          args = {
            "-i",
            "4",
            "-sr",
          },
        },
        taplo = {
          -- taplo 默认 2 空格, 这里统一成 4 空格
          args = { "format", "-o", "indent_string=    ", "--stdin-filepath", "$FILENAME", "-" },
        },
        prettier = {
          -- prettier 默认 tabWidth 2, 这里统一成 4 空格
          append_args = { "--tab-width", "4" },
        },
        sql_formatter = {
          args = {
            "-c",
            '{"language": "mysql", "dialect":"mysql", "tabWidth":4, "keywordCase":"upper", "useTabs":true, "dataTypeCase":"upper"}',
          },
        },
        injected = {
          options = {
            ignore_errors = false,
            lang_to_ext = {
              bash = "sh",
              c_sharp = "cs",
              elixir = "exs",
              javascript = "js",
              julia = "jl",
              latex = "tex",
              markdown = "md",
              python = "py",
              ruby = "rb",
              rust = "rs",
              teal = "tl",
              typescript = "ts",
            },
            lang_to_formatters = {
              json = { "jq" },
            },
          },
        },
      },
    })

    -- Can Format a bash code block, using :'<,'>Format sh
    vim.api.nvim_create_user_command("Format", function(cmd)
      local range = nil

      local formatterTable = {
        sh = "beautysh",
      }
      if cmd.count ~= -1 then
        local end_line = vim.api.nvim_buf_get_lines(0, cmd.line2 - 1, cmd.line2, true)[1]
        range = {
          start = { cmd.line1, 0 },
          ["end"] = { cmd.line2, end_line:len() },
        }
      end

      local formatters = formatterTable[cmd.fargs[1]] or ""
      if formatters ~= "" then
        format_buffer({
          formatters = { formatters },
          range = range,
        })
      else
        format_buffer({ range = range })
      end
    end, { range = true, nargs = "?", bang = true, bar = true })
  end,
  keys = {
    {
      "<leader>cf",
      function()
        format_buffer({ leave_visual = true, notify = true })
      end,
      desc = "range file format and leave visual mode",
      mode = "x",
    },
    {
      "<leader>cf",
      function()
        format_buffer({ notify = true })
      end,
      desc = "file format",
    },
  },
}

return M

require("plenary.async").tests.add_to_env()
local conform = require("conform")
local test_util = require("tests.test_util")
local util = require("conform.util")

describe("api", function()
  after_each(function()
    test_util.reset_editor()
  end)

  it("retrieves info about a formatter", function()
    local info = conform.get_formatter_info("stylua")
    assert.equal("stylua", info.name)
    assert.equal("stylua", info.command)
    assert.equal("boolean", type(info.available))
    assert.is_nil(info.error)
  end)

  it("retrieves unavailable info if formatter does not exist", function()
    local info = conform.get_formatter_info("asdf")
    assert.equal("asdf", info.name)
    assert.equal("asdf", info.command)
    assert.falsy(info.available)
    assert.truthy(info.error)
  end)

  describe("list_formatters", function()
    local get_formatter_info = conform.get_formatter_info
    before_each(function()
      conform.get_formatter_info = function(...)
        local info = get_formatter_info(...)
        info.available = true
        return info
      end
    end)
    after_each(function()
      conform.get_formatter_info = get_formatter_info
    end)

    it("lists all formatters configured for buffer", function()
      conform.formatters_by_ft.lua = { "stylua", "lua-format" }
      local bufnr = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_set_current_buf(bufnr)
      vim.bo[bufnr].filetype = "lua"
      local formatters = conform.list_formatters()
      local formatter_names = vim.tbl_map(function(f)
        return f.name
      end, formatters)
      assert.are.same({ "stylua", "lua-format" }, formatter_names)
    end)

    it("merges formatters from mixed filetypes", function()
      conform.formatters_by_ft.lua = { "stylua", "lua-format" }
      conform.formatters_by_ft["*"] = { "trim_whitespace" }
      local bufnr = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_set_current_buf(bufnr)
      vim.bo[bufnr].filetype = "lua"
      local formatters = conform.list_formatters()
      local formatter_names = vim.tbl_map(function(f)
        return f.name
      end, formatters)
      assert.are.same({ "stylua", "lua-format", "trim_whitespace" }, formatter_names)
    end)
  end)

  it("lists_all_formatters configured for all buffers", function()
    conform.formatters_by_ft.lua = { "stylua", "lua-format" }
    conform.formatters_by_ft["*"] = { "trim_whitespace" }
    local formatters = conform.list_all_formatters()
    local formatter_names = vim.tbl_map(function(f)
      return f.name
    end, formatters)
    table.sort(formatter_names)
    assert.are.same({ "lua-format", "stylua", "trim_whitespace" }, formatter_names)
  end)

  describe("range from visual selection", function()
    local function selection_offsets(lines, keys)
      local bufnr = vim.api.nvim_get_current_buf()
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
      local offsets
      conform.formatters.test = {
        meta = { url = "", description = "" },
        command = "cat",
        range_args = function(_, ctx)
          offsets = { util.get_offsets_from_range(ctx.buf, ctx.range) }
          return {}
        end,
      }
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "x", false)
      conform.format({
        bufnr = bufnr,
        formatters = { "test" },
        async = false,
        dry_run = true,
        quiet = true,
      })
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", false)
      return offsets
    end

    local lines = { "local   a   =   1", "local   b   =   2", "local   c   =   3" }

    it("includes the last byte of a linewise selection", function()
      assert.are.same({ 0, #table.concat(lines, "\n") }, selection_offsets(lines, "ggVG"))
    end)

    it("includes the last byte of a single-line selection", function()
      local start = #lines[1] + 1
      assert.are.same({ start, start + #lines[2] }, selection_offsets(lines, "ggjV"))
    end)
  end)
end)

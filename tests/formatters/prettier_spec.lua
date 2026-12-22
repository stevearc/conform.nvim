local conform = require("conform")
local runner = require("conform.runner")
local test_util = require("tests.test_util")

describe("formatters/prettier", function()
  after_each(function()
    test_util.reset_editor()
  end)

  ---@param name string
  ---@param options table
  ---@param range? conform.Range
  ---@return string[] args
  ---@return string filename
  local function get_args(name, options, range)
    vim.cmd.edit({ args = { name } })
    vim.bo.filetype = "jsonc"
    vim.api.nvim_buf_set_lines(0, 0, -1, true, { "{}" })
    conform.formatters.prettier = { command = "prettier", options = options }
    local config = assert(conform.get_formatter_config("prettier"))
    local ctx = runner.build_context(0, config, range)
    local cmd = runner.build_cmd("prettier", ctx, config)
    return vim.list_slice(cmd, 2), ctx.filename
  end

  it("passes only the filename when no parser is configured", function()
    local args, filename = get_args("test.jsonc", {})
    assert.are.same({ "--stdin-filepath", filename }, args)
  end)

  it("passes the filename along with ft_parsers", function()
    local args, filename = get_args("test.jsonc", { ft_parsers = { jsonc = "json" } })
    assert.are.same({ "--stdin-filepath", filename, "--parser", "json" }, args)
  end)

  it("passes the filename along with ext_parsers", function()
    local args, filename = get_args("test.foo", { ext_parsers = { foo = "json" } })
    assert.are.same({ "--stdin-filepath", filename, "--parser", "json" }, args)
  end)

  it("passes the filename along with the parser when formatting a range", function()
    local args, filename = get_args(
      "test.jsonc",
      { ft_parsers = { jsonc = "json" } },
      { start = { 1, 0 }, ["end"] = { 1, 2 } }
    )
    assert.are.same(
      { "--stdin-filepath", filename, "--parser", "json" },
      vim.list_slice(args, 1, 4)
    )
    assert.truthy(vim.startswith(args[5], "--range-start="))
    assert.truthy(vim.startswith(args[6], "--range-end="))
  end)
end)

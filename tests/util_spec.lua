local test_util = require("tests.test_util")
local util = require("conform.util")

describe("util", function()
  local shell = vim.o.shell
  local shellcmdflag = vim.o.shellcmdflag
  local shellxescape = vim.o.shellxescape
  local shellxquote = vim.o.shellxquote
  after_each(function()
    test_util.reset_editor()
    vim.o.shell = shell
    vim.o.shellcmdflag = shellcmdflag
    vim.o.shellxescape = shellxescape
    vim.o.shellxquote = shellxquote
  end)

  describe("shell_build_argv", function()
    it("builds simple command", function()
      vim.o.shell = "/bin/bash"
      vim.o.shellcmdflag = "-c"
      vim.o.shellxescape = ""
      vim.o.shellxquote = ""
      local argv = util.shell_build_argv("echo hello")
      assert.are_same({ "/bin/bash", "-c", "echo hello" }, argv)
    end)

    it("handles shell arguments", function()
      vim.o.shell = "/bin/bash -f"
      vim.o.shellcmdflag = "-c"
      vim.o.shellxescape = ""
      vim.o.shellxquote = ""
      local argv = util.shell_build_argv("echo hello")
      assert.are_same({ "/bin/bash", "-f", "-c", "echo hello" }, argv)
    end)

    it("handles shell with spaces", function()
      vim.o.shell = '"c:\\program files\\unix\\sh.exe"'
      vim.o.shellcmdflag = "-c"
      vim.o.shellxescape = ""
      vim.o.shellxquote = ""
      local argv = util.shell_build_argv("echo hello")
      assert.are_same({ "c:\\program files\\unix\\sh.exe", "-c", "echo hello" }, argv)
    end)

    it("handles shell with spaces and args", function()
      vim.o.shell = '"c:\\program files\\unix\\sh.exe" -f'
      vim.o.shellcmdflag = "-c"
      vim.o.shellxescape = ""
      vim.o.shellxquote = ""
      local argv = util.shell_build_argv("echo hello")
      assert.are_same({ "c:\\program files\\unix\\sh.exe", "-f", "-c", "echo hello" }, argv)
    end)

    it("applies shellxquote", function()
      vim.o.shell = "/bin/bash"
      vim.o.shellcmdflag = "-c"
      vim.o.shellxescape = ""
      vim.o.shellxquote = "'"
      local argv = util.shell_build_argv("echo hello")
      assert.are_same({ "/bin/bash", "-c", "'echo hello'" }, argv)
    end)

    it("uses shellxescape", function()
      vim.o.shell = "/bin/bash"
      vim.o.shellcmdflag = "-c"
      vim.o.shellxescape = "el"
      vim.o.shellxquote = "("
      local argv = util.shell_build_argv("echo hello")
      assert.are_same({ "/bin/bash", "-c", "(^echo h^e^l^lo)" }, argv)
    end)
  end)

  describe("prettier range_args", function()
    for _, name in ipairs({ "prettier", "prettierd" }) do
      it("passes UTF-16 offsets to " .. name, function()
        -- The first line is 8 UTF-16 code units, or 13 bytes
        vim.api.nvim_buf_set_lines(0, 0, -1, true, { "// é你😀\0", "b  =  2" })
        local config = require("conform.formatters." .. name)
        local args = config.range_args(config, {
          buf = 0,
          filename = "test.js",
          range = { start = { 2, 0 }, ["end"] = { 2, 7 } },
        })
        assert.are_same(
          { "--range-start=9", "--range-end=16" },
          vim.list_slice(args, #args - 1, #args)
        )
      end)
    end
  end)
end)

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

  describe("get_offsets_from_range", function()
    it("returns an exclusive end offset for an inclusive range end", function()
      local bufnr = vim.api.nvim_create_buf(false, true)
      local lines = { "local a = 1", "local  b  =  2", "local c = 3" }
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, lines)
      -- Linewise selection of line 2, as built by range_from_selection()
      local start_offset, end_offset = util.get_offsets_from_range(bufnr, {
        start = { 2, 0 },
        ["end"] = { 2, 13 },
      })
      assert.are.same(12, start_offset)
      assert.are.same(26, end_offset)
    end)

    it("does not extend a formatexpr range into the next line", function()
      local bufnr = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { "local a = 1", "local b = 2" })
      -- Range from formatexpr(), whose end column is the line length
      local _, end_offset = util.get_offsets_from_range(bufnr, {
        start = { 1, 0 },
        ["end"] = { 1, 11 },
      })
      assert.are.same(11, end_offset)
    end)

    it("does not return an end offset past the end of the buffer", function()
      local bufnr = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { "local a = 1", "local b = 2" })
      -- No final EOL, so the buffer ends right after the last character
      vim.bo[bufnr].eol = false
      vim.bo[bufnr].fixeol = false
      local buf_size = vim.api.nvim_buf_get_offset(bufnr, 2)
      assert.are.same(23, buf_size)
      -- Range from formatexpr(), whose end column is the line length
      local _, end_offset = util.get_offsets_from_range(bufnr, {
        start = { 1, 0 },
        ["end"] = { 2, 11 },
      })
      assert.are.same(buf_size, end_offset)
    end)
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
end)

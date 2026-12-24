local lsp_format = require("conform.lsp_format")
local test_util = require("tests.test_util")

describe("lsp_format", function()
  local client_ids = {}

  after_each(function()
    for _, id in ipairs(client_ids) do
      vim.lsp.get_client_by_id(id):stop(true)
    end
    client_ids = {}
    test_util.reset_editor()
  end)

  ---Attach a language server that always responds to formatting requests with the same edits
  ---@param bufnr integer
  ---@param text_edits lsp.TextEdit[]
  local function attach_server(bufnr, text_edits)
    local closing = false
    local function request(method, _, callback)
      local result = vim.NIL
      if method == "initialize" then
        result = { capabilities = { documentFormattingProvider = true } }
      elseif method == "textDocument/formatting" then
        result = text_edits
      end
      vim.schedule(function()
        callback(nil, result)
      end)
      return true, 1
    end
    local client_id = assert(vim.lsp.start({
      name = "fake_server",
      cmd = function()
        return {
          request = request,
          notify = function()
            return true
          end,
          is_closing = function()
            return closing
          end,
          terminate = function()
            closing = true
          end,
        }
      end,
    }, { bufnr = bufnr }))
    table.insert(client_ids, client_id)
    vim.wait(1000, function()
      return vim.lsp.get_client_by_id(client_id).initialized
    end)
  end

  for name, end_pos in pairs({
    ["the start of the line after the last line"] = { line = 3, character = 0 },
    ["a position far beyond the end of the file"] = { line = 2147483647, character = 2147483647 },
  }) do
    it("keeps marks when a full-file edit ends at " .. name, function()
      local bufnr = vim.api.nvim_get_current_buf()
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, true, { "a", "  b", "c" })
      vim.api.nvim_buf_set_mark(bufnr, "x", 3, 0, {})
      attach_server(bufnr, {
        {
          range = { start = { line = 0, character = 0 }, ["end"] = end_pos },
          newText = "a\nb\nc\n",
        },
      })

      local did_edit
      lsp_format.format({ bufnr = bufnr }, function(err, edited)
        assert.is_nil(err)
        did_edit = edited
      end)

      assert.is_true(did_edit)
      assert.are.same({ "a", "b", "c" }, vim.api.nvim_buf_get_lines(bufnr, 0, -1, true))
      assert.are.same({ 3, 0 }, vim.api.nvim_buf_get_mark(bufnr, "x"))
    end)
  end
end)

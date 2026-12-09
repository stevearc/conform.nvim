local fs = require("conform.fs")
local util = require("conform.util")

---@type conform.FileFormatterConfig
return {
  meta = {
    url = "https://github.com/sql-formatter-org/sql-formatter",
    description = "A whitespace formatter for different query languages.",
  },
  command = util.from_node_modules(fs.is_windows and "sql-formatter.cmd" or "sql-formatter"),
}

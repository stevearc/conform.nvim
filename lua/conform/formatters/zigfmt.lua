---@type conform.FileFormatterConfig
return {
  meta = {
    url = "https://codeberg.org/ziglang/zig",
    description = "Reformat Zig source into canonical form.",
  },
  command = "zig",
  args = { "fmt", "--stdin" },
}

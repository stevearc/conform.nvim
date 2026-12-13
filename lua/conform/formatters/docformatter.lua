---@type conform.FileFormatterConfig
return {
  meta = {
    url = "https://pypi.org/project/docformatter/",
    description = "docformatter automatically formats docstrings to follow a subset of the PEP 257 conventions.",
  },
  command = "docformatter",
  args = { "--in-place", "$FILENAME" },
  stdin = false,
  -- docformatter skips hidden files, so the default ".conform.*" temp file is never formatted
  tmpfile_format = "conform.$RANDOM.$FILENAME",
  exit_codes = { 0, 3 },
}

local M = {}

local default_colorscheme = "onenord"

-- The my-term installer saves the chosen theme here; without the file the default theme applies.
function M.colorscheme()
  local config_home = vim.env.XDG_CONFIG_HOME or vim.fn.expand("~/.config")
  local readable, lines = pcall(vim.fn.readfile, config_home .. "/my-term/theme.json")
  if not readable then
    return default_colorscheme
  end
  local decoded, saved = pcall(vim.json.decode, table.concat(lines, "\n"))
  local name = decoded and type(saved) == "table" and vim.tbl_get(saved, "apps", "nvim", "colorscheme")
  return type(name) == "string" and name or default_colorscheme
end

return M

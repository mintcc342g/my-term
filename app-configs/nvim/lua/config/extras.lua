local function opening_go_project()
  if vim.fn.executable("go") ~= 1 then
    return false
  end

  local paths = vim.fn.argv()
  if #paths == 0 then
    paths = { vim.fn.getcwd() }
  end
  for _, path in ipairs(paths) do
    if path:match("%.go$") or vim.fs.root(path, { "go.mod", "go.work" }) then
      return true
    end
  end
  return false
end

return {
  { import = "lazyvim.plugins.extras.dap.core" },
  { import = "lazyvim.plugins.extras.lang.go", enabled = opening_go_project },
  { import = "lazyvim.plugins.extras.lang.java" },
  { import = "lazyvim.plugins.extras.lang.json" },
  { import = "lazyvim.plugins.extras.lang.python" },
  { import = "lazyvim.plugins.extras.lang.typescript" },
  { import = "lazyvim.plugins.extras.ui.treesitter-context" },
}

vim.keymap.set("n", "<Tab>", ">>", { desc = "Indent line" })
vim.keymap.set("n", "<S-Tab>", "<<", { desc = "Outdent line" })
vim.keymap.set("i", "<S-Tab>", "<C-d>", { desc = "Outdent line" })

vim.keymap.set("x", "<Tab>", ">gv", { desc = "Indent selection" })
vim.keymap.set("x", "<S-Tab>", "<gv", { desc = "Outdent selection" })
vim.keymap.set("s", "<Tab>", "<C-g>>gv<C-g>", { desc = "Indent selection" })
vim.keymap.set("s", "<S-Tab>", "<C-g><gv<C-g>", { desc = "Outdent selection" })

vim.keymap.set("n", "dd", '"_dd', { desc = "Delete line without copying" })

vim.keymap.set("n", "<leader>/", function()
  Snacks.picker.grep({ cwd = LazyVim.root.git() })
end, { desc = "Grep (Git Root)" })

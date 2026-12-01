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

local statuscolumn = require("snacks.statuscolumn")
local click_fold = statuscolumn.click_fold

statuscolumn.click_fold = function(minwid, clicks, button, modifiers)
  local mouse = vim.fn.getmousepos()
  if mouse.winid == 0 or mouse.line == 0 then
    return
  end

  local buf = vim.api.nvim_win_get_buf(mouse.winid)
  local gutter_width = vim.fn.getwininfo(mouse.winid)[1].textoff
  local right_sign_width = vim.b[buf].snacks_statuscolumn_right == false and 0 or 2
  if button ~= "l"
    or mouse.wincol > gutter_width - right_sign_width
    or vim.bo[buf].buftype ~= ""
    or vim.b[buf].snacks_statuscolumn_left == false
    or vim.wo[mouse.winid].signcolumn == "no"
  then
    return click_fold(minwid, clicks, button, modifiers)
  end

  if clicks == 1 then
    vim.api.nvim_win_set_cursor(mouse.winid, { mouse.line, 0 })
    vim.api.nvim_win_call(mouse.winid, function()
      require("dap").toggle_breakpoint()
    end)
  end
end

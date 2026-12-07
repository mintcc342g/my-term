vim.keymap.set("n", "<D-b>", require("config.toolbar").toggle_files, { desc = "Toggle File Explorer" })
vim.keymap.set("n", "<D-d>", "<Plug>(VM-Find-Under)", { desc = "Select Word or Next Match" })
vim.keymap.set("x", "<D-d>", "<Plug>(VM-Find-Subword-Under)<Plug>(VM-Find-Next)", { desc = "Select Next Match" })
-- The copy goes on the far side of the selection: the lines are identical, so the selection
-- ends up on the requested copy without leaving Visual or Select mode.
local function duplicate_selected_lines(selection_stays_above)
  local first, last = vim.fn.line("v"), vim.fn.line(".")
  if first > last then
    first, last = last, first
  end
  local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
  local insert_at = selection_stays_above and last or first - 1
  vim.api.nvim_buf_set_lines(0, insert_at, insert_at, false, lines)
end

for _, key in ipairs({ "<C-Up>", "<M-S-Up>" }) do
  vim.keymap.set({ "n", "i" }, key, "<Cmd>copy .-1<CR>", { desc = "Duplicate Line Above" })
  vim.keymap.set({ "x", "s" }, key, function()
    duplicate_selected_lines(true)
  end, { desc = "Duplicate Selection Above" })
end
for _, key in ipairs({ "<C-Down>", "<M-S-Down>" }) do
  vim.keymap.set({ "n", "i" }, key, "<Cmd>copy .<CR>", { desc = "Duplicate Line Below" })
  vim.keymap.set({ "x", "s" }, key, function()
    duplicate_selected_lines(false)
  end, { desc = "Duplicate Selection Below" })
end
vim.keymap.set("n", "<C-->", "<C-o>", { desc = "Jump Back" })
vim.keymap.set("n", "<C-S-->", "<C-i>", { desc = "Jump Forward" })
vim.keymap.set({ "n", "i", "x" }, "<D-z>", "<Cmd>undo<CR>", { desc = "Undo" })
vim.keymap.set({ "n", "i", "x" }, "<D-S-z>", "<Cmd>redo<CR>", { desc = "Redo" })

vim.keymap.set("n", "<Tab>", ">>", { desc = "Indent line" })
vim.keymap.set("n", "<S-Tab>", "<<", { desc = "Outdent line" })
vim.keymap.set("i", "<S-Tab>", "<C-d>", { desc = "Outdent line" })

vim.keymap.set("x", "<Tab>", ">gv", { desc = "Indent selection" })
vim.keymap.set("x", "<S-Tab>", "<gv", { desc = "Outdent selection" })
vim.keymap.set("s", "<Tab>", "<C-g>>gv<C-g>", { desc = "Indent selection" })
vim.keymap.set("s", "<S-Tab>", "<C-g><gv<C-g>", { desc = "Outdent selection" })

local function copy_selection()
  local mode = vim.fn.mode()
  local visual_mode = ({ s = "v", S = "V", ["\19"] = "\22" })[mode] or mode
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = visual_mode })
  vim.fn.setreg("+", lines, visual_mode)
end

-- Reads the selection instead of yanking so Select mode and the selection both survive the copy.
vim.keymap.set({ "x", "s" }, "<D-c>", copy_selection, { desc = "Copy Selection" })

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

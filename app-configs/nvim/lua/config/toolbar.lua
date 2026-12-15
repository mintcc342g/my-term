local M = {}

local panel_titles = {
  dapui_scopes = "Variables",
  dapui_stacks = "Call Stack",
  dapui_breakpoints = "Breakpoints",
  dapui_watches = "Watch",
  dapui_console = "Output",
}

local function highlight_color(group, attribute)
  return vim.api.nvim_get_hl(0, { name = group, link = false })[attribute]
end

local function blend(from, to, ratio)
  local mixed = 0
  for _, scale in ipairs({ 0x10000, 0x100, 1 }) do
    local from_channel = math.floor(from / scale) % 0x100
    local to_channel = math.floor(to / scale) % 0x100
    mixed = mixed + math.floor(from_channel + (to_channel - from_channel) * ratio + 0.5) * scale
  end
  return mixed
end

function M.setup_colors()
  local function set_colors()
    -- A transparent colorscheme leaves Normal without a background.
    local background = highlight_color("Normal", "bg") or 0x2e3440
    local text = highlight_color("Normal", "fg") or 0xc8d0e0
    local accent = highlight_color("Function", "fg") or text
    local bar = blend(background, 0x000000, 0.30)
    local panel = blend(background, 0x000000, 0.15)
    local colors = {
      MyTermBar = { fg = blend(text, bar, 0.25), bg = bar },
      MyTermBarPanel = { fg = blend(text, panel, 0.06), bg = panel, bold = true },
      MyTermBarSelected = { fg = blend(text, 0xffffff, 0.5), bg = blend(panel, accent, 0.20), bold = true },
      MyTermBarRun = { fg = highlight_color("DiagnosticOk", "fg") or text, bg = panel },
      MyTermBarStep = { fg = accent, bg = panel },
      MyTermBarStop = { fg = highlight_color("DiagnosticError", "fg") or text, bg = panel },
      MyTermBarDisabled = { fg = blend(text, panel, 0.55), bg = panel },
    }
    for group, color in pairs(colors) do
      vim.api.nvim_set_hl(0, group, color)
    end
  end
  set_colors()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("MyTermToolbarColors", { clear = true }),
    callback = set_colors,
  })
end

local function explorer()
  return Snacks.picker.get({ source = "explorer" })[1]
end

local function close_explorer()
  local picker = explorer()
  if picker then
    picker:close()
  end
end

local function debug_panel_open()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "dapui_scopes" then
      return true
    end
  end
  return false
end

function M.toggle_debug()
  close_explorer()
  local dapui = require("dapui")
  require("dap").repl.close()
  dapui.toggle({ layout = 1 })
end

function M.toggle_files()
  local picker = explorer()
  if picker then
    picker:close()
  else
    local debug_ui = package.loaded.dapui
    if debug_ui then
      debug_ui.close({ layout = 1 })
    end
    Snacks.explorer({ cwd = LazyVim.root() })
  end
end

local function start(dap)
  if vim.bo.buftype ~= "" then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "" then
        vim.api.nvim_set_current_win(win)
        break
      end
    end
  end
  dap.continue()
end

local controls = {
  {
    function(session)
      if session then
        return session.stopped_thread_id and "󰐊" or "󰏤"
      end
      return "󰐊"
    end,
    function(dap, session)
      if session and not session.stopped_thread_id then
        dap.pause()
      else
        start(dap)
      end
    end,
  },
  { "󰆷", function(dap) dap.step_over() end },
  { "󰆹", function(dap) dap.step_into() end },
  { "󰆸", function(dap) dap.step_out() end },
  { "󰑓", function(dap) dap.restart() end },
  { "󰓛", function(dap) dap.terminate() end },
}

local function button(id, label)
  return ("%%%d@v:lua.require'config.toolbar'.click@ %s %%T"):format(id, label)
end

function M.render()
  local debug_visible = debug_panel_open()
  local files_visible = package.loaded["snacks.picker"] and explorer() ~= nil
  local parts = {
    "%#MyTermBar# ",
    files_visible and "%#MyTermBarSelected#" or "%#MyTermBarPanel#", button(1, " 󰉋 "),
    "%#MyTermBar# ",
    debug_visible and "%#MyTermBarSelected#" or "%#MyTermBarPanel#", button(2, " 󰃤 "),
    "%#MyTermBar#",
  }
  if vim.fn.tabpagenr("$") > 1 then
    for tab = 1, vim.fn.tabpagenr("$") do
      parts[#parts + 1] = (tab == vim.fn.tabpagenr() and "%#TabLineSel#" or "%#TabLine#")
        .. ("%%%dT %d %%T"):format(tab, tab)
    end
    parts[#parts + 1] = "%#MyTermBar#"
  end
  parts[#parts + 1] = "%="
  local dap = package.loaded.dap
  local session = dap and dap.session()
  if session or debug_visible then
    parts[#parts + 1] = "%#MyTermBarRun#"
    parts[#parts + 1] = button(3, controls[1][1](session))
    if session then
      for index = 2, #controls do
        if session.stopped_thread_id or index >= 5 then
          local group = index == 6 and "MyTermBarStop" or index == 5 and "MyTermBarRun" or "MyTermBarStep"
          parts[#parts + 1] = "%#" .. group .. "#" .. button(index + 2, controls[index][1])
        else
          parts[#parts + 1] = "%#MyTermBarDisabled# " .. controls[index][1] .. " "
        end
      end
    end
    parts[#parts + 1] = "%#MyTermBar# "
  end
  return table.concat(parts)
end

function M.click(id, clicks, mouse_button)
  if mouse_button ~= "l" or clicks ~= 1 then
    return
  end

  if id == 1 then
    M.toggle_files()
  elseif id == 2 then
    M.toggle_debug()
  else
    local dap = require("dap")
    controls[id - 2][2](dap, dap.session())
  end
  vim.cmd.redrawtabline()
end

function M.setup_debug()
  local dap = require("dap")
  local dapui = require("dapui")
  local panel_group = vim.api.nvim_create_augroup("MyTermDebugPanels", { clear = true })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = panel_group,
    callback = function(event)
      local title = panel_titles[vim.bo[event.buf].filetype]
      if title then
        vim.wo.winbar = "%#WinBar# " .. title .. "%*"
      end
    end,
  })
  vim.api.nvim_create_autocmd("FileType", {
    group = panel_group,
    pattern = vim.tbl_keys(panel_titles),
    callback = function(event)
      vim.keymap.set("n", "<S-ScrollWheelUp>", "<ScrollWheelLeft>", { buffer = event.buf })
      vim.keymap.set("n", "<S-ScrollWheelDown>", "<ScrollWheelRight>", { buffer = event.buf })
    end,
  })
  dap.listeners.after.event_initialized.toolbar = function()
    close_explorer()
    dap.repl.close()
    dapui.open()
    vim.cmd.redrawtabline()
  end
  dap.defaults.fallback.on_output = function(_, event)
    if event.category == "telemetry" or not event.output then
      return
    end
    local buf = dapui.elements.console.buffer()
    if vim.bo[buf].buftype == "terminal" then
      return
    end
    local row = vim.api.nvim_buf_line_count(buf) - 1
    local column = #vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    vim.bo[buf].modifiable = true
    local lines = vim.split(event.output:gsub("\r\n", "\n"), "\n", { plain = true })
    vim.api.nvim_buf_set_text(buf, row, column, row, column, lines)
    vim.bo[buf].modified = false
    vim.bo[buf].modifiable = false
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      if vim.api.nvim_win_get_cursor(win)[1] == row + 1 then
        vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
      end
    end
  end
  local redraw = vim.schedule_wrap(function()
    vim.cmd.redrawtabline()
  end)
  dap.listeners.after.event_stopped.toolbar = redraw
  dap.listeners.after.event_continued.toolbar = redraw
  dap.listeners.on_session.toolbar = redraw
end

return M

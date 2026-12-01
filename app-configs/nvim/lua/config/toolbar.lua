local M = {}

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

local function toggle_files()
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
        return session.stopped_thread_id and "▶ Continue" or "Ⅱ Pause"
      end
      return "▶ Run"
    end,
    function(dap, session)
      if session and not session.stopped_thread_id then
        dap.pause()
      else
        start(dap)
      end
    end,
  },
  { "↷ Over", function(dap) dap.step_over() end },
  { "↓ Into", function(dap) dap.step_into() end },
  { "↑ Out", function(dap) dap.step_out() end },
  { "↻ Restart", function(dap) dap.restart() end },
  { "■ Stop", function(dap) dap.terminate() end },
}

local function button(id, label)
  return ("%%%d@v:lua.require'config.toolbar'.click@ %s %%T"):format(id, label)
end

function M.render()
  local parts = { "%#TabLineSel#", button(1, "Files"), button(2, "Debug"), "%#TabLineFill#" }
  if vim.fn.tabpagenr("$") > 1 then
    for tab = 1, vim.fn.tabpagenr("$") do
      parts[#parts + 1] = (tab == vim.fn.tabpagenr() and "%#TabLineSel#" or "%#TabLine#")
        .. ("%%%dT %d %%T"):format(tab, tab)
    end
    parts[#parts + 1] = "%#TabLineFill#"
  end
  parts[#parts + 1] = "%="
  local dap = package.loaded.dap
  local session = dap and dap.session()
  if session or debug_panel_open() then
    parts[#parts + 1] = "%#TabLineSel#"
    parts[#parts + 1] = button(3, controls[1][1](session))
    if session then
      for index = 2, #controls do
        if session.stopped_thread_id or index >= 5 then
          parts[#parts + 1] = button(index + 2, controls[index][1])
        else
          parts[#parts + 1] = "%#TabLine# " .. controls[index][1] .. " %#TabLineSel#"
        end
      end
    end
  end
  return table.concat(parts)
end

function M.click(id, clicks, mouse_button)
  if mouse_button ~= "l" or clicks ~= 1 then
    return
  end

  if id == 1 then
    toggle_files()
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

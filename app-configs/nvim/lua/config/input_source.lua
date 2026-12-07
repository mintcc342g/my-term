-- Keeps the macOS input source on an English layout outside Insert mode so Normal-mode keys
-- work after typing Hangul, and puts the previous source back on the way into Insert mode.
-- Calls the Text Input Source API in-process, so no external switcher binary is needed.
local M = {}

local UTF8 = 0x08000100
local ID_BUFFER_SIZE = 256
local RUN_LOOP_HANDLED_SOURCE = 4
local MAX_PENDING_NOTIFICATIONS = 16

local function load_api()
  local ffi = require("ffi")
  ffi.cdef([[
    typedef struct __TISInputSource *TISInputSourceRef;
    typedef const struct __CFString *CFStringRef;
    typedef const struct __CFArray *CFArrayRef;
    typedef const struct __CFDictionary *CFDictionaryRef;
    extern const CFStringRef kTISPropertyInputSourceID;
    extern const CFStringRef kCFRunLoopDefaultMode;
    int32_t CFRunLoopRunInMode(CFStringRef mode, double seconds, bool return_after_source_handled);
    TISInputSourceRef TISCopyCurrentKeyboardInputSource(void);
    TISInputSourceRef TISCopyCurrentASCIICapableKeyboardLayoutInputSource(void);
    CFArrayRef TISCreateInputSourceList(CFDictionaryRef properties, bool include_all_installed);
    void *TISGetInputSourceProperty(TISInputSourceRef source, CFStringRef key);
    int32_t TISSelectInputSource(TISInputSourceRef source);
    long CFArrayGetCount(CFArrayRef array);
    const void *CFArrayGetValueAtIndex(CFArrayRef array, long index);
    bool CFStringGetCString(CFStringRef string, char *buffer, long size, uint32_t encoding);
    void CFRelease(const void *object);
  ]])
  return ffi,
    ffi.load("/System/Library/Frameworks/Carbon.framework/Carbon"),
    ffi.load("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation")
end

function M.setup()
  if vim.fn.has("mac") ~= 1 or not jit then
    return
  end
  local loaded, ffi, carbon, core_foundation = pcall(load_api)
  if not loaded then
    return
  end

  local function id_of(source)
    local id = carbon.TISGetInputSourceProperty(source, carbon.kTISPropertyInputSourceID)
    local buffer = ffi.new("char[?]", ID_BUFFER_SIZE)
    if id == nil or not core_foundation.CFStringGetCString(ffi.cast("CFStringRef", id), buffer, ID_BUFFER_SIZE, UTF8) then
      return nil
    end
    return ffi.string(buffer)
  end

  local function copied_id(copy)
    local source = copy()
    if source == nil then
      return nil
    end
    local id = id_of(source)
    core_foundation.CFRelease(source)
    return id
  end

  -- macOS tells a process about input source changes through its CFRunLoop, which Neovim never
  -- runs. Without draining it here, a switch made with the Korean/English key stays invisible
  -- and the current source reads as whatever it was the last time this process looked.
  local function receive_input_source_changes()
    for _ = 1, MAX_PENDING_NOTIFICATIONS do
      if core_foundation.CFRunLoopRunInMode(core_foundation.kCFRunLoopDefaultMode, 0, true) ~= RUN_LOOP_HANDLED_SOURCE then
        break
      end
    end
  end

  local function current_id()
    receive_input_source_changes()
    return copied_id(carbon.TISCopyCurrentKeyboardInputSource)
  end

  local function english_id()
    return copied_id(carbon.TISCopyCurrentASCIICapableKeyboardLayoutInputSource)
  end

  local function select(wanted_id)
    local sources = carbon.TISCreateInputSourceList(nil, false)
    if sources == nil then
      return
    end
    for index = 0, tonumber(core_foundation.CFArrayGetCount(sources)) - 1 do
      local source = ffi.cast("TISInputSourceRef", core_foundation.CFArrayGetValueAtIndex(sources, index))
      if id_of(source) == wanted_id then
        carbon.TISSelectInputSource(source)
        break
      end
    end
    core_foundation.CFRelease(sources)
  end

  local function select_english()
    local english = english_id()
    if english and current_id() ~= english then
      select(english)
    end
  end

  local source_before_leaving_insert

  local group = vim.api.nvim_create_augroup("config_input_source", { clear = true })
  vim.api.nvim_create_autocmd("InsertLeave", {
    group = group,
    callback = function()
      local current = current_id()
      source_before_leaving_insert = current ~= english_id() and current or nil
      select_english()
    end,
  })
  vim.api.nvim_create_autocmd("InsertEnter", {
    group = group,
    callback = function()
      if source_before_leaving_insert then
        select(source_before_leaving_insert)
      end
    end,
  })
  -- These fire in any mode. Scheduling lets the mode settle first, so text being typed in
  -- Insert, Replace, Command-line, or Terminal mode keeps its input source.
  local select_english_unless_typing = vim.schedule_wrap(function()
    if not vim.fn.mode():find("^[iRct]") then
      select_english()
    end
  end)
  vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained", "CmdlineLeave" }, {
    group = group,
    callback = select_english_unless_typing,
  })
  -- LazyVim loads config.autocmds on VeryLazy, which is after VimEnter has already fired.
  if vim.v.vim_did_enter == 1 then
    select_english_unless_typing()
  end
end

return M

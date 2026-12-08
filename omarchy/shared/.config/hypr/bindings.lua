-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Show desktop: parks every window on the active workspace in a special
-- workspace that's never shown, so you see a clean desktop instead of a
-- dimmed overlay (togglespecialworkspace on an empty workspace just dims
-- what's behind it rather than hiding it). Press again to bring everything
-- back and restore focus.
--
-- State is persisted to a file rather than a Lua variable: Hyprland reloads
-- this config on every save under ~/.config/hypr/, which would otherwise wipe
-- an in-memory table and orphan any windows already parked in special:hidden.
local desktop_hidden_state_file = os.getenv("HOME") .. "/.local/state/omarchy/desktop-hidden.lua"

local function read_desktop_hidden_state()
  local chunk = loadfile(desktop_hidden_state_file)
  if not chunk then
    return nil
  end
  local ok, data = pcall(chunk)
  if not ok then
    return nil
  end
  return data
end

local function write_desktop_hidden_state(data)
  os.execute("mkdir -p " .. os.getenv("HOME") .. "/.local/state/omarchy")
  local f = io.open(desktop_hidden_state_file, "w")
  if not f then
    return
  end
  if not data then
    f:write("return nil\n")
  else
    f:write("return {\n")
    f:write(string.format("  origin = %q,\n", data.origin))
    f:write(string.format("  focused = %s,\n", data.focused and string.format("%q", data.focused) or "nil"))
    f:write("  addresses = {\n")
    for _, addr in ipairs(data.addresses) do
      f:write(string.format("    %q,\n", addr))
    end
    f:write("  },\n")
    f:write("}\n")
  end
  f:close()
end

local function toggle_show_desktop()
  local hidden = read_desktop_hidden_state()

  if hidden and #hidden.addresses > 0 then
    for _, addr in ipairs(hidden.addresses) do
      hl.dispatch(hl.dsp.focus({ window = "address:" .. addr }))
      hl.dispatch(hl.dsp.window.move({ workspace = hidden.origin, follow = false }))
    end
    if hidden.focused then
      hl.dispatch(hl.dsp.focus({ window = "address:" .. hidden.focused }))
    end
    write_desktop_hidden_state(nil)
    return
  end

  local ws = hl.get_active_workspace()
  if not ws then
    return
  end

  local active = hl.get_active_window()
  local addresses = {}
  for _, w in ipairs(hl.get_workspace_windows(ws.name)) do
    table.insert(addresses, w.address)
  end

  for _, addr in ipairs(addresses) do
    hl.dispatch(hl.dsp.focus({ window = "address:" .. addr }))
    hl.dispatch(hl.dsp.window.move({ workspace = "special:hidden", follow = false }))
  end

  write_desktop_hidden_state({
    origin = ws.name,
    focused = active and active.address or nil,
    addresses = addresses,
  })
end

o.bind("SUPER + D", "Show desktop", toggle_show_desktop)

-- Vim-style global window focus that preserves application Ctrl shortcuts.
o.bind("ALT + H", "Focus on left window", hl.dsp.focus({ direction = "l" }))
o.bind("ALT + J", "Focus on below window", hl.dsp.focus({ direction = "d" }))
o.bind("ALT + K", "Focus on above window", hl.dsp.focus({ direction = "u" }))
o.bind("ALT + L", "Focus on right window", hl.dsp.focus({ direction = "r" }))

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Omarchy root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

-- Firefox tabs on Super+number; workspaces on Ctrl+number.
-- Replaces Omarchy's Super+1..9 workspace shortcuts.
local function firefox_numbered_tab(number)
  return function()
    local window = hl.get_active_window()
    if not window or string.lower(window.class or "") ~= "firefox" then
      return
    end

    -- Firefox on Linux uses Alt+1..8, and Alt+9 for the last tab.
    -- Match Omarchy's clipboard forwarding: explicit key down/up avoids
    -- stuck synthetic keys and excludes the physically held Super modifier.
    -- Physical number-row codes avoid layout-dependent keysym resolution.
    local key = "code:" .. tostring(number + 9)
    hl.dispatch(hl.dsp.send_key_state({ mods = "ALT", key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = "ALT", key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

for number = 1, 9 do
  local key = "code:" .. tostring(number + 9)
  o.rebind("SUPER + " .. key, "Firefox tab " .. (number == 9 and "last" or tostring(number)), firefox_numbered_tab(number))
  o.bind("CTRL + " .. key, "Switch to workspace " .. number, o.workspaces.focus(number))
end

-- LaunchKnife launcher (replaced oma-cast on ALT+SPACE).
o.bind("ALT + SPACE", "LaunchKnife", "sh -c 'date +%T.%3N >> $HOME/.cache/launchknife-diag/binds.log; exec $HOME/.local/bin/launchknife toggle'")

-- Rectangle-style floating-window shortcuts.
-- Tiled windows retain Omarchy's full-width and directional grouping actions.
local floating_snap = require("hypr.floating-snap")
o.bind("SUPER + ALT + C", "Center floating window", function()
  floating_snap.apply("center")
end)
o.rebind("SUPER + ALT + F", "Maximize floating window / full width tiled window", function()
  if not floating_snap.apply("maximize") then
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized" }))
  end
end)
for _, item in ipairs({
  { "LEFT", "left", "l" }, { "RIGHT", "right", "r" },
  { "UP", "top", "u" }, { "DOWN", "bottom", "d" },
}) do
  local key, action, direction = item[1], item[2], item[3]
  o.rebind("SUPER + ALT + " .. key, "Snap floating window " .. action .. " / group tiled window", function()
    if not floating_snap.apply(action) then
      hl.dispatch(hl.dsp.window.move({ into_group = direction }))
    end
  end)
end

-- Spectacle corners: Ctrl+Cmd+Left/Right for the top, add Shift for the bottom.
-- Tiled windows retain group focus and move-to-monitor.
for _, item in ipairs({
  { "LEFT", "left", "l", hl.dsp.group.prev() }, { "RIGHT", "right", "r", hl.dsp.group.next() },
}) do
  local key, side, direction, group_focus = item[1], item[2], item[3], item[4]
  o.rebind("SUPER + CTRL + " .. key, "Snap floating window top-" .. side .. " / group focus " .. side, function()
    if not floating_snap.apply("top-" .. side) then hl.dispatch(group_focus) end
  end)
  local to_monitor = o.workspaces.move_window_to_monitor(direction)
  o.rebind("SUPER + SHIFT + CTRL + " .. key, "Snap floating window bottom-" .. side .. " / move window to " .. side .. " monitor", function()
    if not floating_snap.apply("bottom-" .. side) then to_monitor() end
  end)
end

-- Swap workspace and window Tab navigation.
-- Replaces Super+Tab workspace cycling and Alt+Tab window cycling.
o.rebind("ALT + TAB", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))
o.rebind("ALT + SHIFT + TAB", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))
o.rebind("SUPER + TAB", "Focus on next window", function()
  hl.dispatch(hl.dsp.window.cycle_next())
  hl.dispatch(hl.dsp.window.bring_to_top())
end)
o.rebind("SUPER + SHIFT + TAB", "Focus on previous window", function()
  hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
  hl.dispatch(hl.dsp.window.bring_to_top())
end)

-- Dictation keys from before Alt + Space and Right Alt became the defaults.
-- Remove these lines to give the keys back to applications.
if o.dictation_installed and o.dictation_installed() then
  o.rebind("SUPER + CTRL + X", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end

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

-- Firefox tabs on Ctrl+number; workspaces on Alt+number, so Ctrl (crouch)
-- plus a number in games like CS2 never switches workspace. The Mac has its
-- own number keys, in its machine.lua.
local function firefox_numbered_tab(number)
  return function()
    local window = hl.get_active_window()
    if not window or string.lower(window.class or "") ~= "firefox" then
      return
    end

    -- Firefox on Linux uses Alt+1..8, and Alt+9 for the last tab.
    -- Match Omarchy's clipboard forwarding: explicit key down/up avoids
    -- stuck synthetic keys and excludes the physically held Ctrl modifier.
    -- Physical number-row codes avoid layout-dependent keysym resolution.
    local key = "code:" .. tostring(number + 9)
    hl.dispatch(hl.dsp.send_key_state({ mods = "ALT", key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = "ALT", key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

-- For machine.lua.
_G.firefox_numbered_tab = firefox_numbered_tab

for number = 1, 9 do
  local key = "code:" .. tostring(number + 9)
  o.bind("CTRL + " .. key, "Firefox tab " .. (number == 9 and "last" or tostring(number)), firefox_numbered_tab(number), { non_consuming = true })
  o.bind("ALT + " .. key, "Switch to workspace " .. number, o.workspaces.focus(number))
end

-- Omarchy's Quake console (Super + the key left of 1, § on the MacBook), but
-- an empty console starts its agent in ~/Code instead of ~/Work or $HOME.
-- A console that already has a window just shows or hides, as Omarchy's does.
local QCONSOLE = "special:qconsole"
local function toggle_qconsole()
  if #hl.get_workspace_windows(QCONSOLE) > 0 then
    hl.dispatch(hl.dsp.workspace.toggle_special("qconsole"))
  else
    -- Toggling first would create the console empty, and Omarchy would then
    -- start a second agent in $HOME. So start ours there unseen, and open the
    -- console once its window has arrived (giving up after 10 seconds).
    hl.exec_cmd("cd ~/Code && exec omarchy-agent --pick", { workspace = QCONSOLE .. " silent" })
    local tries = 0
    local function show_when_ready()
      tries = tries + 1
      local windows = hl.get_workspace_windows(QCONSOLE)
      if #windows > 0 then
        -- Started this way the window opens floating and centred; tile it so
        -- Omarchy lays the console out flush with the top.
        for _, window in ipairs(windows) do
          if window.floating then
            hl.dispatch(hl.dsp.window.float({ action = "off", window = "address:" .. window.address }))
          end
        end
        hl.dispatch(hl.dsp.workspace.toggle_special("qconsole"))
      elseif tries < 200 then
        hl.timer(show_when_ready, { timeout = 50, type = "oneshot" })
      end
    end
    show_when_ready()
  end
end
o.rebind("SUPER + code:49", "Toggle Quake console", toggle_qconsole)
-- Also reachable from scripts: hyprctl eval 'qconsole_toggle()'
_G.qconsole_toggle = toggle_qconsole

local function exists(path)
  local file = io.open(os.getenv("HOME") .. "/" .. path)
  if file then
    file:close()
  end
  return file ~= nil
end

-- LaunchKnife launcher on SUPER+SPACE (replaces the Omarchy menu there, which
-- stays where LaunchKnife isn't installed).
if exists(".local/bin/launchknife") then
  o.rebind("SUPER + SPACE", "LaunchKnife", "sh -c 'date +%T.%3N >> $HOME/.cache/launchknife-diag/binds.log; exec $HOME/.local/bin/launchknife toggle'")
end

-- Omarchy menu moved to CTRL+SPACE; tmux uses its secondary prefix (C-b) now.
-- Off while a game has focus: there it is crouch + jump.
local function game_focused()
  local window = hl.get_active_window()
  if not window then
    return false
  end
  return o.has_tag(window, "game") or window.class == "cs2"
end

local menu_key_on = nil
local function update_menu_key()
  local on = not game_focused()
  if on == menu_key_on then
    return
  end
  menu_key_on = on
  if on then
    o.rebind("CTRL + SPACE", "Omarchy menu", { menu = "root" })
  else
    hl.unbind("CTRL + SPACE")
  end
end
update_menu_key()
-- A game can get its tag just after it takes focus, so watch for that too.
for _, event in ipairs({ "window.active", "window.open", "window.close", "window.update_rules" }) do
  hl.on(event, update_menu_key)
end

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
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end

-- uSwitch window switcher, once `make install-omarchy` in its repo has put it
-- there. That command looks for this require, so keep its spelling.
if exists(".config/hypr/uswitch.lua") then
  require("hypr.uswitch")
end

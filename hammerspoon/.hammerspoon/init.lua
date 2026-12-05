--------------------------------------------------------------------------------
-- Browser routing
--
-- Set Hammerspoon as the default browser.
-- Open links in Firefox by default, or Chrome when Fn is held.
--------------------------------------------------------------------------------

local DEFAULT_BROWSER = "org.mozilla.firefox"
local FN_BROWSER      = "com.google.Chrome"

hs.urlevent.httpCallback = function(_scheme, _host, _params, fullURL)
    local mods = hs.eventtap.checkKeyboardModifiers()
    local bundleID = mods.fn and FN_BROWSER or DEFAULT_BROWSER
    hs.urlevent.openURLWithBundle(fullURL, bundleID)
end


--------------------------------------------------------------------------------
-- Spaces
--
-- Ctrl + Alt + Shift + ← → moves the focused window between macOS Spaces
-- and follows the window to the destination Space.
--------------------------------------------------------------------------------

local spaces = require("hs.spaces")

local function moveWindowToAdjacentSpace(direction)
    local win = hs.window.focusedWindow()
    if not win then return end

    local currentSpace = spaces.windowSpaces(win:id())[1]
    if not currentSpace then return end

    local screen = win:screen()
    local spaceList = spaces.spacesForScreen(screen)
    if not spaceList then return end

    local currentIndex
    for i, spaceId in ipairs(spaceList) do
        if spaceId == currentSpace then
            currentIndex = i
            break
        end
    end

    if not currentIndex then return end

    local targetIndex = currentIndex + direction
    if targetIndex < 1 or targetIndex > #spaceList then return end

    local targetSpace = spaceList[targetIndex]

    spaces.moveWindowToSpace(win:id(), targetSpace)
    spaces.gotoSpace(targetSpace)
end

-- Move focused window to previous / next Space
hs.hotkey.bind({"ctrl", "alt", "shift"}, "Left", function()
    moveWindowToAdjacentSpace(-1)
end)

hs.hotkey.bind({"ctrl", "alt", "shift"}, "Right", function()
    moveWindowToAdjacentSpace(1)
end)

-- Jump straight to the nth Space on the active screen with Ctrl + <number>.
-- Spaces are per-display, so we resolve the display from the focused window and
-- fall back to the main screen when nothing is focused. Ctrl + 0 goes to the
-- 10th. These are global, so they take precedence over any app binding.
local function gotoSpace(index)
    local win = hs.window.focusedWindow()
    local screen = win and win:screen() or hs.screen.mainScreen()
    if not screen then return end

    local spaceList = spaces.spacesForScreen(screen)
    local target = spaceList and spaceList[index]
    if not target then return end

    local ok, err = spaces.gotoSpace(target)
    if not ok then
        print("gotoSpace(" .. index .. ") failed: " .. tostring(err))
        hs.alert.show("Space jump failed: " .. tostring(err), 2)
    end
end

for i = 1, 9 do
    local index = i -- capture per-iteration; Lua closures share the loop variable
    hs.hotkey.bind({"ctrl"}, tostring(i), function() gotoSpace(index) end)
end

hs.hotkey.bind({"ctrl"}, "0", function() gotoSpace(10) end)


--------------------------------------------------------------------------------
-- App launcher: Escape as a leader key
--
-- Caps Lock is remapped to Escape in macOS keyboard settings, so it reaches
-- Hammerspoon as a plain Escape. We treat a bare Escape as a hold-modifier:
-- hold it and press a number to focus/launch the matching app.
--
-- Escape is a normal key, not a modifier, so we can only chord it by holding the
-- Escape event back until release. On release, if no number was pressed, we
-- re-emit a real Escape so its usual behaviour still works. Trade-off: a plain
-- (un-chorded) Escape now fires on key-release instead of key-press.
--
-- Modified Escapes (e.g. Cmd+Escape, used below for cmux) are passed straight
-- through so their own bindings keep working.
--------------------------------------------------------------------------------

local LEADER_APPS = {
    ["1"] = "org.mozilla.firefox",  -- Firefox
    ["2"] = "com.cmuxterm.app",     -- cmux
    ["3"] = "com.spotify.client",   -- Spotify
    ["4"] = "com.google.Chrome.app.loodompmajbahfonikbebnocfkmplgah", -- Caly
}

local ESCAPE_KEYCODE   = hs.keycodes.map["escape"]
local SYNTHETIC_MARKER = 0x4C454144 -- "LEAD"; tags Escapes we re-emit ourselves
local USER_DATA        = hs.eventtap.event.properties.eventSourceUserData

local escapeSwallowed   = false -- we are holding an un-modified Escape
local escapeUsedAsLeader = false -- a number was pressed during this hold

escapeLeaderTap = hs.eventtap.new(
    { hs.eventtap.event.types.keyDown, hs.eventtap.event.types.keyUp },
    function(event)
        -- Ignore the Escape events we synthesize ourselves.
        if event:getProperty(USER_DATA) == SYNTHETIC_MARKER then return false end

        local keyCode = event:getKeyCode()
        local isDown  = event:getType() == hs.eventtap.event.types.keyDown

        if keyCode == ESCAPE_KEYCODE then
            if isDown then
                -- Only engage on a bare Escape; let modified ones pass through.
                if not event:getFlags():containExactly({}) then
                    escapeSwallowed = false
                    return false
                end
                escapeSwallowed   = true
                escapeUsedAsLeader = false
                return true -- hold it back; decide on release
            else
                if not escapeSwallowed then return false end
                escapeSwallowed = false
                if not escapeUsedAsLeader then
                    -- Re-emit a real Escape so a plain tap still works.
                    for _, down in ipairs({ true, false }) do
                        local e = hs.eventtap.event.newKeyEvent({}, "escape", down)
                        e:setProperty(USER_DATA, SYNTHETIC_MARKER)
                        e:post()
                    end
                end
                return true
            end
        end

        -- A number pressed while Escape is held -> launch its app.
        if isDown and escapeSwallowed then
            for key, bundleID in pairs(LEADER_APPS) do
                if keyCode == hs.keycodes.map[key] then
                    escapeUsedAsLeader = true
                    hs.application.launchOrFocusByBundleID(bundleID)
                    return true
                end
            end
        end

        return false
    end
)
escapeLeaderTap:start()


--------------------------------------------------------------------------------
-- App launcher: Fn + Cmd + number
--
-- hs.hotkey cannot bind Fn (the Carbon hotkey API has no Fn modifier), so we
-- read the raw event flags instead. A plain Cmd + number does not match and
-- passes through, so browser tab switching keeps working.
--
-- Some external keyboards handle Fn in firmware and never send it to macOS.
--------------------------------------------------------------------------------

local FN_CMD_APPS = {
    ["1"] = "org.mozilla.firefox",  -- Firefox
    ["2"] = "com.apple.iCal",       -- Calendar
}

fnCmdAppTap = hs.eventtap.new(
    { hs.eventtap.event.types.keyDown },
    function(event)
        if not event:getFlags():containExactly({"cmd", "fn"}) then return false end

        local keyCode = event:getKeyCode()
        for key, bundleID in pairs(FN_CMD_APPS) do
            if keyCode == hs.keycodes.map[key] then
                hs.application.launchOrFocusByBundleID(bundleID)
                return true
            end
        end

        return false
    end
)
fnCmdAppTap:start()


--------------------------------------------------------------------------------
-- cmux hotkey window
--
-- Cmd + Escape shows/hides cmux, mimicking iTerm's hotkey window. cmux reads the
-- Ghostty config for fonts/themes only, so the global hotkey lives here instead.
--------------------------------------------------------------------------------

local CMUX_BUNDLE_ID = "com.cmuxterm.app"

hs.hotkey.bind({"cmd"}, "escape", function()
    local cmux = hs.application.get(CMUX_BUNDLE_ID)
    if not cmux then
        -- Only toggle an already-running cmux; never launch it.
        return
    end
    if cmux:isFrontmost() then
        cmux:hide()
    else
        cmux:activate()
    end
end)


--------------------------------------------------------------------------------
-- cmux keys: opacity toggle (Cmd+U), alternate workspace (Cmd+Shift+1) and
-- pane swap (Cmd+Shift+← →)
--
-- cmux has no native opacity-toggle action and ignores Ghostty's
-- `toggle_background_opacity` keybind, so we write a local runtime override and
-- live-reload cmux. It also has no last-workspace action, and its
-- `shortcuts.bindings` only accepts its own built-in action ids, so the
-- alternate-workspace pair is tracked by a script here instead. Pane swap has
-- a CLI command but no shortcut or palette entry, and it needs a target pane, so
-- a script picks the neighbour on that side.
--
-- We want these keys only inside cmux (Cmd+U is "underline" elsewhere).
-- A global hotkey would swallow it everywhere, so we watch key events and decide
-- per keypress, checking the frontmost app only at the moment Cmd+U is pressed.
--
-- An earlier version enabled/disabled a real hotkey from hs.application.watcher
-- instead. That desynced: apps that activate transiently disable the hotkey, and
-- cmux emits no further `activated` because it never actually lost focus, so
-- Cmd+U stayed dead until you switched away and back.
--------------------------------------------------------------------------------

local opacityScript   = os.getenv("HOME") .. "/.local/bin/cmux-opacity-toggle"
local alternateScript = os.getenv("HOME") .. "/.local/bin/cmux-alternate-workspace"
local swapPaneScript  = os.getenv("HOME") .. "/.local/bin/cmux-swap-pane"
local U_KEYCODE       = hs.keycodes.map["u"]
local ONE_KEYCODE     = hs.keycodes.map["1"]
local LEFT_KEYCODE    = hs.keycodes.map["left"]
local RIGHT_KEYCODE   = hs.keycodes.map["right"]
local cmuxTasks       = {}

local function runCmuxScript(script, label, args)
    if cmuxTasks[script] and cmuxTasks[script]:isRunning() then return end

    cmuxTasks[script] = hs.task.new(script, function(exitCode, _stdout, stderr)
        if exitCode ~= 0 then
            hs.alert.show(label .. " failed")
            print(stderr)
        end
        cmuxTasks[script] = nil
    end, args)

    if cmuxTasks[script] then cmuxTasks[script]:start() end
end

cmuxKeyTap = hs.eventtap.new(
    { hs.eventtap.event.types.keyDown },
    function(event)
        local code = event:getKeyCode()
        local isArrow = code == LEFT_KEYCODE or code == RIGHT_KEYCODE
        if code ~= U_KEYCODE and code ~= ONE_KEYCODE and not isArrow then return false end

        local flags = event:getFlags()
        local isOpacity   = code == U_KEYCODE and flags:containExactly({"cmd"})
        local isAlternate = code == ONE_KEYCODE and flags:containExactly({"cmd", "shift"})
        -- macOS tags arrow keys with the Fn flag, so allow it alongside Cmd+Shift.
        local isSwap = isArrow and (flags:containExactly({"cmd", "shift"})
            or flags:containExactly({"cmd", "shift", "fn"}))
        if not isOpacity and not isAlternate and not isSwap then return false end

        -- Only now is it worth asking who is frontmost.
        local app = hs.application.frontmostApplication()
        if not app or app:bundleID() ~= CMUX_BUNDLE_ID then return false end

        if isOpacity then
            runCmuxScript(opacityScript, "cmux opacity toggle")
        elseif isAlternate then
            runCmuxScript(alternateScript, "cmux alternate workspace")
        else
            local direction = code == LEFT_KEYCODE and "left" or "right"
            runCmuxScript(swapPaneScript, "cmux pane swap", { direction })
        end

        return true -- cmux binds none of these keys itself, so swallow them
    end
)
cmuxKeyTap:start()


--------------------------------------------------------------------------------
-- Tickoist tab focus
--
-- Cmd + § focuses Firefox and jumps to the pinned Tickoist tab, giving the
-- browser-tab setup a global shortcut. It does nothing when Firefox is not
-- running.
--
-- Tapping it again while Firefox is frontmost returns to the app that was
-- focused before the first tap, so the shortcut toggles in and back out.
--
-- macOS reports the key left of "1" on ISO keyboards as kVK_ISO_Section. Its
-- name in hs.keycodes.map depends on the active layout, so we fall back to the
-- raw keycode.
--------------------------------------------------------------------------------

local TICKOIST_FIREFOX_BUNDLE_ID = "org.mozilla.firefox"
local TICKOIST_TAB_INDEX         = "2" -- Cmd+<n> selects the nth Firefox tab
local SECTION_KEY                = hs.keycodes.map["§"] or 10

-- Bundle ID of the app to restore when the shortcut is tapped a second time.
local tickoistReturnBundleID = nil

hs.hotkey.bind({"cmd"}, SECTION_KEY, function()
    local firefox = hs.application.get(TICKOIST_FIREFOX_BUNDLE_ID)
    if not firefox then return end -- only act when Firefox is already running

    local front = hs.application.frontmostApplication()

    -- Tapping again while Firefox is frontmost returns to the previous app.
    if front and front:bundleID() == TICKOIST_FIREFOX_BUNDLE_ID then
        local bundleID = tickoistReturnBundleID
        tickoistReturnBundleID = nil
        if bundleID then
            hs.application.launchOrFocusByBundleID(bundleID)
        end
        return
    end

    -- First tap: remember where we came from, then jump to the Tickoist tab.
    if front then tickoistReturnBundleID = front:bundleID() end

    firefox:activate()

    -- Wait until Firefox is actually frontmost before switching tabs, otherwise
    -- the keypress could land in whatever app was focused before.
    hs.timer.waitUntil(
        function() return firefox:isFrontmost() end,
        function()
            hs.eventtap.keyStroke({"cmd"}, TICKOIST_TAB_INDEX, 0)
        end,
        0.02 -- poll interval
    )
end)

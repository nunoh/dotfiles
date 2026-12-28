-- Floating windows reopen where they were last closed, per app.
--
-- When a floating window closes, its position and size are saved under its
-- app's class, and a window rule opens that app's next window right there.
--
-- Only windows that floating mode itself placed (tagged omarchy-mode-opened)
-- are saved and placed, so dialogs and apps with placement rules of their own,
-- such as Tickoist, keep theirs. A second window of an app that is already
-- open keeps Omarchy's cascade, so the two don't land on top of each other.
--
-- Saved positions live in ~/.local/state/hypr/window-positions.lua, so they
-- survive config reloads and logging out.

local STATE_DIR = os.getenv("HOME") .. "/.local/state/hypr"
local STATE_FILE = STATE_DIR .. "/window-positions.lua"
local OPENED_TAG = "omarchy-mode-opened"

local function has_tag(window, wanted)
  for _, tag in ipairs(window.tags or {}) do
    if tag:gsub("%*$", "") == wanted then
      return true
    end
  end
  return false
end

local function load()
  local chunk = loadfile(STATE_FILE)
  if not chunk then
    return {}
  end
  local ok, data = pcall(chunk)
  return ok and type(data) == "table" and data or {}
end

local function save(positions)
  os.execute("mkdir -p '" .. STATE_DIR .. "'")
  local file = io.open(STATE_FILE, "w")
  if not file then
    return
  end
  file:write("return {\n")
  local classes = {}
  for class in pairs(positions) do
    table.insert(classes, class)
  end
  table.sort(classes)
  for _, class in ipairs(classes) do
    local p = positions[class]
    file:write(string.format("  [%q] = { x = %d, y = %d, width = %d, height = %d },\n", class, p.x, p.y, p.width, p.height))
  end
  file:write("}\n")
  file:close()
end

local function class_of(window)
  local class = window.class or ""
  if class == "" then
    class = window.initial_class or ""
  end
  return class
end

local function other_window_of(window)
  local class = class_of(window)
  for _, other in ipairs(hl.get_windows()) do
    if other.address ~= window.address and class_of(other) == class then
      return true
    end
  end
  return false
end

-- Each saved app gets a window rule that opens it at its saved spot from the
-- first frame, so it pops in there rather than opening in the centre and
-- moving. The rule matches Omarchy's floating-mode tag, so it takes over only
-- where floating mode would have centred the window.
local rule_names = {}
local next_rule = 0

local function escape(text)
  return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?%{%}%|\\]", "\\%0"))
end

local function set_rule(class, spot, enabled)
  local name = rule_names[class]
  if not name then
    next_rule = next_rule + 1
    name = "remember-position-" .. next_rule
    rule_names[class] = name
  end
  if not enabled then
    hl.window_rule({ name = name, enabled = false })
    return
  end
  hl.window_rule({
    name = name,
    enabled = true,
    match = { class = "^" .. escape(class) .. "$", tag = OPENED_TAG },
    size = string.format("%d %d", spot.width, spot.height),
    move = string.format("%d %d", spot.x, spot.y),
  })
end

local function remember(window)
  local class = class_of(window)
  if class == "" or not window.floating or (window.fullscreen or 0) ~= 0 then
    return
  end
  if not has_tag(window, OPENED_TAG) then
    return
  end
  if not (window.at and window.size) or window.size.x < 1 or window.size.y < 1 then
    return
  end
  local monitor = window.monitor
  local spot = {
    x = window.at.x - (monitor and monitor.x or 0),
    y = window.at.y - (monitor and monitor.y or 0),
    width = window.size.x,
    height = window.size.y,
  }
  local positions = load()
  positions[class] = spot
  save(positions)
  -- The next window opens at the spot only if none of the app's is still open:
  -- a second one keeps Omarchy's cascade instead of covering the first.
  if not other_window_of(window) then
    set_rule(class, spot, true)
  end
end

-- Once the app has a window open, its next one cascades like any other.
local function opened(window)
  local class = class_of(window)
  if rule_names[class] then
    set_rule(class, nil, false)
  end
end

-- Rules for every saved app whose windows are all closed.
local open_classes = {}
for _, window in ipairs(hl.get_windows()) do
  open_classes[class_of(window)] = true
end
for class, spot in pairs(load()) do
  if not open_classes[class] then
    set_rule(class, spot, true)
  end
end

hl.on("window.close", remember)
hl.on("window.open", opened)

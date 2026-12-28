-- Rectangle-style geometry for floating windows. No external process needed.
local M = {}
local cycles = {}
local fractions = { 1 / 2, 1 / 3, 2 / 3 }
local function round(n) return math.floor(n + 0.5) end

local function title_height(window)
  if not (hl.plugin and hl.plugin.hyprbars) then return 0 end
  if not hl.get_config("plugin.hyprbars.enabled") then return 0 end
  for _, tag in ipairs(window.tags or {}) do
    if tag:gsub("%*$", "") == "omarchy-floating-workspace" then
      return tonumber(hl.get_config("plugin.hyprbars.bar_height")) or 30
    end
  end
  return 0
end

function M.workarea(monitor)
  local width, height = monitor.width, monitor.height
  if monitor.transform % 2 == 1 then width, height = height, width end
  local reserved = monitor.reserved
  return {
    x = monitor.x + reserved.left,
    y = monitor.y + reserved.top,
    width = round(width / monitor.scale) - reserved.left - reserved.right,
    height = round(height / monitor.scale) - reserved.top - reserved.bottom,
  }
end

-- Geometry describes the complete window, including borders and title bar.
function M.target(area, action, fraction, current)
  local box = { x = area.x, y = area.y, width = area.width, height = area.height }
  if action == "center" then
    box.width, box.height = current.width, current.height
    box.x = area.x + round((area.width - box.width) / 2)
    box.y = area.y + round((area.height - box.height) / 2)
  elseif action == "left" or action == "right" then
    box.width = round(area.width * fraction)
    if action == "right" then box.x = area.x + area.width - box.width end
  elseif action == "top" or action == "bottom" then
    box.height = round(area.height / 2)
    if action == "bottom" then box.y = area.y + area.height - box.height end
  elseif action:match("^top%-") or action:match("^bottom%-") then
    box.width, box.height = round(area.width / 2), round(area.height / 2)
    if action:match("right$") then box.x = area.x + area.width - box.width end
    if action:match("^bottom") then box.y = area.y + area.height - box.height end
  end
  return box
end

function M.apply(action)
  local window = hl.get_active_window()
  if not window or not window.floating then return false end
  local monitor = window.monitor or hl.get_active_monitor()
  if not monitor then return false end
  local border = tonumber(hl.get_config("general.border_size")) or 0
  local title = title_height(window)
  local area = M.workarea(monitor)
  local current = {
    width = window.size.x + border * 2,
    height = window.size.y + border * 2 + title,
  }
  local index = 1
  local previous = cycles[window.address]
  if action == "left" or action == "right" then
    -- Continue only when this window still has the previous snapped geometry.
    -- Moving/resizing it manually or changing monitors starts again at half.
    if previous and previous.action == action
      and math.abs(window.at.x - previous.x) <= 3
      and math.abs(window.at.y - previous.y) <= 3
      and math.abs(window.size.x - previous.width) <= 3
      and math.abs(window.size.y - previous.height) <= 3 then
      index = previous.index % #fractions + 1
    end
  end
  if (window.fullscreen or 0) ~= 0 then
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset", window = window }))
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = window }))
  end
  local box = M.target(area, action, fractions[index], current)
  local width = math.max(1, box.width - border * 2)
  local height = math.max(1, box.height - border * 2 - title)
  local x, y = box.x + border, box.y + border + title
  if action ~= "center" then
    hl.dispatch(hl.dsp.window.resize({ x = width, y = height, relative = false, window = window }))
  end
  hl.dispatch(hl.dsp.window.move({ x = x, y = y, relative = false, window = window }))
  cycles[window.address] = { action = action, index = index, x = x, y = y, width = width, height = height }
  return true
end

return M

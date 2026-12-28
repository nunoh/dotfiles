-- mac: settings for this machine only. Loaded by hyprland.lua after the
-- shared overrides.

-- The built-in keyboard is a Portuguese Mac one.
hl.config({
  input = {
    kb_variant = "mac",
  },
})

-- Trackpad as on macOS: natural scrolling, two-finger right
-- click (Omarchy's default), tap to click (Hyprland's) and three-finger drag.
hl.config({
  input = {
    touchpad = {
      natural_scroll = true,
      drag_3fg = 1,
    },
  },
})

-- Three-finger drag needs three fingers free, so move Omarchy's three-finger
-- gestures off, and swipe between workspaces with four fingers as on macOS.
for _, direction in ipairs({ "left", "right", "up", "down" }) do
  hl.gesture({ fingers = 3, direction = direction, action = "unset" })
end
for _, direction in ipairs({ "left", "right" }) do
  hl.gesture({ fingers = 4, direction = direction, action = "unset" })
end
hl.gesture({ fingers = 4, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ workspace = "r-1" })) end })
hl.gesture({ fingers = 4, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ workspace = "r+1" })) end })

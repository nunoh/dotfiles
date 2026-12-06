-- pc: settings for this machine only. Loaded by hyprland.lua after the
-- shared overrides.

-- The HE68 Lite reports Alt and Win swapped in hardware (Win sends Alt_L,
-- Alt sends Super_L), so swap them back on that keyboard only. kb_options
-- replaces the shared value, so repeat the shared options first.
-- Device names: hyprctl devices
for _, name in ipairs({
  "-------he68-lite",
  "-------he68-lite-keyboard",
  "-------he68-lite-consumer-control",
  "-------he68-lite-system-control",
}) do
  hl.device({
    name = name,
    kb_options = "caps:escape,shift:both_capslock_cancel,altwin:swap_lalt_lwin",
  })
end

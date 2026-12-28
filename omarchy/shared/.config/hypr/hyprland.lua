-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- No titlebars on floating windows: Omarchy turns hyprbars on in toggles above,
-- so switch it back off here. Move with Super + drag, close with Super + W.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = { enabled = false } } })
end

-- Floating windows reopen where they were last closed, per app.
require("hypr.remember-position")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Optional extras, each loaded only when it exists:
--   machine.lua  this machine's settings, stowed from omarchy/<machine>
--   local.lua    machine-local extras that stay out of the dotfiles
local function require_if_present(name)
  local file = io.open(os.getenv("HOME") .. "/.config/hypr/" .. name .. ".lua")
  if file then
    file:close()
    require("hypr." .. name)
  end
end
require_if_present("machine")
require_if_present("local")

-- herdr-app embeds Ghostty but has its own class, so tag it as a terminal:
-- Super+C/V then send Ctrl+Shift+C/V instead of Ctrl+C (interrupt) / Ctrl+V.
o.window("herdr-app", { tag = "+terminal" })

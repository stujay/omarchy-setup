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

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Pin apps to specific workspaces (i3 muscle memory: 0 → workspace 10)
-- Using raw Hyprland windowrulev2 for reliable workspace pinning
hl.window_rule({ match = { class = "org.telegram.desktop" }, workspace = "10" })
hl.window_rule({ match = { class = "discord" }, workspace = "9" })  -- SUPER + 9
hl.window_rule({ match = { class = "chromium" }, workspace = "2" })
-- OpenCode is a CLI tool (terminal-based), no window class to target for workspace 3

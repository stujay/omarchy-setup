-- Unbind default Google Maps shortcut on Super + Shift + S
hl.unbind("SUPER + SHIFT + S")

-- Region screenshot -> saves PNG and copies straight to Wayland clipboard
o.bind("SUPER + SHIFT + S", "Screenshot region to clipboard", "bash -c 'mkdir -p ~/Pictures/Screenshots && FILE=~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png && grim -g \"$(slurp)\" \"$FILE\" && wl-copy --type image/png < \"$FILE\"'")

-- Telegram launcher (was: Move window to workspace 10)
hl.unbind("SUPER + SHIFT + code:19")
o.bind("SUPER + SHIFT + code:19", "Telegram desktop", { launch = "telegram-desktop" })

-- ── Direct language jump shortcuts ──────────────────────────────────
-- Ctrl+Alt+<num> → switch to IM at that index in the fcitx5 profile
-- Uses busctl to call SetCurrentIM on fcitx5's D-Bus API.
--
-- Index mapping (see ~/.config/fcitx5/profile):
--   0 = English (AltGr)    1 = English (plain)    2 = Thai
--   3 = Chinese Pinyin     4 = Sanskrit/Hindi      5 = Lao
--   6 = Vietnamese         7 = Japanese            8 = Korean
--   9 = Russian           10 = Jawi               11 = Burmese
--  12 = Khmer             13 = Cantonese Pinyin   14 = Arabic

-- Direct IM switch via fcitx5 D-Bus API (SetCurrentIM works live)
local function im(im_name)
  return "busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 SetCurrentIM s " .. im_name
end

o.bind("SUPER + ALT + 1", "IM: English (AltGr)", im("keyboard-us-altgr-intl"))
o.bind("SUPER + ALT + 2", "IM: Thai", im("keyboard-th"))
o.bind("SUPER + ALT + 3", "IM: Chinese Pinyin", im("pinyin"))
o.bind("SUPER + ALT + 4", "IM: Sanskrit/Hindi", im("m17n_hi_inscript"))
o.bind("SUPER + ALT + 5", "IM: Lao", im("keyboard-la"))
o.bind("SUPER + ALT + 6", "IM: Vietnamese", im("unikey"))
o.bind("SUPER + ALT + 7", "IM: Japanese", im("mozc"))
o.bind("SUPER + ALT + 8", "IM: Korean", im("hangul"))
o.bind("SUPER + ALT + 9", "IM: Russian", im("keyboard-ru"))
o.bind("SUPER + ALT + 0", "IM: Jawi (Arabic Malay)", im("keyboard-my"))

-- SUPER+W → toggle grouping (not close window! i3 muscle memory)
hl.unbind("SUPER + W")
o.bind("SUPER + W", "Toggle window grouping", hl.dsp.group.toggle())

-- Browser launcher (like Cmd+B on Mac)
o.bind("SUPER + B", "Browser", { launch = "chromium" })

-- SUPER+SHIFT+ALT+S -> saves region to file + copies path to clipboard (for vision analysis)
o.bind("SUPER + SHIFT + ALT + S", "Screenshot region to file", "bash -c 'mkdir -p ~/Pictures/Screenshots && FILE=~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png && grim -g \"$(slurp)\" \"$FILE\" && echo -n \"$FILE\" | wl-copy && notify-send \"Screenshot saved\" \"$FILE\"'")

-- Fullscreen screenshot -> saves to file + copies path to clipboard
o.bind("SUPER + CTRL + SHIFT + S", "Screenshot fullscreen to file", "bash -c 'mkdir -p ~/Pictures/Screenshots && FILE=~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png && grim \"$FILE\" && echo -n \"$FILE\" | wl-copy && notify-send \"Screenshot saved\" \"$FILE\"'")

-- ── Extra workspaces on Super + F1..F5 (Shift moves the window there) ──
-- Named, so Omarchy's per-monitor 1-10 blocks leave them alone.
for i = 1, 5 do
  local ws = "name:F" .. i
  o.bind("SUPER + F" .. i, "Workspace F" .. i, hl.dsp.focus({ workspace = ws }))
  o.bind("SUPER + SHIFT + F" .. i, "Move window to workspace F" .. i, hl.dsp.window.move({ workspace = ws }))
end

-- Exposé plugin (mission-control-style overview of every window/workspace)
o.bind("SUPER + E", "Exposé", hl.dsp.event("expose.window-overview:toggle"))

-- Jump straight into Herdr: a plain terminal attaching to the running
-- Herdr session, landing on whichever pane was last focused there.
o.bind("SUPER + H", "Herdr orchestrator", "omarchy-launch-terminal -- herdr")

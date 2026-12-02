-- Monitor layout, from conf.d/monitors.conf, same four layers in the same order.
-- Precedence still works out as in hyprlang: lookup takes the last-registered rule
-- that names the monitor. One difference: hl.monitor() on an output that already
-- has a rule merges into that rule instead of replacing it, so turning an output
-- back on at runtime needs an explicit `disabled = false`.

-- Layer 1: EDID-based defaults, cable-swap-safe: they follow each panel whichever
-- port it is plugged into.
hl.monitor({ output = "desc:Iiyama North America PL2470H", mode = "1920x1080@60", position = "0x0", scale = 1 })
hl.monitor({ output = "desc:Samsung Electric Company C24F390", mode = "1920x1080@60", position = "1920x0", scale = 1 })
hl.monitor({ output = "desc:Samsung Electric Company S24E450", mode = "1920x1080@60", position = "3840x0", scale = 1 })

-- Layer 2: nwg-displays port overrides (Super+Shift+M). nwg-displays 0.5 writes
-- monitors.conf and this .lua twin together on every apply, and only the twin can
-- load now. Absolute require so Hyprland watches the file, and so the name cannot
-- resolve to this module when the file is verified on its own.
pcall(require, "~/.config/hypr/monitors")

-- Layer 3: lid-manager's eDP-1 decision, after nwg so it always wins for eDP-1.
local lid = os.getenv("HOME") .. "/.cache/hypr/lid-preboot.lua"
local lid_ok, lid_err = pcall(dofile, lid)

-- Layer 4: catchall, auto-enable any unknown monitor. Named rules are always tried
-- before the empty-output one, so its place in the list does not matter.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- A missing file only means hypr-monitor-preboot.service has not run yet. A file
-- that exists but fails to load has to reach the error overlay.
if not lid_ok and not tostring(lid_err):find("^cannot open ") then
    error(lid_err, 0)
end

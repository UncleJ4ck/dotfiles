-- Additions on top of the 1:1 port of the hyprlang config. Drop the require in
-- hyprland.lua to remove all of them.

local ws = require("modules.workspaces")
local bind = require("modules.keybinds").bind

-- Gestures became explicit in 0.51 and the old config never declared one, so the
-- swipe settings in input.lua did nothing. The swipe runs the same linked cycle as
-- SUPER+TAB, so both monitors switch together; the built-in "workspace" action
-- would move only the one under the cursor.
hl.gesture({ fingers = 3, direction = "left", action = function() ws.cycle(1) end })
hl.gesture({ fingers = 3, direction = "right", action = function() ws.cycle(-1) end })
hl.gesture({ fingers = 3, direction = "up", action = "special", workspace_name = "magic" })
-- held SUPER so a plain pinch still reaches the browser
hl.gesture({ fingers = 2, direction = "pinch", mods = "SUPER", action = "cursor_zoom", zoom_level = 1, mode = "live" })

-- Performance mode: drops what each frame spends on looks. Turning it off reloads,
-- which rebuilds every value from the modules, so nothing needs remembering here;
-- the reload also recreates this state, so `on` starts false again.
local on = false
bind("SUPER + ALT + G", function()
    on = not on
    if not on then
        hl.dispatch(hl.dsp.reload_config())
        return
    end
    hl.config({
        animations = { enabled = false },
        decoration = {
            rounding = 0,
            dim_inactive = false,
            blur = { enabled = false },
            shadow = { enabled = false },
        },
        general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
    })
    hl.notification.create({ text = "Performance mode on (SUPER+ALT+G to leave)", timeout = 2500, icon = "ok" })
end, { description = "Performance mode: no animations, blur, shadows, gaps" })

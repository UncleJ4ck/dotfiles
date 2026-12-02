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
-- up opens the scratchpad, down closes whichever special workspace is open; the
-- built-in "special" action is a toggle, so down would have had nothing to undo
local function scratch_show()
    if not hl.get_active_special_workspace() then hl.dispatch(hl.dsp.workspace.toggle_special("magic")) end
end
local function scratch_hide()
    local w = hl.get_active_special_workspace()
    if w then hl.dispatch(hl.dsp.workspace.toggle_special((w.name:gsub("^special:", "")))) end
end
hl.gesture({ fingers = 3, direction = "up", action = scratch_show })
hl.gesture({ fingers = 3, direction = "down", action = scratch_hide })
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

return { scratch_show = scratch_show, scratch_hide = scratch_hide }

-- Keybindings, from conf.d/keybinds.conf.
-- Every keyboard bind carries a description so the Super+I viewer reads in plain
-- language. In Lua mode `hyprctl binds` reports a dispatcher as an opaque ref
-- (`HL.Dispatcher(exec_cmd)`, arg = ref id), so the description is the only
-- readable field the viewer has left.

local mainMod = "SUPER"

local terminal    = "uwsm app -- kitty"
local menu        = "uwsm app -- rofi -show drun"
local browser     = "uwsm app -- firefox"
local filemanager = "uwsm app -- thunar"

-- Hyprland's require raises only when the file is missing; a module that errors
-- while loading is reported to configerrors and comes back as {}. Catch the first
-- case so every bind that does not need workspaces still registers.
local ws_ok, ws = pcall(require, "modules.workspaces")

local M = {}

-- Dispatchers by the (modmask, key, submap) triple `hyprctl -j binds` reports,
-- which reads the same CBind fields as the HL.Keybind that hl.bind returns. The
-- Super+I viewer has nothing else to re-run a pick with: in Lua mode the
-- dispatcher and arg it sees are an opaque name and a ref id.
local registry = {}

local function slot(modmask, key, submap)
    return ("%d\0%s\0%s"):format(modmask, key, submap)
end

-- Config errors from a bad bind name this line rather than the caller; the
-- message still carries the offending key or dispatcher argument.
local function bind(keys, dispatcher, opts)
    local kb = hl.bind(keys, dispatcher, opts)
    if kb then
        registry[slot(kb.modmask, kb.key, kb.submap)] = dispatcher
    end
    return kb
end

-- Runs a bind the way its keypress would. Called by the viewer through
-- `hyprctl eval`, which reads it from package.loaded and never requires it:
-- require would execute this file again, registering every bind twice, under
-- any name it is not cached as.
-- for modules that add binds later and still want them runnable from Super+I
M.bind = bind

function M.run(modmask, key, submap)
    submap = submap or ""
    local d = math.type(modmask) == "integer" and type(key) == "string" and type(submap) == "string"
        and registry[slot(modmask, key, submap)]
    if not d then
        error(("keybinds.run: no bind for modmask %s, key %q, submap %q"):format(tostring(modmask), tostring(key), tostring(submap)), 0)
    end
    if type(d) == "function" then
        return d()
    end
    return hl.dispatch(d)
end

-- Application launchers
bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal), { description = "Open terminal (console / shell / kitty)" })
bind(mainMod .. " + D", hl.dsp.exec_cmd(menu), { description = "App launcher (run / launch apps / menu)" })
bind(mainMod .. " + F", hl.dsp.exec_cmd(browser), { description = "Open browser (firefox / web / internet)" })
bind(mainMod .. " + E", hl.dsp.exec_cmd(filemanager), { description = "Open file manager (files / thunar / explorer)" })
bind(mainMod .. " + T", hl.dsp.exec_cmd("uwsm app -- kitty -e nvim"), { description = "Open editor (nvim)" })

-- Window management
bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Close window (quit / kill active)" })
bind(mainMod .. " + M", hl.dsp.exec_cmd("uwsm stop"), { description = "Exit Hyprland session" })
bind(mainMod .. " + SHIFT + F", hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating (unfloat / tiled / free move)" })
bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Toggle pseudo-tile" })
bind(mainMod .. " + B", hl.dsp.layout("togglesplit"), { description = "Toggle split direction" })
bind(mainMod .. " + CTRL + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Fullscreen (maximize)" })
bind(mainMod .. " + X", hl.dsp.window.pin(), { description = "Pin window (all workspaces)" })

-- Focus: arrows, then vim keys
bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }), { description = "Focus down" })

bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }), { description = "Focus down" })

-- Window movement
bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }), { description = "Move window left" })
bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }), { description = "Move window right" })
bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }), { description = "Move window up" })
bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }), { description = "Move window down" })

bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }), { description = "Move window left" })
bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }), { description = "Move window right" })
bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }), { description = "Move window up" })
bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }), { description = "Move window down" })

-- Window resize. resizeactive took a delta; without relative = true the
-- dispatcher reads x/y as an absolute size and refuses -50 at keypress.
local function resize_by(x, y)
    return hl.dsp.window.resize({ x = x, y = y, relative = true })
end

bind(mainMod .. " + ALT + left", resize_by(-50, 0), { description = "Shrink window width (smaller / narrower)" })
bind(mainMod .. " + ALT + right", resize_by(50, 0), { description = "Grow window width (bigger / wider / enlarge)" })
bind(mainMod .. " + ALT + up", resize_by(0, -50), { description = "Shrink window height (smaller / shorter)" })
bind(mainMod .. " + ALT + down", resize_by(0, 50), { description = "Grow window height (bigger / taller)" })

bind(mainMod .. " + ALT + H", resize_by(-50, 0), { description = "Shrink window width (smaller / narrower)" })
bind(mainMod .. " + ALT + L", resize_by(50, 0), { description = "Grow window width (bigger / wider / enlarge)" })
bind(mainMod .. " + ALT + K", resize_by(0, -50), { description = "Shrink window height (smaller / shorter)" })
bind(mainMod .. " + ALT + J", resize_by(0, 50), { description = "Grow window height (bigger / taller)" })

-- Mouse move/resize. `mouse` is read by hl.bind in 0.57.2 but missing from the
-- HL.BindOptions stub.
bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Linked workspaces. Super+N switches ALL monitors to workspace group N; the
-- grouping lives in modules/workspaces.lua, keybinds never computes an id.
--
-- Four keys reach workspace n: the US digit row, the numpad with NumLock on,
-- the numpad with NumLock off, and the AZERTY digit row, whose unshifted keysyms
-- are the symbols (xkb fr: & e-acute " ' ( - e-grave _ c-cedilla).
local ws_keys = {
    { "1", "KP_1", "KP_End",   "ampersand" },
    { "2", "KP_2", "KP_Down",  "eacute" },
    { "3", "KP_3", "KP_Next",  "quotedbl" },
    { "4", "KP_4", "KP_Left",  "apostrophe" },
    { "5", "KP_5", "KP_Begin", "parenleft" },
    { "6", "KP_6", "KP_Right", "minus" },
    { "7", "KP_7", "KP_Home",  "egrave" },
    { "8", "KP_8", "KP_Up",    "underscore" },
    { "9", "KP_9", "KP_Prior", "ccedilla" },
}

local ws_ops = {
    { mods = "",         desc = "Workspace %d (all monitors)",          op = "focus" },
    { mods = "SHIFT + ", desc = "Send window to workspace %d",          op = "move" },
    { mods = "CTRL + ",  desc = "Send window to workspace %d (silent)", op = "move_silent" },
}

if ws_ok then
    for _, o in ipairs(ws_ops) do
        for col = 1, 4 do
            for n = 1, 9 do
                bind(mainMod .. " + " .. o.mods .. ws_keys[n][col], function() ws[o.op](n) end, { description = o.desc:format(n) })
            end
        end
    end

    -- Scrolling keeps all monitors in sync via link_monitors
    bind(mainMod .. " + mouse_down", function() ws.cycle(1) end, { description = "Next workspace (scroll)" })
    bind(mainMod .. " + mouse_up", function() ws.cycle(-1) end, { description = "Previous workspace (scroll)" })
    bind(mainMod .. " + TAB", function() ws.cycle(-1) end, { description = "Cycle to previous workspace" })
end

-- Scratchpad. A named special workspace needs no grouping, so these stay native.
bind(mainMod .. " + grave", hl.dsp.workspace.toggle_special("magic"), { description = "Toggle scratchpad (special workspace / magic)" })
bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }), { description = "Send window to scratchpad" })
bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("~/.config/hypr/scripts/notejot-scratchpad.sh"), { description = "Notejot scratchpad" })

-- Groups / tabbed windows
bind(mainMod .. " + G", hl.dsp.group.toggle(), { description = "Toggle window group" })
bind(mainMod .. " + bracketleft", hl.dsp.group.prev(), { description = "Previous tab in group" })
bind(mainMod .. " + bracketright", hl.dsp.group.next(), { description = "Next tab in group" })
bind(mainMod .. " + SHIFT + G", hl.dsp.window.move({ out_of_group = true }), { description = "Move window out of group" })

-- Lock and power
bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("pidof hyprlock || uwsm app -- hyprlock"), { description = "Lock screen (hyprlock)" })
bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("~/.config/rofi/scripts/power/power.sh"), { description = "Power menu (logout / shutdown / reboot / suspend / exit)" })

bind(mainMod .. " + I", hl.dsp.exec_cmd("~/.config/rofi/scripts/keybinds/keybinds.sh"), { description = "Show keybinds" })

-- Screenshots and recording
bind(mainMod .. " + S", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | satty --filename -]]), { description = "Screenshot region (edit)" })
bind("Print", hl.dsp.exec_cmd("grim - | satty --filename -"), { description = "Screenshot full screen (edit)" })
bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd([[grim -g "$(slurp)" ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png]]), { description = "Screenshot region to file" })
bind(mainMod .. " + Print", hl.dsp.exec_cmd("grim ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png"), { description = "Screenshot full screen to file" })
bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd("~/.config/hypr/scripts/media/screen-record.sh screen"), { description = "Record screen (screencast / video capture)" })
bind(mainMod .. " + CTRL + SHIFT + R", hl.dsp.exec_cmd("~/.config/hypr/scripts/media/screen-record.sh region"), { description = "Record region (screencast area / video capture)" })

-- Media and hardware keys, live on the lock screen too
bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { description = "Volume up", repeating = true, locked = true })
bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { description = "Volume down", repeating = true, locked = true })
bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { description = "Mute output", locked = true })
bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { description = "Mute microphone", locked = true })

bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { description = "Brightness up (screen brighter)", repeating = true, locked = true })
bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { description = "Brightness down (dim screen / darker)", repeating = true, locked = true })

bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Play/pause", locked = true })
bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Play/pause", locked = true })
bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { description = "Next track", locked = true })
bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { description = "Previous track", locked = true })
bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { description = "Stop playback", locked = true })

-- Utilities
bind(mainMod .. " + V", hl.dsp.exec_cmd("~/.config/rofi/scripts/clipboard/clipboard.sh"), { description = "Clipboard history (paste / copy / clip)" })
bind(mainMod .. " + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/hypr-themectl/hypr-themectl.sh apply --random"), { description = "Random wallpaper + theme (background / wall / recolour)" })
bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t"), { description = "Toggle notification center (notifications / dnd)" })
bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"), { description = "Color picker (eyedropper / hex / pick colour)" })

-- Lid switch: instant response, no polling
bind("switch:on:Lid Switch", hl.dsp.exec_cmd("~/.config/hypr/scripts/power/lid-manager.sh"), { locked = true })
bind("switch:off:Lid Switch", hl.dsp.exec_cmd("~/.config/hypr/scripts/power/lid-manager.sh"), { locked = true })

-- Zoom. Zoom in/out sit on the numpad because AZERTY's 6 key is the `minus`
-- keysym. The old binds shelled out to `hyprctl keyword`, which Lua mode
-- rejects, so the read-modify-write happens in-process. 1..10 is the option's
-- declared range; a value outside it is a config error, not a clamp.
local function zoom_by(step)
    return function()
        local z = hl.get_config("cursor.zoom_factor")
        hl.config({ cursor = { zoom_factor = math.min(math.max(z + step, 1), 10) } })
    end
end

bind(mainMod .. " + KP_Add", zoom_by(0.5), { description = "Zoom in (magnify / enlarge screen)" })
bind(mainMod .. " + KP_Subtract", zoom_by(-0.5), { description = "Zoom out (magnify less / shrink screen)" })
bind(mainMod .. " + Backspace", function() hl.config({ cursor = { zoom_factor = 1 } }) end, { description = "Reset zoom (100 percent / normal)" })
bind(mainMod .. " + CTRL + mouse_down", zoom_by(0.25), { description = "Zoom in (scroll)" })
bind(mainMod .. " + CTRL + mouse_up", zoom_by(-0.25), { description = "Zoom out (scroll)" })

bind(mainMod .. " + SHIFT + A", hl.dsp.exec_cmd("~/.config/rofi/scripts/audio-sink-picker.sh"), { description = "Audio output picker (sound / sink / speaker / headphones / volume device)" })
bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("uwsm app -- nwg-displays"), { description = "Monitor arrangement GUI (displays / screens / layout)" })

if not ws_ok then
    error("keybinds: workspace binds skipped: " .. tostring(ws), 0)
end

return M

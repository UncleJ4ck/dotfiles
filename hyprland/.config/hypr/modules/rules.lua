-- Window, layer and workspace rules (was conf.d/windowrules.conf + conf.d/workspacerules.conf).
--
-- Every window and layer rule is named. Hyprland evaluates all named rules before any
-- anonymous one, so mixing the two would reorder them against the source. A repeated
-- name does not create a second rule: the call returns the existing one and adds its
-- matches and effects to it, and verify-config does not flag it. Names stay unique.
--
-- Regexes are RE2 full-match, the same engine the 0.53+ hyprlang rules used, so they are
-- copied verbatim. Adjacent source lines with an identical match are one rule here.

local ok, c = pcall(require, "matugen.colors")
if not ok or type(c) ~= "table" then c = {} end

-- Fallbacks are the matugen palette at migration time.
local tertiary = c.tertiary or "rgba(dbbce1ff)"
local warning  = c.warning or "rgba(d5c871ff)"

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- File dialogs
hl.window_rule({ name = "float-open-file",              match = { title = "^(Open File)$" },               float = true })
hl.window_rule({ name = "float-save-as",                match = { title = "^(Save As)$" },                 float = true })
hl.window_rule({ name = "float-open-folder",            match = { title = "^(Open Folder)$" },             float = true })
hl.window_rule({ name = "float-select-a-file",          match = { title = "^(Select a File)$" },           float = true })
hl.window_rule({ name = "float-choose-wallpaper",       match = { title = "^(Choose wallpaper)$" },        float = true })
hl.window_rule({ name = "float-file-operation-progress", match = { title = "^(File Operation Progress)$" }, float = true })

-- System utilities
hl.window_rule({
    name   = "pavucontrol",
    match  = { class = "^(pavucontrol)$" },
    float  = true,
    size   = { 700, 500 },
    center = true,
})

-- Notejot scratchpad, toggled by Super+Shift+N
hl.window_rule({
    name   = "notejot",
    match  = { class = "^(.*[Nn]otejot.*)$" },
    float  = true,
    size   = { 1100, 750 },
    center = true,
})

hl.window_rule({
    name   = "blueman-manager",
    match  = { class = "^(blueman-manager)$" },
    float  = true,
    size   = { 600, 400 },
    center = true,
})

hl.window_rule({
    name   = "nm-connection-editor",
    match  = { class = "^(nm-connection-editor)$" },
    float  = true,
    center = true,
})

-- File managers launched as dialogs
hl.window_rule({ name = "thunar-file-operation-progress", match = { class = "^(thunar)$", title = "^(File Operation Progress)$" }, float = true })
hl.window_rule({ name = "nautilus-properties",            match = { class = "^(org.gnome.Nautilus)$", title = "^(Properties)$" },  float = true })

hl.window_rule({ name = "float-preferences", match = { title = "^(Preferences)$" }, float = true })
hl.window_rule({ name = "float-settings",    match = { title = "^(Settings)$" },    float = true })

hl.window_rule({ name = "gnome-calculator", match = { class = "^(org.gnome.Calculator)$" }, float = true })
hl.window_rule({ name = "qalculate-gtk",    match = { class = "^(qalculate-gtk)$" },        float = true })

hl.window_rule({
    name   = "evercal",
    match  = { class = "^(com.snes.evercal)$" },
    float  = true,
    size   = { 900, 600 },
    center = true,
})

-- The old `move 68% 72%` / `size 30% 30%` were a silent no-op: muParser has no % operator,
-- so Hyprland logged an error and kept the default placement. This restores the intended one.
hl.window_rule({
    name  = "picture-in-picture",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
    move  = { "monitor_w*0.68", "monitor_h*0.72" },
    size  = { "monitor_w*0.3", "monitor_h*0.3" },
})

hl.window_rule({ name = "mpv", match = { class = "^(mpv)$" }, float = true, size = { 640, 360 } })

hl.window_rule({ name = "firefox-about",   match = { class = "^(firefox)$", title = "^(About Mozilla Firefox)$" }, float = true })
hl.window_rule({ name = "firefox-library", match = { class = "^(firefox)$", title = "^(Library)$" },               float = true })

hl.window_rule({ name = "code-open-file",   match = { class = "^(code)$", title = "^(Open File)$" },   float = true })
hl.window_rule({ name = "code-open-folder", match = { class = "^(code)$", title = "^(Open Folder)$" }, float = true })

hl.window_rule({ name = "steam-float", match = { class = "^(steam)$" }, float = true })
hl.window_rule({
    name   = "steam-main",
    match  = { class = "^(steam)$", title = "^(Steam)$" },
    size   = { 1100, 700 },
    center = true,
})
hl.window_rule({
    name  = "steam-friends-list",
    match = { class = "^(steam)$", title = "^(Friends List)$" },
    float = true,
    size  = { 400, 600 },
})

-- Discord image viewer
hl.window_rule({ name = "discord-image-viewer", match = { class = "^(discord)$", title = "^(.*)( - Discord)$" }, float = true })
hl.window_rule({ name = "vesktop-popout",       match = { class = "^(vesktop)$", title = "^(Discord Popout)$" }, float = true })

-- XWayland video bridge must exist for screen sharing but never be seen or focused.
hl.window_rule({
    name             = "xwaylandvideobridge",
    match            = { class = "^(xwaylandvideobridge)$" },
    opacity          = "0.0 override",
    no_anim          = true,
    no_initial_focus = true,
    max_size         = { 1, 1 },
    no_blur          = true,
    no_focus         = true,
})

hl.window_rule({ name = "thunar-opacity",           match = { class = "^(thunar)$" },             opacity = "0.95 0.90" })
hl.window_rule({ name = "nautilus-opacity",         match = { class = "^(org.gnome.Nautilus)$" }, opacity = "0.95 0.90" })
hl.window_rule({ name = "code-opacity",             match = { class = "^(Code)$" },               opacity = "0.95 0.85" })
hl.window_rule({ name = "code-url-handler-opacity", match = { class = "^(code-url-handler)$" },   opacity = "0.95 0.85" })

hl.window_rule({
    name         = "rofi",
    match        = { class = "^(rofi)$" },
    float        = true,
    stay_focused = true,
    animation    = "slide",
})

hl.window_rule({ name = "swaync", match = { class = "^(swaync)$" }, float = true })

hl.window_rule({ name = "pinned-border",     match = { pin = true },        border_color = tertiary, border_size = 3 })
hl.window_rule({ name = "fullscreen-border", match = { fullscreen = true }, border_color = warning,  rounding = 0 })

-- Layers: blur for bars, launchers and notifications
hl.layer_rule({ name = "waybar-blur",                     match = { namespace = "waybar" },                     blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ name = "rofi-blur",                       match = { namespace = "rofi" },                       blur = true, ignore_alpha = 0.3, animation = "slide" })
hl.layer_rule({ name = "swaync-control-center-blur",      match = { namespace = "swaync-control-center" },      blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ name = "swaync-notification-window-blur", match = { namespace = "swaync-notification-window" }, blur = true, ignore_alpha = 0.8 })
hl.layer_rule({ name = "logout-dialog-blur",              match = { namespace = "logout_dialog" },              blur = true })

-- Special workspace (scratchpad)
hl.workspace_rule({ workspace = "special:magic", gaps_out = 20, gaps_in = 10 })

-- Smart gaps, no gaps when a workspace holds a single window. Uncomment to enable.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({ name = "smart-gaps-wtv1", match = { float = false, workspace = "w[tv1]" }, border_size = 0, rounding = 0 })
-- hl.window_rule({ name = "smart-gaps-f1",   match = { float = false, workspace = "f[1]" },   border_size = 0, rounding = 0 })

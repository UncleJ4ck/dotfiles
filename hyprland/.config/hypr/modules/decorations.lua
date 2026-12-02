-- Fallbacks are the palette at migration time. Merged per key so a matugen
-- render that drops a name still leaves every gradient with a valid color.
local c = {
    primary           = "rgba(a8c8ffff)",
    tertiary          = "rgba(dbbce1ff)",
    border_inactive   = "rgba(1d2024aa)",
    accent            = "rgba(a8c8ffff)",
    accent_dim        = "rgba(a8c8ff99)",
    on_surface        = "rgba(e2e2e9ff)",
    surface_container = "rgba(1d2024ff)",
}
local ok, m = pcall(require, "matugen.colors")
if ok and type(m) == "table" then
    for k, v in pairs(m) do c[k] = v end
end

local accent_gradient = { colors = { c.primary, c.tertiary }, angle = 45 }

hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 7,
        border_size = 3,

        col = {
            active_border   = accent_gradient,
            inactive_border = c.border_inactive,
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",

        snap = {
            enabled    = true,
            window_gap = 10,
        },
    },

    decoration = {
        rounding       = 12,
        rounding_power = 2,

        active_opacity     = 0.94,
        inactive_opacity   = 0.86,
        fullscreen_opacity = 1.0,

        dim_inactive = true,
        dim_strength = 0.05,

        shadow = {
            enabled      = true,
            range        = 30,
            render_power = 3,
            color        = "rgba(00000066)",
            offset       = { 0, 2 },
        },

        blur = {
            enabled            = true,
            size               = 6,
            passes             = 2,
            new_optimizations  = true,
            vibrancy           = 0.1696,
            vibrancy_darkness  = 0.0,
            ignore_opacity     = true,
            xray               = false,
            popups             = true,
            popups_ignorealpha = 0.2,
        },
    },

    dwindle = {
        preserve_split = true,
        smart_split    = false,
        smart_resizing = true,
    },

    master = {
        new_status  = "master",
        orientation = "left",
        mfact       = 0.5,
    },

    group = {
        col = {
            border_active        = accent_gradient,
            border_inactive      = c.border_inactive,
            border_locked_active = c.accent,
        },

        groupbar = {
            enabled       = true,
            font_family   = "JetBrainsMono Nerd Font",
            font_size     = 11,
            height        = 16,
            gradients     = true,
            rounding      = 8,
            render_titles = true,
            text_color    = c.on_surface,
            col = {
                active   = c.accent_dim,
                inactive = c.surface_container,
            },
        },
    },
})

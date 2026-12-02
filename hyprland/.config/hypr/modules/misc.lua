-- The split-monitor-workspaces plugin block that sat in misc.conf is
-- configured with the workspace code, not here.

local c = { background = "rgba(111318ff)" }
local ok, m = pcall(require, "matugen.colors")
if ok and type(m) == "table" then
    for k, v in pairs(m) do c[k] = v end
end

hl.config({
    misc = {
        disable_hyprland_logo      = true,
        disable_splash_rendering   = true,
        vrr                        = 0,
        mouse_move_enables_dpms    = true,
        key_press_enables_dpms     = true,
        allow_session_lock_restore = true,
        focus_on_activate          = false,
        close_special_on_empty     = true,
        background_color           = c.background,
    },

    debug = {
        disable_logs = false,
        vfr          = true,
    },

    binds = {
        workspace_back_and_forth = 1,
        allow_workspace_cycles   = true,
        pass_mouse_when_bound    = false,
    },

    xwayland = {
        force_zero_scaling = true,
    },

    cursor = {
        no_hardware_cursors = 2,
        inactive_timeout    = 5,
        enable_hyprcursor   = true,
    },

    ecosystem = {
        no_update_news  = true,
        no_donation_nag = true,
    },
})

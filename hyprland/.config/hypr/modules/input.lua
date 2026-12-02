hl.config({
    input = {
        -- French AZERTY first; Super+Space toggles to us.
        kb_layout          = "fr,us",
        kb_options         = "grp:win_space_toggle",
        numlock_by_default = true,
        repeat_rate        = 40,
        repeat_delay       = 280,

        sensitivity   = 0,
        accel_profile = "flat",
        follow_mouse  = 1,

        touchpad = {
            natural_scroll          = true,
            disable_while_typing    = true,
            tap_to_click            = true,
            drag_lock               = 0,
            middle_button_emulation = true,
            scroll_factor           = 0.4,
        },
    },

    -- Tuning only. No swipe gesture is bound anywhere in this config, so
    -- these take effect only if an hl.gesture({ action = "workspace" }) is added.
    gestures = {
        workspace_swipe_distance           = 500,
        workspace_swipe_cancel_ratio       = 0.5,
        workspace_swipe_min_speed_to_force = 30,
        workspace_swipe_create_new         = true,
    },
})

-- Per-device example, see configuring/core/devices:
-- hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })

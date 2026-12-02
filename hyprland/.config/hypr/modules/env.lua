-- Session-wide variables live in ~/.config/uwsm/env, and HYPR*/AQ_* ones in
-- ~/.config/uwsm/env-hyprland: UWSM exports them before the compositor starts.
-- Only compositor-specific variables belong here, which is rare.

-- Debug, leave commented unless needed:
-- hl.env("HYPRLAND_LOG_WLR", "1")
-- hl.env("AQ_TRACE", "1")

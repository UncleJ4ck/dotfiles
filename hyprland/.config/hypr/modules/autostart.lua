-- Autostart, from conf.d/autostart.conf. Every entry there was exec-once, and
-- hyprland.start fires once per compositor start, never on a config reload.
--
-- Theme/wallpaper apply is not here: it runs as themectl-reapply.service, ordered
-- After awww-daemon.service and hyprpolkitagent.service so root_exec finds the
-- polkit agent and awww has a socket. Enable once with
--   systemctl --user enable --now themectl-reapply.service

hl.on("hyprland.start", function()
    -- Make the DBus/systemd user session aware of the Wayland session env; the &&
    -- keeps the two steps in order.
    hl.exec_cmd("dbus-update-activation-environment --systemd --all && systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland")

    hl.exec_cmd("xdg-user-dirs-update")
    -- warm the Thunar daemon at login so a keybind/dbus open never cold-starts it and times out
    hl.exec_cmd("thunar --daemon")

    hl.exec_cmd("brightnessctl -d intel_backlight set 100%")

    hl.exec_cmd("systemctl --user start hypr-lid-manager.service")
    hl.exec_cmd("systemctl --user start awww-daemon.service")
    hl.exec_cmd("systemctl --user start battery-notify.service")

    hl.exec_cmd("uwsm app -- swaync")

    hl.exec_cmd("uwsm app -- wl-paste --type text --watch timeout 5 cliphist store")
    hl.exec_cmd("uwsm app -- wl-paste --type image --watch timeout 5 cliphist store")

    -- Notejot scratchpad: start hidden on special:notes (toggle with Super+Shift+N)
    hl.exec_cmd([[sh -c 'for b in notejot com.github.lainsce.notejot io.github.lainsce.Notejot; do command -v "$b" >/dev/null 2>&1 && exec "$b"; done; flatpak run io.github.lainsce.Notejot 2>/dev/null']],
        { workspace = "special:notes silent" })

    hl.exec_cmd("uwsm app -- hypridle")
end)

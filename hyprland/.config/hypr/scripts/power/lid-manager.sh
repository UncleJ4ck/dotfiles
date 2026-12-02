#!/bin/bash
set -euo pipefail

LID="eDP-1"
LID_DISABLE_AT="${LID_DISABLE_AT:-4}"
LOCKFILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-lid-manager.lock"
# Self-event guard. rebind_secondary_outputs() issues disable/re-add, which emits
# socket2 monitoraddedv2/monitorremoved events. Without this, source 2 re-queues
# those self-inflicted events and recovery loops forever (modeset storm, dark
# screens). While this file exists, the socket2 reader ignores monitor events.
REBIND_GUARD="${XDG_RUNTIME_DIR:-/tmp}/hypr-lid-manager.rebinding"
# A full recover_after_change (rebind both DPs, waybar restart, wallpaper reapply)
# runs several seconds, and Hyprland can emit the rebind's monitor events after a
# short TTL has already expired, which re-triggers recovery. Cover the whole pass.
GUARD_TTL=12  # seconds a fresh guard suppresses self-inflicted monitor events
RECOVERY_COOLDOWN=3   # after a pass, swallow dock enumeration flaps for this long
RECOVERY_LOG="${XDG_RUNTIME_DIR:-/tmp}/hypr-lid-manager.log"
# Workspace groups live in Lua (~/.config/hypr/modules/workspaces.lua) since
# split-monitor-workspaces has no working 0.57 C++ build. `hyprctl eval` runs in
# the config's Lua state, where require hands back the instance the config loaded.
WS='require("modules.workspaces")'

lid_is_open() {
  ! grep -q closed /proc/acpi/button/lid/*/state 2>/dev/null
}

count_externals() {
  local count
  count=$(hyprctl monitors -j 2>/dev/null | jq \
    --arg lid "$LID" \
    '[.[] | select(.name != $lid and .name != "FALLBACK" and .disabled != true)] | length' \
    2>/dev/null) || count=0
  [[ "$count" =~ ^[0-9]+$ ]] || count=0
  echo "$count"
}

# Wait until hyprctl monitors reflects the expected change.
# Avoids the race where manage_lid sends an async disable/enable
# but fix_monitor_priority reads the stale state immediately after.
wait_for_monitor_settle() {
  local prev_state="$1" retries=0
  while (( retries < 15 )); do
    local cur
    cur=$(hyprctl monitors -j 2>/dev/null | jq -r \
      '[.[] | select(.name != "FALLBACK")] | sort_by(.name) | .[].name' \
      2>/dev/null | paste -sd, 2>/dev/null) || cur=""
    # State changed from what it was before manage_lid acted
    [[ "$cur" != "$prev_state" ]] && return 0
    sleep 0.2
    (( retries++ )) || true
  done
  # Timed out — proceed anyway, the state might not change (e.g. no-op disable)
  return 0
}

manage_lid() {
  local ext
  ext=$(count_externals) || return 0

  # Snapshot monitor state BEFORE the change so wait_for_monitor_settle
  # can detect when the async command actually takes effect.
  local before
  before=$(hyprctl monitors -j 2>/dev/null | jq -r \
    '[.[] | select(.name != "FALLBACK")] | sort_by(.name) | .[].name' \
    2>/dev/null | paste -sd, 2>/dev/null) || before=""

  # Enable eDP-1 if: no externals at all (dock absent — avoid zero-display blackout)
  # OR lid is open with room for it (ext < LID_DISABLE_AT).
  # Disable otherwise (lid closed with externals present, or CRTC limit reached).
  # hl.monitor merges into the existing rule for the output rather than
  # replacing it like `keyword monitor` did, so a disable from an earlier pass
  # would survive an enable that leaves out disabled = false.
  local rule
  if (( ext == 0 )) || { lid_is_open && (( ext < LID_DISABLE_AT )); }; then
    rule="hl.monitor({ output = \"$LID\", mode = \"preferred\", position = \"auto\", scale = 1, disabled = false })"
  else
    rule="hl.monitor({ output = \"$LID\", disabled = true })"
  fi

  # Every reload rebuilds monitor rules from config, and the monitors module
  # takes eDP-1 from lid-preboot.lua. Persisting the decision there first keeps
  # the reload fix_monitor_priority triggers (or a theme reload) from putting
  # eDP-1 back in its boot-time state.
  mkdir -p "$HOME/.cache/hypr"
  printf '%s\n' "$rule" > "$HOME/.cache/hypr/lid-preboot.lua"
  hyprctl eval "$rule" >/dev/null 2>&1

  wait_for_monitor_settle "$before"
}

consolidate_windows() {
  # Read the group size from modules/workspaces.lua (fallback to 9).
  # A failed lookup prints "nil" or an error instead of a number, which
  # crashes (( count <= 0 )) under set -e.  Validate strictly numeric.
  local count
  count=$(hyprctl repl "$WS.count" 2>/dev/null) || count=""
  [[ "$count" =~ ^[0-9]+$ ]] || count=9
  (( count == 0 )) && count=9

  # Fetch all data upfront — 3 IPC calls total, bail on failure
  local mon_json cli_json ws_json
  mon_json=$(hyprctl monitors -j 2>/dev/null) || return 0
  cli_json=$(hyprctl clients -j 2>/dev/null)  || return 0
  ws_json=$(hyprctl workspaces -j 2>/dev/null) || return 0

  # Validate JSON before processing (avoids jq parse errors crashing daemon)
  jq -e 'type == "array"' <<< "$mon_json" >/dev/null 2>&1 || return 0
  jq -e 'type == "array"' <<< "$cli_json" >/dev/null 2>&1 || return 0
  jq -e 'type == "array"' <<< "$ws_json"  >/dev/null 2>&1 || return 0

  # Single jq pass: find orphaned windows, emit one Lua chunk for a single
  # hyprctl eval. Each move sits in its own pcall, so a window that closed in
  # the meantime fails alone instead of aborting the rest, as under --batch.
  local moves
  moves=$(jq -r --argjson count "$count" \
    --argjson mon_json "$mon_json" \
    --argjson ws_json "$ws_json" '
    # Active monitor names as lookup object
    ($mon_json | map(.name) | INDEX(.[]; .)) as $active |
    # workspace_id → monitor_name map
    ($ws_json | map({(.id | tostring): .monitor}) | add // {}) as $ws_map |
    # For each client on a positive workspace whose monitor is gone
    [ .[] |
      select(.workspace.id > 0) |
      .workspace.id as $wid |
      .address as $addr |
      ($ws_map[$wid | tostring] // "") as $ws_mon |
      select($ws_mon == "" or ($active[$ws_mon] | not)) |
      (($wid - 1) % $count + 1) as $group |
      "pcall(hl.dispatch, hl.dsp.window.move({ window = \"address:\($addr)\", workspace = \"\($group)\", follow = false }))"
    ] | join("\n")
  ' <<< "$cli_json" 2>/dev/null) || return 0

  # Execute the moves (empty = no orphans)
  [[ -n "$moves" ]] && hyprctl eval "$moves" >/dev/null 2>&1 || true
}

fix_monitor_priority() {
  # Sets PRIORITY_WRITTEN=1 if the priority file was written (config reloaded).
  # recover_workspaces checks this to avoid double reinitialization.
  PRIORITY_WRITTEN=0
  local priority conf="$HOME/.cache/hypr/monitor-priority.lua"

  # Wait until the monitor list is stable — during hotplug cascades (dock
  # reconnect), monitors appear one at a time.  Writing the config too early
  # produces a wrong priority and triggers a reload that can crash the plugin.
  local prev="" cur="" stable_count=0
  while (( stable_count < 3 )); do
    cur=$(hyprctl monitors -j 2>/dev/null | jq -r \
      '[.[] | select(.name != "FALLBACK")] | sort_by(.name) | .[].name' \
      2>/dev/null | paste -sd, 2>/dev/null) || cur=""
    if [[ "$cur" == "$prev" && -n "$cur" ]]; then
      (( stable_count++ )) || true
    else
      stable_count=0
    fi
    prev="$cur"
    sleep 0.3
  done

  # Emits the whole Lua line, e.g. return { "eDP-1", "HDMI-A-1" }
  priority=$(hyprctl monitors -j 2>/dev/null | jq -r '
    sort_by(.x) | [.[] | select(.name != "FALLBACK") | .name]
    | select(length > 0) | "return { " + (map(tojson) | join(", ")) + " }"
  ' 2>/dev/null) || return 0

  [[ -z "$priority" ]] && return 0

  # Skip reload if priority hasn't changed (avoids event loop in daemon mode)
  if [[ -f "$conf" ]] && grep -qxF "$priority" "$conf" 2>/dev/null; then
    return 0
  fi

  # workspaces.lua reads this file once per config load, and Hyprland's watcher
  # only follows files reached through require(), so unlike split-priority.conf
  # the write does not reload anything by itself: reload explicitly. The eDP-1
  # decision survives it because manage_lid already wrote it to lid-preboot.lua.
  cat > "$conf" <<EOF
-- Auto-generated by lid-manager.sh, do not edit manually
$priority
EOF
  hyprctl reload >/dev/null 2>&1 || true
  PRIORITY_WRITTEN=1
}

recover_workspaces() {
  # After hotplug, persistent workspaces can go missing from their monitors.
  # This does NOT generate monitoradded/monitorremoved events (safe in daemon loop).
  #
  # Skip the reinit if fix_monitor_priority already reloaded: setup() on that
  # reload mapped every present monitor, so reinit_persistent would only repeat it.
  if [[ "${PRIORITY_WRITTEN:-0}" != "1" ]]; then
    hyprctl eval "$WS.reinit_persistent()" >/dev/null 2>&1 || true
  fi

  # After the reinit, so a monitor it just mapped no longer counts as rogue.
  # Runs after a reload too: the old split-grabroguewindows step always did.
  hyprctl eval "$WS.grab_rogue_windows()" >/dev/null 2>&1 || true
}

wait_for_all_monitors_active() {
  # Wait until no monitor reports disabled=true (up to ~3s).
  # This guards waybar restart against starting before a monitor comes back.
  local retries=0
  while (( retries < 15 )); do
    local disabled
    disabled=$(hyprctl monitors -j 2>/dev/null \
      | jq '[.[] | select(.disabled == true and .name != "FALLBACK")] | length' \
      2>/dev/null) || disabled=0
    [[ "$disabled" =~ ^[0-9]+$ ]] || disabled=0
    (( disabled == 0 )) && return 0
    sleep 0.2
    (( retries++ )) || true
  done
  return 0  # Proceed even if we timed out
}

rebind_secondary_outputs() {
  # Dark-screen workaround for the dock on hybrid Intel+NVIDIA. The DP outputs
  # live on NVIDIA card0, aquamarine's scanout to the secondary card registers
  # the monitor enabled with DPMS on while delivering no frames. The disable +
  # full re-add forces the output pipeline to rebuild, which is the step that
  # actually rescues the screens (verified 2026-10-13). The pre-rebuild DPMS
  # off/on cycle was removed 2026-10-14: the fix memory shows it did NOT rescue
  # the DP on its own, so it only added a second black flash per screen at
  # connect. If DP-3 ever shows link-training pixel noise after a reconnect,
  # one manual dpms off/on of DP-3 clears it:
  #   hyprctl dispatch 'hl.dsp.dpms({ monitor = "DP-3", action = "off" })'
  #   hyprctl dispatch 'hl.dsp.dpms({ monitor = "DP-3", action = "on" })'
  # See ~/.claude/projects/-home-j4kuuu/memory/dell-wd25tb4-dock-dark-dp-fix.md
  #
  # The re-add must carry disabled = false: hl.monitor merges into the rule the
  # disable just left behind, so without it the output stays disabled.
  local names m
  names=$(hyprctl monitors -j 2>/dev/null | jq -r \
    '[.[] | select(.name | startswith("DP-"))] | .[].name' 2>/dev/null) || return 0
  [[ -z "$names" ]] && return 0
  while IFS= read -r m; do
    [[ -e "/sys/class/drm/card0-$m" ]] || continue   # only card0 (NVIDIA) DPs
    hyprctl eval "hl.monitor({ output = \"$m\", disabled = true })" >/dev/null 2>&1 || true
    hyprctl eval "hl.monitor({ output = \"$m\", mode = \"preferred\", position = \"auto\", scale = 1, disabled = false })" >/dev/null 2>&1 || true
  done <<< "$names"
  sleep 0.5
}

recover_after_change() {
  # 0. Force a scanout rebuild on NVIDIA-side DP outputs before anything else,
  #    so the rest of recovery sees them actually delivering frames.
  rebind_secondary_outputs

  # 1. Consolidate orphaned windows (single-fetch, validated)
  consolidate_windows

  # 2+3. Force-create all persistent workspaces across all monitors, then pull
  #      windows sitting outside every mapped group onto the focused workspace
  recover_workspaces

  # 4. Wait for all monitors to be active before restarting waybar.
  #    On S3 resume a monitor may still be in a disabled/recovering state.
  wait_for_all_monitors_active

  # 5. Rebuild waybar with a FULL restart, not SIGUSR2 reload. A reload recreates the
  #    bars in place but does NOT reconnect waybar's Hyprland socket2 event stream, so
  #    after a split-monitor-workspaces config reload the hyprland/workspaces module
  #    desyncs and the workspace numbers freeze. A full restart reconnects the socket.
  #    The GTK cold start costs ~0.5s more; a working workspace indicator is worth it.
  systemctl --user restart waybar.service 2>/dev/null || true
  sleep 0.5

  # 6. Ensure awww-daemon is running (it may have exited cleanly during S3).
  #    systemctl restart instead of start so the systemd-tracked unit is used.
  if ! pgrep -x awww-daemon >/dev/null 2>&1; then
    systemctl --user start awww-daemon.service 2>/dev/null || true
    sleep 1
  fi

  # 7. Reapply wallpaper on all outputs
  ~/.config/hypr/scripts/hypr-themectl/hypr-themectl.sh wallpaper --reapply 2>/dev/null || true
}

run_recovery() {
  # Mutual exclusion: prevent bindl one-shot and daemon from racing.
  # flock -n fails immediately if another instance holds the lock.
  (
    flock -n 9 || { return 0; }
    printf '%(%Y-%m-%d %H:%M:%S)T run_recovery\n' -1 >>"$RECOVERY_LOG" 2>/dev/null || true
    # Hold the self-event guard across the whole mutating pass. The touch
    # refreshes its mtime; source 2 treats a guard younger than GUARD_TTL as
    # active. mtime-based so a one-shot run that exits mid-recovery cannot leave
    # a stale guard that deafens the daemon: it simply ages out.
    : > "$REBIND_GUARD"
    manage_lid
    fix_monitor_priority
    recover_after_change
    : > "$REBIND_GUARD"   # refresh mtime after the mutating pass completes
  ) 9>"$LOCKFILE"
}

case "${1:-}" in
  daemon)
    run_recovery  # Initial check on startup

    # Single event FIFO — both sources feed here, one consumer handles recovery
    # Use XDG_RUNTIME_DIR (not /tmp) so the FIFO survives suspend/resume cycles
    FIFO="${XDG_RUNTIME_DIR:-/tmp}/hypr-lid-manager-events"
    rm -f "$FIFO"
    mkfifo "$FIFO"
    exec 3<>"$FIFO"  # Hold both ends open (prevents EOF, prevents writer blocking)
    trap 'rm -f "$FIFO"; kill $(jobs -p) 2>/dev/null' EXIT

    # Source 1: udev catches DRM hotplug even without CRTC allocation.
    # Use --property to read event attributes and only react to HOTPLUG=1 events
    # (physical connect/disconnect). This filters out DPMS off/on transitions,
    # which also fire UDEV change events on drm/card* but set no HOTPLUG flag,
    # and were spuriously waking manage_lid during screen-blank/lock cycles.
    udevadm monitor --subsystem-match=drm --property 2>/dev/null \
      | grep --line-buffered "^HOTPLUG=1" \
      | while IFS= read -r _; do printf '\n' > "$FIFO"; done &

    # Source 2: Hyprland socket2 catches compositor-level monitor events
    SOCKET="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
    socat -U - "UNIX-CONNECT:$SOCKET" | while IFS= read -r line; do
      case "$line" in
        monitoraddedv2*|monitorremoved*)
          # Skip events we caused ourselves (guard fresh within GUARD_TTL), else
          # the rebind's own monitor events re-trigger recovery and it loops.
          if [[ -e "$REBIND_GUARD" ]] && \
             (( $(date +%s) - $(stat -c %Y "$REBIND_GUARD" 2>/dev/null || echo 0) < GUARD_TTL )); then
            :  # self-inflicted, ignore
          else
            printf '\n' > "$FIFO"
          fi ;;
      esac
    done &

    # Single consumer: debounce all sources, then evaluate once
    while IFS= read -r _ <&3; do
      while IFS= read -t 0.5 -r _ <&3; do :; done  # debounce burst
      sleep 0.5  # Let Hyprland finish configuring outputs
      run_recovery
      # Coalesce a dock's enumeration flaps into this one pass. A connect makes
      # DP-2/DP-3 announce, link-train, and re-announce over a few seconds; each
      # flap would otherwise queue another heavy recovery (the "keeps reloading"
      # storm). Swallow everything that lands during the cooldown.
      sleep "$RECOVERY_COOLDOWN"
      while IFS= read -t 0.1 -r _ <&3; do :; done
    done
    ;;
  *)
    # One-shot mode (called by bindl on lid switch).
    # Uses the same flock so it won't race with the daemon.
    run_recovery
    ;;
esac

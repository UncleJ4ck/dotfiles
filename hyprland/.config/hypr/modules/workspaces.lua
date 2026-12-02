-- Workspace groups per monitor, from the split-monitor-workspaces block in misc.conf
-- and conf.d/split-priority.conf. The C++ plugin hyprpm builds for 0.57.2 (pin
-- 23f9b112) is a stub that registers nothing, so this drives the project's own Lua
-- package, vendored with one fix (vendor/split-monitor-workspaces/VENDOR.md).
-- modules/workspaces_native.lua is the hand-written fallback.
--
-- Required by dotted path instead of extending package.path the way upstream's
-- example does: the package loads its parts as <prefix>.monitors and friends, and
-- with an empty prefix "monitors" resolves to nwg-displays' ~/.config/hypr/monitors.lua.

local BASE = "vendor.split-monitor-workspaces.lua."
local smw = require(BASE .. "split-monitor-workspaces")
local globals = require(BASE .. "globals")
local helpers = require(BASE .. "helpers")
local monitors = require(BASE .. "monitors")

-- Stride 9: ids 1-9, 10-18, 19-27. waybar's format-icons and lid-manager's
-- consolidate_windows both assume it.
local COUNT = 9
local PRIORITY_FILE = os.getenv("HOME") .. "/.cache/hypr/monitor-priority.lua"

-- lid-manager writes the outputs left to right and reloads after each write, so
-- reading once per config load is enough. Without the file, use that same order
-- for the monitors present now; on first launch there are none yet, and the
-- package numbers monitors in the order Hyprland adds them.
local function monitor_priority()
    local ok, names = pcall(dofile, PRIORITY_FILE)
    if ok and type(names) == "table" then return names end

    local mons = hl.get_monitors()
    table.sort(mons, function(a, b)
        if a.x ~= b.x then return a.x < b.x end
        return a.id < b.id
    end)
    local out = {}
    for i, m in ipairs(mons) do out[i] = m.name end
    return out
end

-- The first three differ from the package defaults (10, true, false) and carry the
-- old plugin block's values. restore_workspaces_on_monitor_reconnect stays at its
-- default false: the old plugin released a gone monitor's range the same way.
smw.setup({
    workspace_count = COUNT,
    keep_focused = false,
    link_monitors = true,
    enable_persistent_workspaces = true,
    enable_notifications = false,
    monitor_priority = monitor_priority(),
})

local M = { count = COUNT }

function M.focus(n) smw.workspace(tostring(n))() end
function M.move(n) smw.move_to_workspace(tostring(n))() end
function M.move_silent(n) smw.move_to_workspace_silent(tostring(n))() end
function M.cycle(delta) smw.cycle_workspaces(tostring(delta))() end
function M.grab_rogue_windows() smw.grab_rogue_windows()() end

-- Replaces lid-manager's enable_persistent_workspaces off/on toggle. The package
-- keeps persistence as workspace rules, and re-asserting one schedules the prop
-- refresh that recreates missing persistent workspaces on their monitors. A monitor
-- the package never mapped (missed monitor.added) is mapped as that event would,
-- which is the only path here that changes a visible workspace. Safe to repeat.
function M.reinit_persistent()
    for _, m in ipairs(hl.get_monitors()) do
        local ids = globals.monitor_workspace_map[m.id]
        if ids then
            for _, id in ipairs(ids) do
                hl.workspace_rule({ workspace = id, monitor = m.name, persistent = true })
            end
        elseif not m.is_mirror then
            helpers.load_config_for_monitor(m)
            monitors.map_monitor(m)
        end
    end
end

return M

-- Workspace groups per monitor, awesome/dwm style. Replaces split-monitor-workspaces:
-- its hyprpm pin for 0.57.2 (23f9b112) builds a stub with no dispatchers, only a
-- deprecation notice. This follows the last working C++ release (0.56.2 pin b28df0d)
-- with the settings misc.conf gave it: count = 9, link_monitors = 1,
-- enable_persistent_workspaces = 1, keep_focused = 0, wrapping left on.
--
-- The k-th monitor in priority order owns ids (k-1)*9+1 .. k*9: 1-9, 10-18, 19-27.
-- waybar's format-icons and lid-manager's consolidate_windows both assume that stride.

local COUNT = 9
local PRIORITY_FILE = os.getenv("HOME") .. "/.cache/hypr/monitor-priority.lua"

local M = { count = COUNT }

-- monitor name -> its ids, and id -> owning monitor name; both rebuilt by remap()
local groups, home = {}, {}

local function current_monitor()
    return hl.get_active_monitor() or hl.get_monitor_at_cursor()
end

-- lid-manager writes the outputs left to right. A monitor it does not list, or no
-- file at all, falls back to that same order.
local function ranked_monitors(gone)
    local rank = {}
    local ok, names = pcall(dofile, PRIORITY_FILE)
    if ok and type(names) == "table" then
        for i, name in ipairs(names) do
            rank[name] = i
        end
    end

    local mons = {}
    for _, m in ipairs(hl.get_monitors()) do
        if m.enabled and not m.is_mirror and m.name ~= "FALLBACK" and m.name ~= gone then
            mons[#mons + 1] = m
        end
    end
    table.sort(mons, function(a, b)
        local ra, rb = rank[a.name] or math.huge, rank[b.name] or math.huge
        if ra ~= rb then return ra < rb end
        if a.x ~= b.x then return a.x < b.x end
        return a.id < b.id
    end)
    return mons
end

local function primary_monitor(mons)
    local want = hl.get_config("cursor.default_monitor")
    local low = mons[1]
    for _, m in ipairs(mons) do
        if m.name == want then return m end
        if m.id < low.id then low = m end
    end
    return low
end

-- Linked switch: each monitor in `target` (name -> id) changes workspace, the focused
-- one last so focus stays where it is. monitor:set_workspace is the changeWorkspace
-- call the plugin made; hl.dsp.focus would also apply workspace_back_and_forth and
-- bounce a monitor that is already there back to its previous workspace.
local function switch_all(target)
    local cur = current_monitor()
    if not cur then return end
    for _, m in ipairs(hl.get_monitors()) do
        if target[m.name] and m.name ~= cur.name then
            m:set_workspace(target[m.name])
        end
    end
    if target[cur.name] then
        cur:set_workspace(target[cur.name])
    end
end

-- Runs on config.reloaded (a reload wipes every workspace rule), monitor.added and
-- monitor.removed. lid-manager also calls it through `hyprctl eval` after rewriting
-- the priority file, because Hyprland only watches files loaded through require.
function M.remap(gone)
    local mons = ranked_monitors(gone)
    local old = home
    groups, home = {}, {}

    for k, m in ipairs(mons) do
        local ids = {}
        for i = 1, COUNT do
            local id = tostring((k - 1) * COUNT + i)
            ids[i], home[id] = id, m.name
            hl.workspace_rule({ workspace = id, monitor = m.name, persistent = true })
        end
        groups[m.name] = ids
    end

    -- ids whose monitor left stop being persistent, so Hyprland can drop them once empty
    for id in pairs(old) do
        if not home[id] then
            hl.workspace_rule({ workspace = id, persistent = false })
        end
    end

    if #mons == 0 then return end

    -- keep_focused = 0: on every remap each monitor goes back to its first workspace
    -- and focus lands on the primary one (cursor.default_monitor, else lowest id).
    for _, m in ipairs(mons) do
        m:set_workspace(groups[m.name][1])
    end
    hl.dispatch(hl.dsp.focus({ monitor = primary_monitor(mons).name }))
end

function M.focus(n)
    local target = {}
    for name, ids in pairs(groups) do
        target[name] = ids[n]
    end
    switch_all(target)
end

function M.move_silent(n)
    local cur = current_monitor()
    local ids = cur and groups[cur.name]
    if ids then
        hl.dispatch(hl.dsp.window.move({ workspace = ids[n], follow = false }))
    end
end

-- The plugin moved silently and then ran the linked switch, so every monitor follows.
function M.move(n)
    M.move_silent(n)
    M.focus(n)
end

function M.cycle(delta)
    local target = {}
    for _, m in ipairs(hl.get_monitors()) do
        local ids = groups[m.name]
        if ids then
            local active = m.active_workspace and m.active_workspace.name
            local pos
            for i, id in ipairs(ids) do
                if id == active then pos = i end
            end
            -- the plugin gave up on the whole cycle when a monitor sat outside its group
            if not pos then return end
            local i = pos + delta
            if i < 1 then i = COUNT elseif i > COUNT then i = 1 end
            target[m.name] = ids[i]
        end
    end
    switch_all(target)
end

-- Moves every window whose workspace is not in its own monitor's group onto the
-- focused workspace, silently. Was split-grabroguewindows; lid-manager runs it after
-- a hotplug.
function M.grab_rogue_windows()
    local cur = current_monitor()
    local dest = cur and cur.active_workspace
    if not dest then return end
    for _, w in ipairs(hl.get_windows()) do
        local ws = w.workspace
        if w.mapped and ws and not ws.special and home[ws.name] ~= (w.monitor and w.monitor.name) then
            hl.dispatch(hl.dsp.window.move({ window = w, workspace = dest.name, follow = false }))
        end
    end
end

hl.on("config.reloaded", function() M.remap() end)
hl.on("monitor.added", function() M.remap() end)
hl.on("monitor.removed", function(m) M.remap(m.name) end)

return M

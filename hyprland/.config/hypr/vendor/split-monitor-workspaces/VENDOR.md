split-monitor-workspaces, Lua package, vendored

Upstream: https://github.com/Duckonaut/split-monitor-workspaces
Pinned:   release/0.57.x @ 5fd2f06 (2026-11-09, "update hyprpm pin for 0.57.2")
License:  BSD 3-Clause, LICENSE kept as shipped

The C++ plugin that hyprpm builds for Hyprland 0.57.2 (pin 23f9b1125c) is a
deprecation stub that registers nothing, so this Lua package is the only working
form on 0.57.x.

Local patch, one line, lua/dispatchers.lua:129

    - monitor:set_workspace({ workspace = target })
    + monitor:set_workspace(target)

hyprwm/Hyprland#15534 changed HLMonitor.set_workspace to take a workspace selector
or object; a table now fails with "expected a workspace object or selector"
(LuaBindingsInternal.cpp, identical on v0.57.2 and main). Upstream PR #307 updated
the call in do_workspace (:47) but missed this one in do_cycle_workspaces, so
cycling with link_monitors leaves every non-focused monitor where it was.

Upstream: issue zjeffer/split-monitor-workspaces#314, fix PR #315 (same one line).

Updating: replace lua/ with a newer upstream checkout; drop the patch once the
upstream fix is in the pinned commit.

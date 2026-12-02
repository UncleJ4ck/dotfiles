-- Hyprland 0.57 entry point. Each require runs in its own protected scope: an error
-- inside one module is reported and the others still load. A module file that is
-- missing aborts this file instead, so a broken install fails loudly.
--
-- Colors are not required here; matugen.colors is pulled by the modules that use it.

require("modules.monitors")
require("modules.env")
require("modules.autostart")
require("modules.input")
require("modules.decorations")
require("modules.animations")
require("modules.rules")
require("modules.keybinds")
require("modules.misc")
require("modules.workspaces")
require("modules.features")

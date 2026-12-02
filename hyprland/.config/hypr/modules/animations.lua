-- Glass style with Material Design 3 motion curves.
-- To swap styles set preset to "smooth", "minimal" or "disabled" (animations/*.lua).
-- A preset replaces this whole set rather than layering on it: leaves it never
-- sets (fadeDim, zoomFactor, ...) must fall back to its own parents, as they
-- did when hyprland.conf sourced a preset in place of animations.conf.
local preset = nil

if preset then
    require("animations." .. preset)
    return
end

hl.config({ animations = { enabled = true } })

-- Entrances: fast start, gentle landing
hl.curve("emphasizedDecel",   { type = "bezier", points = { {0.05, 0.7},  {0.1, 1}     } })
-- Exits: gentle start, fast departure
hl.curve("emphasizedAccel",   { type = "bezier", points = { {0.3, 0},     {0.8, 0.15}  } })
-- Spatial motion with slight overshoot (glass bounce)
hl.curve("expressiveSpatial", { type = "bezier", points = { {0.38, 1.21}, {0.22, 1.00} } })
hl.curve("menuDecel",         { type = "bezier", points = { {0.1, 1},     {0, 1}       } })
hl.curve("menuAccel",         { type = "bezier", points = { {0.52, 0.03}, {0.72, 0.08} } })
-- Delayed start, the frosted glass lingers before leaving
hl.curve("glassStall",        { type = "bezier", points = { {1, -0.1},    {0.7, 0.85}  } })
hl.curve("linear",            { type = "bezier", points = { {0, 0},       {1, 1}       } })

-- Slow border color shift follows the Material You palette smoothly
hl.animation({ leaf = "border",      enabled = true, speed = 8,   bezier = "emphasizedDecel" })

hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3.5, bezier = "emphasizedDecel",   style = "popin 82%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2.5, bezier = "emphasizedAccel",   style = "popin 88%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.5, bezier = "expressiveSpatial", style = "slide" })

hl.animation({ leaf = "fadeIn",      enabled = true, speed = 2.5, bezier = "emphasizedDecel" })
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 2,   bezier = "emphasizedAccel" })
hl.animation({ leaf = "fadeSwitch",  enabled = true, speed = 3,   bezier = "emphasizedDecel" })
hl.animation({ leaf = "fadeDim",     enabled = true, speed = 4,   bezier = "menuDecel" })

hl.animation({ leaf = "layersIn",      enabled = true, speed = 3,   bezier = "emphasizedDecel", style = "popin 93%" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2.5, bezier = "menuAccel",       style = "popin 94%" })
-- Layer fades: fast in, lingering out
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.5, bezier = "menuDecel" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 3,   bezier = "glassStall" })

hl.animation({ leaf = "workspaces",    enabled = true, speed = 5, bezier = "menuDecel", style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 5, bezier = "menuDecel", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 5, bezier = "menuDecel", style = "slide" })

-- Asymmetric vertical slide: decel in, accel out
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 3, bezier = "emphasizedDecel", style = "slidefadevert -50%" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2, bezier = "emphasizedAccel", style = "slidefadevert 50%" })

hl.animation({ leaf = "zoomFactor", enabled = true, speed = 3, bezier = "emphasizedDecel" })

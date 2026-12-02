-- macOS-inspired fluid animations. Selected via `preset` in modules/animations.lua.

hl.config({ animations = { enabled = true } })

hl.curve("macEase",   { type = "bezier", points = { {0.25, 1.0},   {0.5, 1.0}    } })
hl.curve("macPop",    { type = "bezier", points = { {0.2, 0.8},    {0.4, 1.1}    } })
hl.curve("macSmooth", { type = "bezier", points = { {0.4, 0.0},    {0.2, 1.0}    } })
hl.curve("macBounce", { type = "bezier", points = { {0.68, -0.55}, {0.265, 1.55} } })

hl.animation({ leaf = "global",      enabled = true, speed = 8, bezier = "macSmooth" })
hl.animation({ leaf = "border",      enabled = true, speed = 6, bezier = "macEase" })
hl.animation({ leaf = "windows",     enabled = true, speed = 5, bezier = "macPop",    style = "popin 90%" })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 5, bezier = "macPop",    style = "popin 90%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 4, bezier = "macSmooth", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "macSmooth" })

hl.animation({ leaf = "fade",    enabled = true, speed = 4, bezier = "macSmooth" })
hl.animation({ leaf = "fadeIn",  enabled = true, speed = 3, bezier = "macSmooth" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 3, bezier = "macSmooth" })

hl.animation({ leaf = "layers",    enabled = true, speed = 4, bezier = "macSmooth" })
hl.animation({ leaf = "layersIn",  enabled = true, speed = 4, bezier = "macPop",    style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 3, bezier = "macSmooth", style = "fade" })

hl.animation({ leaf = "workspaces",       enabled = true, speed = 5, bezier = "macSmooth", style = "slidefade 30%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 5, bezier = "macPop",    style = "slidefadevert -30%" })

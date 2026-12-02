-- Fast, subtle animations for performance. Selected via `preset` in modules/animations.lua.

hl.config({ animations = { enabled = true } })

hl.curve("quick",  { type = "bezier", points = { {0.15, 0}, {0.1, 1} } })
hl.curve("linear", { type = "bezier", points = { {0, 0},    {1, 1}   } })

hl.animation({ leaf = "global",     enabled = true, speed = 2, bezier = "quick" })
hl.animation({ leaf = "windows",    enabled = true, speed = 2, bezier = "quick",  style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1, bezier = "linear", style = "popin 80%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2, bezier = "quick" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "quick",  style = "slide" })
hl.animation({ leaf = "layers",     enabled = true, speed = 2, bezier = "quick" })

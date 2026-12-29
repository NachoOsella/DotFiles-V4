-- Motion: every curve and animation lives here.
--
-- Things that move use springs, things that fade use short beziers. A spring starts from rest,
-- so the first frames do not jump, and keeps its velocity when it is retargeted halfway, so
-- moving a window twice in a row flows instead of restarting. `speed` (in 100 ms units) only
-- applies to beziers: Hyprland requires it for springs, but ignores it.

-- Critically damped: as fast as possible without overshooting, which would open and close the gaps.
-- `response` is how eager it is: it covers 90% of the way in about 3900 / response ms.
local function spring(name, response)
    hl.curve(name, { type = "spring", mass = 1, stiffness = response * response, damping = 2 * response })
end

spring("travel", 28) -- whole screens: 90% in 140 ms
spring("settle", 32) -- single windows: 90% in 120 ms

hl.curve("easeOut", { type = "bezier", points = { { 0.25, 0.80 }, { 0.40, 1.00 } } })

local function move(leaf, name, style)
    hl.animation({ leaf = leaf, enabled = true, speed = 3, spring = name, style = style })
end

local function fade(leaf, ms)
    hl.animation({ leaf = leaf, enabled = true, speed = ms / 100, bezier = "easeOut" })
end

-- Anything not listed below.
fade("global", 200)

-- Workspaces slide as one solid strip and never fade: a crossfade makes both sides translucent
-- halfway, and the wallpaper flashes through them. It is also what the three-finger swipe does,
-- so releasing it continues the same motion.
move("workspaces", "travel", "slide")

-- The scratchpad comes over the windows instead of replacing them, so here a fade is fine.
move("specialWorkspace", "settle", "slidefadevert 10%")

-- Windows grow a little when they open, and leave quicker than they came.
move("windowsIn", "settle", "popin 94%")
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.2, bezier = "easeOut", style = "popin 96%" })
move("windowsMove", "settle")

fade("fade", 150)
fade("fadeIn", 120)
fade("fadeOut", 120)
fade("border", 150)

-- Layers from other programs. Bloodshell animates its surfaces itself
-- and is excluded in rules.lua.
move("layersIn", "settle", "popin 97%")
hl.animation({ leaf = "layersOut", enabled = true, speed = 1, bezier = "easeOut", style = "popin 97%" })
fade("fadeLayersIn", 120)
fade("fadeLayersOut", 100)

-- Bloodshell menus are popups that already fade themselves, and app menus should open at once.
hl.animation({ leaf = "fadePopups", enabled = false })

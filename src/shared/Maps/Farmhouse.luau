--!strict
-- FARMHOUSE interior (starter size). House upgrades in Phase 13 swap this for
-- bigger builders keyed by upgrade level.

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 12, 10
local b = MapBuilder.new("Farmhouse", "Farmhouse", W, H, { outdoor = false, music = "Farmhouse", ground = "WoodFloor" })

-- Walls: top two rows (back wall) and a 1-tile frame.
b:fill("Ground", "Wall", 0, 0, W, 2)
b:fill("Ground", "Wall", 0, 0, 1, H)
b:fill("Ground", "Wall", W - 1, 0, 1, H)
b:fill("Ground", "Wall", 0, H - 1, W, 1)

-- Door gap in the bottom wall.
local DOOR_X = 6
b:set("Ground", "WoodFloor", DOOR_X, H - 1)
b:feature({ sprite = "Door", x = DOOR_X, y = H - 1, w = 1, h = 1, layer = "Objects" })
b:warp(DOOR_X, H - 1, 1, 1, "Farm", "FromHouse")
b:spawn("Door", DOOR_X, H - 2, "Up")

-- Furniture.
b:feature({ sprite = "Bed", x = 1, y = 2, w = 2, h = 3, layer = "Objects", solid = { x = 1, y = 2, w = 2, h = 3 } })
b:interact(1, 4, "bed", "Your bed. (Sleeping and ending the day arrive in Phase 2.)")
b:interact(2, 4, "bed", "Your bed. (Sleeping and ending the day arrive in Phase 2.)")
b:feature({ sprite = "TV", x = 8, y = 2, w = 2, h = 1, layer = "Objects", solid = { x = 8, y = 2, w = 2, h = 1 } })
b:interact(8, 2, "tv", "Only static. (TV channels arrive in Phase 12.)")
b:interact(9, 2, "tv", "Only static. (TV channels arrive in Phase 12.)")
b:feature({ sprite = "Table", x = 8, y = 5, w = 2, h = 2, layer = "Objects", solid = { x = 8, y = 5, w = 2, h = 2 } })
b:fill("Decor", "Rug", 4, 4, 4, 3)

b:spawn("Start", 3, 5, "Down")
b:spawn("Default", DOOR_X, H - 2, "Up")

return b:build()

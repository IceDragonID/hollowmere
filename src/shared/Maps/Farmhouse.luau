--!strict
-- FARMHOUSE interior (starter size, 12x10). House upgrades in Phase 13 swap
-- this for bigger builders keyed by upgrade level.
--
--   row 0        dark wall-top beam; rows 1-2: back wall (planks + baseboard)
--   back wall    two curtained windows, a painting, the brick fireplace
--   room         TV stand, table + chairs, rug, floor lamp, potted plant
--   corner       the bed (sleep here)          bottom: doorway + welcome mat

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 12, 10
local b = MapBuilder.new("Farmhouse", "Farmhouse", W, H, { outdoor = false, music = "Farmhouse", ground = "WoodFloor", placeable = true })

------------------------------------------------------------------ walls
b:fill("Ground", "WallTop", 0, 0, W, 1)
b:fill("Ground", "Wall", 1, 1, W - 2, 1)
b:fill("Ground", "WallBase", 1, 2, W - 2, 1)
b:fill("Ground", "WallTop", 0, 0, 1, H)
b:fill("Ground", "WallTop", W - 1, 0, 1, H)
b:fill("Ground", "WallTop", 0, H - 1, W, 1)
b:fill("Decor", "WallShadow", 1, 3, W - 2, 1) -- the wall's shadow on the floor

-- doorway in the bottom wall
local DOOR_X = 6
b:set("Ground", "WoodFloor", DOOR_X, H - 1)
b:set("Decor", "DoorMat", DOOR_X, H - 2)
b:warp(DOOR_X, H - 1, 1, 1, "Farm", "FromHouse")

------------------------------------------------------------------ on the back wall
b:feature({ sprite = "WindowIn", x = 2, y = 1, w = 1, h = 2, layer = "Decor" })
b:feature({ sprite = "WindowIn", x = 6, y = 1, w = 1, h = 2, layer = "Decor" })
b:feature({ sprite = "Painting", x = 4, y = 1, w = 1, h = 1, layer = "Decor" })
b:feature({ sprite = "Fireplace", x = 9, y = 1, w = 2, h = 3, layer = "Objects", solid = { x = 9, y = 1, w = 2, h = 3 } })
b:interact(9, 3, "sign", "The fire crackles warmly. It smells like pine.")
b:interact(10, 3, "sign", "The fire crackles warmly. It smells like pine.")
b:light(10, 3.4, 2.6)

------------------------------------------------------------------ furniture
b:feature({ sprite = "TV", x = 1, y = 3, w = 2, h = 1, layer = "Objects", solid = { x = 1, y = 3, w = 2, h = 1 } })
b:interact(1, 3, "tv")
b:interact(2, 3, "tv")
b:feature({ sprite = "Table", x = 5, y = 3, w = 2, h = 2, layer = "Objects", solid = { x = 5, y = 3, w = 2, h = 2 } })
b:set("Objects", "Chair", 4, 4)
b:set("Objects", "Chair", 7, 4)
b:set("Objects", "FloorLamp", 8, 3)
b:light(8.4, 3.2, 1.8)
b:feature({ sprite = "RugLarge", x = 4, y = 5, w = 3, h = 2, layer = "Decor" })
b:set("Objects", "PottedPlant", 1, 8)

b:feature({ sprite = "Bed", x = 9, y = 6, w = 2, h = 3, layer = "Objects", solid = { x = 9, y = 6, w = 2, h = 3 } })
for y = 6, 8 do -- reachable from the room side and the foot of the bed
	b:interact(9, y, "bed")
end
b:interact(10, 6, "bed")

------------------------------------------------------------------ spawns
b:spawn("Door", DOOR_X, H - 2, "Up")
b:spawn("Start", 8, 7, "Right") -- waking up beside the bed
b:spawn("Default", DOOR_X, H - 3, "Up")

-- A reading nook beside the west wall and a calendar above the breakfast table.
b:prop("Int_Bookshelf",1,5,2,2)
b:feature({sprite="Int_Calendar",x=7.6,y=1.3,w=0.8,h=1,layer="Decor"})
b:feature({sprite="PottedPlant",x=5.2,y=3.1,w=0.8,h=0.8,layer="Objects",sortY=82})

return b:build()

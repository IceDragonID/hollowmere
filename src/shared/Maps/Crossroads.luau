--!strict
-- Briarwick Crossroads: the lane between the farm and town, and the home stop
-- of the valley shuttle (fast travel, see Shuttle.luau). The coach waits in a
-- cobbled pull-off beside a waiting shelter.
local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 32, 22
local b = MapBuilder.new("Crossroads", "Briarwick Crossroads", W, H, { outdoor = true, music = "Town", seed = 271 })

local WEST_EXIT = { x = 0, y = 13, w = 4, h = 3 }
local EAST_EXIT = { x = 28, y = 13, w = 4, h = 3 }

------------------------------------------------------------------ lane + pull-off
b:fill("Ground", "Path", 0, 13, W, 3)
b:fill("Ground", "Cobble", 8, 6, 16, 7)
for _, p in { { 8, 6 }, { 23, 6 } } do -- soften the back corners
	b:set("Ground", "Grass", p[1], p[2])
end
b:fill("Ground", "Cobble", 16, 12, 5, 1) -- kerb apron in front of the door

------------------------------------------------------------------ shelter
-- Back wall and posts are solid; the bench row stays walkable.
b:feature({ sprite = "ShuttleShelter", x = 9, y = 6, w = 4, h = 3, layer = "Objects", solid = { x = 9, y = 6, w = 4, h = 2 } })
b:interact(10, 8, "sign", "BRIARWICK SHUTTLE\nThe coach runs all day. Board at its door.")
b:light(11, 7.4, 2.4) -- the shelter lantern

------------------------------------------------------------------ the coach
b:feature({ sprite = "Shuttle", x = 13.5, y = 8, w = 6, h = 3, layer = "Objects", solid = { x = 14, y = 8, w = 6, h = 3 } })
b:interact(17, 10, "shuttle", "VALLEY SHUTTLE\nHop aboard! Where to?")

b:set("Decor", "DoorMat", 17, 11)
b:light(19.2, 9.8, 1.4) -- headlamp

------------------------------------------------------------------ details
b:set("Objects", "Lamp", 13, 6)
b:light(13.5, 6.5, 2)
b:set("Objects", "Crate", 21, 9)
b:prop("Int_FeedSack", 22, 9, 1, 1)
b:set("Objects", "Crate", 22, 10)
b:set("Objects", "Sign", 25, 12)
b:interact(25, 12, "sign", "West: Founder's Farm\nEast: Hollowmere")
for _, x in { 5, 26 } do
	b:set("Decor", "SteppingStone", x, 12)
end
for x = 6, 26, 2 do
	b:set("Decor", "Flowers", x, 17)
end
b:reserve(8, 6, 16, 7)

------------------------------------------------------------------ warps
b:warp(0, 13, 1, 3, "Farm", "FromTown")
b:spawn("FromFarm", 2, 14, "Right")
b:warp(W - 1, 13, 1, 3, "Town", "FromFarm")
b:spawn("FromTown", W - 3, 14, "Left")
b:spawn("Shuttle", 17, 12, "Down")
b:spawn("Default", 12, 14, "Right")

b:forestBorder(3, { WEST_EXIT, EAST_EXIT })

return b:build()

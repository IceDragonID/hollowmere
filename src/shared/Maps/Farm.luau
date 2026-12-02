--!strict
-- FOUNDER'S FARM (Meadow layout, 80x65). Other layouts arrive in Phase 6 as
-- sibling builders that share these anchor points (house, bin, exits).

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)
local Tiles = require(script.Parent.Parent.Tiles)

local W, H = 80, 65
local b = MapBuilder.new("Farm", "Founder's Farm", W, H, { outdoor = true, music = "Farm", seed = 1337 })

-- Exits: east to town (rows 30–32), south to Whisperwood (cols 38–40).
local EAST_EXIT = { x = W - 4, y = 30, w = 4, h = 3 }
local SOUTH_EXIT = { x = 38, y = H - 4, w = 3, h = 4 }
b:forestBorder(4, { EAST_EXIT, SOUTH_EXIT })

-- Paths from the house to both exits.
b:fill("Ground", "Path", 58, 13, 3, 18) -- porch down to the crossroads
b:fill("Ground", "Path", 58, 30, W - 58, 3) -- east to town
b:fill("Ground", "Path", 38, 30, 21, 3) -- west to the south road
b:fill("Ground", "Path", 38, 30, 3, H - 30) -- south to the forest

-- Farmhouse (7x5) with porch; the door warps inside.
b:building("Farmhouse", 56, 8, 7, 5, { x = 3, to = "Farmhouse", spawn = "Door" })
b:spawn("FromHouse", 59, 14, "Down")
-- Window glows (the farmhouse sprite has windows at these spots).
b:light(56 + 1.4, 8 + 3.6, 1.8)
b:light(56 + 5.4, 8 + 3.6, 1.8)
b:set("Objects", "Mailbox", 55, 13)
b:interact(55, 13, "mailbox", "Your mailbox is empty. (Mail arrives in a later phase.)")
b:feature({ sprite = "ShippingBin", x = 64, y = 12, w = 2, h = 1, layer = "Objects", solid = { x = 64, y = 12, w = 2, h = 1 } })
b:interact(64, 12, "shippingBin", "The shipping bin. (Selling arrives in Phase 5.)")
b:interact(65, 12, "shippingBin", "The shipping bin. (Selling arrives in Phase 5.)")
b:set("Objects", "Sign", 54, 15)
b:interact(54, 15, "sign", "FOUNDER'S FARM\nEst. by the first settlers of Hollowmere.")

-- Old greenhouse ruin (restored by the Town Revival in Phase 17).
b:building("Greenhouse", 18, 8, 9, 6, { x = 4, text = "The greenhouse is in ruins. Maybe the town can help restore it someday." })

-- Pond.
b:ellipse("Ground", "Water", 8, 44, 10, 7)
b:ellipse("Ground", "DeepWater", 11, 46, 4, 3)

-- Debris in the field. Keep the porch and paths clear.
local PATH_ID = Tiles.id("Ground", "Path")
local reserved: { [number]: boolean } = {} -- tiles under 2x2 debris
local function avoid(x: number, y: number): boolean
	local nearHouse = x >= 52 and x <= 67 and y >= 6 and y <= 16
	return nearHouse or b:get("Ground", x, y) == PATH_ID or reserved[y * W + x] == true
end
local FIELD = { x = 5, y = 6, w = W - 10, h = H - 11 }
local grassy = { "Grass", "GrassDark" }

-- Big debris first (2x2 features).
for _ = 1, 10 do
	local x, y = b.rng:NextInteger(FIELD.x, FIELD.x + FIELD.w - 3), b.rng:NextInteger(FIELD.y, FIELD.y + FIELD.h - 3)
	local ok = true
	for dy = 0, 1 do
		for dx = 0, 1 do
			ok = ok and b:isFree(x + dx, y + dy, grassy) and not avoid(x + dx, y + dy)
		end
	end
	if ok then
		local kind = if b.rng:NextNumber() < 0.5 then "Boulder" else "Log"
		b:feature({ sprite = kind, x = x, y = y, w = 2, h = 2, layer = "Objects", solid = { x = x, y = y, w = 2, h = 2 } })
		for dy = 0, 1 do
			for dx = 0, 1 do
				reserved[(y + dy) * W + x + dx] = true
			end
		end
	end
end

b:scatter("Weed", 260, FIELD, grassy, avoid)
b:scatter("Rock", 140, FIELD, grassy, avoid)
b:scatter("Twig", 120, FIELD, grassy, avoid)
b:scatter("Stump", 30, FIELD, grassy, avoid)
for _ = 1, 25 do
	local x, y = b.rng:NextInteger(FIELD.x, FIELD.x + FIELD.w - 1), b.rng:NextInteger(FIELD.y, FIELD.y + FIELD.h - 1)
	if b:isFree(x, y, grassy) and not avoid(x, y) then
		b:tree(x, y)
	end
end
for _ = 1, 120 do
	local x, y = b.rng:NextInteger(FIELD.x, FIELD.x + FIELD.w - 1), b.rng:NextInteger(FIELD.y, FIELD.y + FIELD.h - 1)
	if b:isFree(x, y, grassy) then
		b:set("Decor", if b.rng:NextNumber() < 0.3 then "Flowers" else "Tuft", x, y)
	end
end

-- Warps (arrival spawns sit one tile inside so you don't bounce back).
b:warp(W - 1, 30, 1, 3, "Town", "FromFarm")
b:spawn("FromTown", W - 3, 31, "Left")
b:warp(38, H - 1, 3, 1, "Forest", "FromFarm")
b:spawn("FromForest", 39, H - 3, "Up")
b:spawn("Default", 59, 14, "Down")

return b:build()

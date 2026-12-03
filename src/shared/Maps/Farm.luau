--!strict
-- FOUNDER'S FARM (Meadow layout, 80x65). Other layouts arrive in Phase 6 as
-- sibling builders that share these anchor points (house, bin, exits).
--
--   north-west  raised plateau with the greenhouse ruin (stairs at x 20-21)
--   north-east  homestead: farmhouse, mailbox, shipping bin, well, garden
--   south-west  reedy pond with a bench and a log pile
--   middle      the overgrown field (debris for Phases 4 and 7)

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)
local Tiles = require(script.Parent.Parent.Tiles)

local W, H = 80, 65
local b = MapBuilder.new("Farm", "Founder's Farm", W, H, { outdoor = true, music = "Farm", seed = 1337, placeable = true })

local EAST_EXIT = { x = W - 4, y = 30, w = 4, h = 3 }
local SOUTH_EXIT = { x = 38, y = H - 4, w = 3, h = 4 }

------------------------------------------------------------------ roads
b:fill("Ground", "Path", 54, 13, 3, 18) -- porch down to the crossroads
b:fill("Ground", "Path", 54, 30, W - 54, 3) -- east to town
b:fill("Ground", "Path", 38, 30, 17, 3) -- west to the south road
b:fill("Ground", "Path", 38, 30, 3, H - 30) -- south to the forest

------------------------------------------------------------------ plateau + greenhouse
b:cliff(5, 34, 15, 2, { 20, 21 })
b:fill("Ground", "Path", 20, 15, 2, 4) -- stairs through the cliff
b:fill("Decor", "SteppingStone", 20, 12, 1, 3)
b:fill("Decor", "SteppingStone", 15, 12, 5, 1) -- greenhouse door to the cliff stairs
-- A stepping-stone trail from the foot of the stairs to the south road.
for y = 19, 30, 2 do
	b:set("Decor", "SteppingStone", 20, y)
end
for x = 22, 36, 2 do
	b:set("Decor", "SteppingStone", x, 31)
end
b:building("Greenhouse", 11, 6, 9, 6, { x = 4, text = "The greenhouse is in ruins. Maybe the town can help restore it someday." })

------------------------------------------------------------------ homestead
b:building("Farmhouse", 52, 8, 7, 5, { x = 3, to = "Farmhouse", spawn = "Door" })
b:spawn("FromHouse", 55, 14, "Down")
b:light(52 + 1.45, 8 + 3.3, 1.8) -- window glows
b:light(52 + 5.5, 8 + 3.3, 1.8)
b:set("Objects", "Mailbox", 51, 13)
b:interact(51, 13, "mailbox", "Your mailbox is empty. (Mail arrives in a later phase.)")
b:feature({ sprite = "ShippingBin", x = 59, y = 12, w = 2, h = 1, layer = "Objects", solid = { x = 59, y = 12, w = 2, h = 1 } })
b:interact(59, 12, "shippingBin", "The shipping bin. (Selling arrives in Phase 5.)")
b:interact(60, 12, "shippingBin", "The shipping bin. (Selling arrives in Phase 5.)")
b:set("Objects", "Sign", 50, 15)
b:interact(50, 15, "sign", "FOUNDER'S FARM\nEst. by the first settlers of Hollowmere.")
b:prop("Well", 62, 15, 2, 2)
b:interact(62, 16, "sign", "An old stone well. The water is cold and clear.")
for _, p in { { 52, 13 }, { 58, 13 } } do -- flanking the porch path
	b:set("Objects", "Planter", p[1], p[2])
end
-- small fenced kitchen garden east of the house
for x = 61, 68 do
	b:set("Objects", "Fence", x, 9)
	b:set("Objects", "Fence", x, 13)
end
for y = 10, 12 do
	b:set("Objects", "Fence", 68, y)
end
b:fill("Ground", "Dirt", 61, 10, 7, 3)
b:set("Objects", "Crate", 49, 10)
b:set("Objects", "Barrel", 50, 10)

------------------------------------------------------------------ pond
b:pond(13.5, 47.5, 6.8, 4.8)
b:prop("Bench", 15, 53, 2, 1)
b:prop("LogPile", 4, 40, 2, 1)
for y = 41, 54 do
	for x = 5, 22 do
		local g = b:get("Ground", x, y)
		local water = Tiles.id("Ground", "Water")
		local nearWater = b:get("Ground", x + 1, y) == water or b:get("Ground", x - 1, y) == water
			or b:get("Ground", x, y + 1) == water or b:get("Ground", x, y - 1) == water
		if g ~= water and nearWater and b.rng:NextNumber() < 0.55 and b:isFree(x, y, { "Grass" }) then
			b:set("Decor", "TallGrass", x, y) -- reeds hugging the shore
		end
	end
end

------------------------------------------------------------------ forest edge + groves
b:forestBorder(5, { EAST_EXIT, SOUTH_EXIT })
for _, g in { { 68, 50, 5 }, { 27, 54, 4 }, { 72, 20, 3 } } do
	local cx, cy, r = g[1], g[2], g[3]
	b:forest({ x = cx - r, y = cy - r, w = r * 2 + 1, h = r * 2 + 1 }, function(x, y)
		return (x - cx) ^ 2 + (y - cy) ^ 2 <= r * r + b:noise(x, y, 2) * 4
	end, { spacing = 1, pine = 0.2 })
end

------------------------------------------------------------------ field debris
local PATH_ID = Tiles.id("Ground", "Path")
local function avoid(x: number, y: number): boolean
	local nearHouse = x >= 47 and x <= 70 and y >= 6 and y <= 18
	return nearHouse or b:get("Ground", x, y) == PATH_ID
end
local FIELD = { x = 6, y = 18, w = W - 12, h = H - 24 }
local grassy = { "Grass" }

for _ = 1, 10 do -- big debris (2x2)
	local x, y = b.rng:NextInteger(FIELD.x, FIELD.x + FIELD.w - 3), b.rng:NextInteger(FIELD.y, FIELD.y + FIELD.h - 3)
	local ok = true
	for dy = 0, 1 do
		for dx = 0, 1 do
			ok = ok and b:isFree(x + dx, y + dy, grassy) and not avoid(x + dx, y + dy)
		end
	end
	if ok then
		b:prop(if b.rng:NextNumber() < 0.5 then "Boulder" else "Log", x, y, 2, 2)
	end
end
b:scatter("Weed", 220, FIELD, grassy, avoid)
b:scatter("Rock", 120, FIELD, grassy, avoid)
b:scatter("Twig", 100, FIELD, grassy, avoid)
b:scatter("Stump", 25, FIELD, grassy, avoid)
b:scatter("Weed", 30, { x = 6, y = 5, w = 30, h = 9 }, grassy) -- plateau

-- Natural-looking decor: patches follow the noise field.
for y = 2, H - 3 do
	for x = 2, W - 3 do
		if b:isFree(x, y, grassy) and b:get("Decor", x, y) == 0 and not avoid(x, y) then
			local n = b:noise(x + 100, y, 5)
			local r = b.rng:NextNumber()
			if n > 0.68 and r < 0.35 then
				b:set("Decor", "Flowers", x, y)
			elseif n < 0.25 and r < 0.25 then
				b:set("Decor", "TallGrass", x, y)
			elseif r < 0.03 then
				b:set("Decor", if r < 0.015 then "Pebbles" else "Tuft", x, y)
			end
		end
	end
end

------------------------------------------------------------------ warps
b:warp(W - 1, 30, 1, 3, "Crossroads", "FromFarm")
b:spawn("FromTown", W - 3, 31, "Left")
b:warp(38, H - 1, 3, 1, "Forest", "FromFarm")
b:spawn("FromForest", 39, H - 3, "Up")
b:spawn("Default", 55, 14, "Down")
-- Valley shuttle stop (fast travel, see Shuttle.luau).
b:feature({ sprite = "ShuttleStop", x = 60, y = 14, w = 1, h = 2, layer = "Objects", solid = { x = 60, y = 15, w = 1, h = 1 } })
b:interact(60, 15, "shuttle", "SHUTTLE STOP\nRing the bell and the coach comes. Where to?")
b:spawn("Shuttle", 59, 16, "Down")

-- Potting supplies at the greenhouse and seedlings beside the kitchen garden.
b:prop("Int_Workbench",21,9,3,2)
b:prop("Int_SeedRack",24,9,2,2)

return b:build()

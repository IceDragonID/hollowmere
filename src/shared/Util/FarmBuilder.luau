--!strict
-- FOUNDER'S FARM (80x65) in its five layouts (Phase 6). Every layout keeps the
-- same anchors: the greenhouse plateau (north-west), the homestead with the
-- farmhouse, Delivery Box and shuttle stop (north-east), the exits east to the
-- crossroads and south to the forest, and the pet's spot by the porch.
--
--   Meadow     big open field, a reedy pond in the south-west
--   Riverside  a river runs down the west side; less field, better fishing
--   Woodland   groves and stumps everywhere; forage spawns here (Phase 7)
--   Cliffside  a rocky terrace below a cliff in the south-west (ore, Phase 9)
--   Orchard    rows of trees in the east field (fruit trees, Phase 7)

local MapBuilder = require(script.Parent.MapBuilder)
local Tiles = require(script.Parent.Parent.Tiles)

local W, H = 80, 65

return function(layout: string)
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
	if layout ~= "Riverside" then -- a trail from the stairs to the south road
		for y = 19, 30, 2 do
			b:set("Decor", "SteppingStone", 20, y)
		end
		for x = 22, 36, 2 do
			b:set("Decor", "SteppingStone", x, 31)
		end
	end
	b:building("Greenhouse", 11, 6, 9, 6, { x = 4, text = "The greenhouse is in ruins. Maybe the town can help restore it someday." })

	------------------------------------------------------------------ homestead
	b:building("Farmhouse", 52, 8, 7, 5, { x = 3, to = "Farmhouse", spawn = "Door" })
	b:spawn("FromHouse", 55, 14, "Down")
	b:light(52 + 1.45, 8 + 3.3, 1.8) -- window glows
	b:light(52 + 5.5, 8 + 3.3, 1.8)
	b:set("Objects", "Mailbox", 51, 13)
	b:interact(51, 13, "mailbox", "Your mailbox is empty. (Mail arrives in a later phase.)")
	b:feature({ sprite = "DeliveryBox", x = 59, y = 11.5, w = 2, h = 1.5, layer = "Objects", solid = { x = 59, y = 12, w = 2, h = 1 } })
	b:interact(59, 12, "deliveryBox")
	b:interact(60, 12, "deliveryBox")
	b:set("Objects", "Sign", 50, 15)
	b:interact(50, 15, "sign", "FOUNDER'S FARM\nEst. by the first settlers of Hollowmere.")
	b:feature({sprite="Well", x=61.5, y=14, w=3, h=3, layer="Objects", solid={x=62,y=15,w=2,h=2}, key="well"})
	for _, x in { 62, 63 } do
		b:interact(x, 16, "well", "An old stone well. The water is cold and clear.")
	end
	for _, p in { { 52, 13 }, { 58, 13 } } do -- flanking the porch path
		b:set("Objects", "Planter", p[1], p[2])
	end
	for x = 61, 68 do -- small fenced kitchen garden east of the house
		b:set("Objects", "Fence", x, 9)
		b:set("Objects", "Fence", x, 13)
	end
	for y = 10, 12 do
		b:set("Objects", "Fence", 68, y)
	end
	b:fill("Ground", "Dirt", 61, 10, 7, 3)
	b:set("Objects", "Crate", 49, 10)
	b:set("Objects", "Barrel", 50, 10)
	b:prop("Int_Workbench", 21, 9, 3, 2) -- potting bench by the greenhouse
	b:prop("Int_SeedRack", 24, 9, 2, 2)
	b:interact(57, 15, "pet") -- the pet waits here (FarmService adds its sprite)
	b:reserve(57, 15, 1, 1)

	------------------------------------------------------------------ water
	local WATER = Tiles.id("Ground", "Water")
	local function reeds(x0: number, y0: number, x1: number, y1: number)
		for y = y0, y1 do
			for x = x0, x1 do
				local nearWater = b:get("Ground", x + 1, y) == WATER or b:get("Ground", x - 1, y) == WATER
					or b:get("Ground", x, y + 1) == WATER or b:get("Ground", x, y - 1) == WATER
				if b:get("Ground", x, y) ~= WATER and nearWater and b.rng:NextNumber() < 0.55 and b:isFree(x, y, { "Grass" }) then
					b:set("Decor", "TallGrass", x, y)
				end
			end
		end
	end
	b:fishing("pond")
	if layout == "Riverside" then
		b:fishZone(0, 18, 18, H - 18, "river")
		-- A river enters below the plateau and runs south off the map.
		for y = 18, H - 1 do
			local cx = 11 + math.floor(math.sin(y / 6) * 2.5 + 0.5)
			b:fill("Ground", "Water", cx - 2, y, 5, 1)
		end
		b:pond(26, 52, 4.2, 3, nil, 0)
		reeds(3, 18, 32, H - 2)
		-- A footbridge spans the river at y 31-32, one tile onto each bank.
		local bx = 11 + math.floor(math.sin(31 / 6) * 2.5 + 0.5)
		b:fill("Ground", "Bridge", bx - 3, 31, 7, 2)
		b:fill("Decor", nil, bx - 3, 31, 7, 2)
		b:prop("Bench", 18, 40, 2, 1)
	elseif layout ~= "Cliffside" then
		b:pond(13.5, 47.5, 6.8, 4.8)
		b:prop("Bench", 15, 53, 2, 1)
		b:prop("LogPile", 4, 40, 2, 1)
		reeds(5, 41, 22, 54)
	end

	------------------------------------------------------------------ cliffs and orchards
	local avoidRects: { { number } } = {}
	if layout == "Cliffside" then
		-- A rock terrace south-west of the road, reached by stairs.
		b:cliff(4, 34, 43, 2, { 30, 31 })
		b:fill("Ground", "Path", 30, 43, 2, 2)
		b:scatter("Rock", 90, { x = 6, y = 46, w = 30, h = 13 }, { "Grass" })
		for _, p in { { 8, 50 }, { 14, 55 }, { 22, 48 }, { 27, 56 }, { 33, 51 } } do
			if b:isFree(p[1], p[2], { "Grass" }) and b:isFree(p[1] + 1, p[2] + 1, { "Grass" }) then
				b:prop("Boulder", p[1], p[2], 2, 2)
			end
		end
	end
	if layout == "Orchard" then
		-- Neat rows of grown fruit trees across the east field, one kind per
		-- column so every season has a harvest.
		local KINDS = { "Cherry", "Apricot", "Peach", "Orange", "Fig", "Apple", "Pomegranate", "Plum" }
		for y = 37, 55, 4 do
			for i, x in { 45, 49, 53, 57, 61, 65, 69 } do
				if b:isFree(x, y, { "Grass" }) then
					b:tree(x, y, KINDS[(i + (y - 37) // 4 * 3 - 1) % #KINDS + 1])
				end
			end
		end
		table.insert(avoidRects, { 43, 35, 73, 58 })
	end

	------------------------------------------------------------------ forest edge + groves
	b:forestBorder(5, { EAST_EXIT, SOUTH_EXIT })
	local groves = { { 68, 50, 5 }, { 27, 54, 4 }, { 72, 20, 3 } }
	if layout == "Woodland" then
		groves = { { 68, 50, 6 }, { 27, 54, 5 }, { 72, 20, 4 }, { 30, 40, 4 }, { 60, 42, 4 }, { 46, 22, 3 }, { 15, 30, 3 } }
	elseif layout == "Orchard" then
		groves = { { 27, 54, 4 } }
	end
	for _, g in groves do
		local cx, cy, r = g[1], g[2], g[3]
		b:forest({ x = cx - r, y = cy - r, w = r * 2 + 1, h = r * 2 + 1 }, function(x, y)
			return (x - cx) ^ 2 + (y - cy) ^ 2 <= r * r + b:noise(x, y, 2) * 4
		end, { spacing = 2, pine = if layout == "Woodland" then 0.45 else 0.2 })
	end

	------------------------------------------------------------------ field debris
	local PATH_ID = Tiles.id("Ground", "Path")
	local STONE_ID = Tiles.id("Decor", "SteppingStone")
	local function avoid(x: number, y: number): boolean
		local nearHouse = x >= 47 and x <= 70 and y >= 6 and y <= 18
		for _, r in avoidRects do
			if x >= r[1] and x <= r[3] and y >= r[2] and y <= r[4] then
				return true
			end
		end
		return nearHouse or b:get("Ground", x, y) == PATH_ID or b:get("Decor", x, y) == STONE_ID
	end
	local FIELD = { x = 6, y = 18, w = W - 12, h = H - 24 }
	local grassy = { "Grass" }
	local amounts = ({
		Meadow = { weed = 220, rock = 120, twig = 100, stump = 25, big = 10 },
		Riverside = { weed = 180, rock = 90, twig = 80, stump = 20, big = 8 },
		Woodland = { weed = 160, rock = 60, twig = 180, stump = 70, big = 14 },
		Cliffside = { weed = 150, rock = 160, twig = 60, stump = 15, big = 12 },
		Orchard = { weed = 140, rock = 70, twig = 70, stump = 15, big = 6 },
	})[layout] or { weed = 220, rock = 120, twig = 100, stump = 25, big = 10 }

	for _ = 1, amounts.big do -- big debris (2x2)
		local x, y = b.rng:NextInteger(FIELD.x, FIELD.x + FIELD.w - 3), b.rng:NextInteger(FIELD.y, FIELD.y + FIELD.h - 3)
		local ok = true
		for dy = 0, 1 do
			for dx = 0, 1 do
				ok = ok and b:isFree(x + dx, y + dy, grassy) and not avoid(x + dx, y + dy)
			end
		end
		if ok then
			b:prop(if b.rng:NextNumber() < (if layout == "Woodland" then 0.25 else 0.5) then "Boulder" else "Log", x, y, 2, 2)
		end
	end
	b:scatter("Weed", amounts.weed, FIELD, grassy, avoid)
	b:scatter("Rock", amounts.rock, FIELD, grassy, avoid)
	b:scatter("Twig", amounts.twig, FIELD, grassy, avoid)
	b:scatter("Stump", amounts.stump, FIELD, grassy, avoid)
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

	return b:build()
end

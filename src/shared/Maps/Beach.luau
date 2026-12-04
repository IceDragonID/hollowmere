--!strict
-- SALTMARSH BEACH & TIDEWATER DOCKS (60x36): grassy dunes, Juniper's shop
-- on a plank promenade, a pier with a washed-out gap, two tide pools ringed
-- with rocks, driftwood and gulls.

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 60, 36
local b = MapBuilder.new("Beach", "Saltmarsh Beach", W, H, { outdoor = true, music = "Beach", seed = 9, ground = "Sand" })

------------------------------------------------------------------ dunes
for x = 0, W - 1 do
	local depth = 5 + math.floor(b:noise(x, 0, 5) * 3)
	b:fill("Ground", "Grass", x, 0, 1, depth)
end
for x = 0, W - 1 do
	if x < 28 or x > 31 then
		b:set("Objects", "Bush", x, 0)
	end
end
-- The road from town runs straight down through the dunes to the promenade.
b:fill("Ground", "Path", 28, 0, 4, 8)
for y = 1, 7 do
	for x = 1, W - 2 do
		if b:isFree(x, y, { "Grass" }) and math.abs(x - 29.5) > 4 and b.rng:NextNumber() < 0.3 then
			b:set("Decor", "TallGrass", x, y) -- dune grass
		end
	end
end
for _, x in { 6, 15, 44, 53 } do
	if b:isFree(x, 3, { "Grass" }) then
		b:tree(x, 3, "Pine")
	end
end

------------------------------------------------------------------ sea
b:fishing("ocean") -- the sea and the tide pools
for x = 0, W - 1 do
	local shore = 24 + math.floor(b:noise(x, 50, 9) * 2)
	b:fill("Ground", "Water", x, shore, 1, H - shore)
end
-- Tide pools, smoothed, with rocks on their rims.
b:pond(9, 18, 3.8, 2.4, nil, 0)
b:pond(52, 18, 4.2, 2.6, nil, 0)
for _, p in { { 4, 17 }, { 13, 19 }, { 7, 15 }, { 47, 17 }, { 57, 19 }, { 54, 15 } } do
	if b:isFree(p[1], p[2], { "Sand" }) then
		b:set("Objects", "Rock", p[1], p[2])
	end
end

------------------------------------------------------------------ promenade, shop and pier
-- One plank deck: down from the road (4 wide), along the shopfront (3 rows)
-- and out over the water as the pier (3 wide).
b:fill("Ground", "Bridge", 28, 8, 4, 6)
b:fill("Ground", "Bridge", 28, 14, 18, 3)
b:fill("Ground", "Bridge", 38, 17, 3, 11)
b:fill("Ground", "Bridge", 35, 28, 9, 4) -- a fishing platform at the end of the pier
for _, p in { { 35, 28 }, { 43, 28 } } do
	b:set("Objects", "Lamp", p[1], p[2])
	b:light(p[1] + 0.5, p[2] + 0.5, 2)
end
b:set("Objects", "Barrel", 35, 31)
b:set("Objects", "Crate", 43, 31)
b:building("Shop_Tackle", 40, 9, 7, 5, { x = 3, to = "ShopTackle", spawn = "Door" })
b:spawn("FromTackle", 43, 14, "Down")
b:light(43.5, 12.5, 2.2)
for _, p in { { 47, 12 }, { 47, 13 }, { 48, 13 } } do
	b:set("Objects", "Crate", p[1], p[2])
end
b:set("Objects", "Barrel", 39, 13)
b:set("Objects", "Barrel", 48, 12)
b:prop("Int_RodRack", 37, 11, 2, 2) -- rods for hire beside the shop
for _, p in { { 37, 18 }, { 41, 18 } } do -- lamps at the head of the pier
	b:set("Objects", "Lamp", p[1], p[2])
	b:light(p[1] + 0.5, p[2] + 0.5, 2)
end

------------------------------------------------------------------ the beach itself
b:prop("Bench", 23, 18, 2, 1)
b:prop("LogPile", 15, 21, 2, 1) -- driftwood
b:scatter("Shell", 12, { x = 2, y = 10, w = W - 4, h = 12 }, { "Sand" })
for _, p in { { 21, 21 }, { 33, 21 }, { 46, 22 } } do
	b:feature({ sprite = "ShoreGull", x = p[1], y = p[2] + 0.25, w = 1, h = 0.75, layer = "Objects" })
end

------------------------------------------------------------------ warps
b:warp(28, 0, 4, 1, "Town", "FromBeach")
b:spawn("FromTown", 29, 2, "Down")
-- Valley shuttle stop (fast travel, see Shuttle.luau).
b:feature({ sprite = "ShuttleStop", x = 26, y = 4, w = 1, h = 2, layer = "Objects", solid = { x = 26, y = 5, w = 1, h = 1 } })
b:interact(26, 5, "shuttle", "SHUTTLE STOP\nRing the bell and the coach comes. Where to?")
b:spawn("Shuttle", 27, 6, "Down")
b:spawn("Default", 29, 11, "Down")
b:prop("Bench", 23, 6, 2, 1)
b:set("Objects", "Lamp", 25, 4)
b:light(25.5, 4.5, 2)

return b:build()

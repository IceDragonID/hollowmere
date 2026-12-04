--!strict
-- WHISPERWOOD FOREST (64x50): Pell's Carpentry, Rowan's Ranch with its
-- paddock, a meandering river with a bridge, a rocky ridge, and a quiet
-- clearing with big old stumps (hardwood in Phase 7).

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)
local Tiles = require(script.Parent.Parent.Tiles)

local W, H = 64, 50
local b = MapBuilder.new("Forest", "Whisperwood Forest", W, H, { outdoor = true, music = "Forest", seed = 77 })

local NORTH_EXIT = { x = 30, y = 0, w = 3, h = 4 }
local EAST_EXIT = { x = W - 4, y = 10, w = 4, h = 3 }

------------------------------------------------------------------ river + bridge
b:fishing("river")
for y = 0, H - 1 do
	local x = 12 + math.floor(math.sin(y / 6) * 2 + 0.5)
	b:fill("Ground", "Water", x, y, 4 + (if y > 35 then 1 else 0), 1)
end
b:fill("Ground", "Bridge", 9, 28, 10, 3)

------------------------------------------------------------------ roads
b:fill("Ground", "Path", 30, 0, 3, 13)
b:fill("Ground", "Path", 30, 10, W - 30, 3)
b:fill("Ground", "Path", 30, 13, 3, 16)
b:fill("Ground", "Path", 9, 28, 24, 3)
b:fill("Ground", "Path", 33, 21, 7, 2) -- to Pell's
b:fill("Ground", "Path", 38, 20, 1, 1) -- Pell's doorstep
b:fill("Ground", "Path", 33, 26, 18, 2) -- to Rowan's
b:fill("Ground", "Path", 44, 28, 2, 8) -- around the ranch to its door
b:fill("Ground", "Path", 44, 35, 7, 1)

------------------------------------------------------------------ Pell's Carpentry
b:building("Shop_Carpentry", 35, 15, 8, 5, { x = 3, to = "ShopCarpentry", spawn = "Door" })
b:spawn("FromCarpentry", 38, 20, "Down")
b:light(39, 18.5, 2.2)
b:prop("LogPile", 44, 18, 2, 1)
b:prop("LogPile", 44, 16, 2, 1)
b:set("Objects", "Crate", 34, 19)
b:set("Objects", "Crate", 34, 18)
b:set("Objects", "Barrel", 43, 20)

------------------------------------------------------------------ Rowan's Ranch + paddock
b:building("Shop_Ranch", 46, 30, 9, 5, { x = 4, to = "ShopRanch", spawn = "Door" })
b:spawn("FromRanch", 50, 35, "Down")
b:light(50.5, 33.5, 2.2)
for x = 42, 59 do
	b:set("Objects", "Fence", x, 36)
	b:set("Objects", "Fence", x, 45)
end
for y = 37, 44 do
	b:set("Objects", "Fence", 42, y)
	b:set("Objects", "Fence", 59, y)
end
b:fill("Objects", nil, 50, 36, 1, 1) -- paddock gate
for y = 37, 44 do
	for x = 43, 58 do
		if b.rng:NextNumber() < 0.35 then
			b:set("Decor", "TallGrass", x, y)
		end
	end
end
b:set("Objects", "Barrel", 55, 35)
b:set("Objects", "Crate", 56, 35)

------------------------------------------------------------------ ridge + clearing
b:cliff(38, 58, 6, 2)
b:ellipse("Ground", "GrassDark", 1, 33, 10, 11)
for _, p in { { 3, 36 }, { 6, 40 } } do
	b:prop("Log", p[1], p[2], 2, 2)
end
b:set("Decor", "Mushrooms", 5, 37)
b:set("Decor", "Mushrooms", 8, 38)

------------------------------------------------------------------ woods
b:forestBorder(4, { NORTH_EXIT, EAST_EXIT })
local PATH, BRIDGE = Tiles.id("Ground", "Path"), Tiles.id("Ground", "Bridge")
local function nearRoad(x: number, y: number): boolean
	for yy = y - 2, y + 1 do
		for xx = x - 2, x + 2 do
			local g = b:get("Ground", xx, yy)
			if g == PATH or g == BRIDGE then
				return true
			end
		end
	end
	return false
end
b:forest({ x = 4, y = 4, w = W - 8, h = H - 8 }, function(x, y)
	local inClearing = (x - 6) ^ 2 + (y - 38) ^ 2 < 30
	return b:noise(x, y, 7) > 0.52 and not nearRoad(x, y) and not inClearing
end, { spacing = 1, pine = 0.45, density = 0.8 })
-- Old mahogany trees ring the clearing (their seeds are rare).
for _, p in { { 9, 33 }, { 2, 43 }, { 10, 43 } } do
	if b:isFree(p[1], p[2], { "Grass", "GrassDark" }) and not b:treeNear(p[1], p[2], 1) then
		b:tree(p[1], p[2], "Mahogany")
	end
end
local grassy = { "Grass", "GrassDark" }
b:scatter("Twig", 25, { x = 5, y = 5, w = W - 10, h = H - 10 }, grassy)
b:scatter("Stump", 8, { x = 5, y = 5, w = W - 10, h = H - 10 }, grassy)
for y = 4, H - 5 do
	for x = 4, W - 5 do
		if b:isFree(x, y, grassy) and b:get("Decor", x, y) == 0 and not nearRoad(x, y) then
			local r = b.rng:NextNumber()
			if r < 0.04 then
				b:set("Decor", "Mushrooms", x, y)
			elseif r < 0.12 then
				b:set("Decor", "Flowers", x, y)
			elseif r < 0.2 then
				b:set("Decor", "TallGrass", x, y)
			end
		end
	end
end

------------------------------------------------------------------ warps
b:warp(30, 0, 3, 1, "Farm", "FromForest")
b:spawn("FromFarm", 31, 2, "Down")
b:warp(W - 1, 10, 1, 3, "Town", "FromForest")
b:spawn("FromTown", W - 3, 11, "Left")
b:spawn("Default", 31, 20, "Down")
-- Valley shuttle stop (fast travel, see Shuttle.luau).
b:feature({ sprite = "ShuttleStop", x = 33, y = 19, w = 1, h = 2, layer = "Objects", solid = { x = 33, y = 20, w = 1, h = 1 } })
b:interact(33, 20, "shuttle", "SHUTTLE STOP\nRing the bell and the coach comes. Where to?")
b:spawn("Shuttle", 33, 21, "Down")

-- Timber yard and ranch deliveries give each clearing its own silhouette.
b:prop("Int_HayBale",57,35,2,1)
b:prop("Int_FeedSack",55,34,1,1)
b:prop("Int_MilkCan",53,35,1,1)

return b:build()

--!strict
-- WHISPERWOOD FOREST (64x50): river with a bridge, Pell's Carpentry and
-- Rowan's Ranch (placeholders), a quiet clearing with big stumps.

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 64, 50
local b = MapBuilder.new("Forest", "Whisperwood Forest", W, H, { outdoor = true, music = "Forest", seed = 77 })

local NORTH_EXIT = { x = 30, y = 0, w = 3, h = 4 }
local EAST_EXIT = { x = W - 4, y = 10, w = 4, h = 3 }
-- River running north-south, wider at the bottom, crossed by a bridge.
for y = 4, H - 1 do
	local x = 12 + math.floor(math.sin(y / 6) * 2)
	b:fill("Ground", "Water", x, y, 4, 1)
end
b:forestBorder(4, { NORTH_EXIT, EAST_EXIT })

b:fill("Ground", "Bridge", 9, 28, 10, 3)
b:fill("Objects", nil, 9, 28, 10, 3)

-- Roads.
b:fill("Ground", "Path", 30, 0, 3, 13)
b:fill("Ground", "Path", 30, 10, W - 30, 3)
b:fill("Ground", "Path", 30, 13, 3, 16)
b:fill("Ground", "Path", 9, 28, 24, 3)

b:building("Shop", 36, 16, 8, 5, { x = 3, text = "Pell's Carpentry\n(Buildings arrive in Phase 13.)" })
b:building("Shop", 46, 30, 9, 5, { x = 4, text = "Rowan's Ranch\n(Animals arrive in Phase 14.)" })
for x = 44, 57 do
	b:set("Objects", "Fence", x, 37)
end

-- Clearing west of the river with large stumps (hardwood in Phase 7).
b:ellipse("Ground", "GrassDark", 2, 34, 10, 10)
for _, p in { { 4, 37 }, { 7, 40 } } do
	b:feature({ sprite = "Log", x = p[1], y = p[2], w = 2, h = 2, layer = "Objects", solid = { x = p[1], y = p[2], w = 2, h = 2 } })
end

local grassy = { "Grass", "GrassDark" }
for _ = 1, 60 do
	local x, y = b.rng:NextInteger(5, W - 6), b.rng:NextInteger(5, H - 6)
	if b:isFree(x, y, grassy) and b:isFree(x, y - 1, grassy) and not (x >= 34 and x <= 58 and y >= 14 and y <= 38) then
		b:tree(x, y, if b.rng:NextNumber() < 0.4 then "PineTop" else "TreeTop")
	end
end
b:scatter("Bush", 30, { x = 5, y = 5, w = W - 10, h = H - 10 }, grassy)
b:scatter("Twig", 25, { x = 5, y = 5, w = W - 10, h = H - 10 }, grassy)

b:warp(30, 0, 3, 1, "Farm", "FromForest")
b:spawn("FromFarm", 31, 2, "Down")
b:warp(W - 1, 10, 1, 3, "Town", "FromForest")
b:spawn("FromTown", W - 3, 11, "Left")
b:spawn("Default", 31, 20, "Down")

return b:build()

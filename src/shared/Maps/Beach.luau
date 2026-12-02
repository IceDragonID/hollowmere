--!strict
-- SALTMARSH BEACH & TIDEWATER DOCKS (60x36).

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 60, 36
local b = MapBuilder.new("Beach", "Saltmarsh Beach", W, H, { outdoor = true, music = "Beach", seed = 9, ground = "Sand" })

-- Grassy dune strip at the top with the road from town.
b:fill("Ground", "Grass", 0, 0, W, 6)
for x = 0, W - 1 do
	if x < 28 or x > 31 then
		b:set("Objects", "Bush", x, 0)
	end
end
b:fill("Ground", "Path", 28, 0, 4, 8)

-- Ocean: shallow then deep water across the bottom.
b:fill("Ground", "Water", 0, 24, W, 4)
b:fill("Ground", "DeepWater", 0, 28, W, H - 28)

-- Tide pools.
b:ellipse("Ground", "Water", 6, 16, 4, 3)
b:ellipse("Ground", "Water", 48, 18, 5, 3)

-- Broken pier (repaired in Phase 17) and Juniper's shop.
b:fill("Ground", "Bridge", 38, 20, 3, 9)
b:fill("Ground", "Water", 38, 26, 3, 1) -- the broken gap
b:interact(39, 25, "sign", "The pier is washed out here. (Repaired by the Town Revival.)")
b:building("Shop", 40, 9, 7, 5, { x = 3, text = "Juniper's Bait & Tackle\n(Fishing arrives in Phase 8.)" })

b:scatter("Shell", 18, { x = 2, y = 8, w = W - 4, h = 15 }, { "Sand" })

b:warp(28, 0, 4, 1, "Town", "FromBeach")
b:spawn("FromTown", 29, 2, "Down")
b:spawn("Default", 29, 10, "Down")

return b:build()

--!strict
-- SALTMARSH BEACH & TIDEWATER DOCKS (60x36): grassy dunes, Juniper's shop
-- with its crates and barrels, tide pools, a broken pier, driftwood.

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
b:fill("Ground", "Path", 28, 0, 4, 8)
for y = 1, 7 do
	for x = 1, W - 2 do
		if b:isFree(x, y, { "Grass" }) and b.rng:NextNumber() < 0.35 then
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
for x = 0, W - 1 do
	local shore = 24 + math.floor(b:noise(x, 50, 6) * 2)
	b:fill("Ground", "Water", x, shore, 1, 4)
	b:fill("Ground", "DeepWater", x, shore + 4, 1, H - shore - 4)
end
b:pond(8, 17, 3.6, 2.6) -- tide pools
b:pond(51, 18, 4.2, 2.8)
for _, p in { { 3, 17 }, { 12, 15 }, { 46, 16 }, { 56, 19 } } do
	b:set("Objects", "Rock", p[1], p[2])
end

------------------------------------------------------------------ pier + Juniper's
b:fill("Ground", "Bridge", 38, 20, 3, 10)
b:fill("Ground", "Water", 38, 27, 3, 1) -- the washed-out gap
b:interact(39, 27, "sign", "The pier is washed out here. (Repaired by the Town Revival.)")
b:building("Shop_Tackle", 40, 9, 7, 5, { x = 3, text = "Juniper's Bait & Tackle\n(Fishing arrives in Phase 8.)" })
b:light(43.5, 12.5, 2.2)
-- boardwalk from the dunes to the shop and the pier
b:fill("Ground", "Bridge", 29, 8, 2, 8)
b:fill("Ground", "Bridge", 29, 14, 15, 2)
b:fill("Ground", "Bridge", 38, 15, 3, 5)
for _, p in { { 47, 12 }, { 47, 13 }, { 48, 13 } } do
	b:set("Objects", "Crate", p[1], p[2])
end
b:set("Objects", "Barrel", 39, 13)
b:set("Objects", "Barrel", 48, 12)
b:set("Objects", "Lamp", 37, 19)
b:set("Objects", "Lamp", 41, 19)
b:prop("Bench", 24, 18, 2, 1)
b:prop("LogPile", 14, 21, 2, 1) -- driftwood

b:scatter("Shell", 22, { x = 2, y = 9, w = W - 4, h = 14 }, { "Sand" })

------------------------------------------------------------------ warps
b:warp(28, 0, 4, 1, "Town", "FromBeach")
b:spawn("FromTown", 29, 2, "Down")
-- Valley shuttle stop (fast travel, see Shuttle.luau).
b:feature({ sprite = "ShuttleStop", x = 26, y = 4, w = 1, h = 2, layer = "Objects", solid = { x = 26, y = 5, w = 1, h = 1 } })
b:interact(26, 5, "shuttle", "SHUTTLE STOP\nRing the bell and the coach comes. Where to?")
b:spawn("Shuttle", 27, 6, "Down")
b:spawn("Default", 29, 11, "Down")

-- A rigging station fronts the tackle shop; bait and rods flank the boardwalk.
b:prop("Int_RodRack",46,15,2,2)
b:prop("Int_BaitBarrel",45,17,1,1)
b:prop("Int_Workbench",48,16,3,2)
b:prop("Bench",24,6,2,1)
b:set("Objects","Lamp",25,4)
b:light(25.5,4.5,2)

for _,p in {{38,23},{41,24},{19,21}} do
	b:feature({sprite="ShoreGull",x=p[1],y=p[2],w=1,h=0.75,layer="Objects"})
end
return b:build()

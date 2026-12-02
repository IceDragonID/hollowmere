--!strict
-- HOLLOWMERE TOWN (70x50). Shops and homes show a message at the door until
-- their phase adds interiors.
--
--   plaza (cobble, 24-43 x 15-31): fountain, benches, planters, notice board
--   north row: Mayor's Hall, Hazel's Seed Shop, The Lantern Inn
--   east row: Bram's Forge, Clinic, Library & Museum
--   river (x ~55-58) with two bridges to the riverside homes
--   south-west: community garden; north-west: the old cemetery

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)
local Tiles = require(script.Parent.Parent.Tiles)

local W, H = 70, 50
local b = MapBuilder.new("Town", "Hollowmere", W, H, { outdoor = true, music = "Town", seed = 2024 })

local WEST_EXIT = { x = 0, y = 22, w = 4, h = 3 }
local SOUTH_EXIT = { x = 33, y = H - 4, w = 4, h = 4 }
local SW_EXIT = { x = 0, y = 40, w = 4, h = 3 }

------------------------------------------------------------------ river
for y = 0, H - 1 do
	local x = 55 + math.floor(math.sin(y / 7) * 1.5 + 0.5)
	b:fill("Ground", "Water", x, y, 4, 1)
end
for _, by in { 12, 27 } do -- bridges
	b:fill("Ground", "Bridge", 53, by, 8, 2)
end

------------------------------------------------------------------ roads + plaza
b:fill("Ground", "Path", 0, 22, 24, 3) -- west road from the farm
b:fill("Ground", "Path", 0, 40, 18, 3) -- south-west road to the forest
b:fill("Ground", "Path", 15, 25, 3, 18)
b:fill("Ground", "Cobble", 24, 15, 20, 17) -- plaza
b:fill("Ground", "Path", 33, 32, 4, H - 32) -- south road to the beach
b:fill("Ground", "Path", 44, 12, 9, 2) -- east lane to the north bridge
b:fill("Ground", "Path", 44, 27, 9, 2) -- east lane to the south bridge
b:fill("Ground", "Path", 61, 6, 2, 40) -- riverside lane

b:feature({ sprite = "Fountain", x = 32, y = 21, w = 4, h = 3, layer = "Objects", solid = { x = 32, y = 21, w = 4, h = 3 } })
b:interact(33, 23, "sign", "The old fountain still runs, though the coins inside are all very old.")
b:feature({ sprite = "NoticeBoard", x = 26, y = 15, w = 2, h = 2, layer = "Objects", solid = { x = 26, y = 15, w = 2, h = 2 } })
b:interact(26, 16, "noticeBoard", "NOTICE BOARD\nHelp wanted requests arrive in Phase 17.")
b:interact(27, 16, "noticeBoard", "NOTICE BOARD\nHelp wanted requests arrive in Phase 17.")
for _, p in { { 28, 26 }, { 38, 26 }, { 28, 19 }, { 38, 19 } } do
	b:prop("Bench", p[1], p[2], 2, 1)
end
for _, p in { { 25, 20 }, { 25, 26 }, { 42, 20 }, { 42, 26 }, { 31, 30 }, { 36, 30 } } do
	b:set("Objects", "Planter", p[1], p[2])
end
for _, p in { { 24, 15 }, { 43, 15 }, { 24, 31 }, { 43, 31 }, { 14, 21 }, { 32, 36 }, { 37, 36 }, { 60, 20 }, { 60, 34 } } do
	b:set("Objects", "Lamp", p[1], p[2])
end

------------------------------------------------------------------ buildings (sprite, x, y, w, h, door offset, name)
local SHOPS = {
	{ "Shop_Hall", 17, 8, 6, 5, 2, "Mayor's Hall" },
	{ "Shop_Seeds", 25, 8, 7, 5, 3, "Hazel's Seed Shop" },
	{ "Shop_Inn", 34, 8, 7, 5, 3, "The Lantern Inn" },
	{ "Shop_Forge", 45, 5, 6, 5, 2, "Bram's Forge" },
	{ "Shop_Clinic", 45, 16, 6, 5, 2, "Clinic" },
	{ "Shop_Library", 44, 31, 8, 6, 3, "Library & Museum" },
}
for _, s in SHOPS do
	local x, y, w, h, door = s[2] :: number, s[3] :: number, s[4] :: number, s[5] :: number, s[6] :: number
	b:building(s[1] :: string, x, y, w, h, { x = door, text = `{s[7]}\n(Closed until its phase is built.)` })
	b:light(x + w / 2, y + h - 1.5, 2.2) -- lit windows
	-- a short path from the door to the nearest road or plaza
	b:fill("Ground", "Path", x + door, y + h, 1, 2)
end
b:fill("Ground", "Path", 47, 10, 1, 2)
b:fill("Ground", "Path", 47, 21, 1, 6)
b:fill("Ground", "Path", 47, 37, 1, 2)
b:fill("Ground", "Path", 44, 38, 5, 1)

-- riverside homes + two more south of the plaza
local HOMES = { { 63, 8 }, { 63, 20 }, { 63, 33 }, { 40, 41 }, { 22, 34 } }
for i, pos in HOMES do
	local x, y = pos[1], pos[2]
	b:building("House" .. ((i - 1) % 3 + 1), x, y, 5, 4, { x = 2, text = "A townsperson's home. (NPCs arrive in Phase 15.)" })
	b:light(x + 2.5, y + 2.2, 1.6)
	if x >= 63 then
		b:fill("Ground", "Path", 61, y + 4, 5, 1) -- from the riverside lane to the doorstep
	end
end
b:fill("Ground", "Path", 37, 45, 6, 1)
b:fill("Ground", "Path", 24, 38, 1, 2)
b:fill("Ground", "Path", 17, 39, 8, 1)

------------------------------------------------------------------ community garden + cemetery
b:fill("Ground", "Dirt", 4, 29, 9, 7)
for x = 3, 13 do
	b:set("Objects", "Fence", x, 28)
	b:set("Objects", "Fence", x, 36)
end
for y = 29, 35 do
	b:set("Objects", "Fence", 3, y)
end
for _, p in { { 5, 30 }, { 7, 30 }, { 9, 30 }, { 11, 30 }, { 5, 34 }, { 7, 34 }, { 9, 34 }, { 11, 34 } } do
	b:set("Objects", "Planter", p[1], p[2])
end
b:set("Objects", "Sign", 13, 27)
b:interact(13, 27, "sign", "COMMUNITY GARDEN\nPlant something for everyone.")

for x = 4, 12 do
	b:set("Objects", "StoneFence", x, 6)
	b:set("Objects", "StoneFence", x, 13)
end
for y = 7, 12 do
	b:set("Objects", "StoneFence", 4, y)
	b:set("Objects", "StoneFence", 12, y)
end
b:fill("Objects", nil, 8, 13, 1, 1) -- gate
for _, p in { { 6, 8 }, { 8, 8 }, { 10, 8 }, { 6, 10 }, { 10, 10 } } do
	b:set("Objects", "Rock", p[1], p[2])
end
b:interact(8, 8, "sign", "Here rest the founders of Hollowmere.")

------------------------------------------------------------------ greenery
b:forestBorder(3, { WEST_EXIT, SOUTH_EXIT, SW_EXIT })
-- trees lining the west road and the south road
for x = 5, 21, 4 do
	if b:isFree(x, 20, { "Grass" }) then
		b:tree(x, 20, "Maple")
	end
	if b:isFree(x, 26, { "Grass" }) and x < 14 then
		b:tree(x, 26, "Oak")
	end
end
for y = 35, 46, 4 do
	if b:isFree(31, y, { "Grass" }) then
		b:tree(31, y, "Oak")
	end
end
for _, p in { { 20, 15 }, { 44, 24 }, { 52, 40 } } do
	if b:isFree(p[1], p[2], { "Grass" }) then
		b:prop("BushLarge", p[1], p[2], 2, 2)
	end
end
local PATH = Tiles.id("Ground", "Path")
for y = 3, H - 4 do
	for x = 3, W - 4 do
		if b:isFree(x, y, { "Grass" }) and b:get("Decor", x, y) == 0 and b:get("Ground", x, y) ~= PATH then
			local r = b.rng:NextNumber()
			local n = b:noise(x, y, 4)
			if n > 0.66 and r < 0.3 then
				b:set("Decor", "Flowers", x, y)
			elseif r < 0.05 then
				b:set("Decor", if r < 0.02 then "TallGrass" else "Tuft", x, y)
			end
		end
	end
end

------------------------------------------------------------------ warps
b:warp(0, 22, 1, 3, "Farm", "FromTown")
b:spawn("FromFarm", 2, 23, "Right")
b:warp(0, 40, 1, 3, "Forest", "FromTown")
b:spawn("FromForest", 2, 41, "Right")
b:warp(33, H - 1, 4, 1, "Beach", "FromTown")
b:spawn("FromBeach", 34, H - 3, "Up")
b:spawn("Default", 34, 27, "Down")

return b:build()

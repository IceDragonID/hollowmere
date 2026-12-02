--!strict
-- HOLLOWMERE TOWN (70x50). Shops and homes are placeholders whose doors show
-- a message until their phase adds interiors.

local MapBuilder = require(script.Parent.Parent.Util.MapBuilder)

local W, H = 70, 50
local b = MapBuilder.new("Town", "Hollowmere", W, H, { outdoor = true, music = "Town", seed = 2024 })

local WEST_EXIT = { x = 0, y = 22, w = 4, h = 3 }
local SOUTH_EXIT = { x = 33, y = H - 4, w = 4, h = 4 }
local SW_EXIT = { x = 0, y = 40, w = 4, h = 3 }
b:forestBorder(3, { WEST_EXIT, SOUTH_EXIT, SW_EXIT })

-- Roads: west road from the farm, square in the middle, road south to the beach.
b:fill("Ground", "Path", 0, 22, 30, 3)
b:fill("Ground", "Path", 0, 40, 20, 3)
b:fill("Ground", "Path", 17, 25, 3, 18)
b:fill("Ground", "Cobble", 26, 16, 18, 16) -- town square
b:fill("Ground", "Path", 33, 32, 4, H - 32)
b:fill("Ground", "Path", 44, 22, W - 47, 3)

-- Fountain and notice board in the square.
b:feature({ sprite = "Fountain", x = 33, y = 22, w = 4, h = 3, layer = "Objects", solid = { x = 33, y = 22, w = 4, h = 3 } })
b:interact(34, 24, "sign", "The old fountain still runs, though the coins inside are all very old.")
b:feature({ sprite = "NoticeBoard", x = 28, y = 16, w = 2, h = 2, layer = "Objects", solid = { x = 28, y = 16, w = 2, h = 2 } })
b:interact(28, 17, "noticeBoard", "NOTICE BOARD\nHelp wanted requests arrive in Phase 17.")
b:interact(29, 17, "noticeBoard", "NOTICE BOARD\nHelp wanted requests arrive in Phase 17.")

-- Buildings around the square (sprite, x, y, w, h, door offset, name).
local SHOPS = {
	{ "Shop", 27, 8, 7, 5, 3, "Hazel's Seed Shop" },
	{ "Shop", 36, 8, 7, 5, 3, "The Lantern Inn" },
	{ "Shop", 46, 9, 6, 5, 2, "Bram's Forge" },
	{ "Shop", 46, 26, 6, 5, 2, "Clinic" },
	{ "Shop", 20, 8, 6, 5, 2, "Mayor's Hall" },
	{ "Shop", 54, 9, 8, 6, 3, "Library & Museum" },
}
for _, s in SHOPS do
	local name = s[7] :: string
	b:building(s[1] :: string, s[2] :: number, s[3] :: number, s[4] :: number, s[5] :: number, {
		x = s[6] :: number,
		text = `{name}\n(Closed until its phase is built.)`,
	})
	b:light(s[2] :: number + (s[4] :: number) / 2, s[3] :: number + (s[5] :: number) - 1.5, 2.2) -- lit windows
end

-- Houses in the south-east.
for _, pos in { { 44, 34 }, { 52, 34 }, { 44, 41 }, { 52, 41 }, { 60, 34 } } do
	b:building("House", pos[1], pos[2], 5, 4, { x = 2, text = `A townsperson's home. (NPCs arrive in Phase 15.)` })
	b:set("Objects", "Lamp", pos[1] - 1, pos[2] + 4)
	b:light(pos[1] + 2.5, pos[2] + 2.2, 1.6)
end

-- Community garden plot.
b:fill("Ground", "Dirt", 6, 6, 10, 8)
b:interact(5, 6, "sign", "COMMUNITY GARDEN")
b:set("Objects", "Sign", 5, 6)
for x = 6, 15 do
	b:set("Objects", "Fence", x, 14)
end

-- Lamps around the square.
for _, p in { { 25, 15 }, { 44, 15 }, { 25, 32 }, { 44, 32 } } do
	b:set("Objects", "Lamp", p[1], p[2])
end

-- Greenery.
local grassy = { "Grass" }
b:scatter("Bush", 30, { x = 3, y = 3, w = W - 6, h = H - 6 }, grassy, function(x, y)
	return y >= 21 and y <= 25 -- keep roads open
end)
for _ = 1, 80 do
	local x, y = b.rng:NextInteger(3, W - 4), b.rng:NextInteger(3, H - 4)
	if b:isFree(x, y, grassy) then
		b:set("Decor", if b.rng:NextNumber() < 0.5 then "Flowers" else "Tuft", x, y)
	end
end

b:warp(0, 22, 1, 3, "Farm", "FromTown")
b:spawn("FromFarm", 2, 23, "Right")
b:warp(0, 40, 1, 3, "Forest", "FromTown")
b:spawn("FromForest", 2, 41, "Right")
b:warp(33, H - 1, 4, 1, "Beach", "FromTown")
b:spawn("FromBeach", 34, H - 3, "Up")
b:spawn("Default", 34, 28, "Down")

return b:build()

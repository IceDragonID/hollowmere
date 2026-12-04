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

local W, H = 70, 50
local b = MapBuilder.new("Town", "Hollowmere", W, H, { outdoor = true, music = "Town", seed = 2024 })

local WEST_EXIT = { x = 0, y = 22, w = 4, h = 3 }
local SOUTH_EXIT = { x = 33, y = H - 4, w = 4, h = 4 }
local SW_EXIT = { x = 0, y = 40, w = 4, h = 3 }

------------------------------------------------------------------ river
b:fishing("river")
-- Surveyed bank positions at the headwater, bridges and southern estuary.
local banks = {{0,47,54},{5,52,57},{10,55,60},{13,53,59},{18,52,57},
	{23,55,59},{28,53,58},{34,53,59},{39,49,55},{44,45,53},{49,42,55}}
for segment = 1, #banks - 1 do
	local a, z = banks[segment], banks[segment + 1]
	for y = a[1], z[1] do
		local t = (y-a[1])/(z[1]-a[1])
		t = t*t*(3-2*t)
		local left = math.round(a[2]+(z[2]-a[2])*t)
		local right = math.round(a[3]+(z[3]-a[3])*t)
		b:fill("Ground","Sand",left-1,y,right-left+3,1)
		b:fill("Ground","Water",left,y,right-left+1,1)
	end
end
for _, y in {12,27} do b:fill("Ground","Bridge",53,y,9,2) end

-- The west road runs straight from the crossroads to the square.
b:fill("Ground", "Path", 0, 22, 28, 3)
b:fill("Ground", "Path", 0, 40, 18, 3)
b:fill("Ground", "Path", 15, 25, 3, 18)
-- The square is one paved room, reached by a shop walk, a bridge lane,
-- and the beach road. Reserve its surrounding lawns for planted beds.
-- Hollowmere Square: a full circle of fan-laid setts (one 12x12 tile decal)
-- centred on the fountain at (34, 22.5); four paths meet its kerb.
local SQ_X, SQ_Y = 34, 22.5
b:fill("Ground", "Path", 23, 22, 11, 3) -- runs in under the plaza stone
b:fill("Ground", "Path", 33, 23, 4, H - 23)
b:fill("Ground", "Cobble", 31, 14, 5, 9) -- one paved walk from the shopfronts into the square
b:fill("Ground", "Cobble", 17, 13, 27, 2)
b:fill("Ground", "Path", 42, 12, 11, 2)
b:fill("Ground", "Path", 34, 23, 10, 2)
b:fill("Ground", "Path", 42, 27, 11, 2)
b:fill("Ground", "Path", 42, 14, 2, 25)
b:fill("Ground", "Path", 61, 6, 2, 40) -- riverside lane

b:fill("Decor", nil, SQ_X - 6, 16, 13, 13)
b:feature({ sprite = "Plaza", x = SQ_X - 6, y = SQ_Y - 6, w = 12, h = 12, layer = "Decor", sortY = 1 })
b:reserve(SQ_X - 6, 16, 13, 13)
b:feature({ sprite = "Fountain", x = SQ_X - 2.5, y = SQ_Y - 2.625, w = 5, h = 4, layer = "Objects",
	solid = { x = 32, y = 21, w = 4, h = 3 }, frameTime = 0.14, key = "fountain" })
for _, x in { 32, 33, 34, 35 } do
	b:interact(x, 23, "fountain", "The old fountain still runs, though the coins inside are all very old.")
end
b:light(SQ_X, SQ_Y, 2.6)
b:feature({ sprite = "NoticeBoard", x = 21, y = 15, w = 2, h = 2, layer = "Objects", solid = { x = 21, y = 15, w = 2, h = 2 } })
b:interact(21, 16, "noticeBoard", "NOTICE BOARD\nHelp wanted requests arrive in Phase 17.")
b:interact(22, 16, "noticeBoard", "NOTICE BOARD\nHelp wanted requests arrive in Phase 17.")
for _, p in { { 30, 25 }, { 36, 25 } } do
	b:prop("Bench", p[1], p[2], 2, 1)
end
for _, p in { { 29, 20 }, { 38, 20 } } do
	b:set("Objects", "Planter", p[1], p[2])
end
for _, p in { { 28, 17 }, { 39, 17 }, { 28, 27 }, { 39, 27 }, { 14, 21 }, { 32, 36 }, { 37, 36 }, { 60, 20 }, { 60, 34 } } do
	b:set("Objects", "Lamp", p[1], p[2])
end

------------------------------------------------------------------ buildings (sprite, x, y, w, h, door offset, name)
local SHOPS = {
	{ "Shop_Hall", 17, 8, 6, 5, 2, "Mayor's Hall" },
	{ "Shop_Seeds", 25, 8, 7, 5, 3, "Hazel's Seed Shop" },
	{ "Shop_Inn", 34, 5, 7, 5, 3, "The Lantern Inn" },
	{ "Shop_Forge", 45, 5, 6, 5, 2, "Bram's Forge" },
	{ "Shop_Clinic", 45, 16, 6, 5, 2, "Clinic" },
	{ "Shop_Library", 44, 31, 8, 6, 3, "Library & Museum" },
}
-- Shops with interiors (Phase 5): sprite -> { interior map, spawn back outside }.
local INTERIORS = {
	Shop_Seeds = { "ShopSeeds", "FromSeeds" },
	Shop_Inn = { "ShopInn", "FromInn" },
	Shop_Forge = { "ShopForge", "FromForge" },
	Shop_Clinic = { "ShopClinic", "FromClinic" },
}
for _, s in SHOPS do
	local x, y, w, h, door = s[2] :: number, s[3] :: number, s[4] :: number, s[5] :: number, s[6] :: number
	local inside = INTERIORS[s[1] :: string]
	if inside then
		b:building(s[1] :: string, x, y, w, h, { x = door, to = inside[1], spawn = "Door" })
		b:spawn(inside[2], x + door, y + h, "Down")
	else
		b:building(s[1] :: string, x, y, w, h, { x = door, text = `{s[7]}\n(Opens in a later phase.)` })
	end
	b:light(x + w / 2, y + h - 1.5, 2.2) -- lit windows
	-- a short path from the door to the nearest road or plaza
	b:fill("Ground", if y == 8 then "Cobble" else "Path", x + door, y + h, 1, 2)
end
b:fill("Ground", "Path", 47, 10, 1, 2)
b:fill("Ground", "Path", 47, 21, 1, 6)
b:fill("Ground", "Path", 47, 37, 1, 2)
b:fill("Ground", "Path", 43, 38, 6, 1)

-- riverside homes + two more south of the plaza
local HOMES = { { 63, 8 }, { 63, 20 }, { 63, 33 }, { 38, 39 }, { 22, 34 } }
for i, pos in HOMES do
	local x, y = pos[1], pos[2]
	b:building("House" .. ((i - 1) % 3 + 1), x, y, 5, 4, { x = 2, text = "A townsperson's home. (NPCs arrive in Phase 15.)" })
	b:light(x + 2.5, y + 2.2, 1.6)
	if x >= 63 then
		b:fill("Ground", "Path", 61, y + 7, 5, 1)
		b:fill("Ground", "Path", x + 2, y + 4, 1, 4)
	end
end
b:fill("Ground", "Path", 37, 43, 4, 1) -- south home: doorstep to the beach road
b:fill("Ground", "Path", 24, 38, 1, 4)
b:fill("Ground", "Path", 17, 41, 8, 1)
-- A flower bed beside each doorstep; the yards stay clear of trees.
for _, pos in HOMES do
	local x, y = pos[1], pos[2]
	b:set("Decor", "Flowers", x, y + 4)
	b:set("Decor", "Flowers", x + 4, y + 4)
	b:reserve(x - 1, y + 4, 7, 3)
end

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
	b:set("Objects", "Gravestone", p[1], p[2])
end
b:fill("Ground", "Path", 8, 9, 1, 5) -- walk from the gate to the founders' row
b:fill("Ground", "Path", 8, 14, 1, 8) -- and down to the west road
b:interact(8, 8, "sign", "Here rest the founders of Hollowmere.")

-- The seed shop trades from its own frontage. A counter, two crates
-- and the keeper share a single bay west of the unobstructed doorway.
b:fill("Ground", "Cobble", 24, 15, 7, 2)
b:set("Objects", "Crate", 24, 16)
b:set("Objects", "Crate", 26, 16)

-- The inn has one dining group beside the entry, inside the terrace.
b:fill("Ground","Cobble",34,10,8,3)
b:prop("Int_RoundTable",39,11,2,1)
b:prop("Int_Stool",38,11,1,1)
b:prop("Int_Stool",41,11,1,1)
b:fill("Ground","Cobble",45,10,6,2)
b:prop("ForgeYard",48,10,3,2)

-- Planted borders frame the square without narrowing the crossings.
for _,x in {25,41} do
 for _,y in {19,20,26} do b:set("Decor","Flowers",x,y) end
end
for _,x in {5,7,9,11} do b:fill("Decor","Flowers",x,31,1,3) end


------------------------------------------------------------------ greenery
b:forestBorder(3, { WEST_EXIT, SOUTH_EXIT, SW_EXIT })
-- trees lining the west road and the south road
for x = 5, 21, 4 do
	if b:isFree(x, 20, { "Grass" }) then
		if x ~= 9 then b:tree(x, 20, "Maple") end
	end
	if b:isFree(x, 26, { "Grass" }) and x < 14 then
		b:tree(x, 26, "Oak")
	end
end
for y = 35, 46, 4 do
	if b:isFree(29, y, { "Grass" }) then
		b:tree(29, y, "Oak")
	end
end
for _, p in { { 44, 24 }, { 52, 40 } } do
	if b:isFree(p[1], p[2], { "Grass" }) then
		b:prop("BushLarge", p[1], p[2], 2, 2)
	end
end
-- Plant in drifts along the orchard, river and residential boundaries.
for _,grove in {{17,5,6,2},{5,19,6,2},{20,29,5,3},{53,41,7,5},{6,44,7,3}} do
	for dy=-grove[4],grove[4] do
		for dx=-grove[3],grove[3] do
			local x,y=grove[1]+dx,grove[2]+dy
			if (dx/grove[3])^2+(dy/grove[4])^2<=1 and b:isFree(x,y,{"Grass"}) then
				if (x+2*y)%5==0 then b:set("Decor","Flowers",x,y) end
			end
		end
	end
end
for _,p in {{15,6},{21,6},{19,29},{22,30},{6,44},{11,45},{57,42}} do
	if b:isFree(p[1],p[2],{"Grass","GrassDark"}) then b:tree(p[1],p[2],"Maple") end
end

-- Valley shuttle stop (fast travel, see Shuttle.luau).
b:feature({ sprite = "ShuttleStop", x = 24, y = 20, w = 1, h = 2, layer = "Objects", solid = { x = 24, y = 21, w = 1, h = 1 } })
b:interact(24, 21, "shuttle", "SHUTTLE STOP\nRing the bell and the coach comes. Where to?")
b:spawn("Shuttle", 25, 22, "Right")

------------------------------------------------------------------ warps
b:warp(0, 22, 1, 3, "Crossroads", "FromTown")
b:spawn("FromFarm", 2, 23, "Right")
b:warp(0, 40, 1, 3, "Forest", "FromTown")
b:spawn("FromForest", 2, 41, "Right")
b:warp(33, H - 1, 4, 1, "Beach", "FromTown")
b:spawn("FromBeach", 34, H - 3, "Up")
b:spawn("Default", 34, 27, "Down")

return b:build()

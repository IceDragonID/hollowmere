--!strict
-- Every fish (Phase 8) and what decides which one bites: the water you cast
-- into, the season, the weather and the hour. Items.luau turns each entry
-- into a Fish item; FishingService picks a fish per cast; the client runs
-- the minigame from the fish's difficulty and behavior.
--
-- water     where it lives: ocean, river, lake, pond, swamp, mines, sky
-- seasons   1 Spring .. 4 Winter (nil = all year)
-- weather   "rain" / "sun" (nil = any)
-- time      { fromHour, toHour } on the 6..26 clock (nil = all day)
-- difficulty 1..110, behavior smooth / dart / sinker / floater / mixed
-- weight    how common it is among the fish that can bite (higher = more)
-- size      { min, max } in inches
-- minDepth  only bites this many tiles out from the bank (deep water)
-- legendary one per save, very hard

export type Fish = {
	id: string,
	name: string,
	water: { string },
	seasons: { number }?,
	weather: string?,
	time: { number }?,
	difficulty: number,
	behavior: string,
	price: number,
	weight: number,
	size: { number },
	minDepth: number?,
	legendary: boolean?,
	floor: number?, -- mines: shallowest floor it lives on (Phase 9)
	description: string,
}

local SP, SU, FA, WI = 1, 2, 3, 4

local Fish = {}

local list: { Fish } = {
	-- OCEAN (Saltmarsh Beach, Tidewater Docks)
	{ id = "SilverSardine", name = "Silver Sardine", water = { "ocean" }, seasons = { SP, FA }, time = { 6, 19 }, difficulty = 30, behavior = "dart", price = 40, weight = 10, size = { 3, 8 }, description = "Small and quick. Schools flash silver just under the waves." },
	{ id = "TidalHerring", name = "Tidal Herring", water = { "ocean" }, seasons = { SP, WI }, difficulty = 25, behavior = "dart", price = 30, weight = 10, size = { 6, 12 }, description = "Rides the tide in by the thousands." },
	{ id = "RedSnapper", name = "Red Snapper", water = { "ocean" }, seasons = { SU, FA }, weather = "rain", time = { 6, 19 }, difficulty = 40, behavior = "mixed", price = 50, weight = 8, size = { 8, 25 }, description = "A rosy fish that bites best when the sea is grey." },
	{ id = "SaltflatFlounder", name = "Saltflat Flounder", water = { "ocean" }, seasons = { SP, SU, WI }, time = { 6, 20 }, difficulty = 50, behavior = "sinker", price = 100, weight = 6, size = { 4, 17 }, description = "Lies flat on the sandy bottom with both eyes looking up." },
	{ id = "MoonEel", name = "Moon Eel", water = { "ocean" }, seasons = { SP, FA, WI }, weather = "rain", time = { 16, 26 }, difficulty = 70, behavior = "smooth", price = 85, weight = 5, size = { 12, 80 }, description = "Rises to feed on rainy nights, pale as the moon." },
	{ id = "SeaBream", name = "Sea Bream", water = { "ocean" }, seasons = { SP, SU, FA }, time = { 6, 20 }, difficulty = 35, behavior = "smooth", price = 60, weight = 8, size = { 8, 20 }, description = "Round, silver and fond of the rocks by the pier." },
	{ id = "Tuna", name = "Tuna", water = { "ocean" }, seasons = { SU, WI }, time = { 6, 19 }, difficulty = 70, behavior = "smooth", price = 100, weight = 5, size = { 12, 60 }, minDepth = 2, description = "A powerful swimmer from the open water." },
	{ id = "Octopus", name = "Octopus", water = { "ocean" }, seasons = { SU }, time = { 6, 13 }, difficulty = 95, behavior = "sinker", price = 150, weight = 2, size = { 12, 48 }, minDepth = 2, description = "Clever, shy and almost impossible to pull off a rock." },
	{ id = "Squid", name = "Squid", water = { "ocean" }, seasons = { WI }, time = { 18, 26 }, difficulty = 75, behavior = "sinker", price = 80, weight = 5, size = { 12, 48 }, description = "Comes up from the deep on cold winter nights." },
	{ id = "Halibut", name = "Halibut", water = { "ocean" }, seasons = { SP, SU, WI }, time = { 6, 11 }, difficulty = 50, behavior = "sinker", price = 80, weight = 6, size = { 10, 33 }, description = "A big flatfish that feeds in the early hours." },
	{ id = "StripedMackerel", name = "Striped Mackerel", water = { "ocean" }, seasons = { SU, FA }, difficulty = 45, behavior = "dart", price = 55, weight = 8, size = { 8, 18 }, description = "Wavy green stripes and a mean turn of speed." },
	{ id = "Bloatpuff", name = "Bloatpuff", water = { "ocean" }, seasons = { SU }, weather = "sun", time = { 12, 16 }, difficulty = 80, behavior = "floater", price = 200, weight = 3, size = { 1, 37 }, description = "Puffs up like a spiky balloon when it is caught." },
	{ id = "Driftray", name = "Driftray", water = { "ocean" }, seasons = { FA, WI }, difficulty = 60, behavior = "smooth", price = 120, weight = 4, size = { 12, 40 }, minDepth = 2, description = "Glides over the sand like a leaf on the wind." },
	{ id = "Coralfin", name = "Coralfin", water = { "ocean" }, seasons = { SU }, time = { 9, 17 }, difficulty = 55, behavior = "mixed", price = 140, weight = 3, size = { 4, 12 }, description = "Bright as a sunset and found near the warm shallows." },

	-- RIVER (Whisperwood Forest, town, Riverside farm)
	{ id = "BrookTrout", name = "Brook Trout", water = { "river" }, seasons = { SP, SU, FA }, time = { 6, 19 }, difficulty = 45, behavior = "mixed", price = 65, weight = 9, size = { 10, 25 }, description = "Speckled with red and gold, it loves clear running water." },
	{ id = "Sunfish", name = "Sunfish", water = { "river", "pond" }, seasons = { SP, SU }, weather = "sun", time = { 6, 19 }, difficulty = 30, behavior = "mixed", price = 30, weight = 10, size = { 5, 16 }, description = "A little fish with a big appetite for sunny mornings." },
	{ id = "Pike", name = "Pike", water = { "river" }, seasons = { SU, WI }, difficulty = 60, behavior = "dart", price = 100, weight = 5, size = { 15, 60 }, minDepth = 1, description = "A long, toothy hunter that waits in the weeds." },
	{ id = "SmallmouthBass", name = "Smallmouth Bass", water = { "river" }, seasons = { SP, FA }, difficulty = 28, behavior = "mixed", price = 50, weight = 10, size = { 12, 24 }, description = "Bronze-backed and always ready for a fight." },
	{ id = "RiverShad", name = "River Shad", water = { "river" }, seasons = { SP, SU, FA }, weather = "rain", time = { 9, 26 }, difficulty = 45, behavior = "smooth", price = 60, weight = 8, size = { 20, 48 }, description = "Swims upriver in spring floods to spawn." },
	{ id = "Catfish", name = "Catfish", water = { "river", "swamp" }, seasons = { SP, FA }, weather = "rain", time = { 6, 24 }, difficulty = 75, behavior = "mixed", price = 200, weight = 4, size = { 12, 72 }, minDepth = 1, description = "Long whiskers, a wide grin and no fear of the mud." },
	{ id = "Glassfin", name = "Glassfin", water = { "river" }, seasons = { SU }, time = { 6, 20 }, difficulty = 55, behavior = "dart", price = 125, weight = 4, size = { 4, 10 }, description = "So clear you can see the river through it." },
	{ id = "Walleye", name = "Walleye", water = { "river", "lake" }, seasons = { FA }, weather = "rain", time = { 12, 26 }, difficulty = 45, behavior = "smooth", price = 105, weight = 5, size = { 10, 40 }, description = "Big glassy eyes made for hunting in the dusk." },
	{ id = "Silverdace", name = "Silverdace", water = { "river" }, difficulty = 20, behavior = "dart", price = 25, weight = 12, size = { 4, 9 }, description = "A slim little river fish that is everywhere, all year." },
	{ id = "DawnTrout", name = "Dawn Trout", water = { "river" }, seasons = { SP, SU }, time = { 6, 10 }, difficulty = 50, behavior = "mixed", price = 90, weight = 5, size = { 10, 26 }, description = "Its side glows pink and gold like the first light." },
	{ id = "RiffleDarter", name = "Riffle Darter", water = { "river" }, seasons = { SU, FA }, difficulty = 40, behavior = "dart", price = 45, weight = 7, size = { 2, 5 }, description = "Hops from stone to stone in the fast shallows." },
	{ id = "Shiner", name = "Shiner", water = { "river", "pond" }, seasons = { FA, WI }, difficulty = 22, behavior = "floater", price = 20, weight = 11, size = { 2, 6 }, description = "A tiny mirror of a fish. Great bait for bigger ones." },

	-- LAKE (Cinderfall Mountain lake, Phase 9)
	{ id = "Carp", name = "Carp", water = { "lake", "pond" }, seasons = { SP, SU, FA }, difficulty = 15, behavior = "mixed", price = 30, weight = 12, size = { 15, 50 }, description = "A patient bottom-feeder that lives almost anywhere." },
	{ id = "Perch", name = "Perch", water = { "lake", "river" }, seasons = { WI }, difficulty = 35, behavior = "dart", price = 55, weight = 9, size = { 10, 25 }, description = "Stripes like reeds. Bites even under the ice." },
	{ id = "LakeBass", name = "Lake Bass", water = { "lake" }, seasons = { SP, SU, FA, WI }, time = { 6, 19 }, difficulty = 50, behavior = "mixed", price = 100, weight = 7, size = { 11, 31 }, description = "The pride of every mountain angler." },
	{ id = "Sturgeon", name = "Sturgeon", water = { "lake" }, seasons = { SU, WI }, time = { 6, 19 }, difficulty = 78, behavior = "mixed", price = 200, weight = 3, size = { 12, 61 }, minDepth = 2, description = "An armored giant older than the town itself." },
	{ id = "Duskwhisker", name = "Duskwhisker", water = { "lake" }, seasons = { FA, WI }, time = { 20, 26 }, difficulty = 65, behavior = "sinker", price = 170, weight = 3, size = { 10, 35 }, description = "Only comes out after dark, feeling its way with long whiskers." },
	{ id = "Bluecheek", name = "Bluecheek", water = { "lake", "pond" }, seasons = { SP, SU }, difficulty = 25, behavior = "smooth", price = 35, weight = 10, size = { 4, 10 }, description = "A round little fish with a blue spot on each cheek." },
	{ id = "LanternChar", name = "Lantern Char", water = { "lake" }, seasons = { WI }, time = { 16, 26 }, difficulty = 60, behavior = "smooth", price = 150, weight = 3, size = { 10, 30 }, description = "Its belly glows faintly under winter ice." },
	{ id = "GhostMinnow", name = "Ghost Minnow", water = { "lake" }, seasons = { FA }, time = { 18, 26 }, difficulty = 40, behavior = "dart", price = 70, weight = 5, size = { 2, 5 }, description = "Pale as mist. Some say they're the oldest fish in the lake." },

	-- POND (farm ponds)
	{ id = "Goldscale", name = "Goldscale", water = { "pond" }, seasons = { SP, SU }, time = { 9, 18 }, difficulty = 45, behavior = "floater", price = 110, weight = 4, size = { 6, 18 }, description = "A gleaming pond fish someone must have set free long ago." },
	{ id = "PondLoach", name = "Pond Loach", water = { "pond" }, difficulty = 30, behavior = "sinker", price = 40, weight = 8, size = { 3, 9 }, description = "Wriggles through the mud and predicts the weather, they say." },
	{ id = "Mudgill", name = "Mudgill", water = { "pond", "swamp" }, seasons = { SU, FA }, weather = "rain", difficulty = 35, behavior = "sinker", price = 45, weight = 7, size = { 6, 16 }, description = "Brown, blunt and happiest when the pond is churned up." },
	{ id = "ReedMinnow", name = "Reed Minnow", water = { "pond" }, seasons = { SP, SU, FA }, difficulty = 15, behavior = "dart", price = 15, weight = 12, size = { 1, 4 }, description = "Darts between the reeds in little flashing groups." },

	-- SWAMP (The Hollow and beyond, later phases)
	{ id = "Bogfin", name = "Bogfin", water = { "swamp" }, difficulty = 55, behavior = "mixed", price = 120, weight = 6, size = { 8, 22 }, description = "Mossy green and nearly invisible in dark water." },
	{ id = "Murkeel", name = "Murkeel", water = { "swamp" }, time = { 18, 26 }, difficulty = 80, behavior = "smooth", price = 210, weight = 3, size = { 18, 60 }, description = "Slides through the murk without a ripple." },
	{ id = "SwampGar", name = "Swamp Gar", water = { "swamp" }, seasons = { SU }, difficulty = 70, behavior = "dart", price = 180, weight = 4, size = { 20, 70 }, description = "A narrow snout full of needle teeth." },
	{ id = "Lilyback", name = "Lilyback", water = { "swamp" }, seasons = { SP, SU }, weather = "sun", difficulty = 45, behavior = "floater", price = 90, weight = 5, size = { 5, 14 }, description = "Its back is patterned like floating lily pads." },

	-- MINES (Gloamstone Mines pools, Phase 9)
	{ id = "CaveGudgeon", name = "Cave Gudgeon", water = { "mines" }, floor = 20, difficulty = 50, behavior = "dart", price = 75, weight = 8, size = { 3, 9 }, description = "Blind and pale, it lives in pools that never see the sun." },
	{ id = "IcePip", name = "Ice Pip", water = { "mines" }, floor = 60, difficulty = 60, behavior = "dart", price = 500, weight = 5, size = { 2, 6 }, description = "A shard of a fish from the frozen floors." },
	{ id = "Emberfin", name = "Emberfin", water = { "mines" }, floor = 100, difficulty = 85, behavior = "mixed", price = 700, weight = 4, size = { 6, 18 }, description = "Swims in lava-warmed water with fins like coals." },

	-- SKYREACH RUINS (end game)
	{ id = "Cloudfin", name = "Cloudfin", water = { "sky" }, difficulty = 70, behavior = "floater", price = 300, weight = 6, size = { 6, 20 }, description = "Swims through pools that hang in the clouds." },
	{ id = "Skyglider", name = "Skyglider", water = { "sky" }, time = { 10, 18 }, difficulty = 85, behavior = "dart", price = 450, weight = 4, size = { 8, 26 }, description = "Leaps clear of the water on long wing-fins." },
	{ id = "PrismTetra", name = "Prism Tetra", water = { "sky" }, time = { 18, 26 }, difficulty = 75, behavior = "mixed", price = 380, weight = 4, size = { 1, 3 }, description = "Splits the starlight into every color there is." },

	-- LEGENDARY: one each per save, very hard
	{ id = "LeviathanKoi", name = "Leviathan Koi", water = { "lake" }, seasons = { SP }, weather = "rain", difficulty = 105, behavior = "mixed", price = 1600, weight = 1, size = { 30, 40 }, minDepth = 3, legendary = true, description = "A koi as long as a canoe. Old stories say it carries the lake on its back." },
	{ id = "SunscaleMarlin", name = "Sunscale Marlin", water = { "ocean" }, seasons = { SU }, weather = "sun", time = { 10, 16 }, difficulty = 108, behavior = "dart", price = 2000, weight = 1, size = { 60, 90 }, minDepth = 3, legendary = true, description = "Its scales blaze like the noon sun. Few have ever seen it." },
	{ id = "OldGrizzle", name = "Old Grizzle", water = { "river" }, seasons = { FA }, difficulty = 100, behavior = "smooth", price = 1500, weight = 1, size = { 40, 55 }, minDepth = 2, legendary = true, description = "An ancient pike with a jaw full of broken hooks." },
	{ id = "FrostmawSturgeon", name = "Frostmaw Sturgeon", water = { "lake" }, seasons = { WI }, difficulty = 106, behavior = "sinker", price = 1800, weight = 1, size = { 50, 70 }, minDepth = 3, legendary = true, description = "Breathes frost into the water around it." },
	{ id = "GildedCavefish", name = "Gilded Cavefish", water = { "mines" }, floor = 100, difficulty = 110, behavior = "mixed", price = 2400, weight = 1, size = { 12, 20 }, legendary = true, description = "Pure gold scales, lit from within. The miners' greatest legend." },
}

local byId: { [string]: Fish } = {}
for _, f in list do
	byId[f.id] = f
end

-- Crab pot catches by water (no minigame). Weights; "trash" picks from Trash.
Fish.CrabPot = {
	ocean = { { "Crab", 10 }, { "Shrimp", 10 }, { "Lobster", 4 }, { "Cockle", 6 }, { "Mussel", 6 }, { "Oyster", 4 }, { "Clam", 6 }, { "trash", 8 } },
	fresh = { { "Crayfish", 10 }, { "Snail", 10 }, { "Periwinkle", 10 }, { "trash", 8 } },
}

-- Junk that sometimes bites instead of a fish (and fills crab pots).
Fish.Trash = { "SoggyPamphlet", "OldBoot", "TangledLine", "CrackedBottle", "Driftwood", "Seaweed", "GreenAlgae" }

-- Treasure chest loot: one roll down the list per item, 1-3 items.
Fish.Treasure = {
	{ item = "Bait", chance = 0.35, count = { 5, 12 } },
	{ item = "CopperOre", chance = 0.3, count = { 3, 8 } },
	{ item = "IronOre", chance = 0.2, count = { 2, 5 } },
	{ item = "Coal", chance = 0.2, count = { 2, 6 } },
	{ item = "GoldOre", chance = 0.1, count = { 1, 3 } },
	{ item = "FounderCoin", chance = 0.08 },
	{ item = "SeaGlass", chance = 0.1 },
	{ item = "MixedSeeds", chance = 0.25, count = { 2, 6 } },
	{ item = "Spinner", chance = 0.04 },
	{ item = "CorkBobber", chance = 0.04 },
}

Fish.TrashChance = 0.1 -- base chance a bite is junk instead of a fish
Fish.TreasureChance = 0.1 -- chance a treasure chest shows up in the minigame

function Fish.get(id: string?): Fish?
	return if id then byId[id] else nil
end

function Fish.all(): { Fish }
	return list
end

local function hour(minutes: number): number
	return minutes / 60
end

-- Can this fish bite right now?
function Fish.canBite(f: Fish, water: string, season: number, raining: boolean, minutes: number, depth: number): boolean
	if not table.find(f.water, water) then
		return false
	end
	if f.seasons and not table.find(f.seasons, season) then
		return false
	end
	if f.weather == "rain" and not raining then
		return false
	end
	if f.weather == "sun" and raining then
		return false
	end
	if f.time then
		local h = hour(minutes)
		if h < f.time[1] or h >= f.time[2] then
			return false
		end
	end
	if f.minDepth and depth < f.minDepth then
		return false
	end
	return true
end

return Fish

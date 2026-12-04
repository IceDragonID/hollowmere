--!strict
-- What grows wild (Phase 7): seasonal forage that appears each morning on the
-- outdoor maps, artifact spots and what digging them turns up, and the
-- berry-bush weeks. ForageService (server) uses this; Tiles makes one
-- Objects tile per forage item ("Forage_<item>", drawn with the item icon).

export type Entry = { item: string, weight: number, forest: boolean?, seasons: { number }? }
export type MapRule = {
	cap: number, -- most forage items on the map at once
	daily: { number }, -- { min, max } new items each morning
	spots: number, -- most artifact spots at once
	beach: boolean?, -- spawns shore forage on sand instead
	forest: boolean?, -- forest-only forage may appear here
	grounds: { string }, -- ground tiles forage may sit on
}

local Forage = {}

Forage.RainBonus = 1 -- extra forage each rainy morning
Forage.SpotChance = 0.6 -- chance per map each morning of a new artifact spot

-- Seasonal pools (1 Spring .. 4 Winter). Weight = how common.
Forage.Pools = {
	[1] = {
		{ item = "WildLeek", weight = 3 },
		{ item = "Dandelion", weight = 3 },
		{ item = "SpringOnion", weight = 2 },
		{ item = "Morel", weight = 1, forest = true },
	},
	[2] = {
		{ item = "SweetPea", weight = 3 },
		{ item = "SpiceBerry", weight = 3 },
		{ item = "WildPlum", weight = 1 },
		{ item = "Fiddlehead", weight = 2, forest = true },
	},
	[3] = {
		{ item = "Hazelnut", weight = 3 },
		{ item = "CommonMushroom", weight = 3 },
		{ item = "WildPlum", weight = 2 },
		{ item = "Chanterelle", weight = 1, forest = true },
	},
	[4] = {
		{ item = "Holly", weight = 3 },
		{ item = "Crocus", weight = 3 },
		{ item = "CrystalFruit", weight = 2 },
	},
} :: { [number]: { Entry } }

Forage.Shore = {
	{ item = "Clam", weight = 3 },
	{ item = "Cockle", weight = 3 },
	{ item = "Mussel", weight = 3 },
	{ item = "Oyster", weight = 2 },
	{ item = "Coral", weight = 2 },
	{ item = "SeaUrchin", weight = 1 },
	{ item = "RainbowShell", weight = 1, seasons = { 2 } },
	{ item = "NautilusShell", weight = 1, seasons = { 4 } },
} :: { Entry }

local GREEN = { "Grass", "GrassDark", "Dirt" }

Forage.Maps = {
	Farm = { cap = 4, daily = { 0, 2 }, spots = 1, grounds = GREEN },
	Forest = { cap = 10, daily = { 2, 4 }, spots = 2, forest = true, grounds = GREEN },
	Crossroads = { cap = 3, daily = { 0, 2 }, spots = 1, grounds = GREEN },
	Town = { cap = 3, daily = { 0, 1 }, spots = 1, grounds = GREEN },
	Beach = { cap = 7, daily = { 2, 3 }, spots = 2, beach = true, grounds = { "Sand" } },
} :: { [string]: MapRule }

-- Woodland farms are full of forage.
Forage.WoodlandFarm = { cap = 9, daily = { 2, 3 }, spots = 1, forest = true, grounds = GREEN } :: MapRule

-- Digging an artifact spot: one roll down this list (chances add up; the
-- rest of the time it's just clay). Winter roots only come up in winter.
Forage.Dig = {
	{ item = "WinterRoot", chance = 0.3, seasons = { 4 } },
	{ item = "SnowYam", chance = 0.2, seasons = { 4 } },
	{ item = "artifact", chance = 0.3 },
	{ item = "MixedSeeds", chance = 0.12, count = { 1, 3 } },
	{ item = "EldervineSeeds", chance = 0.02 },
	{ item = "Clay", chance = 1, count = { 1, 2 } },
}

-- Artifacts each map can turn up (beaches also wash up sea glass).
Forage.Artifacts = {
	default = { "Arrowhead", "FounderCoin", "ClayTablet", "BoneFlute", "ChippedAmphora", "MossIdol", "LeafFossil", "RustySpoon", "RagDoll" },
	Beach = { "SeaGlass", "SeaGlass", "FounderCoin", "ChippedAmphora", "RustySpoon" },
	Forest = { "Arrowhead", "MossIdol", "LeafFossil", "BoneFlute", "ClayTablet" },
}

-- Berry weeks: bushes fruit on these days and can be picked once a day.
Forage.Berries = {
	{ item = "Salmonberry", season = 1, from = 15, to = 18, tile = "Bush_Salmonberry" },
	{ item = "Blackberry", season = 3, from = 8, to = 11, tile = "Bush_Blackberry" },
}

-- Every item that can lie on the ground as forage (one tile each).
function Forage.allItems(): { string }
	local seen, out = {}, {}
	local function add(list: { Entry })
		for _, e in list do
			if not seen[e.item] then
				seen[e.item] = true
				table.insert(out, e.item)
			end
		end
	end
	for s = 1, 4 do
		add(Forage.Pools[s])
	end
	add(Forage.Shore)
	return out
end

function Forage.tileName(item: string): string
	return "Forage_" .. item
end

-- The forage item a tile shows, or nil.
function Forage.itemOfTile(name: string?): string?
	if name and string.sub(name, 1, 7) == "Forage_" then
		return string.sub(name, 8)
	end
	return nil
end

-- The berry week happening on a date, if any.
function Forage.berryWeek(date: { day: number, season: number }): { item: string, season: number, from: number, to: number, tile: string }?
	for _, b in Forage.Berries do
		if b.season == date.season and date.day >= b.from and date.day <= b.to then
			return b
		end
	end
	return nil
end

-- Weighted pick from a pool, keeping only entries allowed by `ok`.
function Forage.pick(rng: Random, list: { Entry }, ok: (Entry) -> boolean): string?
	local total = 0
	for _, e in list do
		if ok(e) then
			total += e.weight
		end
	end
	if total <= 0 then
		return nil
	end
	local r = rng:NextNumber() * total
	for _, e in list do
		if ok(e) then
			r -= e.weight
			if r <= 0 then
				return e.item
			end
		end
	end
	return nil
end

return Forage

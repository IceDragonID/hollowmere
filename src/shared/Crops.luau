--!strict
-- How every crop grows (Phase 4). The produce and seed items live in
-- ItemData.Crops; this table adds growth, keyed by the same crop id.
-- Adding a crop = one line here + one in ItemData.Crops + its art.
--
--   days     days from planting to the first harvest
--   regrow   days between harvests after that (nil = one harvest)
--   seasons  seasons it grows in (1 Spring .. 4 Winter)
--   yield    items per harvest (default 1)
--   extra    chance of one bonus item per harvest
--   trellis  blocks walking
--   scythe   harvested with the scythe instead of by hand
--   giant    3x3 of fully grown plants can merge into a giant crop
--   seedDrop chance per harvest to drop its own seed (sunflower)
--   where    "coldframe" / "skyreach": can't grow in open soil yet
--   wild     wild seeds (Phase 7): ripens into a random forage item of
--            that season (Forage.Pools) instead of its own produce
--
-- Art: Crop_<id>_0 (seed) .. Crop_<id>_4 (ready); stage 3 is shown while a
-- regrowing plant waits for its next harvest.

export type Crop = {
	id: string,
	days: number,
	regrow: number?,
	seasons: { number },
	yield: number?,
	extra: number?,
	trellis: boolean?,
	scythe: boolean?,
	giant: boolean?,
	seedDrop: number?,
	where: string?,
	wild: number?,
}

local SPRING, SUMMER, FALL, WINTER = 1, 2, 3, 4

local list: { Crop } = {
	-- Spring
	{ id = "Turnip", days = 4, seasons = { SPRING } },
	{ id = "Radish", days = 6, seasons = { SPRING } },
	{ id = "Strawberry", days = 8, regrow = 3, seasons = { SPRING } },
	{ id = "Cauliflower", days = 12, seasons = { SPRING }, giant = true },
	{ id = "Potato", days = 6, seasons = { SPRING }, extra = 0.2 },
	{ id = "GreenBean", days = 10, regrow = 3, seasons = { SPRING }, trellis = true },
	{ id = "Kale", days = 6, seasons = { SPRING } },
	{ id = "Garlic", days = 4, seasons = { SPRING } },
	{ id = "Tulip", days = 6, seasons = { SPRING } },
	{ id = "BlueIris", days = 7, seasons = { SPRING } },
	{ id = "Rhubarb", days = 13, seasons = { SPRING } },
	{ id = "Sweetleaf", days = 10, regrow = 1, seasons = { SPRING, SUMMER, FALL } },
	-- Summer
	{ id = "Tomato", days = 10, regrow = 4, seasons = { SUMMER } },
	{ id = "Melon", days = 12, seasons = { SUMMER }, giant = true },
	{ id = "Corn", days = 13, regrow = 4, seasons = { SUMMER, FALL } },
	{ id = "Blueberry", days = 13, regrow = 4, seasons = { SUMMER }, yield = 3 },
	{ id = "HotPepper", days = 5, regrow = 3, seasons = { SUMMER } },
	{ id = "Wheat", days = 4, seasons = { SUMMER, FALL }, scythe = true },
	{ id = "Radicchio", days = 6, seasons = { SUMMER } },
	{ id = "Sunflower", days = 8, seasons = { SUMMER, FALL }, seedDrop = 0.5 },
	{ id = "Hops", days = 11, regrow = 1, seasons = { SUMMER }, trellis = true },
	{ id = "SummerPoppy", days = 7, seasons = { SUMMER } },
	{ id = "Sunburst", days = 13, seasons = { SUMMER } },
	-- Fall
	{ id = "Pumpkin", days = 13, seasons = { FALL }, giant = true },
	{ id = "Sunroot", days = 7, seasons = { FALL } },
	{ id = "Eggplant", days = 5, regrow = 5, seasons = { FALL } },
	{ id = "Cranberry", days = 7, regrow = 5, seasons = { FALL }, yield = 2 },
	{ id = "BokChoy", days = 4, seasons = { FALL } },
	{ id = "Yam", days = 10, seasons = { FALL } },
	{ id = "Beet", days = 6, seasons = { FALL } },
	{ id = "Grape", days = 10, regrow = 3, seasons = { FALL }, trellis = true },
	{ id = "Artichoke", days = 8, seasons = { FALL } },
	{ id = "FairyBloom", days = 12, seasons = { FALL } },
	{ id = "Amaranth", days = 7, seasons = { FALL }, scythe = true },
	-- Winter
	{ id = "Frostberry", days = 9, regrow = 3, seasons = { WINTER } },
	{ id = "IceLettuce", days = 7, seasons = { WINTER }, where = "coldframe" },
	-- Special
	{ id = "Moonpetal", days = 28, regrow = 7, seasons = { SPRING, SUMMER, FALL, WINTER }, where = "skyreach" },
	{ id = "CoffeeBean", days = 10, regrow = 2, seasons = { SPRING, SUMMER }, yield = 4 },
	{ id = "Eldervine", days = 28, regrow = 7, seasons = { SPRING, SUMMER, FALL } },
	-- Wild seeds (Phase 7)
	{ id = "WildSpring", days = 7, seasons = { SPRING }, wild = SPRING },
	{ id = "WildSummer", days = 7, seasons = { SUMMER }, wild = SUMMER },
	{ id = "WildFall", days = 7, seasons = { FALL }, wild = FALL },
	{ id = "WildWinter", days = 7, seasons = { WINTER }, wild = WINTER },
}

local Crops = {}

Crops.Stages = 5 -- art stages 0..4
Crops.ReadyStage = 4
Crops.WaitStage = 3 -- shown while regrowing

local byId: { [string]: Crop } = {}
for _, c in list do
	byId[c.id] = c
end

function Crops.get(id: string): Crop?
	return byId[id]
end

function Crops.all(): { Crop }
	return list
end

function Crops.inSeason(c: Crop, season: number): boolean
	return table.find(c.seasons, season) ~= nil
end

-- Growth stage (0..4) for a plant that has grown `age` days.
function Crops.stage(c: Crop, age: number, harvested: boolean?): number
	if harvested then
		return if age >= (c.regrow or 0) then Crops.ReadyStage else Crops.WaitStage
	end
	if age >= c.days then
		return Crops.ReadyStage
	end
	if age <= 0 then
		return 0
	end
	return math.clamp(1 + math.floor(age * 3 / c.days), 1, 3)
end

-- Objects tile name for a crop at a stage.
function Crops.tileName(id: string, stage: number): string
	return `Crop_{id}_{stage}`
end

-- Crops a Mixed Seeds packet can grow in a season: ordinary shop seeds,
-- never the rare traders' crops.
local RARE = { Rhubarb = true, Sunburst = true, Beet = true, Sweetleaf = true, CoffeeBean = true, Eldervine = true, Moonpetal = true }

function Crops.mixedPool(season: number): { string }
	local pool = {}
	for _, c in list do
		if Crops.inSeason(c, season) and not c.where and not c.wild and not RARE[c.id] then
			table.insert(pool, c.id)
		end
	end
	return pool
end

return Crops

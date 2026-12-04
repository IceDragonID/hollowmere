--!strict
-- Every shop (Phase 5): where it is, when it's open, what it sells and what
-- it buys at full price. Adding a shop or stock line = editing this table.
--
--   map       interior map id; its counter has a "shop" interactable
--   open/close  minutes from midnight (9 AM = 540); close 1440 = midnight
--   closed    weekdays the shop stays shut (1 Mon .. 7 Sun)
--   buys      item categories bought at full price; anything else sells for
--             SellOtherRate of its value. A shop with buys = false buys nothing.
--   stock     { item, price } lines; seasonal = list of seasons it's sold in.
--             Seed lines can be generated from crop data (seasonalSeeds).
--   extras    special services: "backpack", "toolUpgrade"

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Line = { item: string, price: number, seasons: { number }? }
export type Shop = {
	id: string,
	name: string,
	keeper: string,
	map: string,
	open: number,
	close: number,
	closed: { number },
	buys: { string } | false,
	stock: { Line },
	seasonalSeeds: boolean?,
	extras: { string }?,
}

local Shops = {}

Shops.SellOtherRate = 0.5
Shops.Backpack = { item = "LargePack", price = 2000, capacity = 36 }
-- Tool upgrades at the forge: price and bars per target tier (2 Copper .. 5 Starfall).
Shops.ToolUpgrade = {
	days = 2,
	kinds = { "Hoe", "WateringCan", "Axe", "Pickaxe", "Pan" },
	tiers = {
		[2] = { price = 2000, bar = "CopperBar", bars = 5 },
		[3] = { price = 5000, bar = "IronBar", bars = 5 },
		[4] = { price = 10000, bar = "GoldBar", bars = 5 },
		[5] = { price = 25000, bar = "StarfallBar", bars = 5 },
	},
}

local list: { Shop } = {
	{
		id = "Seeds", name = "Hazel's Seed Shop", keeper = "Hazel", map = "ShopSeeds",
		open = 540, close = 1020, closed = { 3 },
		buys = { "Vegetable", "Fruit", "Flower", "Forage", "Seed" },
		seasonalSeeds = true,
		stock = {
			{ item = "BasicFertilizer", price = 100 },
			{ item = "QualityFertilizer", price = 150 },
			{ item = "SpeedGro", price = 100 },
			{ item = "MoistureMulch", price = 80 },
			{ item = "Scarecrow", price = 500 },
			{ item = "SpringWildSeeds", price = 35, seasons = { 1 } },
			{ item = "SummerWildSeeds", price = 55, seasons = { 2 } },
			{ item = "FallWildSeeds", price = 45, seasons = { 3 } },
			{ item = "WinterWildSeeds", price = 60, seasons = { 4 } },
			{ item = "CherrySapling", price = 3400 },
			{ item = "ApricotSapling", price = 2000 },
			{ item = "PeachSapling", price = 6000 },
			{ item = "OrangeSapling", price = 4000 },
			{ item = "FigSapling", price = 5000 },
			{ item = "AppleSapling", price = 4000 },
			{ item = "PomegranateSapling", price = 6000 },
			{ item = "PlumSapling", price = 3000 },
		},
		extras = { "backpack" },
	},
	{
		id = "Forge", name = "Bram's Forge", keeper = "Bram", map = "ShopForge",
		open = 540, close = 960, closed = {},
		buys = { "Resource" },
		stock = {
			{ item = "CopperOre", price = 75 },
			{ item = "IronOre", price = 150 },
			{ item = "GoldOre", price = 400 },
			{ item = "Coal", price = 150 },
		},
		extras = { "toolUpgrade" },
	},
	{
		id = "Carpentry", name = "Pell's Carpentry", keeper = "Pell", map = "ShopCarpentry",
		open = 540, close = 1020, closed = { 2 },
		buys = { "Resource" },
		stock = {
			{ item = "Wood", price = 10 },
			{ item = "Stone", price = 20 },
			{ item = "Chest", price = 300 },
			{ item = "Tapper", price = 500 },
		},
	},
	{
		id = "Ranch", name = "Rowan's Ranch", keeper = "Rowan", map = "ShopRanch",
		open = 540, close = 960, closed = {},
		buys = { "Animal" },
		stock = {
			{ item = "MilkPail", price = 1000 },
			{ item = "Shears", price = 1000 },
		},
	},
	{
		id = "Tackle", name = "Juniper's Bait & Tackle", keeper = "Juniper", map = "ShopTackle",
		open = 540, close = 1020, closed = {},
		buys = { "Fish", "Bait", "Tackle", "Fishing" },
		stock = {
			{ item = "BambooRod", price = 500 },
			{ item = "FiberglassRod", price = 1800 },
			{ item = "StarfallRod", price = 7500 },
			{ item = "Bait", price = 5 },
			{ item = "WildBait", price = 30 },
			{ item = "GlimmerBait", price = 50 },
			{ item = "CrabPot", price = 1500 },
			{ item = "Spinner", price = 500 },
			{ item = "LeadBobber", price = 200 },
			{ item = "TrapBobber", price = 500 },
			{ item = "CorkBobber", price = 750 },
			{ item = "BarbedHook", price = 1000 },
			{ item = "CuriosityLure", price = 2500 },
			{ item = "Pan", price = 750 },
		},
	},
	{
		id = "Inn", name = "The Lantern Inn", keeper = "Bea", map = "ShopInn",
		open = 720, close = 1440, closed = {},
		buys = false,
		stock = {
			{ item = "Coffee", price = 300 },
			{ item = "Bread", price = 120 },
			{ item = "GardenSalad", price = 220 },
		},
	},
	{
		id = "Clinic", name = "Clinic", keeper = "Dr. Iqbal", map = "ShopClinic",
		open = 540, close = 900, closed = { 3 },
		buys = false,
		stock = {
			{ item = "EnergyTonic", price = 1000 },
			{ item = "Medicine", price = 500 },
		},
	},
}

local byId: { [string]: Shop } = {}
local byMap: { [string]: Shop } = {}
for _, s in list do
	byId[s.id] = s
	byMap[s.map] = s
end

function Shops.get(id: string): Shop?
	return byId[id]
end

function Shops.forMap(mapId: string): Shop?
	return byMap[mapId]
end

function Shops.all(): { Shop }
	return list
end

-- Is the shop open at this time and weekday?
function Shops.isOpen(s: Shop, minutes: number, weekday: number): boolean
	if table.find(s.closed, weekday) then
		return false
	end
	return minutes >= s.open and minutes < s.close
end

local function clock(m: number): string
	local h = (m // 60) % 24
	local suffix = if h < 12 then "AM" else "PM"
	local h12 = if h % 12 == 0 then 12 else h % 12
	return `{h12} {suffix}`
end

-- "Open 9 AM – 5 PM, closed Wed"
function Shops.hoursText(s: Shop): string
	local days = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
	local text = `Open {clock(s.open)} – {if s.close >= 1440 then "midnight" else clock(s.close)}`
	if #s.closed > 0 then
		local names = {}
		for _, d in s.closed do
			table.insert(names, days[d])
		end
		text ..= ", closed " .. table.concat(names, ", ")
	end
	return text
end

-- The shop's stock for a season (seed lines included).
function Shops.stockFor(s: Shop, season: number): { Line }
	local out = {}
	if s.seasonalSeeds then
		local Crops = require(ReplicatedStorage.Crops)
		local Items = require(ReplicatedStorage.Items)
		for _, c in Crops.all() do
			local seed = Items.get(c.id .. "Seeds")
			if seed and seed.buyPrice and Crops.inSeason(c, season) and not c.where then
				table.insert(out, { item = seed.id, price = seed.buyPrice })
			end
		end
	end
	for _, line in s.stock do
		if not line.seasons or table.find(line.seasons, season) then
			table.insert(out, line)
		end
	end
	return out
end

-- What a shop pays for one item of a given quality.
function Shops.sellPrice(s: Shop, item: { category: string, price: number }, quality: number): number
	local Items = require(ReplicatedStorage.Items)
	local base = math.floor(item.price * (Items.QualityMultiplier[quality] or 1))
	if s.buys and table.find(s.buys, item.category) then
		return base
	end
	return math.floor(base * Shops.SellOtherRate)
end

return Shops

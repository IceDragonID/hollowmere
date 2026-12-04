--!strict
-- Item database. Every item has an id (stable, used in saves), display name,
-- category, base sell price, sprite ("Item_<id>"), max stack and optional
-- edible / tool / equip / place data. Data lives in ReplicatedStorage.ItemData;
-- adding an item = adding a line there (and rebuilding art for its icon).
--
--   Items.get("Turnip")              -> Item (or nil)
--   Items.sellPrice(item, quality)   -> price with quality bonus
--   Items.all()                      -> every item, sorted by id

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SpritesModule = require(script.Parent.Sprites)

export type Item = {
	id: string,
	name: string,
	category: string,
	price: number, -- base sell price (normal quality)
	buyPrice: number?, -- shop price when sold (seeds); Phase 5 shops use it
	description: string,
	sprite: string,
	stack: number,
	quality: boolean, -- can have Silver/Gold/Iridescent quality
	edible: { energy: number, health: number }?,
	tool: { kind: string, tier: number }?,
	equip: { slot: string, defense: number? }?,
	place: string?, -- Objects tile placed in the world
	crop: string?, -- for seeds: the crop id they grow (Phase 4)
	fertilizer: boolean?, -- worked into tilled soil (Config.Farming.Fertilizers)
	tapper: boolean?, -- attaches to a grown wild tree (Phase 7)
	bait: { bite: number, rare: number?, double: number? }?, -- fishing bait (Phase 8)
	tackle: { kind: string, uses: number }?, -- Starfall Rod tackle (Phase 8)
	crabPot: boolean?, -- placed in water by the bank (Phase 8)
	fish: boolean?, -- a fish from Fish.luau
}

local Items = {}

Items.QualityNames = { [0] = "Normal", "Silver", "Gold", "Iridescent" }
Items.QualityMultiplier = { [0] = 1, 1.25, 1.5, 2 }
Items.EquipSlots = { "Hat", "Shirt", "Pants", "Boots", "Ring", "Ring" }
Items.DefaultStack = 999

-- Placeholder colors per category (used until an item has sheet art).
local CATEGORY_COLORS: { [string]: Color3 } = {
	Tool = Color3.fromRGB(140, 140, 150),
	Cooking = Color3.fromRGB(210, 150, 90),
	Seed = Color3.fromRGB(190, 160, 110),
	Vegetable = Color3.fromRGB(110, 180, 80),
	Fruit = Color3.fromRGB(220, 90, 90),
	Flower = Color3.fromRGB(230, 130, 190),
	Forage = Color3.fromRGB(150, 190, 90),
	Resource = Color3.fromRGB(160, 120, 80),
	Hat = Color3.fromRGB(220, 190, 110),
	Shirt = Color3.fromRGB(70, 140, 160),
	Pants = Color3.fromRGB(80, 90, 140),
	Boots = Color3.fromRGB(120, 80, 50),
	Ring = Color3.fromRGB(240, 210, 80),
	Placeable = Color3.fromRGB(170, 110, 60),
	Fertilizer = Color3.fromRGB(140, 110, 80),
	Artisan = Color3.fromRGB(200, 140, 60),
	Artifact = Color3.fromRGB(170, 150, 120),
	Fish = Color3.fromRGB(90, 150, 200),
	Bait = Color3.fromRGB(150, 110, 90),
	Tackle = Color3.fromRGB(120, 140, 170),
	Fishing = Color3.fromRGB(100, 140, 130),
	Trash = Color3.fromRGB(120, 120, 110),
}

local byId: { [string]: Item } = {}
local list: { Item } = {}

local function add(raw: { [string]: any })
	assert(not byId[raw.id], `Duplicate item id {raw.id}`)
	local edible = nil
	if raw.edible then
		edible = { energy = raw.edible[1], health = raw.edible[2] }
	end
	local item: Item = {
		id = raw.id,
		name = raw.name,
		category = raw.category,
		price = raw.price,
		buyPrice = raw.buyPrice,
		description = raw.description,
		sprite = "Item_" .. raw.id,
		stack = raw.stack or Items.DefaultStack,
		quality = raw.quality == true,
		edible = edible,
		tool = raw.tool,
		equip = raw.equip,
		place = raw.place,
		crop = raw.crop,
		fertilizer = raw.fertilizer,
		tapper = raw.tapper,
		bait = raw.bait,
		tackle = raw.tackle,
		crabPot = raw.crabPot,
		fish = raw.fish,
	}
	byId[item.id] = item
	table.insert(list, item)
end

-- Produce from ItemData.Crops: edible by default (energy scales with value),
-- and each gets a matching seed item "<id>Seeds" unless noSeed.
for _, c in require(ReplicatedStorage.ItemData.Crops) :: any do
	local edible = nil
	if not c.inedible then
		local energy = math.clamp(math.floor(c.price / 2.5) + 10, 10, 150)
		edible = { energy, math.floor(energy * 0.45) }
	end
	add({
		id = c.id,
		name = c.name,
		category = c.category,
		price = c.price,
		description = c.description,
		quality = c.quality,
		edible = edible,
	})
	if not c.noSeed then
		add({
			id = c.id .. "Seeds",
			name = c.seedName or (c.name .. " Seeds"),
			category = "Seed",
			price = math.max(1, math.floor(c.seedPrice / 2)),
			buyPrice = if c.seedPrice > 0 then c.seedPrice else nil,
			description = `Plant these to grow {c.name}.`,
			crop = c.id,
		})
	end
end
for _, e in require(ReplicatedStorage.ItemData.Basics) :: any do
	add(e)
end
for _, e in require(ReplicatedStorage.ItemData.Fishing) :: any do
	add(e)
end
-- Fish (Phase 8): one item per fish in Fish.luau. Edible, with quality.
for _, f in (require(ReplicatedStorage.Fish) :: any).all() do
	add({
		id = f.id,
		name = f.name,
		category = "Fish",
		price = f.price,
		description = f.description,
		quality = true,
		edible = if f.legendary then nil else { math.clamp(math.floor(f.price / 3) + 8, 10, 90), math.clamp(math.floor(f.price / 7) + 4, 5, 40) },
		fish = true,
		stack = if f.legendary then 1 else nil,
	})
end
table.sort(list, function(a, b)
	return a.id < b.id
end)

-- Register placeholder sprites for items without sheet art: a category
-- colored box labeled with the item's initials.
for _, item in list do
	if not SpritesModule.Sprites[item.sprite] then
		local initials = item.name:gsub("[^%u]", "")
		local label = if #initials >= 2 then initials:sub(1, 2) else item.name:sub(1, 2)
		SpritesModule.Sprites[item.sprite] = { color = CATEGORY_COLORS[item.category] or Color3.fromRGB(180, 180, 180), label = label }
	end
end

function Items.get(id: string?): Item?
	if not id then
		return nil
	end
	return byId[id]
end

function Items.all(): { Item }
	return list
end

function Items.sellPrice(item: Item, quality: number?): number
	local q = if item.quality then (quality or 0) else 0
	return math.floor(item.price * (Items.QualityMultiplier[q] or 1))
end

-- Edible values scale with quality like prices do (40% per tier).
function Items.edibleValues(item: Item, quality: number?): (number, number)
	local e = item.edible
	if not e then
		return 0, 0
	end
	local mult = 1 + 0.4 * (if item.quality then (quality or 0) else 0)
	return math.floor(e.energy * mult), math.floor(e.health * mult)
end

return Items

--!strict
-- Every kind of tree (Phase 7): wild trees grown from seeds and fruit trees
-- grown from saplings. TreeService (server) owns tree state; this table says
-- how each kind looks, grows and what it drops.
--
-- Growth stages (planted trees):
--   0 seed in the ground, 1 sprout, 2 sapling, 3 young tree, 4 mature.
--   Wild trees climb one stage on a night with `grow` chance (not in winter).
--   Fruit trees climb one stage every 7 days and are mature at 28.
--
-- Art: canopy feature sprite (3 tiles wide, `h` tiles tall, sitting on the
-- trunk tile); growth tiles Tree_<family>_<stage> for stages 0..3; fruit
-- trees add FruitTop_<kind>_<n> canopies carrying n = 1..3 fruit.

export type Kind = {
	id: string,
	family: string, -- art family for the growth stages
	canopy: string,
	h: number, -- canopy height in tiles
	seed: string?, -- item dropped when shaken/chopped and planted to grow it
	sapling: string?, -- fruit trees: the sapling item
	fruit: string?, -- fruit trees: produce item
	season: number?, -- fruit trees: season they bear fruit (1..4)
	grow: number?, -- wild trees: nightly chance to grow a stage
	health: number, -- axe damage to fell it
	wood: { number }, -- { min, max } Wood when felled
	hardwood: { number }?,
	sap: { number }?,
	seedChance: number?, -- chance a felled / shaken tree drops its seed
	tap: { item: string, days: number, count: number? }?,
}

local Trees = {}

Trees.MatureStage = 4
Trees.FruitDaysPerStage = 7
Trees.FruitMax = 3
Trees.StumpHealth = 5
Trees.ShakeSeedChance = 0.35

local SPRING, SUMMER, FALL = 1, 2, 3

local list: { Kind } = {
	-- Wild trees
	{ id = "Oak", family = "Oak", canopy = "TreeTop", h = 3, seed = "Acorn", grow = 0.2, health = 10,
		wood = { 12, 16 }, sap = { 3, 5 }, seedChance = 0.6, tap = { item = "OakResin", days = 7 } },
	{ id = "Maple", family = "Maple", canopy = "MapleTop", h = 3, seed = "MapleSeed", grow = 0.2, health = 10,
		wood = { 12, 16 }, sap = { 3, 5 }, seedChance = 0.6, tap = { item = "MapleSyrup", days = 9 } },
	{ id = "Pine", family = "Pine", canopy = "PineTop", h = 4, seed = "PineCone", grow = 0.2, health = 10,
		wood = { 12, 16 }, sap = { 4, 6 }, seedChance = 0.6, tap = { item = "PineTar", days = 5 } },
	{ id = "Mahogany", family = "Mahogany", canopy = "MahoganyTop", h = 3, seed = "MahoganySeed", grow = 0.15, health = 15,
		wood = { 4, 6 }, hardwood = { 6, 8 }, sap = { 2, 4 }, seedChance = 0.25, tap = { item = "Sap", days = 1, count = 5 } },
	-- Fruit trees
	{ id = "Cherry", family = "Fruit", canopy = "FruitTop_Cherry", h = 3, sapling = "CherrySapling", fruit = "Cherry", season = SPRING, health = 10, wood = { 8, 10 } },
	{ id = "Apricot", family = "Fruit", canopy = "FruitTop_Apricot", h = 3, sapling = "ApricotSapling", fruit = "Apricot", season = SPRING, health = 10, wood = { 8, 10 } },
	{ id = "Peach", family = "Fruit", canopy = "FruitTop_Peach", h = 3, sapling = "PeachSapling", fruit = "Peach", season = SUMMER, health = 10, wood = { 8, 10 } },
	{ id = "Orange", family = "Fruit", canopy = "FruitTop_Orange", h = 3, sapling = "OrangeSapling", fruit = "Orange", season = SUMMER, health = 10, wood = { 8, 10 } },
	{ id = "Fig", family = "Fruit", canopy = "FruitTop_Fig", h = 3, sapling = "FigSapling", fruit = "Fig", season = SUMMER, health = 10, wood = { 8, 10 } },
	{ id = "Apple", family = "Fruit", canopy = "FruitTop_Apple", h = 3, sapling = "AppleSapling", fruit = "Apple", season = FALL, health = 10, wood = { 8, 10 } },
	{ id = "Pomegranate", family = "Fruit", canopy = "FruitTop_Pomegranate", h = 3, sapling = "PomegranateSapling", fruit = "Pomegranate", season = FALL, health = 10, wood = { 8, 10 } },
	{ id = "Plum", family = "Fruit", canopy = "FruitTop_Plum", h = 3, sapling = "PlumSapling", fruit = "Plum", season = FALL, health = 10, wood = { 8, 10 } },
}

local byId: { [string]: Kind } = {}
local byPlantItem: { [string]: Kind } = {}
for _, k in list do
	byId[k.id] = k
	if k.seed then
		byPlantItem[k.seed] = k
	end
	if k.sapling then
		byPlantItem[k.sapling] = k
	end
end
-- Older map names for the same canopies.
byId.TreeTop = byId.Oak
byId.PineTop = byId.Pine

function Trees.get(id: string?): Kind?
	return if id then byId[id] else nil
end

function Trees.all(): { Kind }
	return list
end

-- The tree an item grows when planted (acorn -> Oak, cherry sapling -> Cherry).
function Trees.forItem(itemId: string): Kind?
	return byPlantItem[itemId]
end

function Trees.isFruit(k: Kind): boolean
	return k.fruit ~= nil
end

-- Objects tile shown for a growing tree (stage 0..3).
function Trees.stageTile(k: Kind, stage: number): string
	return `Tree_{k.family}_{math.clamp(stage, 0, 3)}`
end

-- Canopy sprite for a mature tree, with any fruit it carries.
function Trees.canopySprite(k: Kind, fruit: number?): string
	if k.fruit and fruit and fruit > 0 then
		return `{k.canopy}_{math.min(fruit, Trees.FruitMax)}`
	end
	return k.canopy
end

-- The canopy feature for a mature tree whose trunk is at (x, y).
function Trees.canopy(k: Kind, x: number, y: number, fruit: number?): { [string]: any }
	return {
		sprite = Trees.canopySprite(k, fruit),
		x = x - 1,
		y = y - k.h,
		w = 3,
		h = k.h,
		layer = "Above",
		fade = true,
		key = Trees.key(x, y),
		tree = k.id,
	}
end

function Trees.key(x: number, y: number): string
	return `tree:{x},{y}`
end

-- Families that have growth-stage art.
function Trees.families(): { string }
	return { "Oak", "Maple", "Pine", "Mahogany", "Fruit" }
end

return Trees

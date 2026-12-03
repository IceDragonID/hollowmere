--!strict
-- Tile type definitions. Maps store tiles as small integers (the index in a
-- layer's list) so tile arrays stay compact for saving later. Look up by name
-- with Tiles.id("Ground", "Grass") or by number with Tiles.def("Ground", 2).
--
-- Fields:
--   sprite  Sprites id
--   solid   blocks walking
--   water   can fish / refill watering can (Phase 4/8)
--   tillable  hoe can till it (Phase 4)

export type TileDef = {
	name: string,
	sprite: string,
	solid: boolean?,
	water: boolean?,
	tillable: boolean?,
	connect: boolean?, -- drawn as <sprite>_<mask> so runs join (fences)
}

local Layers: { [string]: { TileDef } } = {
	Ground = {
		{ name = "Grass", sprite = "Grass", tillable = true },
		{ name = "GrassDark", sprite = "GrassDark", tillable = true },
		{ name = "Dirt", sprite = "Dirt", tillable = true },
		{ name = "Path", sprite = "Path" },
		{ name = "Cobble", sprite = "Cobble" },
		{ name = "Sand", sprite = "Sand", tillable = true },
		{ name = "Water", sprite = "Water", solid = true, water = true },
		{ name = "DeepWater", sprite = "DeepWater", solid = true, water = true },
		{ name = "WoodFloor", sprite = "WoodFloor" },
		{ name = "Wall", sprite = "Wall", solid = true },
		{ name = "Bridge", sprite = "Bridge", connect = true }, -- decks join neighbours: Bridge_<mask>
		{ name = "Void", sprite = "Void", solid = true },
		{ name = "Cliff", sprite = "Cliff", solid = true },
		{ name = "WallBase", sprite = "WallBase", solid = true },
		{ name = "WallTop", sprite = "WallTop", solid = true },
	},
	Decor = {
		{ name = "Flowers", sprite = "Flowers" },
		{ name = "Tuft", sprite = "Tuft" },
		{ name = "Rug", sprite = "Rug" },
		{ name = "TallGrass", sprite = "TallGrass" },
		{ name = "Pebbles", sprite = "Pebbles" },
		{ name = "Mushrooms", sprite = "Mushrooms" },
		{ name = "SteppingStone", sprite = "SteppingStone" },
		{ name = "WallShadow", sprite = "WallShadow" },
		{ name = "DoorMat", sprite = "DoorMat" },
	},
	Objects = {
		{ name = "TreeTrunk", sprite = "TreeTrunk", solid = true },
		{ name = "Rock", sprite = "Rock", solid = true },
		{ name = "Weed", sprite = "Weed", solid = true },
		{ name = "Stump", sprite = "Stump", solid = true },
		{ name = "Twig", sprite = "Twig", solid = true },
		{ name = "Fence", sprite = "Fence", solid = true, connect = true }, -- joins neighbors: Fence_<mask>
		{ name = "Bush", sprite = "Bush", solid = true },
		{ name = "Sign", sprite = "Sign", solid = true },
		{ name = "Lamp", sprite = "Lamp", solid = true },
		{ name = "Mailbox", sprite = "Mailbox", solid = true },
		{ name = "Shell", sprite = "Shell" },
		{ name = "Hedge", sprite = "Hedge", solid = true },
		{ name = "StoneFence", sprite = "StoneFence", solid = true, connect = true }, -- joins neighbors: StoneFence_<mask>
		{ name = "Crate", sprite = "Crate", solid = true },
		{ name = "Barrel", sprite = "Barrel", solid = true },
		{ name = "Planter", sprite = "Planter", solid = true },
		{ name = "PottedPlant", sprite = "PottedPlant", solid = true },
		{ name = "FloorLamp", sprite = "FloorLamp", solid = true },
		{ name = "Chair", sprite = "Chair", solid = true },
		-- Placed by players (ObjectService). Chest colors are separate tiles.
		{ name = "Chest", sprite = "Chest", solid = true },
		{ name = "ChestRed", sprite = "ChestRed", solid = true },
		{ name = "ChestBlue", sprite = "ChestBlue", solid = true },
		{ name = "ChestGreen", sprite = "ChestGreen", solid = true },
		{ name = "ChestPurple", sprite = "ChestPurple", solid = true },
		{ name = "ChestGold", sprite = "ChestGold", solid = true },
		-- Map decoration added after the chests so existing tile ids stay the same.
		{ name = "Gravestone", sprite = "Gravestone", solid = true },
	},
}

local byName: { [string]: { [string]: number } } = {}
for layer, list in Layers do
	local map = {}
	for i, def in list do
		map[def.name] = i
	end
	byName[layer] = map
end

local Tiles = {}

Tiles.Layers = Layers

-- Numeric id of a tile name in a layer. Errors on typos so map bugs show early.
function Tiles.id(layer: string, name: string): number
	local id = byName[layer] and byName[layer][name]
	assert(id, `Unknown tile {layer}.{name}`)
	return id
end

-- Definition for a numeric id (0 = empty).
function Tiles.def(layer: string, id: number): TileDef?
	if id == 0 then
		return nil
	end
	return Layers[layer][id]
end

return Tiles

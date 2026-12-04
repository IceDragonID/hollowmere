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
	tilled: boolean?, -- hoed soil that seeds can be planted in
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
		{ name = "WallTop", sprite = "WallTop", solid = true, connect = true }, -- room borders join: WallTop_<mask>
		-- Farming (Phase 4): hoed soil, dry and watered.
		{ name = "Tilled", sprite = "Tilled", tilled = true },
		{ name = "TilledWet", sprite = "TilledWet", tilled = true },
		-- Shop interiors (Phase 5): back-wall styles and floors.
		{ name = "Wall_Seed", sprite = "Wall_Seed", solid = true },
		{ name = "WallBase_Seed", sprite = "WallBase_Seed", solid = true },
		{ name = "Wall_Forge", sprite = "Wall_Forge", solid = true },
		{ name = "WallBase_Forge", sprite = "WallBase_Forge", solid = true },
		{ name = "Wall_Carpentry", sprite = "Wall_Carpentry", solid = true },
		{ name = "WallBase_Carpentry", sprite = "WallBase_Carpentry", solid = true },
		{ name = "Wall_Ranch", sprite = "Wall_Ranch", solid = true },
		{ name = "WallBase_Ranch", sprite = "WallBase_Ranch", solid = true },
		{ name = "Wall_Tackle", sprite = "Wall_Tackle", solid = true },
		{ name = "WallBase_Tackle", sprite = "WallBase_Tackle", solid = true },
		{ name = "Wall_Inn", sprite = "Wall_Inn", solid = true },
		{ name = "WallBase_Inn", sprite = "WallBase_Inn", solid = true },
		{ name = "Wall_Clinic", sprite = "Wall_Clinic", solid = true },
		{ name = "WallBase_Clinic", sprite = "WallBase_Clinic", solid = true },
		{ name = "Floor_Stone", sprite = "Floor_Stone" },
		{ name = "Floor_Checker", sprite = "Floor_Checker" },
		{ name = "Floor_Straw", sprite = "Floor_Straw" },
		{ name = "Floor_Rug", sprite = "Floor_Rug" },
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
		-- Fertilizer worked into tilled soil (Phase 4).
		{ name = "Fert_Basic", sprite = "Fert_Basic" },
		{ name = "Fert_Quality", sprite = "Fert_Quality" },
		{ name = "Fert_Premium", sprite = "Fert_Premium" },
		{ name = "Fert_Speed", sprite = "Fert_Speed" },
		{ name = "Fert_Rapid", sprite = "Fert_Rapid" },
		{ name = "Fert_Mulch", sprite = "Fert_Mulch" },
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
		-- Farming placeables (Phase 4).
		{ name = "Sprinkler", sprite = "Obj_Sprinkler", solid = true },
		{ name = "QualitySprinkler", sprite = "Obj_QualitySprinkler", solid = true },
		{ name = "DeluxeSprinkler", sprite = "Obj_DeluxeSprinkler", solid = true },
		{ name = "StarfallSprinkler", sprite = "Obj_StarfallSprinkler", solid = true },
		{ name = "Scarecrow", sprite = "Obj_Scarecrow", solid = true },
		{ name = "ScarecrowPumpkin", sprite = "Obj_ScarecrowPumpkin", solid = true },
		{ name = "ScarecrowKnight", sprite = "Obj_ScarecrowKnight", solid = true },
		{ name = "ScarecrowBird", sprite = "Obj_ScarecrowBird", solid = true },
		{ name = "Crop_Withered", sprite = "Crop_Withered" },
		{ name = "Crop_WitheredTall", sprite = "Crop_WitheredTall", solid = true },
		-- Foraging and trees (Phase 7). Forage_<item> tiles are appended below.
		{ name = "ArtifactSpot", sprite = "ArtifactSpot" },
		{ name = "TreeStump", sprite = "TreeStump", solid = true },
		{ name = "Bush_Salmonberry", sprite = "Bush_Salmonberry", solid = true },
		{ name = "Bush_Blackberry", sprite = "Bush_Blackberry", solid = true },
		-- Crop_<id>_<stage> tiles are appended below from the Crops table.
	},
}

-- Growing trees: Tree_<family>_<stage> for stages 0..3. Young trees (stage
-- 2+) block walking.
do
	local Trees = require(script.Parent.Trees)
	for _, fam in Trees.families() do
		for stage = 0, 3 do
			table.insert(Layers.Objects, { name = `Tree_{fam}_{stage}`, sprite = `Tree_{fam}_{stage}`, solid = stage >= 2 })
		end
	end
	-- Species trunks (birch, cedar, fruit trees...) beside the plain TreeTrunk.
	for _, name in Trees.trunkTiles() do
		if name ~= "TreeTrunk" then
			table.insert(Layers.Objects, { name = name, sprite = name, solid = true })
		end
	end
end

-- Forage lying on the ground, drawn with the item's own icon.
do
	local Forage = require(script.Parent.Forage)
	for _, item in Forage.allItems() do
		table.insert(Layers.Objects, { name = Forage.tileName(item), sprite = "Item_" .. item })
	end
end

-- One Objects tile per crop growth stage, generated so adding a crop needs no
-- tile edits. Trellis crops block walking at every stage.
do
	local Crops = require(script.Parent.Crops)
	for _, c in Crops.all() do
		for stage = 0, Crops.Stages - 1 do
			local name = Crops.tileName(c.id, stage)
			table.insert(Layers.Objects, { name = name, sprite = name, solid = c.trellis == true })
		end
	end
end

-- Crab pots (Phase 8), sitting in the water by the bank.
table.insert(Layers.Objects, { name = "CrabPot", sprite = "CrabPot", solid = true })
table.insert(Layers.Objects, { name = "CrabPotFull", sprite = "CrabPotFull", solid = true })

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

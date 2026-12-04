--!strict
-- Trees (Phase 7): chopping, shaking, planting, growth, fruit and tappers.
--
-- Trees built into a map (MapBuilder.tree) are grown and need no record
-- until something happens to them. A record per trunk tile ("x,y") then
-- tracks it:
--   kind     Trees kind id
--   stage    0 seed .. 3 young, 4 grown
--   age      days since planting (fruit trees grow a stage every 7 days)
--   hits     axe damage today
--   stump    felled; only the stump is left
--   gone     cleared away (a forest tree comes back after `regrow` days)
--   fruit    fruit hanging on a grown fruit tree (0..3)
--   shaken   already shaken today
--   tap      { days, ready } a tapper on the trunk
-- What a record looks like in the world (trunk / stump / growth tile, canopy
-- and tapper features) is pushed to clients through FarmTiles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Trees = require(ReplicatedStorage.Trees)
local Tiles = require(ReplicatedStorage.Tiles)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local WorldState = require(script.Parent.WorldState)
local InventoryService = require(script.Parent.InventoryService)
local ObjectService = require(script.Parent.ObjectService)
local DebugService = require(script.Parent.DebugService)
local FarmTiles = require(script.Parent.FarmTiles)
local FarmService = require(script.Parent.FarmService)

export type Tree = {
	kind: string,
	stage: number,
	age: number,
	hits: number?,
	stump: boolean?,
	gone: boolean?,
	regrow: number?,
	fruit: number?,
	shaken: boolean?,
	tap: { days: number, ready: boolean }?,
}

local TreeService = {}

TreeService.trees = {} :: { [string]: { [string]: Tree } }

-- Maps whose trees may be cut down and tapped. Elsewhere (town, beach)
-- trees can only be shaken.
local WILD_MAPS = { Forest = true }
local FOREST_REGROW_DAYS = 7
local rng = Random.new()

local function key(x: number, y: number): string
	return `{x},{y}`
end

local function parse(k: string): (number, number)
	local x, y = string.match(k, "(-?%d+),(-?%d+)")
	return tonumber(x) :: number, tonumber(y) :: number
end

local function notify(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

local function fx(mapId: string, x: number, y: number, what: string)
	Remotes.get("TreeFX"):FireAllClients(mapId, x, y, what)
end

local function roll(r: { number }?): number
	return if r then rng:NextInteger(r[1], r[2]) else 0
end

local function canCut(map: TileMap.Map, mapId: string): boolean
	return map.placeable or WILD_MAPS[mapId] == true
end

-- The kind of the tree built into the map with its trunk at (x, y), if any.
local function builtIn(map: TileMap.Map, x: number, y: number): string?
	local k = Trees.key(x, y)
	for _, f in map.features do
		if f.key == k and f.tree then
			return f.tree
		end
	end
	return nil
end

function TreeService.get(mapId: string, x: number, y: number): Tree?
	local m = TreeService.trees[mapId]
	return m and m[key(x, y)]
end

-- The record for a tree at a tile, made from the map's own tree if needed.
local function ensure(map: TileMap.Map, mapId: string, x: number, y: number): Tree?
	local t = TreeService.get(mapId, x, y)
	if t then
		return t
	end
	local kind = builtIn(map, x, y)
	if not kind then
		return nil
	end
	t = { kind = kind, stage = Trees.MatureStage, age = Trees.FruitDaysPerStage * Trees.MatureStage }
	TreeService.trees[mapId] = TreeService.trees[mapId] or {}
	TreeService.trees[mapId][key(x, y)] = t
	return t
end

------------------------------------------------------------------ view

local function tapFeature(x: number, y: number, ready: boolean): { [string]: any }
	return {
		sprite = if ready then "TapperReady" else "Tapper",
		x = x,
		y = y,
		w = 1,
		h = 1,
		layer = "Objects",
		sortY = (y + 1) * 16 + 1, -- just in front of the trunk
		key = `tap:{x},{y}`,
	}
end

local function sameFeature(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	return a.sprite == b.sprite and a.x == b.x and a.y == b.y
end

local function setFeature(mapId: string, k: string, f: any)
	if not sameFeature(FarmTiles.getFeature(mapId, k), f) then
		FarmTiles.setFeature(mapId, k, f)
	end
end

local function setTile(mapId: string, x: number, y: number, name: string?)
	if FarmTiles.get(mapId, x, y, "objects") ~= name then
		FarmTiles.set(mapId, x, y, "objects", name)
	end
end

-- Shows a tree record in the world (only what changed is sent).
function TreeService.refresh(mapId: string, x: number, y: number)
	local t = TreeService.get(mapId, x, y)
	if not t then
		return
	end
	local k = Trees.get(t.kind) :: Trees.Kind
	local canopyKey = Trees.key(x, y)
	local tapKey = `tap:{x},{y}`
	if t.gone then
		setTile(mapId, x, y, nil)
		setFeature(mapId, canopyKey, false)
	elseif t.stump then
		setTile(mapId, x, y, "TreeStump")
		setFeature(mapId, canopyKey, false)
	elseif t.stage < Trees.MatureStage then
		setTile(mapId, x, y, Trees.stageTile(k, t.stage))
		setFeature(mapId, canopyKey, false)
	else
		setTile(mapId, x, y, Trees.trunkTile(k))
		setFeature(mapId, canopyKey, Trees.canopy(k, x, y, t.fruit))
	end
	local tapped = t.tap and not t.stump and not t.gone and t.stage >= Trees.MatureStage
	setFeature(mapId, tapKey, if tapped then tapFeature(x, y, (t.tap :: any).ready) else nil)
end

------------------------------------------------------------------ giving

local function give(player: Player, id: string, n: number, q: number?)
	if n > 0 then
		InventoryService.give(player, id, n, q)
	end
end

-- Fruit quality improves each year after the tree matures.
local function fruitQuality(t: Tree): number
	local years = math.floor(math.max(0, t.age - Trees.FruitDaysPerStage * Trees.MatureStage) / 112)
	return math.clamp(years, 0, 3)
end

------------------------------------------------------------------ axe

local function fell(player: Player, mapId: string, x: number, y: number, t: Tree, k: Trees.Kind)
	fx(mapId, x, y, "fall")
	give(player, "Wood", roll(k.wood))
	give(player, "Hardwood", roll(k.hardwood))
	give(player, "Sap", roll(k.sap))
	if k.seed and rng:NextNumber() < (k.seedChance or 0) then
		give(player, k.seed, rng:NextInteger(1, 2))
	end
	t.stump = true
	t.fruit = nil
	t.hits = 0
	TreeService.refresh(mapId, x, y)
end

local function clearStump(player: Player, mapId: string, x: number, y: number, t: Tree, k: Trees.Kind)
	give(player, "Wood", rng:NextInteger(4, 6))
	if k.hardwood then
		give(player, "Hardwood", 1)
	end
	t.stump = nil
	t.gone = true
	t.hits = 0
	if not (MapLoader.get(mapId) :: TileMap.Map).placeable then
		t.regrow = FOREST_REGROW_DAYS -- the forest grows back
	end
	TreeService.refresh(mapId, x, y)
end

-- Pulls up a seed or small sapling (any tool). Seeds come back.
local function uproot(player: Player, mapId: string, x: number, y: number, t: Tree, k: Trees.Kind)
	if t.stage == 0 then
		give(player, k.sapling or k.seed or "Acorn", 1)
	elseif t.stage >= 2 then
		give(player, "Wood", rng:NextInteger(1, t.stage))
	end
	t.gone = true
	TreeService.refresh(mapId, x, y)
	TreeService.trees[mapId][key(x, y)] = nil
end

local function chop(player: Player, tier: number, map: TileMap.Map, mapId: string, x: number, y: number): boolean?
	local t = ensure(map, mapId, x, y)
	if not t or t.gone then
		return nil
	end
	local k = Trees.get(t.kind) :: Trees.Kind
	if t.stage < 2 then
		uproot(player, mapId, x, y, t, k)
		return true
	end
	if not canCut(map, mapId) then
		notify(player, "That tree belongs to the town. Better leave it standing.")
		return false
	end
	if t.tap and not t.stump then
		notify(player, "Take the tapper off first. A pickaxe will pry it loose.")
		return false
	end
	local damage = 1 + tier
	t.hits = (t.hits or 0) + damage
	if t.stump then
		if t.hits >= Trees.StumpHealth then
			clearStump(player, mapId, x, y, t, k)
		end
		return true
	end
	if t.stage < Trees.MatureStage then -- a young tree comes down in a few hits
		if t.hits >= 4 then
			uproot(player, mapId, x, y, t, k)
		end
		return true
	end
	if t.hits >= k.health then
		fell(player, mapId, x, y, t, k)
	else
		fx(mapId, x, y, "chop")
	end
	return true
end

------------------------------------------------------------------ tappers

local function collectTap(player: Player, mapId: string, x: number, y: number, t: Tree, k: Trees.Kind): boolean
	local tap = t.tap
	local spec = k.tap
	if not tap or not tap.ready or not spec then
		return false
	end
	local n = spec.count or 1
	if InventoryService.room(player, spec.item, 0) < n then
		notify(player, "Your backpack is full.")
		return true
	end
	give(player, spec.item, n)
	tap.ready = false
	tap.days = spec.days
	TreeService.refresh(mapId, x, y)
	return true
end

local function removeTapper(player: Player, mapId: string, x: number, y: number, t: Tree, k: Trees.Kind): boolean
	if not t.tap then
		return false
	end
	if InventoryService.room(player, "Tapper", 0) < 1 then
		notify(player, "Your backpack is full.")
		return true
	end
	collectTap(player, mapId, x, y, t, k)
	t.tap = nil
	give(player, "Tapper", 1)
	TreeService.refresh(mapId, x, y)
	return true
end

local function placeTapper(player: Player, index: number, map: TileMap.Map, mapId: string, x: number, y: number): boolean
	local t = ensure(map, mapId, x, y)
	if not t or t.gone or t.stump or t.stage < Trees.MatureStage then
		notify(player, "A tapper goes on the trunk of a grown tree.")
		return true
	end
	local k = Trees.get(t.kind) :: Trees.Kind
	if not k.tap then
		notify(player, "Fruit trees don't give anything to a tapper.")
		return true
	end
	if not canCut(map, mapId) then
		notify(player, "That tree belongs to the town.")
		return true
	end
	if t.tap then
		notify(player, "This tree already has a tapper.")
		return true
	end
	if not InventoryService.consumeSlot(player, index, 1) then
		return true
	end
	t.tap = { days = k.tap.days, ready = false }
	TreeService.refresh(mapId, x, y)
	return true
end

------------------------------------------------------------------ shaking / fruit

local function harvestFruit(player: Player, mapId: string, x: number, y: number, t: Tree, k: Trees.Kind): boolean
	local n = t.fruit or 0
	if n <= 0 or not k.fruit then
		return false
	end
	local room = InventoryService.room(player, k.fruit, fruitQuality(t))
	if room <= 0 then
		notify(player, "Your backpack is full.")
		return true
	end
	n = math.min(n, room)
	give(player, k.fruit, n, fruitQuality(t))
	t.fruit = (t.fruit or 0) - n
	fx(mapId, x, y, "shake")
	TreeService.refresh(mapId, x, y)
	return true
end

-- Interact with a trunk: empty a full tapper, pick fruit, or shake it.
local function interact(player: Player, mapId: string, x: number, y: number): boolean
	local map = MapLoader.get(mapId)
	if not map or not Trees.isTrunk(FarmTiles.get(mapId, x, y, "objects")) then
		return false
	end
	local t = ensure(map, mapId, x, y)
	if not t then
		return false
	end
	local k = Trees.get(t.kind) :: Trees.Kind
	if collectTap(player, mapId, x, y, t, k) or harvestFruit(player, mapId, x, y, t, k) then
		return true
	end
	fx(mapId, x, y, "shake")
	if not t.shaken then
		t.shaken = true
		if k.seed and WorldState.date.season ~= 4 and rng:NextNumber() < Trees.ShakeSeedChance then
			give(player, k.seed, 1)
		end
	end
	return true
end

------------------------------------------------------------------ planting

local function isTree(name: string?): boolean
	return Trees.isTrunk(name) or name == "TreeStump" or (name ~= nil and string.sub(name, 1, 5) == "Tree_")
end

local function plantTree(player: Player, index: number, item: Items.Item, map: TileMap.Map, mapId: string, x: number, y: number): boolean
	local k = Trees.forItem(item.id)
	if not k then
		return false
	end
	if not map.placeable or not map.outdoor then
		notify(player, "Plant trees on your farm.")
		return true
	end
	if not TileMap.inBounds(map, x, y) or TileMap.get(map, "objects", x, y) ~= 0 or TileMap.isSolid(map, x, y)
		or ObjectService.get(mapId, x, y) or TileMap.warpAt(map, x, y) or TileMap.interactableAt(map, x, y) then
		notify(player, "There's no room to plant that here.")
		return true
	end
	local soil = FarmService.get(mapId, x, y)
	local g = Tiles.def("Ground", TileMap.get(map, "ground", x, y))
	if not soil and not (g and g.tillable) then
		notify(player, "Trees need soft ground.")
		return true
	end
	if soil and soil.crop then
		return true
	end
	for dy = -1, 1 do
		for dx = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				local nx, ny = x + dx, y + dy
				local name = Tiles.def("Objects", TileMap.get(map, "objects", nx, ny))
				if isTree(name and name.name) then
					notify(player, "Too close to another tree.")
					return true
				end
				if k.fruit and (name or TileMap.isSolid(map, nx, ny) or ObjectService.get(mapId, nx, ny)) then
					notify(player, "A fruit tree needs open ground on every side.")
					return true
				end
			end
		end
	end
	if not InventoryService.consumeSlot(player, index, 1) then
		return true
	end
	if soil then
		FarmService.untill(mapId, x, y)
	end
	TreeService.trees[mapId] = TreeService.trees[mapId] or {}
	TreeService.trees[mapId][key(x, y)] = { kind = k.id, stage = 0, age = 0 }
	TreeService.refresh(mapId, x, y)
	return true
end

------------------------------------------------------------------ overnight

-- Fruit trees built into the farm (orchard layout) need records to fruit.
local function adoptBuiltInFruit()
	local map = MapLoader.get("Farm")
	if not map then
		return
	end
	for _, f in map.features do
		local k = f.tree and Trees.get(f.tree)
		if k and k.fruit then
			local x, y = f.x + 1, f.y + f.h
			if Trees.isTrunk(FarmTiles.get("Farm", x, y, "objects")) then -- not felled
				ensure(map, "Farm", x, y)
			end
		end
	end
end

local function night(to: { season: number })
	adoptBuiltInFruit()
	for mapId, list in TreeService.trees do
		for kk, t in list do
			local x, y = parse(kk)
			local k = Trees.get(t.kind)
			if k then
				t.hits = 0
				t.shaken = nil
				t.age += 1
				if t.gone then
					if t.regrow then
						t.regrow -= 1
						if t.regrow <= 0 then
							t.regrow, t.gone, t.stage, t.age = nil, nil, 1, 0
						end
					end
				elseif not t.stump then
					if t.stage < Trees.MatureStage then
						if k.fruit then
							t.stage = math.min(Trees.MatureStage, t.age // Trees.FruitDaysPerStage)
						elseif to.season ~= 4 and rng:NextNumber() < (k.grow or 0.2) then
							t.stage += 1
						end
					elseif k.fruit then
						t.fruit = if to.season == k.season then math.min(Trees.FruitMax, (t.fruit or 0) + 1) else 0
					end
					if t.tap and not t.tap.ready then
						t.tap.days -= 1
						t.tap.ready = t.tap.days <= 0
					end
				end
				TreeService.refresh(mapId, x, y)
				if t.gone and not t.regrow then
					list[kk] = nil
				end
			end
		end
	end
end

------------------------------------------------------------------ hooks

local function onSwing(player: Player, kind: string, tier: number, map: TileMap.Map, mapId: string, x: number, y: number, obj: string?): boolean?
	if not isTree(obj) then
		return nil
	end
	local t = ensure(map, mapId, x, y)
	if not t then
		return nil
	end
	local k = Trees.get(t.kind) :: Trees.Kind
	if kind == "Axe" then
		return chop(player, tier, map, mapId, x, y)
	elseif kind == "Pickaxe" then
		if t.tap and not t.stump then
			return removeTapper(player, mapId, x, y, t, k)
		end
		if t.stage < 2 then
			uproot(player, mapId, x, y, t, k)
			return true
		end
	elseif kind == "Hoe" and t.stage < 2 then
		uproot(player, mapId, x, y, t, k)
		return true
	end
	return false
end

local function onUse(player: Player, index: number, item: Items.Item, map: TileMap.Map, mapId: string, x: number, y: number): boolean
	if item.tapper then
		if not Trees.isTrunk(FarmTiles.get(mapId, x, y, "objects")) then
			notify(player, "A tapper goes on the trunk of a grown tree.")
			return true
		end
		return placeTapper(player, index, map, mapId, x, y)
	end
	return plantTree(player, index, item, map, mapId, x, y)
end

------------------------------------------------------------------ saving

function TreeService.export(): { [string]: any }
	return TreeService.trees
end

function TreeService.import(data: any)
	TreeService.trees = {}
	if type(data) ~= "table" then
		return
	end
	for mapId, list in data do
		if type(list) == "table" and MapLoader.get(mapId) then
			TreeService.trees[mapId] = {}
			for kk, t in list do
				if type(t) == "table" and Trees.get(t.kind) then
					TreeService.trees[mapId][kk] = t
					local x, y = parse(kk)
					TreeService.refresh(mapId, x, y)
				end
			end
		end
	end
end

function TreeService.start()
	table.insert(FarmService.swingHooks, onSwing)
	table.insert(FarmService.harvestHooks, interact)
	table.insert(FarmService.useHooks, onUse)
	WorldState.onOvernight("Trees", function(ctx)
		night(ctx.to)
	end)
	-- Debug: grow every planted tree a stage, fill tappers, ripen fruit.
	DebugService.register("growtrees", function()
		adoptBuiltInFruit()
		for mapId, list in TreeService.trees do
			for kk, t in list do
				local k = Trees.get(t.kind)
				if k and not t.stump and not t.gone then
					if t.stage < Trees.MatureStage then
						t.stage += 1
						t.age = t.stage * Trees.FruitDaysPerStage
					elseif k.fruit then
						t.fruit = math.min(Trees.FruitMax, (t.fruit or 0) + 1)
					end
					if t.tap then
						t.tap.days, t.tap.ready = 0, true
					end
					local x, y = parse(kk)
					TreeService.refresh(mapId, x, y)
				end
			end
		end
	end)
end

return TreeService

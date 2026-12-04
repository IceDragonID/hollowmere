--!strict
-- Farming (Phase 4): soil, tools, planting, fertilizer and harvests. The
-- server owns every soil tile; tiles are shown to clients through FarmTiles.
-- Overnight growth, sprinklers, rain, crows and giant crops are in FarmGrowth.
--
-- Soil record (per map, per "x,y"):
--   base   ground tile to restore when the soil goes back to grass
--   wet    watered today
--   fert   fertilizer item id, or nil
--   crop   { id, age, harvested, dead } or nil

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Crops = require(ReplicatedStorage.Crops)
local Forage = require(ReplicatedStorage.Forage)
local Tiles = require(ReplicatedStorage.Tiles)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local InventoryService = require(script.Parent.InventoryService)
local ObjectService = require(script.Parent.ObjectService)
local WorldState = require(script.Parent.WorldState)
local FarmTiles = require(script.Parent.FarmTiles)

local F = Config.Farming

export type CropState = { id: string, age: number, harvested: boolean?, dead: boolean? }
export type Soil = { base: string, wet: boolean, fert: string?, crop: CropState? }

local FarmService = {}

FarmService.soil = {} :: { [string]: { [string]: Soil } }
FarmService.giants = {} :: { [string]: { [string]: { id: string, x: number, y: number, hits: number } } }
local hits: { [string]: number } = {} -- "map:x,y" -> tool hits on debris today
-- Set by FarmGrowth: axe hit on a giant crop at a tile, true if one was there.
FarmService.hitGiant = nil :: ((Player, string, number, number) -> boolean)?

-- Other services (trees, forage) hook in here. Each hook returns true if it
-- handled the tile, false if it refused it (stop), nil to let the next try.
export type SwingHook = (player: Player, kind: string, tier: number, map: TileMap.Map, mapId: string, x: number, y: number, obj: string?) -> boolean?
export type HarvestHook = (player: Player, mapId: string, x: number, y: number) -> boolean
export type UseHook = (player: Player, index: number, item: Items.Item, map: TileMap.Map, mapId: string, x: number, y: number) -> boolean
FarmService.swingHooks = {} :: { SwingHook }
FarmService.harvestHooks = {} :: { HarvestHook }
FarmService.useHooks = {} :: { UseHook }

local function key(x: number, y: number): string
	return `{x},{y}`
end

local function notify(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

function FarmService.get(mapId: string, x: number, y: number): Soil?
	local m = FarmService.soil[mapId]
	return m and m[key(x, y)]
end

-- Effective growing days, shortened by Speed-Gro / Rapid-Gro.
function FarmService.daysFor(soil: Soil, c: Crops.Crop): number
	local f = soil.fert and F.Fertilizers[soil.fert]
	local speed = f and f.speed or 0
	return math.max(1, math.ceil(c.days * (1 - speed)))
end

function FarmService.stageOf(soil: Soil): number
	local cs = soil.crop :: CropState
	local c = Crops.get(cs.id) :: Crops.Crop
	if cs.harvested then
		return Crops.stage(c, cs.age, true)
	end
	return Crops.stage({ id = c.id, days = FarmService.daysFor(soil, c), seasons = c.seasons }, cs.age)
end

-- Pushes a soil tile's look (ground, fertilizer, crop) to every client.
function FarmService.refresh(mapId: string, x: number, y: number)
	local soil = FarmService.get(mapId, x, y)
	if not soil then
		return
	end
	FarmTiles.set(mapId, x, y, "ground", if soil.wet then "TilledWet" else "Tilled")
	local f = soil.fert and F.Fertilizers[soil.fert]
	FarmTiles.set(mapId, x, y, "decor", f and f.tile or nil)
	local cs = soil.crop
	if not cs then
		FarmTiles.set(mapId, x, y, "objects", nil)
	elseif cs.dead then
		local c = Crops.get(cs.id)
		FarmTiles.set(mapId, x, y, "objects", if c and c.trellis then "Crop_WitheredTall" else "Crop_Withered")
	else
		FarmTiles.set(mapId, x, y, "objects", Crops.tileName(cs.id, FarmService.stageOf(soil)))
	end
end

-- Turns tilled soil back into its original ground.
function FarmService.untill(mapId: string, x: number, y: number)
	local soil = FarmService.get(mapId, x, y)
	if not soil then
		return
	end
	FarmService.soil[mapId][key(x, y)] = nil
	FarmTiles.set(mapId, x, y, "ground", soil.base)
	FarmTiles.set(mapId, x, y, "decor", nil)
	FarmTiles.set(mapId, x, y, "objects", nil)
end

------------------------------------------------------------------ targeting

local function playerMap(player: Player): (TileMap.Map?, string?)
	local st = PlayerService.get(player)
	if not st then
		return nil, nil
	end
	return MapLoader.get(st.map), st.map
end

-- Tiles a swing affects: the target, or a charged area extending away from
-- the player (3x1, 5x1, 3x3, 5x5 for charge levels 1..4).
local DIRS = { Up = { 0, -1 }, Down = { 0, 1 }, Left = { -1, 0 }, Right = { 1, 0 } }
local function area(facing: string, tx: number, ty: number, level: number): { { number } }
	if level <= 0 then
		return { { tx, ty } }
	end
	local d = DIRS[facing] or DIRS.Down
	local out = {}
	if level <= 2 then
		for i = 0, level * 2 do
			table.insert(out, { tx + d[1] * i, ty + d[2] * i })
		end
	else
		local r = level - 2 -- 1 => 3x3, 2 => 5x5
		local cx, cy = tx + d[1] * r, ty + d[2] * r
		for y = cy - r, cy + r do
			for x = cx - r, cx + r do
				table.insert(out, { x, y })
			end
		end
	end
	return out
end

local function blocked(map: TileMap.Map, mapId: string, x: number, y: number): boolean
	if not TileMap.inBounds(map, x, y) then
		return true
	end
	if map.featureSolid[TileMap.index(map, x, y)] then
		return true
	end
	if TileMap.warpAt(map, x, y) or TileMap.interactableAt(map, x, y) then
		return true
	end
	return ObjectService.get(mapId, x, y) ~= nil
end

------------------------------------------------------------------ tools

local function dropDebris(player: Player, mapId: string, x: number, y: number, name: string): boolean
	local d = F.Debris[name]
	if not d then
		return false
	end
	local k = `{mapId}:{x},{y}`
	hits[k] = (hits[k] or 0) + 1
	if hits[k] < d.hits then
		return true -- took a hit, not cleared yet
	end
	hits[k] = nil
	FarmTiles.set(mapId, x, y, "objects", nil)
	local drop = d.drop
	InventoryService.give(player, drop[1], math.random(drop[2], drop[3]))
	return true
end

local function hoe(player: Player, map: TileMap.Map, mapId: string, x: number, y: number): boolean
	if FarmService.get(mapId, x, y) or blocked(map, mapId, x, y) then
		return false
	end
	local g = Tiles.def("Ground", TileMap.get(map, "ground", x, y))
	if not g or not g.tillable or TileMap.get(map, "objects", x, y) ~= 0 then
		return false
	end
	FarmService.soil[mapId] = FarmService.soil[mapId] or {}
	FarmService.soil[mapId][key(x, y)] = { base = g.name, wet = WorldState.isRaining() and map.outdoor, fert = nil, crop = nil }
	FarmService.refresh(mapId, x, y)
	return true
end

local function water(player: Player, mapId: string, x: number, y: number): boolean
	local soil = FarmService.get(mapId, x, y)
	if not soil or soil.wet then
		return false
	end
	local left = player:GetAttribute("CanWater") :: number? or 0
	if left <= 0 then
		return false
	end
	player:SetAttribute("CanWater", left - 1)
	soil.wet = true
	FarmService.refresh(mapId, x, y)
	return true
end

-- Hand or scythe harvest of a ready crop. Returns true if something happened.
function FarmService.harvest(player: Player, mapId: string, x: number, y: number, withScythe: boolean): boolean
	local soil = FarmService.get(mapId, x, y)
	local cs = soil and soil.crop
	if not soil or not cs then
		return false
	end
	if cs.dead then
		soil.crop = nil
		FarmService.refresh(mapId, x, y)
		return true
	end
	local c = Crops.get(cs.id) :: Crops.Crop
	if FarmService.stageOf(soil) < Crops.ReadyStage then
		return false
	end
	-- Wild seeds ripen into a random forage item of their season.
	local produce = c.id
	if c.wild then
		produce = Forage.pick(Random.new(), Forage.Pools[c.wild] or {}, function()
			return true
		end) or "Dandelion"
	end
	if c.scythe and not withScythe then
		notify(player, `Use the scythe to harvest {(Items.get(c.id) :: Items.Item).name}.`)
		return false
	end
	local count = c.yield or 1
	if c.extra and math.random() < c.extra then
		count += 1
	end
	if InventoryService.room(player, produce, 0) < count then
		notify(player, "Your backpack is full.")
		return false
	end
	-- Quality: better odds with fertilizer (and farming level, Phase 10).
	local f = soil.fert and F.Fertilizers[soil.fert]
	local fq = f and f.quality or 0
	local lvl = F.FarmingLevel
	local gold = 0.2 * (lvl / 10) + 0.2 * fq * ((lvl + 2) / 12) + 0.01
	local silver = math.min(0.75, gold * 2)
	for i = 1, count do
		local r = math.random()
		local q = 0
		if i == 1 then -- bonus items are always normal quality
			if fq >= 3 and r < gold / 2 then
				q = 3
			elseif r < gold then
				q = 2
			elseif r < silver then
				q = 1
			end
		end
		InventoryService.give(player, produce, 1, q)
	end
	if c.seedDrop and math.random() < c.seedDrop then
		InventoryService.give(player, c.id .. "Seeds", 1)
	end
	if c.regrow then
		cs.harvested = true
		cs.age = 0
	else
		soil.crop = nil
	end
	FarmService.refresh(mapId, x, y)
	return true
end

-- One swing of a tool at a tile. Returns true if it did anything.
local function swing(player: Player, kind: string, tier: number, map: TileMap.Map, mapId: string, x: number, y: number): boolean
	local obj = FarmTiles.get(mapId, x, y, "objects")
	for _, hook in FarmService.swingHooks do
		local r = hook(player, kind, tier, map, mapId, x, y, obj)
		if r ~= nil then
			return r
		end
	end
	if kind == "Hoe" then
		return hoe(player, map, mapId, x, y)
	elseif kind == "WateringCan" then
		return water(player, mapId, x, y)
	elseif kind == "Scythe" then
		if obj == "Weed" then
			return dropDebris(player, mapId, x, y, "Weed")
		end
		if FarmTiles.get(mapId, x, y, "decor") == "TallGrass" then
			FarmTiles.set(mapId, x, y, "decor", nil)
			if math.random() < F.TallGrassFiberChance then
				InventoryService.give(player, "Fiber", 1)
			end
			return true
		end
		return FarmService.harvest(player, mapId, x, y, true)
	elseif kind == "Pickaxe" then
		if obj == "Rock" then
			return dropDebris(player, mapId, x, y, "Rock")
		end
		local soil = FarmService.get(mapId, x, y)
		if soil and (not soil.crop or soil.crop.dead) then
			FarmService.untill(mapId, x, y)
			return true
		end
	elseif kind == "Axe" then
		if obj == "Twig" or obj == "Stump" then
			return dropDebris(player, mapId, x, y, obj)
		end
		local soil = FarmService.get(mapId, x, y)
		if soil and soil.crop and soil.crop.dead then
			soil.crop = nil
			FarmService.refresh(mapId, x, y)
			return true
		end
		local hitGiant = FarmService.hitGiant
		if hitGiant and hitGiant(player, mapId, x, y) then
			return true
		end
	end
	return false
end

local function useTool(player: Player, item: Items.Item, tx: number, ty: number, charge: number)
	local map, mapId = playerMap(player)
	local st = PlayerService.get(player)
	if not map or not mapId or not st then
		return
	end
	local tool = item.tool :: { kind: string, tier: number }
	local kind = tool.kind
	if kind == "FishingRod" then
		return -- rods cast through FishingService
	end
	local level = math.clamp(math.floor(charge), 0, tool.tier - 1)
	if kind ~= "Hoe" and kind ~= "WateringCan" then
		level = 0 -- only the hoe and can charge
	end
	-- Refilling at water costs nothing.
	if kind == "WateringCan" then
		local g = Tiles.def("Ground", TileMap.get(map, "ground", tx, ty))
		local source = TileMap.waterSourceNear(map, tx, ty, 1)
		if (g and g.water) or source then
			player:SetAttribute("CanWater", F.CanCapacity[tool.tier] or F.CanCapacity[1])
			if source then
				Remotes.get("WaterFX"):FireAllClients(mapId, source.kind, "fill")
				notify(player, if source.kind == "well" then "You haul up a bucket and fill your watering can." else "You dip your watering can in the fountain.")
			else
				notify(player, "Watering can refilled.")
			end
			return
		end
		if (player:GetAttribute("CanWater") :: number? or 0) <= 0 then
			notify(player, "Your watering can is empty. Refill it at a well, a fountain or any water.")
			return
		end
	end
	local did = false
	for _, p in area(st.facing, tx, ty, level) do
		if swing(player, kind, tool.tier, map, mapId, p[1], p[2]) then
			did = true
		end
	end
	if did or kind ~= "Scythe" then
		PlayerStats.spendEnergy(player, (F.Energy[kind] or 2) * (level + 1))
	end
end

------------------------------------------------------------------ seeds and fertilizer

local function plant(player: Player, index: number, item: Items.Item, mapId: string, map: TileMap.Map, x: number, y: number)
	local soil = FarmService.get(mapId, x, y)
	if not soil then
		notify(player, "Till the soil with the hoe first.")
		return
	end
	if soil.crop or ObjectService.get(mapId, x, y) then
		return
	end
	local id = item.crop :: string
	local season = WorldState.date.season
	if id == "Mixed" then
		local pool = Crops.mixedPool(season)
		if #pool == 0 then
			notify(player, "Nothing in this mix grows this season.")
			return
		end
		id = pool[math.random(1, #pool)]
	end
	local c = Crops.get(id)
	if not c then
		return
	end
	if c.where == "coldframe" then
		notify(player, "This only grows in a cold frame.")
		return
	elseif c.where == "skyreach" then
		notify(player, "This seed needs the soil of the floating ruins.")
		return
	end
	if map.outdoor and not Crops.inSeason(c, season) then
		notify(player, `{Items.get(c.id).name} can't grow this season.`)
		return
	end
	if not InventoryService.consumeSlot(player, index, 1) then
		return
	end
	soil.crop = { id = c.id, age = 0 }
	FarmService.refresh(mapId, x, y)
end

local function fertilize(player: Player, index: number, item: Items.Item, mapId: string, x: number, y: number)
	local soil = FarmService.get(mapId, x, y)
	local f = F.Fertilizers[item.id]
	if not soil or not f then
		notify(player, "Work fertilizer into tilled soil.")
		return
	end
	if soil.fert then
		notify(player, "This soil already has fertilizer.")
		return
	end
	if (f.quality or f.speed) and soil.crop and (soil.crop.age > 0 or soil.crop.harvested) then
		notify(player, "Mix this in before the seed sprouts.")
		return
	end
	if not InventoryService.consumeSlot(player, index, 1) then
		return
	end
	soil.fert = item.id
	FarmService.refresh(mapId, x, y)
end

------------------------------------------------------------------ actions

local function inReach(player: Player, mapId: string, x: number, y: number): boolean
	return ObjectService.playerDistance(player, mapId, x, y) <= F.ToolReach + 0.75
end

local function onAction(player: Player, action: any, tx: any, ty: any, charge: any)
	if type(tx) ~= "number" or type(ty) ~= "number" or tx % 1 ~= 0 or ty % 1 ~= 0 then
		return
	end
	local map, mapId = playerMap(player)
	if not map or not mapId or not inReach(player, mapId, tx, ty) then
		return
	end
	if action == "harvest" then
		if FarmService.harvest(player, mapId, tx, ty, false) then
			return
		end
		for _, hook in FarmService.harvestHooks do
			if hook(player, mapId, tx, ty) then
				return
			end
		end
		return
	end
	if action ~= "use" then
		return
	end
	local stack, index = InventoryService.selected(player)
	local item = stack and Items.get(stack.id)
	if not item then
		return
	end
	if item.tool then
		useTool(player, item, tx, ty, if type(charge) == "number" then charge else 0)
	elseif item.crop then
		plant(player, index, item, mapId, map, tx, ty)
	elseif item.fertilizer then
		fertilize(player, index, item, mapId, tx, ty)
	else
		for _, hook in FarmService.useHooks do
			if hook(player, index, item, map, mapId, tx, ty) then
				return
			end
		end
	end
end

function FarmService.export(): { [string]: any }
	return { soil = FarmService.soil, giants = FarmService.giants }
end

-- Restores soil records (tiles themselves come back through FarmTiles).
function FarmService.import(data: any)
	if type(data) ~= "table" then
		return
	end
	FarmService.soil = if type(data.soil) == "table" then data.soil else {}
	FarmService.giants = if type(data.giants) == "table" then data.giants else {}
end

function FarmService.resetHits()
	table.clear(hits)
end

function FarmService.start()
	Remotes.get("FarmAction").OnServerEvent:Connect(onAction)
	local function fillCan(p: Player)
		p:SetAttribute("CanWater", F.CanCapacity[1])
	end
	Players.PlayerAdded:Connect(fillCan)
	for _, p in Players:GetPlayers() do
		fillCan(p)
	end
end

return FarmService

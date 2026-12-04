--!strict
-- Runtime changes to map tiles (tilled soil, crops, fertilizer, cleared rocks
-- and weeds) and runtime features (giant crops). The server's copy of each map
-- is updated at once; clients get changes in small batches and the full list
-- when they join, so everyone sees and collides with the same farm.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Tiles = require(ReplicatedStorage.Tiles)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)

local FarmTiles = {}

local LAYER = { ground = "Ground", decor = "Decor", objects = "Objects" }

-- mapId -> layer -> "x,y" -> tile name | false (cleared)
local overrides: { [string]: { [string]: { [string]: string | false } } } = {}
-- mapId -> key -> feature, or false: the map's own feature with that key is
-- hidden (a felled tree's canopy).
local features: { [string]: { [string]: TileMap.Feature | false } } = {}
local pending: { { any } } = {}
local flushQueued = false

local function key(x: number, y: number): string
	return `{x},{y}`
end

local function flush()
	flushQueued = false
	if #pending > 0 then
		Remotes.get("TilesChanged"):FireAllClients(pending)
		pending = {}
	end
end

-- Sets one tile. `name` false/nil clears the layer at that tile.
function FarmTiles.set(mapId: string, x: number, y: number, layer: string, name: string?)
	local map = MapLoader.get(mapId)
	if not map or not TileMap.inBounds(map, x, y) then
		return
	end
	local id = if name then Tiles.id(LAYER[layer], name) else 0
	local i = TileMap.index(map, x, y)
	if layer == "objects" then
		TileMap.setObject(map, x, y, id)
	elseif layer == "ground" then
		TileMap.setGround(map, x, y, id)
	else
		map.decor[i] = id
	end
	overrides[mapId] = overrides[mapId] or {}
	overrides[mapId][layer] = overrides[mapId][layer] or {}
	overrides[mapId][layer][key(x, y)] = name or false
	table.insert(pending, { mapId, x, y, layer, name or false })
	if not flushQueued then
		flushQueued = true
		task.defer(flush)
	end
end

-- Name of the tile on a layer, or nil if empty.
function FarmTiles.get(mapId: string, x: number, y: number, layer: string): string?
	local map = MapLoader.get(mapId)
	if not map then
		return nil
	end
	local def = Tiles.def(LAYER[layer], TileMap.get(map, layer, x, y))
	return def and def.name
end

local function applySolid(map: TileMap.Map, f: TileMap.Feature | false, on: boolean)
	local s = f and f.solid
	if not s then
		return
	end
	for ty = s.y, s.y + s.h - 1 do
		for tx = s.x, s.x + s.w - 1 do
			if TileMap.inBounds(map, tx, ty) then
				local i = TileMap.index(map, tx, ty)
				map.featureSolid[i] = on
				TileMap.setObject(map, tx, ty, map.objects[i]) -- recompute collision
			end
		end
	end
end

-- Adds (or with `f` nil removes) a runtime feature such as a giant crop.
-- A feature whose key matches one built into the map replaces it; `false`
-- hides the built-in one (a felled tree).
function FarmTiles.setFeature(mapId: string, k: string, f: TileMap.Feature | false | nil)
	local map = MapLoader.get(mapId)
	if not map then
		return
	end
	features[mapId] = features[mapId] or {}
	local old = features[mapId][k]
	if old then
		applySolid(map, old, false)
	end
	features[mapId][k] = f
	if f then
		applySolid(map, f, true)
	end
	Remotes.get("FeaturesChanged"):FireAllClients(mapId, k, f or false)
end

-- The runtime feature under a key: a feature, false (built-in one hidden) or nil.
function FarmTiles.getFeature(mapId: string, k: string): TileMap.Feature | false | nil
	local m = features[mapId]
	if not m then
		return nil
	end
	return m[k]
end

function FarmTiles.export(): { [string]: any }
	return { overrides = overrides, features = features }
end

function FarmTiles.import(data: any)
	if type(data) ~= "table" then
		return
	end
	for mapId, layers in data.overrides or {} do
		for layer, tiles in layers do
			for k, name in tiles do
				local x, y = string.match(k, "(-?%d+),(-?%d+)")
				if x then
					FarmTiles.set(mapId, tonumber(x) :: number, tonumber(y) :: number, layer, if name then name else nil)
				end
			end
		end
	end
	for mapId, fs in data.features or {} do
		for k, f in fs do
			FarmTiles.setFeature(mapId, k, if type(f) == "table" then f else false)
		end
	end
end

function FarmTiles.start()
	PlayerService.Ready:Connect(function(player: Player)
		local list = {}
		for mapId, layers in overrides do
			for layer, tiles in layers do
				for k, name in tiles do
					local x, y = string.match(k, "(-?%d+),(-?%d+)")
					table.insert(list, { mapId, tonumber(x), tonumber(y), layer, name })
				end
			end
		end
		Remotes.get("TilesChanged"):FireClient(player, list)
		for mapId, fs in features do
			for k, f in fs do
				Remotes.get("FeaturesChanged"):FireClient(player, mapId, k, f)
			end
		end
	end)
end

return FarmTiles

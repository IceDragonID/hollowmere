--!strict
-- Objects players place or change on maps at runtime: chests now; crops,
-- machines, sprinklers, fences in later phases. Each object occupies one
-- Objects-layer tile and can carry server-only `data` (chest contents,
-- crop growth...). Clients get tile changes so they render and collide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Tiles = require(ReplicatedStorage.Tiles)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)

export type Object = { kind: string, data: any }

local ObjectService = {}

local objects: { [string]: { [string]: Object } } = {} -- mapId -> "x,y" -> object

local function key(tx: number, ty: number): string
	return `{tx},{ty}`
end

function ObjectService.get(mapId: string, tx: number, ty: number): Object?
	local m = objects[mapId]
	return m and m[key(tx, ty)]
end

-- All objects on a map: iterate with `for k, obj in ObjectService.on(mapId)`.
function ObjectService.on(mapId: string): { [string]: Object }
	return objects[mapId] or {}
end

-- True if an object may be placed on this tile.
function ObjectService.canPlace(mapId: string, tx: number, ty: number): (boolean, string?)
	local map = MapLoader.get(mapId)
	if not map or not map.placeable then
		return false, "You can't place that here."
	end
	if not TileMap.inBounds(map, tx, ty) or TileMap.isSolid(map, tx, ty) then
		return false, "Something is in the way."
	end
	if TileMap.get(map, "objects", tx, ty) ~= 0 or ObjectService.get(mapId, tx, ty) then
		return false, "Something is in the way."
	end
	if TileMap.warpAt(map, tx, ty) or TileMap.interactableAt(map, tx, ty) then
		return false, "That spot needs to stay clear."
	end
	return true, nil
end

local function setTile(mapId: string, tx: number, ty: number, tileName: string?)
	local map = MapLoader.get(mapId)
	if map then
		TileMap.setObject(map, tx, ty, if tileName then Tiles.id("Objects", tileName) else 0)
	end
	Remotes.get("ObjectChanged"):FireAllClients(mapId, tx, ty, tileName or false)
end

function ObjectService.place(mapId: string, tx: number, ty: number, kind: string, data: any): Object
	objects[mapId] = objects[mapId] or {}
	local obj: Object = { kind = kind, data = data }
	objects[mapId][key(tx, ty)] = obj
	setTile(mapId, tx, ty, kind)
	return obj
end

-- Changes how an existing object looks (e.g. chest color).
function ObjectService.setKind(mapId: string, tx: number, ty: number, kind: string)
	local obj = ObjectService.get(mapId, tx, ty)
	if obj then
		obj.kind = kind
		setTile(mapId, tx, ty, kind)
	end
end

function ObjectService.remove(mapId: string, tx: number, ty: number): Object?
	local obj = ObjectService.get(mapId, tx, ty)
	if obj then
		objects[mapId][key(tx, ty)] = nil
		setTile(mapId, tx, ty, nil)
	end
	return obj
end

-- Distance in tiles from a player's feet to a tile on their current map.
function ObjectService.playerDistance(player: Player, mapId: string, tx: number, ty: number): number
	local st = PlayerService.get(player)
	if not st or st.map ~= mapId then
		return math.huge
	end
	local cx, cy = TileMap.tileCenter(tx, ty)
	return math.sqrt((st.x - cx) ^ 2 + (st.y - 4 - cy) ^ 2) / 16
end

function ObjectService.export(): { [string]: { [string]: Object } }
	return objects
end

function ObjectService.import(data: any)
	if type(data) ~= "table" then
		return
	end
	for mapId, m in data do
		for k, obj in m do
			local x, y = string.match(k, "(-?%d+),(-?%d+)")
			if x and type(obj) == "table" and type(obj.kind) == "string" then
				ObjectService.place(mapId, tonumber(x) :: number, tonumber(y) :: number, obj.kind, obj.data or {})
			end
		end
	end
end

function ObjectService.start()
	PlayerService.Ready:Connect(function(player: Player)
		local list = {}
		for mapId, m in objects do
			for k, obj in m do
				local x, y = string.match(k, "(-?%d+),(-?%d+)")
				table.insert(list, { mapId, tonumber(x), tonumber(y), obj.kind })
			end
		end
		Remotes.get("ObjectsSync"):FireClient(player, list)
	end)
end

return ObjectService

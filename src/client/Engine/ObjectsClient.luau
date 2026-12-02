--!strict
-- Applies placed-object changes from the server (chests now; crops and
-- machines later) to the client's copy of each map, so they draw and collide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Tiles = require(ReplicatedStorage.Tiles)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Renderer = require(script.Parent.Renderer)

local ObjectsClient = {}

local function apply(mapId: string, tx: number, ty: number, tileName: string | false)
	local map = MapLoader.get(mapId)
	if not map or not TileMap.inBounds(map, tx, ty) then
		return
	end
	TileMap.setObject(map, tx, ty, if tileName then Tiles.id("Objects", tileName) else 0)
	if Renderer.map == map then
		Renderer.refreshTile(tx, ty)
	end
end

-- Name of the Objects tile at a position (e.g. "ChestRed"), or nil.
function ObjectsClient.tileName(map: TileMap.Map, tx: number, ty: number): string?
	local def = Tiles.def("Objects", TileMap.get(map, "objects", tx, ty))
	return def and def.name
end

function ObjectsClient.init()
	Remotes.get("ObjectChanged").OnClientEvent:Connect(apply)
	Remotes.get("ObjectsSync").OnClientEvent:Connect(function(list: { { any } })
		for _, o in list do
			apply(o[1], o[2], o[3], o[4])
		end
	end)
end

return ObjectsClient

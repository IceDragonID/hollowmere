--!strict
-- Picks transition overlays for ground tiles so terrains blend instead of
-- meeting in hard squares:
--   paths/dirt/sand/cobble next to grass -> "Edge_Grass_<mask>" (grass fringe)
--   water next to land                   -> "Edge_Bank_<mask>"  (mud bank + foam)
--   water next to sand                   -> "Edge_Shore_<mask>" (wet sand + foam)
--   cliff faces                          -> "Edge_Cliff_<mask>" (grass lip, foot shadow)
-- Mask bits: N=1, E=2, S=4, W=8 = which neighbors are the other terrain.
-- Phase 4 tilled soil can join the "under grass" set the same way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tiles = require(ReplicatedStorage.Tiles)
local TileMap = require(ReplicatedStorage.Util.TileMap)

local Autotile = {}

local function ids(names: { string }): { [number]: boolean }
	local set = {}
	for _, n in names do
		set[Tiles.id("Ground", n)] = true
	end
	return set
end

local GRASS = ids({ "Grass", "GrassDark" })
local UNDER_GRASS = ids({ "Path", "Dirt", "Sand", "Cobble" })
local WATER = ids({ "Water", "DeepWater" })
local NOT_LAND = ids({ "Water", "DeepWater", "Bridge", "Void" })
local SAND = Tiles.id("Ground", "Sand")
local CLIFF = Tiles.id("Ground", "Cliff")

local DIRS = { { 0, -1, 1 }, { 1, 0, 2 }, { 0, 1, 4 }, { -1, 0, 8 } }

-- Overlay sprite id for a tile, or nil.
function Autotile.edgeSprite(map: TileMap.Map, tx: number, ty: number): string?
	if not TileMap.inBounds(map, tx, ty) then
		return nil
	end
	local g = map.ground[TileMap.index(map, tx, ty)]
	if g == CLIFF then
		local mask = 0
		for _, d in DIRS do
			local nx, ny = tx + d[1], ty + d[2]
			if TileMap.inBounds(map, nx, ny) and map.ground[TileMap.index(map, nx, ny)] ~= CLIFF then
				mask += d[3]
			end
		end
		return if mask > 0 then "Edge_Cliff_" .. mask else nil
	elseif UNDER_GRASS[g] then
		local mask = 0
		for _, d in DIRS do
			local nx, ny = tx + d[1], ty + d[2]
			if TileMap.inBounds(map, nx, ny) and GRASS[map.ground[TileMap.index(map, nx, ny)]] then
				mask += d[3]
			end
		end
		return if mask > 0 then "Edge_Grass_" .. mask else nil
	elseif WATER[g] then
		local mask, sandy = 0, false
		for _, d in DIRS do
			local nx, ny = tx + d[1], ty + d[2]
			if TileMap.inBounds(map, nx, ny) then
				local n = map.ground[TileMap.index(map, nx, ny)]
				if not NOT_LAND[n] then
					mask += d[3]
					sandy = sandy or n == SAND
				end
			end
		end
		return if mask == 0 then nil elseif sandy then "Edge_Shore_" .. mask else "Edge_Bank_" .. mask
	end
	return nil
end

return Autotile

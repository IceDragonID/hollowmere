--!strict
-- Map data types and queries shared by client and server.
-- Tile coordinates are 0-based (x = 0..width-1). Pixel coordinates are in
-- source pixels (16 per tile), not screen pixels.

local Tiles = require(script.Parent.Parent.Tiles)
local Config = require(script.Parent.Parent.Config)

local TS = Config.Render.TileSize

export type Rect = { x: number, y: number, w: number, h: number }

export type Feature = {
	sprite: string,
	x: number, -- tile rect the sprite covers
	y: number,
	w: number,
	h: number,
	layer: string, -- "Decor" (flat, under everything), "Objects" (y-sorted) or "Above" (over characters)
	sortY: number?, -- pixel y used for y-sorting; defaults to the rect's bottom
	solid: Rect?, -- tiles that block walking (defaults to none)
	holes: { { number } }?, -- tiles inside `solid` that stay walkable (doors)
	fade: boolean?, -- fades when the player stands behind/under it
	frameTime: number?, -- seconds per animation frame (default: the slow tree-sway pace)
	key: string?, -- stable id so a runtime change can replace or hide it ("tree:x,y")
	tree: string?, -- tree kind (Trees.luau) for tree canopies
}

export type Warp = Rect & { to: string, spawn: string }
export type Spawn = { x: number, y: number, facing: string }
export type Interactable = { x: number, y: number, kind: string, text: string? }
-- Night light: center in tile units (fractions allowed), radius in tiles.
export type Light = { x: number, y: number, r: number }

export type Map = {
	id: string,
	name: string,
	width: number,
	height: number,
	outdoor: boolean,
	music: string?,
	placeable: boolean, -- players may place objects (chests, machines) here
	ground: { number },
	decor: { number },
	objects: { number },
	featureSolid: { boolean },
	solid: { boolean },
	features: { Feature },
	warps: { Warp },
	spawns: { [string]: Spawn },
	interactables: { Interactable },
	lights: { Light },
	npcPaths: { [string]: { { number } } },
	-- What kind of fish live in this map's water (Phase 8): a default plus
	-- rectangles that override it (a river crossing a farm with a pond).
	fishing: { default: string, zones: { { x: number, y: number, w: number, h: number, kind: string } } }?,
}

local TileMap = {}

function TileMap.index(map: Map, x: number, y: number): number
	return y * map.width + x + 1
end

function TileMap.inBounds(map: Map, x: number, y: number): boolean
	return x >= 0 and y >= 0 and x < map.width and y < map.height
end

-- Tile id on a layer ("ground", "decor", "objects"), 0 if empty or out of bounds.
function TileMap.get(map: Map, layer: string, x: number, y: number): number
	if not TileMap.inBounds(map, x, y) then
		return 0
	end
	return (map :: any)[layer][TileMap.index(map, x, y)]
end

local function computeSolid(map: Map, i: number): boolean
	local g = Tiles.def("Ground", map.ground[i])
	local o = Tiles.def("Objects", map.objects[i])
	return (g ~= nil and g.solid == true) or (o ~= nil and o.solid == true) or map.featureSolid[i]
end

-- Out-of-bounds tiles are solid so nobody walks off the map.
function TileMap.isSolid(map: Map, x: number, y: number): boolean
	if not TileMap.inBounds(map, x, y) then
		return true
	end
	return map.solid[TileMap.index(map, x, y)]
end

-- Changes one object tile (crops, placed machines, broken rocks in later phases)
-- and keeps the collision grid in sync.
function TileMap.setObject(map: Map, x: number, y: number, id: number)
	local i = TileMap.index(map, x, y)
	map.objects[i] = id
	map.solid[i] = computeSolid(map, i)
end

function TileMap.setGround(map: Map, x: number, y: number, id: number)
	local i = TileMap.index(map, x, y)
	map.ground[i] = id
	map.solid[i] = computeSolid(map, i)
end

-- Builds the collision grid from tiles and feature rects. Called once per map.
function TileMap.finalize(map: Map): Map
	local n = map.width * map.height
	for i = 1, n do
		map.featureSolid[i] = false
	end
	for _, f in map.features do
		local s = f.solid
		if s then
			for ty = s.y, s.y + s.h - 1 do
				for tx = s.x, s.x + s.w - 1 do
					if TileMap.inBounds(map, tx, ty) then
						map.featureSolid[TileMap.index(map, tx, ty)] = true
					end
				end
			end
			for _, hole in f.holes or {} do
				if TileMap.inBounds(map, hole[1], hole[2]) then
					map.featureSolid[TileMap.index(map, hole[1], hole[2])] = false
				end
			end
		end
	end
	for i = 1, n do
		map.solid[i] = computeSolid(map, i)
	end
	-- Every lamp post glows at night.
	local lampId = Tiles.id("Objects", "Lamp")
	for i = 1, n do
		if map.objects[i] == lampId then
			local x, y = (i - 1) % map.width, (i - 1) // map.width
			table.insert(map.lights, { x = x + 0.5, y = y + 0.25, r = 2.5 })
		end
	end
	return map
end

function TileMap.tileAt(px: number, py: number): (number, number)
	return math.floor(px / TS), math.floor(py / TS)
end

-- Tile center in source pixels.
function TileMap.tileCenter(tx: number, ty: number): (number, number)
	return tx * TS + TS / 2, ty * TS + TS / 2
end

-- True if a pixel box overlaps any solid tile.
function TileMap.boxBlocked(map: Map, left: number, top: number, right: number, bottom: number): boolean
	local x0, y0 = math.floor(left / TS), math.floor(top / TS)
	-- Subtract a hair so a box ending exactly on a tile edge doesn't touch the next tile.
	local x1, y1 = math.floor((right - 0.001) / TS), math.floor((bottom - 0.001) / TS)
	for ty = y0, y1 do
		for tx = x0, x1 do
			if TileMap.isSolid(map, tx, ty) then
				return true
			end
		end
	end
	return false
end

local function inRect(r: Rect, x: number, y: number): boolean
	return x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h
end
TileMap.inRect = inRect

function TileMap.warpAt(map: Map, tx: number, ty: number): (number?, Warp?)
	for i, w in map.warps do
		if inRect(w, tx, ty) then
			return i, w
		end
	end
	return nil, nil
end

-- The kind of water at a tile for fishing ("ocean", "river", "pond"...), or
-- nil if it isn't fishable water.
function TileMap.waterKind(map: Map, x: number, y: number): string?
	if not TileMap.inBounds(map, x, y) then
		return nil
	end
	local def = Tiles.def("Ground", map.ground[TileMap.index(map, x, y)])
	if not def or not def.water then
		return nil
	end
	local f = map.fishing
	if not f then
		return "pond"
	end
	for _, z in f.zones do
		if x >= z.x and x < z.x + z.w and y >= z.y and y < z.y + z.h then
			return z.kind
		end
	end
	return f.default
end

-- How far a water tile is from the nearest bank (0 = touching land), up to 4.
function TileMap.waterDepth(map: Map, x: number, y: number): number
	for d = 1, 4 do
		for dy = -d, d do
			for dx = -d, d do
				if math.max(math.abs(dx), math.abs(dy)) == d and TileMap.inBounds(map, x + dx, y + dy) then
					local def = Tiles.def("Ground", map.ground[TileMap.index(map, x + dx, y + dy)])
					if not def or not def.water then
						return d - 1
					end
				end
			end
		end
	end
	return 4
end

-- A well or fountain within `r` tiles of a tile (water sources for the can).
local WATER_SOURCES = { well = true, fountain = true }
function TileMap.waterSourceNear(map: Map, tx: number, ty: number, r: number): Interactable?
	for _, it in map.interactables do
		if WATER_SOURCES[it.kind] and math.abs(it.x - tx) <= r and math.abs(it.y - ty) <= r then
			return it
		end
	end
	return nil
end

function TileMap.interactableAt(map: Map, tx: number, ty: number): Interactable?
	for _, it in map.interactables do
		if it.x == tx and it.y == ty then
			return it
		end
	end
	return nil
end

return TileMap

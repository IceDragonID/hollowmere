--!strict
-- Small helper for authoring maps in code. Map modules call these methods
-- and return builder:build(). Builds are deterministic (seeded Random), so
-- the client and the server always get the same map from the same module.

local Tiles = require(script.Parent.Parent.Tiles)
local TileMap = require(script.Parent.TileMap)

type Map = TileMap.Map

local MapBuilder = {}
MapBuilder.__index = MapBuilder

export type Builder = typeof(setmetatable({} :: { map: Map, rng: Random }, MapBuilder))

function MapBuilder.new(id: string, name: string, width: number, height: number, opts: { outdoor: boolean?, music: string?, seed: number?, ground: string? }?): Builder
	local o = opts or {}
	local n = width * height
	local groundId = Tiles.id("Ground", o.ground or "Grass")
	local ground, decor, objects = table.create(n, groundId), table.create(n, 0), table.create(n, 0)
	local map: Map = {
		id = id,
		name = name,
		width = width,
		height = height,
		outdoor = if o.outdoor == nil then true else o.outdoor,
		music = o.music,
		ground = ground,
		decor = decor,
		objects = objects,
		featureSolid = table.create(n, false),
		solid = table.create(n, false),
		features = {},
		warps = {},
		spawns = {},
		interactables = {},
		lights = {},
		npcPaths = {},
	}
	return setmetatable({ map = map, rng = Random.new(o.seed or 1) }, MapBuilder)
end

local LAYER_KEY = { Ground = "ground", Decor = "decor", Objects = "objects" }

function MapBuilder.set(self: Builder, layer: string, name: string?, x: number, y: number)
	local m = self.map
	if not TileMap.inBounds(m, x, y) then
		return
	end
	local id = if name then Tiles.id(layer, name) else 0
	(m :: any)[LAYER_KEY[layer]][TileMap.index(m, x, y)] = id
end

function MapBuilder.fill(self: Builder, layer: string, name: string?, x: number, y: number, w: number, h: number)
	for ty = y, y + h - 1 do
		for tx = x, x + w - 1 do
			self:set(layer, name, tx, ty)
		end
	end
end

-- Filled ellipse inside a rect (ponds, clearings).
function MapBuilder.ellipse(self: Builder, layer: string, name: string?, x: number, y: number, w: number, h: number)
	local cx, cy = x + (w - 1) / 2, y + (h - 1) / 2
	local rx, ry = w / 2, h / 2
	for ty = y, y + h - 1 do
		for tx = x, x + w - 1 do
			local dx, dy = (tx - cx) / rx, (ty - cy) / ry
			if dx * dx + dy * dy <= 1 then
				self:set(layer, name, tx, ty)
			end
		end
	end
end

-- L-shaped path between two tiles, `width` tiles wide.
function MapBuilder.path(self: Builder, name: string, x1: number, y1: number, x2: number, y2: number, width: number?)
	local wdt = width or 2
	self:fill("Ground", name, math.min(x1, x2), y1, math.abs(x2 - x1) + wdt, wdt)
	self:fill("Ground", name, x2, math.min(y1, y2), wdt, math.abs(y2 - y1) + wdt)
end

function MapBuilder.get(self: Builder, layer: string, x: number, y: number): number
	return TileMap.get(self.map, LAYER_KEY[layer], x, y)
end

-- True if nothing blocks or decorates the tile and its ground is in `grounds`.
function MapBuilder.isFree(self: Builder, x: number, y: number, grounds: { string }?): boolean
	local m = self.map
	if not TileMap.inBounds(m, x, y) then
		return false
	end
	local i = TileMap.index(m, x, y)
	if m.objects[i] ~= 0 then
		return false
	end
	if grounds then
		local g = Tiles.def("Ground", m.ground[i])
		if not g or not table.find(grounds, g.name) then
			return false
		end
	end
	return true
end

function MapBuilder.feature(self: Builder, f: TileMap.Feature)
	table.insert(self.map.features, f)
end

-- Tree: 1x1 solid trunk object plus a 3x2 canopy in the Above layer that fades
-- when the player walks behind it.
function MapBuilder.tree(self: Builder, x: number, y: number, kind: string?)
	self:set("Objects", "TreeTrunk", x, y)
	self:feature({ sprite = kind or "TreeTop", x = x - 1, y = y - 2, w = 3, h = 2, layer = "Above", fade = true })
end

-- Building: one y-sorted sprite whose whole footprint is solid except the door.
-- Adds a door sprite and, if `to` is given, a warp on the door tile.
function MapBuilder.building(self: Builder, sprite: string, x: number, y: number, w: number, h: number, door: { x: number, to: string?, spawn: string?, text: string? }?)
	local holes = {}
	if door then
		local dx, dy = x + door.x, y + h - 1
		table.insert(holes, { dx, dy })
		self:feature({ sprite = "Door", x = dx, y = dy, w = 1, h = 1, layer = "Objects", sortY = (dy + 1) * 16 + 1 })
		if door.to and door.spawn then
			self:warp(dx, dy, 1, 1, door.to, door.spawn)
		else
			-- Not enterable yet: the door tile stays solid and shows a message.
			holes = {}
			self:interact(dx, dy, "door", door.text)
		end
	end
	self:feature({ sprite = sprite, x = x, y = y, w = w, h = h, layer = "Objects", solid = { x = x, y = y, w = w, h = h }, holes = holes })
end

function MapBuilder.warp(self: Builder, x: number, y: number, w: number, h: number, to: string, spawn: string)
	table.insert(self.map.warps, { x = x, y = y, w = w, h = h, to = to, spawn = spawn })
end

function MapBuilder.spawn(self: Builder, name: string, x: number, y: number, facing: string?)
	self.map.spawns[name] = { x = x, y = y, facing = facing or "Down" }
end

-- A glow at night (windows, fires). x/y are tile units, radius in tiles.
function MapBuilder.light(self: Builder, x: number, y: number, r: number?)
	table.insert(self.map.lights, { x = x, y = y, r = r or 2 })
end

function MapBuilder.interact(self: Builder, x: number, y: number, kind: string, text: string?)
	table.insert(self.map.interactables, { x = x, y = y, kind = kind, text = text })
end

-- True if a warp or interactable is within `r` tiles (keeps doors and exits clear).
function MapBuilder.nearEntrance(self: Builder, x: number, y: number, r: number): boolean
	for _, w in self.map.warps do
		if x >= w.x - r and x < w.x + w.w + r and y >= w.y - r and y < w.y + w.h + r then
			return true
		end
	end
	for _, it in self.map.interactables do
		if math.abs(it.x - x) <= r and math.abs(it.y - y) <= r then
			return true
		end
	end
	return false
end

-- Randomly places `count` copies of an object on free tiles matching `grounds`
-- inside a rect, skipping tiles where `avoid(x, y)` returns true.
function MapBuilder.scatter(self: Builder, name: string, count: number, rect: TileMap.Rect, grounds: { string }, avoid: ((number, number) -> boolean)?)
	local placed, tries = 0, 0
	while placed < count and tries < count * 20 do
		tries += 1
		local x = self.rng:NextInteger(rect.x, rect.x + rect.w - 1)
		local y = self.rng:NextInteger(rect.y, rect.y + rect.h - 1)
		if self:isFree(x, y, grounds) and not self:nearEntrance(x, y, 2) and not (avoid and avoid(x, y)) then
			self:set("Objects", name, x, y)
			placed += 1
		end
	end
end

-- Ring of trees and bushes around the map edge, leaving gaps for exits.
function MapBuilder.forestBorder(self: Builder, thickness: number, gaps: { TileMap.Rect })
	local m = self.map
	local function inGap(x: number, y: number): boolean
		for _, g in gaps do
			if TileMap.inRect(g, x, y) then
				return true
			end
		end
		return false
	end
	for y = 0, m.height - 1 do
		for x = 0, m.width - 1 do
			local d = math.min(x, y, m.width - 1 - x, m.height - 1 - y)
			local onWater = Tiles.def("Ground", m.ground[TileMap.index(m, x, y)]).water == true
			if d < thickness and not inGap(x, y) and not onWater then
				if d == 0 then
					self:set("Objects", "Bush", x, y)
				elseif (x + y * 2) % 3 == 0 and y >= 2 and self:isFree(x, y) then
					self:tree(x, y, if (x * 7 + y) % 4 == 0 then "PineTop" else "TreeTop")
				else
					self:set("Ground", "GrassDark", x, y)
				end
			end
		end
	end
end

function MapBuilder.build(self: Builder): Map
	return TileMap.finalize(self.map)
end

return MapBuilder

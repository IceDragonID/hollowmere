--!strict
-- Small helper for authoring maps in code. Map modules call these methods
-- and return builder:build(). Builds are deterministic (seeded Random), so
-- the client and the server always get the same map from the same module.

local Tiles = require(script.Parent.Parent.Tiles)
local Trees = require(script.Parent.Parent.Trees)
local SpriteArt = require(script.Parent.Parent.SpriteArt)
local TileMap = require(script.Parent.TileMap)

type Map = TileMap.Map

local MapBuilder = {}
MapBuilder.__index = MapBuilder

export type Builder = typeof(setmetatable({} :: { map: Map, rng: Random, reserved: { [number]: boolean }, groundDefault: string }, MapBuilder))

function MapBuilder.new(id: string, name: string, width: number, height: number, opts: { outdoor: boolean?, music: string?, seed: number?, ground: string?, placeable: boolean? }?): Builder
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
		placeable = o.placeable == true,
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
	return setmetatable({ map = map, rng = Random.new(o.seed or 1), reserved = {}, groundDefault = o.ground or "Grass" }, MapBuilder)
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

-- Organic pond/pool: an ellipse whose edge wobbles with noise so it reads
-- as a natural shape rather than a pixel circle.
function MapBuilder.pond(self: Builder, cx: number, cy: number, rx: number, ry: number, name: string?, rough: number?)
	for y = math.floor(cy - ry - 1), math.ceil(cy + ry + 1) do
		for x = math.floor(cx - rx - 1), math.ceil(cx + rx + 1) do
			local dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
			local r = rough or 1
			if dx * dx + dy * dy < 1 - 0.2 * r + self:noise(x * 3, y * 3, 4) * 0.45 * r then
				self:set("Ground", name or "Water", x, y)
				self:set("Objects", nil, x, y)
				self:set("Decor", nil, x, y)
			end
		end
	end
	-- Smooth the outline: drop one-tile spurs, fill one-tile notches.
	local id = Tiles.id("Ground", name or "Water")
	local x0, x1 = math.floor(cx - rx - 1), math.ceil(cx + rx + 1)
	local y0, y1 = math.floor(cy - ry - 1), math.ceil(cy + ry + 1)
	for _ = 1, 2 do
		local changes = {}
		for y = y0, y1 do
			for x = x0, x1 do
				local n = 0
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					if self:get("Ground", x + d[1], y + d[2]) == id then
						n += 1
					end
				end
				local here = self:get("Ground", x, y) == id
				if here and n <= 1 then
					table.insert(changes, { x, y, false })
				elseif not here and n >= 3 then
					table.insert(changes, { x, y, true })
				end
			end
		end
		for _, c in changes do
			if c[3] then
				self:set("Ground", name or "Water", c[1], c[2])
				self:set("Objects", nil, c[1], c[2])
				self:set("Decor", nil, c[1], c[2])
			else
				self:set("Ground", self.groundDefault or "Grass", c[1], c[2])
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
	if m.objects[i] ~= 0 or self.reserved[i] then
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

-- Marks tiles that decoration must leave alone (under buildings/props).
function MapBuilder.reserve(self: Builder, x: number, y: number, w: number, h: number)
	for ty = y, y + h - 1 do
		for tx = x, x + w - 1 do
			if TileMap.inBounds(self.map, tx, ty) then
				self.reserved[TileMap.index(self.map, tx, ty)] = true
			end
		end
	end
end

function MapBuilder.feature(self: Builder, f: TileMap.Feature)
	table.insert(self.map.features, f)
	if f.solid then
		self:reserve(f.solid.x, f.solid.y, f.solid.w, f.solid.h)
	end
end

-- Tree: 1x1 solid trunk object plus a canopy in the Above layer that fades
-- when the player walks behind it. Kinds come from Trees.luau (Oak, Maple,
-- Pine, Mahogany, fruit trees); the canopy carries a key so TreeService can
-- chop, tap or fruit it later.
function MapBuilder.tree(self: Builder, x: number, y: number, kind: string?)
	local k = Trees.get(Trees.wildVariant(kind or "Oak", x, y)) or Trees.get("Oak") :: Trees.Kind
	self:set("Objects", Trees.trunkTile(k), x, y)
	self:feature(Trees.canopy(k, x, y) :: any)
end

-- What lives in this map's water (Phase 8). `default` covers every water
-- tile; fishZone() carves out rectangles of another kind.
function MapBuilder.fishing(self: Builder, default: string)
	self.map.fishing = { default = default, zones = {} }
end

function MapBuilder.fishZone(self: Builder, x: number, y: number, w: number, h: number, kind: string)
	if not self.map.fishing then
		self.map.fishing = { default = "pond", zones = {} }
	end
	table.insert((self.map.fishing :: any).zones, { x = x, y = y, w = w, h = h, kind = kind })
end

-- Smooth value noise in [0, 1] for organic shapes (forest edges, meadows).
function MapBuilder.noise(self: Builder, x: number, y: number, scale: number): number
	local seed = self.map.width * 31 + self.map.height
	local function h(ix: number, iy: number): number
		local n = bit32.bxor(ix * 374761393 + iy * 668265263 + seed * 2246822519, 0x5bd1e995)
		n = bit32.band(bit32.bxor(n, bit32.rshift(n, 13)) * 1274126177, 0xFFFFFFFF)
		return (n % 10000) / 10000
	end
	local fx, fy = x / scale, y / scale
	local x0, y0 = math.floor(fx), math.floor(fy)
	local tx, ty = fx - x0, fy - y0
	tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
	local a = h(x0, y0) + (h(x0 + 1, y0) - h(x0, y0)) * tx
	local b = h(x0, y0 + 1) + (h(x0 + 1, y0 + 1) - h(x0, y0 + 1)) * tx
	return a + (b - a) * ty
end

-- True if a tree trunk is within `r` tiles (keeps trees from stacking).
function MapBuilder.treeNear(self: Builder, x: number, y: number, r: number): boolean
	for yy = y - r, y + r do
		for xx = x - r, x + r do
			local def = Tiles.def("Objects", TileMap.get(self.map, "objects", xx, yy))
			if def and Trees.isTrunk(def.name) then
				return true
			end
		end
	end
	return false
end

-- Fills tiles where `inside(x, y)` is true with forest: mixed trees spaced
-- apart, bushes and tall grass in the gaps.
function MapBuilder.forest(self: Builder, rect: TileMap.Rect, inside: (number, number) -> boolean, opts: { spacing: number?, pine: number?, density: number? }?)
	local o = opts or {}
	local spacing = o.spacing or 2
	local pine = o.pine or 0.3
	local density = o.density or 0.75
	local grassy = { "Grass", "GrassDark" }
	for _ = 1, rect.w * rect.h do
		local x = self.rng:NextInteger(rect.x, rect.x + rect.w - 1)
		local y = self.rng:NextInteger(rect.y, rect.y + rect.h - 1)
		if inside(x, y) and self:isFree(x, y, grassy) and not self:treeNear(x, y, spacing) and self.rng:NextNumber() < density then
			local r = self.rng:NextNumber()
			self:tree(x, y, if r < pine then "Pine" elseif r < pine + 0.3 then "Maple" else "Oak")
		end
	end
	for y = rect.y, rect.y + rect.h - 1 do
		for x = rect.x, rect.x + rect.w - 1 do
			if inside(x, y) and self:isFree(x, y, grassy) then
				local r = self.rng:NextNumber()
				if r < 0.12 then
					self:set("Objects", "Bush", x, y)
				elseif r < 0.4 then
					self:set("Decor", "TallGrass", x, y)
				end
			end
		end
	end
end

-- Ring of forest around the map edge with an organic inner edge, leaving
-- gaps for exits. The outermost ring is solid bushes so nobody walks off.
function MapBuilder.forestBorder(self: Builder, thickness: number, gaps: { TileMap.Rect })
	local m = self.map
	local function inGap(x: number, y: number): boolean
		for _, g in gaps do
			if x >= g.x - 1 and y >= g.y - 1 and x < g.x + g.w + 1 and y < g.y + g.h + 1 then
				return true
			end
		end
		return false
	end
	for y = 0, m.height - 1 do
		for x = 0, m.width - 1 do
			local d = math.min(x, y, m.width - 1 - x, m.height - 1 - y)
			if d == 0 and not inGap(x, y) then
				local g = Tiles.def("Ground", m.ground[TileMap.index(m, x, y)])
				if not (g and g.water) then
					self:set("Objects", "Bush", x, y)
				end
			end
		end
	end
	self:forest({ x = 1, y = 1, w = m.width - 2, h = m.height - 2 }, function(x, y)
		local d = math.min(x, y, m.width - 1 - x, m.height - 1 - y)
		local edge = thickness + math.floor(self:noise(x, y, 6) * 3) - 1
		local g = Tiles.def("Ground", m.ground[TileMap.index(m, x, y)])
		return d < edge and not inGap(x, y) and not (g and g.water)
	end, { spacing = 1, pine = 0.35, density = 0.9 })
end

-- A cliff band: rock face tiles (solid). Leave gaps in `gapsX` for ramps.
function MapBuilder.cliff(self: Builder, x0: number, x1: number, y: number, h: number, gapsX: { number }?)
	for x = x0, x1 do
		if not (gapsX and table.find(gapsX, x)) then
			self:fill("Ground", "Cliff", x, y, 1, h)
			self:fill("Objects", nil, x, y, 1, h)
			self:fill("Decor", nil, x, y, 1, h)
		end
	end
end

-- Multi-tile prop (well, bench, log pile, big bush): solid feature.
function MapBuilder.prop(self: Builder, sprite: string, x: number, y: number, w: number, h: number, solid: boolean?)
	self:feature({ sprite = sprite, x = x, y = y, w = w, h = h, layer = "Objects", solid = if solid == false then nil else { x = x, y = y, w = w, h = h } })
end

-- Building: one y-sorted sprite whose whole footprint is solid except the door.
-- Adds a door sprite and, if `to` is given, a warp on the door tile.
function MapBuilder.building(self: Builder, sprite: string, x: number, y: number, w: number, h: number, door: { x: number, to: string?, spawn: string?, text: string? }?)
	local holes = {}
	if door then
		local dx, dy = x + door.x, y + h - 1
		table.insert(holes, { dx, dy })
		self:reserve(dx - 1, dy + 1, 3, 2) -- keep the doorstep clear
		-- Each building has its own door art (Door_<sprite>); fall back to the plain door.
		local doorSprite = if SpriteArt.sprites["Door_" .. sprite] then "Door_" .. sprite else "Door"
		self:feature({ sprite = doorSprite, x = dx, y = dy, w = 1, h = 1, layer = "Objects", sortY = (dy + 1) * 16 + 1 })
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

local DOORSTEP = { Path = true, Cobble = true, Dirt = true, Bridge = true, Sand = true }

function MapBuilder.build(self: Builder): Map
	-- Carry the doorstep's ground in under each door, so a path runs right up
	-- to the door instead of ending in a grass point below it.
	for _, f in self.map.features do
		if string.sub(f.sprite, 1, 4) == "Door" then
			local below = Tiles.def("Ground", self:get("Ground", f.x, f.y + 1))
			if below and DOORSTEP[below.name] then
				self:set("Ground", below.name, f.x, f.y)
			end
		end
	end
	return TileMap.finalize(self.map)
end

return MapBuilder

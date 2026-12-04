--!strict
-- 2D tile renderer. Draws the current map into a ScreenGui with layers:
--   Ground, Decor            tile grids
--   Objects                  tile grid + multi-tile features + characters, y-sorted by ZIndex
--   Above                    tree tops / roofs, fade when the player is under them
--   Highlight, DebugSolid    target square, collision overlay
--   Weather, Tint            full-screen overlays (Lighting2D, WeatherFX)
--   Glow                     night lights, scrolls with the world above the tint
--
-- Tile grids use a wrap-around pool: one view per on-screen cell, indexed by
-- (tx mod cols, ty mod rows). When the camera crosses a tile edge only the
-- row/column that scrolled in gets new sprites. Everything sits inside one
-- `Content` frame that moves by whole pixels, so scrolling is one property set.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Tiles = require(ReplicatedStorage.Tiles)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local SpriteView = require(script.Parent.SpriteView)
local Autotile = require(script.Parent.Autotile)
local Sprites = require(ReplicatedStorage.Sprites)

local TS = Config.Render.TileSize
local LZ = Config.Render.LayerZ

type GridLayer = {
	frame: Frame,
	lookup: (tx: number, ty: number) -> string?,
	sortByRow: boolean,
	cells: { ImageLabel },
	cellX: { number },
	cellY: { number },
	enabled: boolean,
}

local Renderer = {}

Renderer.scale = Config.Render.DefaultScale
Renderer.map = nil :: TileMap.Map?
Renderer.root = nil :: Frame?
Renderer.content = nil :: Frame?
Renderer.layers = {} :: { [string]: Frame }
Renderer.stats = { cells = 0, features = 0, visibleFeatures = 0 }

local grids: { GridLayer } = {}
local cols, rows = 0, 0
local lastTx0, lastTy0 = math.huge, math.huge
local featureViews: { { view: ImageLabel, f: TileMap.Feature, frame: number? } } = {}
local highlight: Frame
local debugGrid: GridLayer
local viewW, viewH = 0, 0 -- viewport in source pixels
local animTick, swayTick = -1, -1

-- Stable per-tile hash: picks tile variants and staggers animations.
local function tileHash(tx: number, ty: number): number
	-- The low bits of the products just repeat with x and y (variants came out
	-- in stripes), so take the well-mixed middle bits instead.
	local h = bit32.bxor(tx * 73856093, ty * 19349663)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	return bit32.band(bit32.rshift(h, 7), 0xFFFF)
end

local function layerDef(layerName: string, key: string): (number, number) -> string?
	return function(tx, ty)
		local map = Renderer.map
		if not map then
			return nil
		end
		local id = TileMap.get(map, key, tx, ty)
		local def = Tiles.def(layerName, id)
		if def and def.connect then
			-- Fences join same-type neighbors: <sprite>_<mask>, N=1 E=2 S=4 W=8.
			local mask = 0
			if TileMap.get(map, key, tx, ty - 1) == id then
				mask += 1
			end
			if TileMap.get(map, key, tx + 1, ty) == id then
				mask += 2
			end
			if TileMap.get(map, key, tx, ty + 1) == id then
				mask += 4
			end
			if TileMap.get(map, key, tx - 1, ty) == id then
				mask += 8
			end
			return def.sprite .. "_" .. mask
		end
		return def and def.sprite
	end
end

local function newLayer(parent: Instance, name: string, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = z
	f.Parent = parent
	Renderer.layers[name] = f
	return f
end

function Renderer.init(gui: ScreenGui)
	local root = Instance.new("Frame")
	root.Name = "World"
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ClipsDescendants = true
	root.Parent = gui
	Renderer.root = root

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.Parent = root
	Renderer.content = content

	local ground = newLayer(content, "Ground", LZ.Ground)
	local edge = newLayer(content, "Edge", LZ.Edge)
	local decor = newLayer(content, "Decor", LZ.Decor)
	local objects = newLayer(content, "Objects", LZ.Objects)
	newLayer(content, "Above", LZ.Above)
	local hl = newLayer(content, "Highlight", LZ.Highlight)
	local debugSolid = newLayer(content, "DebugSolid", LZ.Highlight)
	debugSolid.Visible = false
	newLayer(root, "Weather", LZ.Weather)
	local tint = newLayer(root, "Tint", LZ.Tint)
	tint.BackgroundTransparency = 1
	-- Night lights: scrolls with the world but draws above the tint.
	newLayer(root, "Glow", LZ.Glow)

	grids = {
		{ frame = ground, lookup = layerDef("Ground", "ground"), sortByRow = false, cells = {}, cellX = {}, cellY = {}, enabled = true },
		{
			frame = edge,
			lookup = function(tx, ty)
				local map = Renderer.map
				return if map then Autotile.edgeSprite(map, tx, ty) else nil
			end,
			sortByRow = false,
			cells = {},
			cellX = {},
			cellY = {},
			enabled = true,
		},
		{ frame = decor, lookup = layerDef("Decor", "decor"), sortByRow = false, cells = {}, cellX = {}, cellY = {}, enabled = true },
		{ frame = objects, lookup = layerDef("Objects", "objects"), sortByRow = true, cells = {}, cellX = {}, cellY = {}, enabled = true },
		{
			frame = debugSolid,
			lookup = function(tx, ty)
				local map = Renderer.map
				return if map and TileMap.isSolid(map, tx, ty) then "DebugSolid" else nil
			end,
			sortByRow = false,
			cells = {},
			cellX = {},
			cellY = {},
			enabled = false,
		},
	}
	debugGrid = grids[#grids]

	highlight = Instance.new("Frame")
	highlight.Name = "Target"
	highlight.BackgroundTransparency = 1
	highlight.ZIndex = 10
	highlight.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 240, 160)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = highlight
	highlight.Parent = hl
end

-- Picks 3x by default and 4x on large screens unless a scale is forced.
function Renderer.autoScale(viewport: Vector2): number
	local r = Config.Render
	return if viewport.Y >= r.LargeScreenMinHeight then r.LargeScreenScale else r.DefaultScale
end

local function rebuildPools()
	local root = Renderer.root :: Frame
	local vp = root.AbsoluteSize
	local s = Renderer.scale
	viewW, viewH = vp.X / s, vp.Y / s
	local margin = Config.Render.ViewMarginTiles
	cols = math.ceil(viewW / TS) + 1 + margin * 2
	rows = math.ceil(viewH / TS) + 1 + margin * 2
	local n = cols * rows
	for _, g in grids do
		for i = #g.cells, n + 1, -1 do
			g.cells[i]:Destroy()
			g.cells[i] = nil
		end
		for i = 1, n do
			local v = g.cells[i] or SpriteView.create(g.frame)
			v.Size = UDim2.fromOffset(TS * s, TS * s)
			v.Visible = false
			g.cells[i] = v
			g.cellX[i] = math.huge
			g.cellY[i] = math.huge
		end
	end
	Renderer.stats.cells = n * #grids
	lastTx0, lastTy0 = math.huge, math.huge
	for _, fv in featureViews do
		local f = fv.f
		fv.view.Position = UDim2.fromOffset(f.x * TS * s, f.y * TS * s)
		fv.view.Size = UDim2.fromOffset(f.w * TS * s, f.h * TS * s)
		SpriteView.apply(fv.view, f.sprite, s, if f.w * f.h > 1 then 1.4 else 1)
	end
	highlight.Size = UDim2.fromOffset(TS * s, TS * s)
	;(highlight:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = s
end

function Renderer.setScale(scale: number)
	Renderer.scale = math.clamp(math.floor(scale), Config.Render.MinScale, Config.Render.MaxScale)
	rebuildPools()
end

function Renderer.onViewportChanged()
	rebuildPools()
end

-- Viewport size in source pixels.
function Renderer.viewSize(): (number, number)
	return viewW, viewH
end

-- Creates the view for one feature of the current map (also used for runtime
-- features such as giant crops).
function Renderer.addFeatureView(f: TileMap.Feature)
	local s = Renderer.scale
	local layer = Renderer.layers[f.layer] or Renderer.layers.Objects
	local v = SpriteView.create(nil)
	v.Name = f.sprite
	v.Position = UDim2.fromOffset(f.x * TS * s, f.y * TS * s)
	v.Size = UDim2.fromOffset(f.w * TS * s, f.h * TS * s)
	v.ZIndex = f.sortY or (f.y + f.h) * TS
	v.Visible = false
	SpriteView.apply(v, f.sprite, s, if f.w * f.h > 1 then 1.4 else 1)
	v.Parent = layer
	table.insert(featureViews, { view = v, f = f })
	Renderer.stats.features = #featureViews
end

-- The view showing a feature, if it's on the current map.
function Renderer.viewFor(f: TileMap.Feature): ImageLabel?
	for _, fv in featureViews do
		if fv.f == f then
			return fv.view
		end
	end
	return nil
end

function Renderer.removeFeatureView(f: TileMap.Feature)
	for i, fv in featureViews do
		if fv.f == f then
			fv.view:Destroy()
			table.remove(featureViews, i)
			break
		end
	end
	Renderer.stats.features = #featureViews
end

function Renderer.setMap(map: TileMap.Map)
	Renderer.map = map
	for _, fv in featureViews do
		fv.view:Destroy()
	end
	table.clear(featureViews)
	for _, f in map.features do
		Renderer.addFeatureView(f)
	end
	-- Forget what every pooled cell shows; the same tile coords mean different
	-- tiles on the new map.
	for _, g in grids do
		for i = 1, #g.cellX do
			g.cellX[i] = math.huge
			g.cellY[i] = math.huge
			g.cells[i].Visible = false
		end
	end
	lastTx0, lastTy0 = math.huge, math.huge
end

local function assignCell(g: GridLayer, i: number, tx: number, ty: number)
	g.cellX[i], g.cellY[i] = tx, ty
	local v = g.cells[i]
	local id = g.lookup(tx, ty)
	if not id then
		v.Visible = false
		return
	end
	local s = Renderer.scale
	local variant = tileHash(tx, ty)
	SpriteView.apply(v, id, s, nil, variant)
	-- Tall sprites (trellis crops, scarecrows: 16x32) rise above their tile.
	local rs = Sprites.get(id).rectSize
	local extra = if rs and rs.Y > TS then rs.Y - TS else 0
	v.Size = UDim2.fromOffset(TS * s, (TS + extra) * s)
	local frames = SpriteView.frameCount(id)
	if frames > 1 then
		SpriteView.setFrame(v, (math.max(animTick, 0) + variant) % frames + 1)
	end
	v.Position = UDim2.fromOffset(tx * TS * s, (ty * TS - extra) * s)
	if g.sortByRow then
		v.ZIndex = (ty + 1) * TS
	end
	v.Visible = true
end

local function refreshGrids(tx0: number, ty0: number)
	for _, g in grids do
		if g.enabled then
			for ty = ty0, ty0 + rows - 1 do
				local rowBase = (ty % rows) * cols + 1
				for tx = tx0, tx0 + cols - 1 do
					local i = rowBase + tx % cols
					if g.cellX[i] ~= tx or g.cellY[i] ~= ty then
						assignCell(g, i, tx, ty)
					end
				end
			end
		end
	end
end

-- Redraws a tile (and its neighbors, whose edges may change) on every grid
-- layer after objects or ground change.
function Renderer.refreshTile(tx: number, ty: number)
	for _, g in grids do
		for y = ty - 1, ty + 1 do
			for x = tx - 1, tx + 1 do
				local i = (y % rows) * cols + x % cols + 1
				if g.cellX[i] == x and g.cellY[i] == y then
					assignCell(g, i, x, y)
				end
			end
		end
	end
end

function Renderer.setDebugSolid(on: boolean)
	local g = debugGrid
	g.enabled = on
	g.frame.Visible = on
	for i = 1, #g.cellX do
		g.cellX[i] = math.huge
	end
	lastTx0 = math.huge
end

function Renderer.setHighlight(tx: number?, ty: number?)
	if tx and ty then
		local s = Renderer.scale
		highlight.Position = UDim2.fromOffset(tx * TS * s, ty * TS * s)
		highlight.Visible = true
	else
		highlight.Visible = false
	end
end

-- camX/camY: top-left of the view in source pixels (already whole pixels).
-- playerBox: the local player's sprite rect in source pixels, for canopy fading.
function Renderer.update(camX: number, camY: number, playerBox: { number }?)
	local map = Renderer.map
	local content = Renderer.content
	if not map or not content then
		return
	end
	local s = Renderer.scale
	content.Position = UDim2.fromOffset(-camX * s, -camY * s)
	Renderer.layers.Glow.Position = content.Position

	local margin = Config.Render.ViewMarginTiles
	local tx0 = math.floor(camX / TS) - margin
	local ty0 = math.floor(camY / TS) - margin
	if tx0 ~= lastTx0 or ty0 ~= lastTy0 then
		lastTx0, lastTy0 = tx0, ty0
		refreshGrids(tx0, ty0)
	end

	-- Features: cull to the view and fade the ones covering the player.
	local vx0, vy0 = camX - TS * 2, camY - TS * 2
	local vx1, vy1 = camX + viewW + TS * 2, camY + viewH + TS * 2
	local fadeT = Config.Render.AboveFadeTransparency
	local visible = 0
	for _, fv in featureViews do
		local f = fv.f
		local fx0, fy0 = f.x * TS, f.y * TS
		local fx1, fy1 = fx0 + f.w * TS, fy0 + f.h * TS
		local on = fx1 > vx0 and fx0 < vx1 and fy1 > vy0 and fy0 < vy1
		fv.view.Visible = on
		if on then
			visible += 1
			if f.fade then
				local covered = false
				if playerBox then
					covered = playerBox[3] > fx0 and playerBox[1] < fx1 and playerBox[4] > fy0 and playerBox[2] < fy1
				end
				SpriteView.setTransparency(fv.view, if covered then fadeT else 0)
			end
		end
	end
	Renderer.stats.visibleFeatures = visible
	Renderer.animate(os.clock())
end

-- Steps tile animations (water shimmer) and tree sway. Each tile/tree has
-- its own phase so the world doesn't pulse in sync.
function Renderer.animate(now: number)
	local tick = math.floor(now / Config.Render.AnimFrameTime)
	if tick ~= animTick then
		animTick = tick
		-- Ground (water) and objects (artifact spots) can animate.
		for _, gi in { 1, 3 } do
			local g = grids[gi]
			for i, v in g.cells do
				if v.Visible then
					local id = SpriteView.spriteId(v)
					local n = if id then SpriteView.frameCount(id) else 1
					if n > 1 then
						SpriteView.setFrame(v, (tick + tileHash(g.cellX[i], g.cellY[i])) % n + 1)
					end
				end
			end
		end
	end
	local sway = math.floor(now / Config.Render.SwayFrameTime)
	local swayChanged = sway ~= swayTick
	swayTick = sway
	for _, fv in featureViews do
		local f = fv.f
		if fv.view.Visible and (swayChanged or f.frameTime) then
			local n = SpriteView.frameCount(f.sprite)
			if n > 1 then
				local step = if f.frameTime then math.floor(now / f.frameTime) else sway + math.floor(f.x * 3 + f.y)
				local frame = step % n + 1
				if fv.frame ~= frame then -- fast features (fountains) only update on a new frame
					fv.frame = frame
					SpriteView.setFrame(fv.view, frame)
				end
			end
		end
	end
end

-- Input position (same space as AbsolutePosition) -> source-pixel world position.
function Renderer.screenToWorld(screen: Vector2, camX: number, camY: number): (number, number)
	local root = Renderer.root :: Frame
	local rel = screen - root.AbsolutePosition
	return camX + rel.X / Renderer.scale, camY + rel.Y / Renderer.scale
end

return Renderer

--!strict
-- Client side of farming (Phase 4): applies the server's tile changes (soil,
-- crops, fertilizer, cleared debris) and runtime features (giant crops), and
-- sends tool / seed / fertilizer use. The hoe and watering can charge while
-- the Use button is held once they are upgraded (tier 2+).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Tiles = require(ReplicatedStorage.Tiles)
local Items = require(ReplicatedStorage.Items)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Renderer = require(script.Parent.Renderer)
local SpriteView = require(script.Parent.SpriteView)
local PlayerController = require(script.Parent.PlayerController)
local Input = require(script.Parent.Input)

local F = Config.Farming
local TS = Config.Render.TileSize
local LAYER = { ground = "Ground", decor = "Decor", objects = "Objects" }

local FarmClient = {}

local runtime: { [string]: { [string]: TileMap.Feature } } = {} -- mapId -> key -> feature

------------------------------------------------------------------ tiles from the server

local function applyTile(mapId: string, x: number, y: number, layer: string, name: string | false)
	local map = MapLoader.get(mapId)
	if not map or not TileMap.inBounds(map, x, y) or not LAYER[layer] then
		return
	end
	local id = if name then Tiles.id(LAYER[layer], name) else 0
	if layer == "objects" then
		TileMap.setObject(map, x, y, id)
	elseif layer == "ground" then
		TileMap.setGround(map, x, y, id)
	else
		map.decor[TileMap.index(map, x, y)] = id
	end
	if Renderer.map == map then
		Renderer.refreshTile(x, y)
	end
end

local function setSolid(map: TileMap.Map, f: TileMap.Feature, on: boolean)
	local s = f.solid
	if not s then
		return
	end
	for ty = s.y, s.y + s.h - 1 do
		for tx = s.x, s.x + s.w - 1 do
			if TileMap.inBounds(map, tx, ty) then
				local i = TileMap.index(map, tx, ty)
				map.featureSolid[i] = on
				TileMap.setObject(map, tx, ty, map.objects[i])
			end
		end
	end
end

local function applyFeature(mapId: string, k: string, f: TileMap.Feature | false)
	local map = MapLoader.get(mapId)
	if not map then
		return
	end
	runtime[mapId] = runtime[mapId] or {}
	local old = runtime[mapId][k]
	if old then
		setSolid(map, old, false)
		local i = table.find(map.features, old)
		if i then
			table.remove(map.features, i)
		end
		if Renderer.map == map then
			Renderer.removeFeatureView(old)
		end
		runtime[mapId][k] = nil
	end
	if f then
		runtime[mapId][k] = f
		table.insert(map.features, f)
		setSolid(map, f, true)
		if Renderer.map == map then
			Renderer.addFeatureView(f)
		end
	end
end

------------------------------------------------------------------ swing effect

-- A quick arc of the tool's icon beside the player so a swing reads clearly.
local function swingFX(item: Items.Item)
	local c = PlayerController.character
	local layer = Renderer.layers.Above
	if not c or not layer then
		return
	end
	local s = Renderer.scale
	local dir = c.facing
	local ox = if dir == "Left" then -10 elseif dir == "Right" then 10 else 6
	local oy = if dir == "Up" then -26 elseif dir == "Down" then -8 else -14
	local v = SpriteView.create(nil)
	SpriteView.apply(v, item.sprite, s)
	v.AnchorPoint = Vector2.new(0.5, 0.9)
	v.Size = UDim2.fromOffset(TS * s, TS * s)
	v.Position = UDim2.fromOffset((c.x + ox) * s, (c.y + oy) * s)
	v.ZIndex = 50
	local flip = dir == "Left"
	v.Rotation = if flip then 60 else -60
	v.Parent = layer
	local t = TweenService:Create(v, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = if flip then -50 else 50 })
	t:Play()
	task.delay(0.22, function()
		v:Destroy()
	end)
end

------------------------------------------------------------------ use

local charging: { item: Items.Item, tx: number, ty: number, started: number }? = nil

local function send(item: Items.Item, tx: number, ty: number, charge: number)
	if item.tool then
		swingFX(item)
	end
	Remotes.get("FarmAction"):FireServer("use", tx, ty, charge)
end

-- Use the selected item (tool, seed or fertilizer) on a tile. Returns true if
-- farming handled it.
function FarmClient.use(item: Items.Item, tx: number, ty: number): boolean
	if not (item.tool or item.crop or item.fertilizer) then
		return false
	end
	local tool = item.tool
	local chargeable = tool and (tool.kind == "Hoe" or tool.kind == "WateringCan") and tool.tier > 1
	if chargeable then
		charging = { item = item, tx = tx, ty = ty, started = os.clock() }
		local mine = charging
		task.delay(F.ChargeTime * tool.tier + 0.5, function() -- touch buttons never "release"
			if charging == mine then
				FarmClient.release()
			end
		end)
	else
		send(item, tx, ty, 0)
	end
	return true
end

function FarmClient.release()
	local ch = charging
	if not ch then
		return
	end
	charging = nil
	local level = math.floor((os.clock() - ch.started) / F.ChargeTime)
	send(ch.item, ch.tx, ch.ty, level)
end

-- Interact on a ready crop harvests it. Returns true if a crop was there.
function FarmClient.harvestAt(map: TileMap.Map, tx: number, ty: number): boolean
	local def = Tiles.def("Objects", TileMap.get(map, "objects", tx, ty))
	if def and (string.sub(def.name, 1, 5) == "Crop_") then
		Remotes.get("FarmAction"):FireServer("harvest", tx, ty)
		return true
	end
	return false
end

function FarmClient.init()
	Remotes.get("TilesChanged").OnClientEvent:Connect(function(list: { { any } })
		for _, t in list do
			applyTile(t[1], t[2], t[3], t[4], t[5])
		end
	end)
	Remotes.get("FeaturesChanged").OnClientEvent:Connect(applyFeature)
	Input.UseReleased:Connect(FarmClient.release)
end

return FarmClient

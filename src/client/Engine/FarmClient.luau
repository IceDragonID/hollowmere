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
local Trees = require(ReplicatedStorage.Trees)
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
local runtimeSet: { [TileMap.Feature]: boolean } = {} -- every runtime feature (never taken for a built-in one)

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

-- Takes the map's own feature with this key out: a runtime one replaces or
-- hides it (a felled or fruiting tree).
local function removeBuiltIn(map: TileMap.Map, k: string)
	for i = #map.features, 1, -1 do
		local f = map.features[i]
		if f.key == k and not runtimeSet[f] then
			table.remove(map.features, i)
			setSolid(map, f, false)
			if Renderer.map == map then
				Renderer.removeFeatureView(f)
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
		runtimeSet[old] = nil
	end
	removeBuiltIn(map, k)
	if f then
		runtime[mapId][k] = f
		runtimeSet[f] = true
		table.insert(map.features, f)
		setSolid(map, f, true)
		if Renderer.map == map then
			Renderer.addFeatureView(f)
		end
	end
end

-- The feature (built-in or runtime) shown under a key on a map.
function FarmClient.featureByKey(map: TileMap.Map, k: string): TileMap.Feature?
	for _, f in map.features do
		if f.key == k then
			return f
		end
	end
	return nil
end

------------------------------------------------------------------ tree effects

-- "chop": the canopy shivers. "shake": it sways and a few leaves drop.
-- "fall": a copy of the canopy topples away from the player and fades
-- while the real one disappears.
local function treeFX(mapId: string, x: number, y: number, what: string)
	local map = Renderer.map
	if not map or map.id ~= mapId then
		return
	end
	local f = FarmClient.featureByKey(map, Trees.key(x, y))
	local view = f and Renderer.viewFor(f)
	if not f or not view then
		return
	end
	if what == "fall" then
		local ghost = view:Clone()
		ghost.Parent = view.Parent
		ghost.ZIndex = view.ZIndex + 1
		local c = PlayerController.character
		local dir = if c and c.x > (x + 0.5) * TS then -1 else 1 -- away from the player
		local h = ghost.AbsoluteSize.Y / 2
		local base = ghost.Position
		local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(ghost, info, {
			Rotation = 85 * dir,
			Position = base + UDim2.fromOffset(dir * h, h),
		}):Play()
		task.delay(0.6, function()
			TweenService:Create(ghost, TweenInfo.new(0.4), { ImageTransparency = 1 }):Play()
		end)
		task.delay(1.1, function()
			ghost:Destroy()
		end)
		return
	end
	local swings = if what == "shake" then { 4, -4, 3, -2, 0 } else { 2, -2, 0 }
	task.spawn(function()
		for _, r in swings do
			if not view.Parent then
				return
			end
			view.Rotation = r
			task.wait(0.06)
		end
	end)
	if what == "shake" then -- a few leaves flutter down
		local s = Renderer.scale
		for i = 1, 4 do
			local leaf = Instance.new("Frame")
			leaf.BorderSizePixel = 0
			leaf.BackgroundColor3 = Color3.fromRGB(90, 170, 60)
			leaf.Size = UDim2.fromOffset(2 * s, 2 * s)
			local lx, ly = (x - 1 + 0.5 + i * 0.5) * TS * s, (y - 2 + (i % 2) * 0.5) * TS * s
			leaf.Position = UDim2.fromOffset(lx, ly)
			leaf.ZIndex = view.ZIndex + 1
			leaf.Parent = view.Parent
			TweenService:Create(leaf, TweenInfo.new(0.9, Enum.EasingStyle.Sine), {
				Position = UDim2.fromOffset(lx + (if i % 2 == 0 then 6 else -6) * s, ly + TS * 1.4 * s),
				BackgroundTransparency = 1,
			}):Play()
			task.delay(1, function()
				leaf:Destroy()
			end)
		end
	end
end

------------------------------------------------------------------ well and fountain effects

-- Where the water sits inside each drawing (fractions of the sprite).
local WATER_SPOT = {
	well = { 0.5, 0.69 }, -- the well mouth
	fountain = { 0.5, 0.62 }, -- the basin
}

local function droplet(parent: GuiObject, z: number, x: number, y: number, color: Color3, size: number): Frame
	local d = Instance.new("Frame")
	d.BorderSizePixel = 0
	d.BackgroundColor3 = color
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Size = UDim2.fromOffset(size, size)
	d.Position = UDim2.fromOffset(x, y)
	d.ZIndex = z
	d.Parent = parent
	return d
end

-- "fill" / "drink": a splash leaps from the water. "wish": a coin arcs in and
-- ripples spread. "coin": a glint rises back out of the basin.
local function waterFX(mapId: string, kind: string, what: string)
	local map = Renderer.map
	if not map or map.id ~= mapId then
		return
	end
	local f = FarmClient.featureByKey(map, kind)
	local view = f and Renderer.viewFor(f)
	local spot = WATER_SPOT[kind]
	if not f or not view or not spot or not view.Parent then
		return
	end
	local parent = view.Parent :: GuiObject
	local s = Renderer.scale
	local pos, size = view.AbsolutePosition - parent.AbsolutePosition, view.AbsoluteSize
	local cx, cy = pos.X + size.X * spot[1], pos.Y + size.Y * spot[2]
	local z = view.ZIndex + 1
	if what == "wish" or what == "coin" then
		local gold = Color3.fromRGB(240, 200, 90)
		local c = PlayerController.character
		local fromX = if c then c.x * s else cx
		local fromY = if c then (c.y - 16) * s else cy
		if what == "wish" then
			local coin = droplet(parent, z, fromX, fromY, gold, 3 * s)
			TweenService:Create(coin, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset((fromX + cx) / 2, cy - size.Y * 0.35),
			}):Play()
			task.delay(0.35, function()
				TweenService:Create(coin, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromOffset(cx + 4 * s, cy),
				}):Play()
			end)
			task.delay(0.7, function()
				coin:Destroy()
				for i = 1, 2 do -- ripples
					task.delay((i - 1) * 0.2, function()
						local ring = droplet(parent, z, cx + 4 * s, cy, Color3.fromRGB(220, 245, 240), 2 * s)
						ring.BackgroundTransparency = 1
						local stroke = Instance.new("UIStroke")
						stroke.Color = Color3.fromRGB(220, 245, 240)
						stroke.Thickness = math.max(1, s * 0.6)
						stroke.Parent = ring
						local corner = Instance.new("UICorner")
						corner.CornerRadius = UDim.new(1, 0)
						corner.Parent = ring
						TweenService:Create(ring, TweenInfo.new(0.7), { Size = UDim2.fromOffset(16 * s, 6 * s) }):Play()
						TweenService:Create(stroke, TweenInfo.new(0.7), { Transparency = 1 }):Play()
						task.delay(0.75, function()
							ring:Destroy()
						end)
					end)
				end
			end)
		else
			local glint = droplet(parent, z, cx, cy, gold, 3 * s)
			TweenService:Create(glint, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(cx, cy - size.Y * 0.5),
				BackgroundTransparency = 1,
				Rotation = 180,
			}):Play()
			task.delay(0.85, function()
				glint:Destroy()
			end)
		end
		return
	end
	-- splash: drops leap up and fall back
	local colors = { Color3.fromRGB(198, 237, 226), Color3.fromRGB(100, 183, 197), Color3.fromRGB(240, 250, 245) }
	for i = 1, 8 do
		local dx = (i - 4.5) * 1.6 * s
		local d = droplet(parent, z, cx + dx * 0.3, cy, colors[i % #colors + 1], (if i % 3 == 0 then 2 else 1.5) * s)
		local up = (8 + (i * 7) % 6) * s
		TweenService:Create(d, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(cx + dx, cy - up),
		}):Play()
		task.delay(0.22, function()
			TweenService:Create(d, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromOffset(cx + dx * 1.4, cy + 2 * s),
				BackgroundTransparency = 1,
			}):Play()
		end)
		task.delay(0.55, function()
			d:Destroy()
		end)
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
	if not (item.tool or item.crop or item.fertilizer or item.tapper or item.crabPot or item.bait or Trees.forItem(item.id)) then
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

-- Interact on a crop, forage, berry bush or tree trunk: the server works out
-- what that means (harvest, pick up, pick berries, shake, empty a tapper).
local HANDS = { Crop_ = true, Forage = true, Bush_ = true, CrabPo = true }
function FarmClient.harvestAt(map: TileMap.Map, tx: number, ty: number): boolean
	local def = Tiles.def("Objects", TileMap.get(map, "objects", tx, ty))
	if def and (HANDS[string.sub(def.name, 1, 5)] or HANDS[string.sub(def.name, 1, 6)] or Trees.isTrunk(def.name)) then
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
	Remotes.get("TreeFX").OnClientEvent:Connect(treeFX)
	Remotes.get("WaterFX").OnClientEvent:Connect(waterFX)
	Input.UseReleased:Connect(FarmClient.release)
end

return FarmClient

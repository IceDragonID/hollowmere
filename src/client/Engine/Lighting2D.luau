--!strict
-- Time-of-day lighting: a full-screen tint (dawn, day, sunset, night), a
-- gray overlay on rainy/stormy/snowy days, and soft glows from lamps and
-- windows that fade in at dusk. Glows draw above the tint so they read as
-- light sources.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Renderer = require(script.Parent.Renderer)
local SpriteView = require(script.Parent.SpriteView)
local ClientState = require(script.Parent.ClientState)

local L = Config.Lighting
local TS = Config.Render.TileSize

local Lighting2D = {}

local weatherTint: Frame
local glows: { { view: ImageLabel, light: TileMap.Light } } = {}
local currentMap: TileMap.Map? = nil
local currentScale = 0

function Lighting2D.init()
	weatherTint = Instance.new("Frame")
	weatherTint.Name = "WeatherTint"
	weatherTint.BorderSizePixel = 0
	weatherTint.Size = UDim2.fromScale(1, 1)
	weatherTint.BackgroundColor3 = L.RainTint
	weatherTint.BackgroundTransparency = 1
	weatherTint.ZIndex = 0
	weatherTint.Parent = Renderer.layers.Weather
end

-- Tint color and transparency for a minute of the day.
function Lighting2D.sample(minutes: number): (Color3, number)
	local keys = L.Keys
	if minutes <= keys[1][1] then
		return keys[1][2], keys[1][3]
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if minutes <= b[1] then
			local k = (minutes - a[1]) / (b[1] - a[1])
			return (a[2] :: Color3):Lerp(b[2], k), a[3] + (b[3] - a[3]) * k
		end
	end
	local last = keys[#keys]
	return last[2], last[3]
end

local function rebuildGlows(map: TileMap.Map)
	for _, g in glows do
		g.view:Destroy()
	end
	table.clear(glows)
	local s = Renderer.scale
	-- Clip light to the map so it never spills into the void outside walls.
	local layer = Renderer.layers.Glow
	layer.Size = UDim2.fromOffset(map.width * TS * s, map.height * TS * s)
	layer.ClipsDescendants = true
	for _, light in map.lights do
		local v = SpriteView.create(nil)
		v.Name = "Glow"
		SpriteView.apply(v, "Glow", s)
		local size = light.r * 2 * TS * s
		v.Size = UDim2.fromOffset(size, size)
		v.Position = UDim2.fromOffset((light.x - light.r) * TS * s, (light.y - light.r) * TS * s)
		v.Visible = false
		v.Parent = Renderer.layers.Glow
		table.insert(glows, { view = v, light = light })
	end
	currentMap = map
	currentScale = s
end

function Lighting2D.update()
	local map = Renderer.map
	if not map then
		return
	end
	if map ~= currentMap or Renderer.scale ~= currentScale then
		rebuildGlows(map)
	end
	local w = ClientState.world
	local minutes = ClientState.exactMinutes()
	local color, t = Lighting2D.sample(minutes)
	if not map.outdoor then
		t += (1 - t) * L.IndoorLighten
	end
	local tint = Renderer.layers.Tint
	tint.BackgroundColor3 = color
	tint.BackgroundTransparency = t

	local rainT = L.RainTransparency[w.weather]
	weatherTint.BackgroundTransparency = if map.outdoor and rainT then rainT else 1

	-- Lights fade in at dusk; on dark rainy days they're dimly on all day.
	local night = math.clamp((minutes - L.GlowStart) / (L.GlowFull - L.GlowStart), 0, 1)
	if map.outdoor and rainT then
		night = math.max(night, L.GlowRainyDay)
	end
	local alpha = 1 - night * 0.85
	for _, g in glows do
		g.view.Visible = night > 0
		g.view.ImageTransparency = alpha
	end
end

return Lighting2D

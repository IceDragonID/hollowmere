--!strict
-- Screen-space weather particles: rain, storm rain, snow, and wind-blown
-- leaves (spring/fall). Only on outdoor maps. Lightning flashes come from
-- the server (WeatherEvent) so every player sees the same strikes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Renderer = require(script.Parent.Renderer)
local Camera2D = require(script.Parent.Camera2D)
local ClientState = require(script.Parent.ClientState)

local WeatherFX = {}

type Particle = { frame: Frame, x: number, y: number, vx: number, vy: number, phase: number }

local particles: { Particle } = {}
local kind = "" -- what the pool is set up for
local flash: Frame
local rng = Random.new()

local LEAF_COLORS = {
	Spring = { Color3.fromRGB(120, 190, 90), Color3.fromRGB(240, 170, 200) },
	Fall = { Color3.fromRGB(220, 120, 50), Color3.fromRGB(190, 70, 40), Color3.fromRGB(230, 180, 70) },
}

local function clear()
	for _, p in particles do
		p.frame:Destroy()
	end
	table.clear(particles)
end

local function spawnAt(p: Particle, w: number, h: number, anywhere: boolean)
	p.x = rng:NextNumber(-40, w + 40)
	p.y = if anywhere then rng:NextNumber(0, h) else rng:NextNumber(-60, -5)
end

local function setup(newKind: string)
	clear()
	local count = Config.Weather.Particles[newKind]
	if not count then
		return
	end
	local s = Renderer.scale
	local size = (Renderer.root :: Frame).AbsoluteSize
	local season = Config.Time.Seasons[ClientState.world.season]
	for _ = 1, count do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.ZIndex = 2
		local p: Particle = { frame = f, x = 0, y = 0, vx = 0, vy = 0, phase = rng:NextNumber(0, math.pi * 2) }
		if newKind == "Rainy" or newKind == "Stormy" then
			f.Size = UDim2.fromOffset(s, 5 * s)
			f.BackgroundColor3 = Color3.fromRGB(180, 210, 245)
			f.BackgroundTransparency = 0.35
			local speed = if newKind == "Stormy" then 1.35 else 1
			p.vx, p.vy = -28 * s * speed, rng:NextNumber(150, 190) * s * speed
		elseif newKind == "Snowy" then
			local px = if rng:NextNumber() < 0.3 then 2 else 1
			f.Size = UDim2.fromOffset(px * s, px * s)
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			f.BackgroundTransparency = 0.1
			p.vx, p.vy = rng:NextNumber(-6, 6) * s, rng:NextNumber(14, 26) * s
		else -- Windy: leaves
			local colors = LEAF_COLORS[season] or LEAF_COLORS.Spring
			f.Size = UDim2.fromOffset(3 * s, 2 * s)
			f.BackgroundColor3 = colors[rng:NextInteger(1, #colors)]
			p.vx, p.vy = rng:NextNumber(70, 110) * s, rng:NextNumber(18, 34) * s
		end
		spawnAt(p, size.X, size.Y, true)
		f.Parent = Renderer.layers.Weather
		table.insert(particles, p)
	end
end

function WeatherFX.flash()
	local map = Renderer.map
	if not map or not map.outdoor then
		return
	end
	flash.BackgroundTransparency = 0.25
	TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	Camera2D.shake(1.5)
end

function WeatherFX.init()
	flash = Instance.new("Frame")
	flash.Name = "LightningFlash"
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.fromRGB(235, 240, 255)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 10
	flash.Parent = Renderer.layers.Weather
	Remotes.get("WeatherEvent").OnClientEvent:Connect(function(event: string)
		if event == "lightning" then
			WeatherFX.flash()
		end
	end)
end

function WeatherFX.update(dt: number)
	local map = Renderer.map
	local want = if map and map.outdoor then ClientState.world.weather else ""
	want = want .. "@" .. Renderer.scale
	if want ~= kind then
		setup(want:split("@")[1])
		kind = want
	end
	if #particles == 0 then
		return
	end
	local size = (Renderer.root :: Frame).AbsoluteSize
	local t = os.clock()
	for _, p in particles do
		p.x += p.vx * dt
		p.y += p.vy * dt
		local sway = if p.vx > 50 or p.vx < -20 then 0 else math.sin(t * 1.5 + p.phase) * 8
		if p.y > size.Y + 10 or p.x > size.X + 50 or p.x < -60 then
			spawnAt(p, size.X, size.Y, false)
			if p.vx > 50 then -- leaves enter from the left edge too
				p.x = rng:NextNumber(-60, size.X * 0.6)
			end
		end
		p.frame.Position = UDim2.fromOffset(math.floor(p.x + sway), math.floor(p.y))
	end
end

return WeatherFX

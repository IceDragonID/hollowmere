--!strict
-- Follows a target point, clamped to the map edges (maps smaller than the
-- screen are centered). Supports screen shake. Output is whole source pixels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)

local TS = Config.Render.TileSize

local Camera2D = {}

Camera2D.x = 0
Camera2D.y = 0

local shakeAmount = 0
local rng = Random.new()

-- Adds shake (in source pixels). Repeated calls keep the strongest value.
function Camera2D.shake(intensity: number)
	shakeAmount = math.max(shakeAmount, intensity)
end

local function axis(target: number, view: number, mapSize: number): number
	if mapSize <= view then
		return (mapSize - view) / 2
	end
	return math.clamp(target - view / 2, 0, mapSize - view)
end

-- targetX/Y: point to center (source px). Map size in tiles. View size in source px.
function Camera2D.update(dt: number, targetX: number, targetY: number, mapW: number, mapH: number, viewW: number, viewH: number)
	local x = axis(targetX, viewW, mapW * TS)
	local y = axis(targetY, viewH, mapH * TS)
	if shakeAmount > 0.05 then
		x += rng:NextNumber(-shakeAmount, shakeAmount)
		y += rng:NextNumber(-shakeAmount, shakeAmount)
		shakeAmount = math.max(0, shakeAmount - Config.Camera.ShakeDecay * dt * math.max(1, shakeAmount))
	else
		shakeAmount = 0
	end
	Camera2D.x = math.floor(x + 0.5)
	Camera2D.y = math.floor(y + 0.5)
end

return Camera2D

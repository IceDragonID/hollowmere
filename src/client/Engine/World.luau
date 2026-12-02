--!strict
-- Client side of the world: which map is loaded, warp transitions (fade out,
-- ask the server, load the new map, fade in), position reporting, and the
-- other players on the same map.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Signal = require(ReplicatedStorage.Util.Signal)
local Renderer = require(script.Parent.Renderer)
local Characters = require(script.Parent.Characters)
local PlayerController = require(script.Parent.PlayerController)

local World = {}

World.mapId = nil :: string?
World.MapLoaded = Signal.new() -- (mapId)

local fade: Frame
local warping = false
local warpStarted = 0
local Appearance = require(ReplicatedStorage.Appearance)

local others: { [string]: { c: Characters.Character, tx: number, ty: number, lookStr: string? } } = {}
local sendAccum = 0
local lastSent = ""

local function tweenFade(to: number)
	local t = TweenService:Create(fade, TweenInfo.new(Config.Warp.FadeTime), { BackgroundTransparency = to })
	t:Play()
	t.Completed:Wait()
end

local function clearOthers()
	for _, o in others do
		Characters.destroy(o.c)
	end
	table.clear(others)
end

-- Loads a map and puts the player on a tile. Called for every MapChanged.
local function loadMap(mapId: string, tx: number, ty: number, facing: string)
	local map = MapLoader.get(mapId)
	if not map then
		warn(`[World] Unknown map {mapId}`)
		return
	end
	if World.mapId ~= mapId then
		Renderer.setMap(map)
		clearOthers()
	end
	World.mapId = mapId
	PlayerController.place(map, tx, ty, facing)
	World.MapLoaded:Fire(mapId)
end

function World.init(gui: ScreenGui)
	fade = Instance.new("Frame")
	fade.Name = "Fade"
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 0
	fade.Size = UDim2.fromScale(1, 1)
	fade.ZIndex = 100
	fade.Parent = gui

	Remotes.get("MapChanged").OnClientEvent:Connect(function(mapId: string, tx: number, ty: number, facing: string)
		local sameMap = World.mapId == mapId
		if not sameMap and not warping then
			-- Server-initiated change (debug warp, first spawn): fade too.
			PlayerController.setFrozen("warp", true)
			tweenFade(0)
		end
		loadMap(mapId, tx, ty, facing)
		warping = false
		PlayerController.setFrozen("warp", false)
		if fade.BackgroundTransparency < 1 then
			task.spawn(tweenFade, 1)
		end
	end)

	Remotes.get("PlayerStates").OnClientEvent:Connect(function(states: { [string]: { any } })
		World.applyOthers(states)
	end)

	PlayerController.WarpTouched:Connect(function(index: number)
		World.requestWarp(index)
	end)

	-- Ask for our starting location now that we're listening.
	Remotes.get("RequestWarp"):FireServer(nil)
end

function World.requestWarp(index: number)
	if warping then
		return
	end
	warping = true
	warpStarted = os.clock()
	PlayerController.setFrozen("warp", true)
	task.spawn(function()
		tweenFade(0)
		Remotes.get("RequestWarp"):FireServer(index)
		-- If the server refuses (or the reply is lost), give control back.
		task.delay(3, function()
			if warping and os.clock() - warpStarted >= 2.9 then
				warping = false
				PlayerController.setFrozen("warp", false)
				tweenFade(1)
			end
		end)
	end)
end

-- Other players: states[userId] = { mapId, x, y, facing, moving, name }
function World.applyOthers(states: { [string]: { any } })
	local me = tostring(Players.LocalPlayer.UserId)
	local seen = {}
	for uid, st in states do
		if uid ~= me and st[1] == World.mapId then
			seen[uid] = true
			local o = others[uid]
			if not o then
				local c = Characters.new(nil, st[6])
				c.x, c.y = st[2], st[3]
				o = { c = c, tx = st[2], ty = st[3], lookStr = nil }
				others[uid] = o
			end
			-- Follow their appearance attribute (changes when they customize).
			local p = Players:GetPlayerByUserId(tonumber(uid) or 0)
			local lookStr = p and p:GetAttribute("Appearance")
			if type(lookStr) == "string" and lookStr ~= o.lookStr then
				o.lookStr = lookStr
				Characters.setLook(o.c, Appearance.decode(lookStr))
			end
			o.tx, o.ty = st[2], st[3]
			o.c.facing = st[4]
			o.c.moving = st[5]
		end
	end
	for uid, o in others do
		if not seen[uid] then
			Characters.destroy(o.c)
			others[uid] = nil
		end
	end
end

-- Per frame: smooth other players and send our position a few times a second.
function World.update(dt: number)
	local k = math.min(1, dt * Config.Network.RemoteLerp)
	for _, o in others do
		o.c.x += (o.tx - o.c.x) * k
		o.c.y += (o.ty - o.c.y) * k
	end

	local c = PlayerController.character
	if not c or not World.mapId or warping then
		return
	end
	sendAccum += dt
	if sendAccum >= 1 / Config.Network.MoveSendRate then
		sendAccum = 0
		local x, y = math.floor(c.x * 10) / 10, math.floor(c.y * 10) / 10
		local key = `{x},{y},{c.facing},{c.moving}`
		if key ~= lastSent then
			lastSent = key
			Remotes.get("MoveUpdate"):FireServer(x, y, c.facing, c.moving)
		end
	end
end

-- Current map table (or nil before the first spawn).
function World.map(): TileMap.Map?
	return if World.mapId then MapLoader.get(World.mapId) else nil
end

return World

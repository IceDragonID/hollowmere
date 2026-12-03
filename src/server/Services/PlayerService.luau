--!strict
-- Server-side player state for the 2D world: which map each player is on,
-- their last validated position, warps, and replication to other clients.
-- Clients predict movement; the server checks speed and owns map changes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Signal = require(ReplicatedStorage.Util.Signal)
local Appearance = require(ReplicatedStorage.Appearance)
local Shuttle = require(ReplicatedStorage.Shuttle)

local TS = Config.Render.TileSize

export type State = {
	map: string,
	x: number, -- feet, source px
	y: number,
	facing: string,
	moving: boolean,
	lastMove: number,
	lastWarp: number,
}

local PlayerService = {}

-- Fired as (player) when a client has finished loading and is listening to
-- remotes. Services send their initial state to the player here.
PlayerService.Ready = Signal.new()

-- Set by ShopService: returns a message if a warp onto `mapId` is refused
-- (a shop that is closed).
PlayerService.warpGuard = nil :: ((Player, string) -> string?)?

local states: { [Player]: State } = {}

local START_MAP, START_SPAWN = "Farmhouse", "Start"
local FACINGS = { Up = true, Down = true, Left = true, Right = true }

function PlayerService.get(player: Player): State?
	return states[player]
end

-- Moves a player to a tile on a map and tells their client. Used by warps,
-- debug commands, and later by sleeping/fainting/festivals.
function PlayerService.teleport(player: Player, mapId: string, tx: number, ty: number, facing: string?)
	local st = states[player]
	if not st or not MapLoader.get(mapId) then
		return
	end
	local cx, cy = TileMap.tileCenter(tx, ty)
	st.map, st.x, st.y = mapId, cx, cy + 4
	st.facing = facing or "Down"
	st.moving = false
	st.lastMove = os.clock()
	st.lastWarp = os.clock()
	Remotes.get("MapChanged"):FireClient(player, mapId, tx, ty, st.facing)
end

function PlayerService.teleportToSpawn(player: Player, mapId: string, spawnName: string?): boolean
	local map = MapLoader.get(mapId)
	if not map then
		return false
	end
	local sp = map.spawns[spawnName or "Default"] or map.spawns.Default
	if not sp then
		return false
	end
	PlayerService.teleport(player, mapId, sp.x, sp.y, sp.facing)
	return true
end

-- Hides the 3D character: anchored, invisible, no name tag.
local function hideCharacter(char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if root then
		root.Anchored = true
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local function hide(d: Instance)
		if d:IsA("BasePart") then
			d.Transparency = 1
			d.CanCollide = false
			d.CastShadow = false
		elseif d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	for _, d in char:GetDescendants() do
		hide(d)
	end
	char.DescendantAdded:Connect(hide)
end

-- Sets a player's look (replicates to every client as an attribute).
function PlayerService.setLook(player: Player, look: Appearance.Look)
	player:SetAttribute("Appearance", Appearance.encode(Appearance.sanitize(look)))
end

local function onPlayerAdded(player: Player)
	-- Until the Phase 6 creator, everyone gets a stable look from their UserId.
	PlayerService.setLook(player, Appearance.forUserId(player.UserId))
	states[player] = { map = START_MAP, x = 0, y = 0, facing = "Down", moving = false, lastMove = os.clock(), lastWarp = 0 }
	local map = MapLoader.get(START_MAP)
	if map then
		local sp = map.spawns[START_SPAWN]
		local cx, cy = TileMap.tileCenter(sp.x, sp.y)
		states[player].x, states[player].y = cx, cy + 4
		states[player].facing = sp.facing
	end
	player.CharacterAdded:Connect(hideCharacter)
	if player.Character then
		task.spawn(hideCharacter, player.Character)
	end
end

local function onMoveUpdate(player: Player, x: any, y: any, facing: any, moving: any)
	local st = states[player]
	if not st then
		return
	end
	if type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then
		return
	end
	if type(facing) ~= "string" or not FACINGS[facing] then
		return
	end
	local map = MapLoader.get(st.map)
	if not map or x < 0 or y < 0 or x > map.width * TS or y > map.height * TS then
		return
	end
	-- Speed check: allow generous slack for latency and debug speed (x3).
	local now = os.clock()
	local dt = math.max(now - st.lastMove, 1 / 30)
	local maxDist = Config.Player.WalkSpeed * TS * 3 * Config.Network.MaxSpeedTolerance * dt + TS * 2
	local dist = math.sqrt((x - st.x) ^ 2 + (y - st.y) ^ 2)
	if dist > maxDist then
		-- Too far: snap the client back to the last good tile.
		local tx, ty = TileMap.tileAt(st.x, st.y - Config.Player.HitboxHeight / 2)
		Remotes.get("MapChanged"):FireClient(player, st.map, tx, ty, st.facing)
		return
	end
	st.x, st.y, st.facing, st.moving = x, y, facing, moving == true
	st.lastMove = now
end

local function onRequestWarp(player: Player, index: any)
	local st = states[player]
	if not st then
		return
	end
	-- nil = "client is ready, tell me where I am".
	if index == nil then
		local tx, ty = TileMap.tileAt(st.x, st.y - Config.Player.HitboxHeight / 2)
		Remotes.get("MapChanged"):FireClient(player, st.map, tx, ty, st.facing)
		PlayerService.Ready:Fire(player)
		return
	end
	if type(index) ~= "number" then
		return
	end
	local map = MapLoader.get(st.map)
	local warp = map and map.warps[index]
	if not warp or os.clock() - st.lastWarp < Config.Warp.Cooldown then
		Remotes.get("Notify"):FireClient(player, "You can't go that way right now.")
		local tx, ty = TileMap.tileAt(st.x, st.y - Config.Player.HitboxHeight / 2)
		Remotes.get("MapChanged"):FireClient(player, st.map, tx, ty, st.facing)
		return
	end
	-- The player must be standing near the warp (last reported position).
	local tx, ty = TileMap.tileAt(st.x, st.y - Config.Player.HitboxHeight / 2)
	local near = tx >= warp.x - 2 and tx < warp.x + warp.w + 2 and ty >= warp.y - 2 and ty < warp.y + warp.h + 2
	if not near then
		Remotes.get("MapChanged"):FireClient(player, st.map, tx, ty, st.facing)
		return
	end
	local guard = PlayerService.warpGuard
	local refusal = guard and guard(player, warp.to)
	if refusal then
		Remotes.get("Notify"):FireClient(player, refusal)
		Remotes.get("MapChanged"):FireClient(player, st.map, tx, ty, st.facing)
		return
	end
	if not PlayerService.teleportToSpawn(player, warp.to, warp.spawn) then
		warn(`[PlayerService] Warp to missing map/spawn {warp.to}/{warp.spawn}`)
		Remotes.get("MapChanged"):FireClient(player, st.map, tx, ty, st.facing)
	end
end

-- Fast travel: the player must stand by a shuttle stop on their map.
local function onRequestShuttle(player: Player, dest: any)
	local st = states[player]
	if not st or type(dest) ~= "string" then
		return
	end
	local stop = Shuttle.find(dest)
	local map = MapLoader.get(st.map)
	if not stop or not map or stop.map == st.map or os.clock() - st.lastWarp < Config.Warp.Cooldown then
		return
	end
	local tx, ty = TileMap.tileAt(st.x, st.y - Config.Player.HitboxHeight / 2)
	local near = false
	for _, it in map.interactables do
		if it.kind == "shuttle" and math.abs(it.x - tx) <= Shuttle.RANGE and math.abs(it.y - ty) <= Shuttle.RANGE then
			near = true
			break
		end
	end
	if not near then
		Remotes.get("Notify"):FireClient(player, "You need to be at a shuttle stop.")
		return
	end
	if not PlayerService.teleportToSpawn(player, stop.map, Shuttle.SPAWN) then
		warn(`[PlayerService] Shuttle stop {stop.map} has no {Shuttle.SPAWN} spawn`)
	end
end

-- Sends every player's position to every client 10x per second. Clients
-- filter to their own map. Small for 4 players; revisit for bigger servers.
local function broadcastLoop()
	local remote = Remotes.get("PlayerStates")
	while true do
		task.wait(1 / Config.Network.MoveSendRate)
		local packet = {}
		for p, st in states do
			packet[tostring(p.UserId)] = { st.map, st.x, st.y, st.facing, st.moving, p.DisplayName }
		end
		if next(packet) and #Players:GetPlayers() > 1 then
			remote:FireAllClients(packet)
		end
	end
end

function PlayerService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		onPlayerAdded(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
	end)
	Remotes.get("MoveUpdate").OnServerEvent:Connect(onMoveUpdate)
	Remotes.get("RequestWarp").OnServerEvent:Connect(onRequestWarp)
	Remotes.get("RequestShuttle").OnServerEvent:Connect(onRequestShuttle)
	task.spawn(broadcastLoop)
end

return PlayerService

--!strict
-- Developer-only commands from the debug panel. Every command is checked
-- against Config.DebugUserIds (anyone is allowed in Studio playtests).
-- Later phases register their own commands:
--   DebugService.register("giveMoney", function(player, amount) ... end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local PlayerService = require(script.Parent.PlayerService)
local Appearance = require(ReplicatedStorage.Appearance)

local DebugService = {}

local commands: { [string]: (Player, ...any) -> () } = {}

function DebugService.isAllowed(player: Player): boolean
	return RunService:IsStudio() or Config.DebugUserIds[player.UserId] == true
end

function DebugService.register(name: string, fn: (Player, ...any) -> ())
	commands[name] = fn
end

-- warp <mapId> [spawnName]
DebugService.register("warp", function(player, mapId: any, spawnName: any)
	if type(mapId) ~= "string" then
		return
	end
	if not PlayerService.teleportToSpawn(player, mapId, if type(spawnName) == "string" then spawnName else nil) then
		Remotes.get("Notify"):FireClient(player, `No map called {mapId}`)
	end
end)

-- look <field> <value>: change one appearance field (preview for Phase 6).
DebugService.register("look", function(player, field: any, value: any)
	if type(field) ~= "string" then
		return
	end
	local look = Appearance.decode(player:GetAttribute("Appearance")) :: any
	look[field] = value
	PlayerService.setLook(player, look)
end)

-- tp <x> <y> on the current map
DebugService.register("tp", function(player, x: any, y: any)
	local st = PlayerService.get(player)
	if st and type(x) == "number" and type(y) == "number" then
		PlayerService.teleport(player, st.map, math.floor(x), math.floor(y), st.facing)
	end
end)

function DebugService.start()
	Remotes.get("DebugCommand").OnServerEvent:Connect(function(player: Player, name: any, ...: any)
		if not DebugService.isAllowed(player) then
			warn(`[DebugService] Rejected debug command from {player.Name} ({player.UserId})`)
			return
		end
		local fn = type(name) == "string" and commands[name]
		if not fn then
			return
		end
		local ok, err = pcall(fn, player, ...)
		if not ok then
			warn(`[DebugService] {name} failed: {err}`)
		end
	end)
end

return DebugService

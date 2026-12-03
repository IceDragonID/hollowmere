--!strict
-- Per-player energy, health and money. The server owns these; clients only
-- display what PlayerStats sends. Later phases call spendEnergy() for tool
-- use (Phase 4), damage() for combat (Phase 9), addMoney() for shipping and
-- shops (Phase 5). Saving arrives in Phase 6.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Signal = require(ReplicatedStorage.Util.Signal)
local PlayerService = require(script.Parent.PlayerService)
local DebugService = require(script.Parent.DebugService)

export type Stats = {
	energy: number,
	maxEnergy: number,
	health: number,
	maxHealth: number,
	money: number,
}

local PlayerStats = {}

-- Fired as (player, stats) after any change.
PlayerStats.Changed = Signal.new()

local stats: { [Player]: Stats } = {}

function PlayerStats.get(player: Player): Stats?
	return stats[player]
end

local function push(player: Player)
	local s = stats[player]
	if s then
		Remotes.get("PlayerStats"):FireClient(player, {
			energy = s.energy,
			maxEnergy = s.maxEnergy,
			health = s.health,
			maxHealth = s.maxHealth,
			money = s.money,
		})
		PlayerStats.Changed:Fire(player, s)
	end
end
PlayerStats.push = push

function PlayerStats.isExhausted(player: Player): boolean
	local s = stats[player]
	return s ~= nil and s.energy <= 0
end

-- Spends energy for an action. Energy may go below zero (exhausted); the
-- action still happens, matching the "no fail state" tone.
function PlayerStats.spendEnergy(player: Player, amount: number)
	local s = stats[player]
	if not s or amount <= 0 then
		return
	end
	local wasExhausted = s.energy <= 0
	s.energy = math.max(-s.maxEnergy, s.energy - amount)
	if not wasExhausted and s.energy <= 0 then
		Remotes.get("Notify"):FireClient(player, "You're exhausted. Time to get some sleep.")
	end
	push(player)
end

function PlayerStats.setEnergy(player: Player, value: number)
	local s = stats[player]
	if s then
		s.energy = math.clamp(value, -s.maxEnergy, s.maxEnergy)
		push(player)
	end
end

function PlayerStats.restoreEnergy(player: Player, amount: number)
	local s = stats[player]
	if s then
		PlayerStats.setEnergy(player, s.energy + amount)
	end
end

function PlayerStats.setHealth(player: Player, value: number)
	local s = stats[player]
	if s then
		s.health = math.clamp(value, 0, s.maxHealth)
		push(player)
	end
end

-- Adds (or with a negative delta, removes) money; never below 0.
-- Returns the amount actually changed.
function PlayerStats.addMoney(player: Player, delta: number): number
	local s = stats[player]
	if not s then
		return 0
	end
	local before = s.money
	s.money = math.max(0, math.floor(s.money + delta))
	push(player)
	return s.money - before
end

function PlayerStats.export(player: Player): { [string]: any }?
	local s = stats[player]
	return s and { money = s.money, energy = s.energy, maxEnergy = s.maxEnergy, health = s.health, maxHealth = s.maxHealth }
end

function PlayerStats.import(player: Player, data: { [string]: any })
	local s = stats[player]
	if not s or type(data) ~= "table" then
		return
	end
	s.maxEnergy = tonumber(data.maxEnergy) or s.maxEnergy
	s.maxHealth = tonumber(data.maxHealth) or s.maxHealth
	s.money = math.max(0, math.floor(tonumber(data.money) or s.money))
	s.energy = tonumber(data.energy) or s.maxEnergy
	s.health = tonumber(data.health) or s.maxHealth
	push(player)
end

local function onPlayerAdded(player: Player)
	stats[player] = {
		energy = Config.Energy.Max,
		maxEnergy = Config.Energy.Max,
		health = Config.Health.Max,
		maxHealth = Config.Health.Max,
		money = Config.Time.StartMoney,
	}
	push(player)
end

function PlayerStats.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		onPlayerAdded(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local old = stats[p] -- kept a moment so the save can read it
		task.delay(10, function()
			if stats[p] == old then
				stats[p] = nil
			end
		end)
	end)
	-- Resend once the client's UI is listening.
	PlayerService.Ready:Connect(push)

	DebugService.register("energy", function(player, value: any)
		if type(value) == "number" then
			PlayerStats.setEnergy(player, value)
		end
	end)
	DebugService.register("health", function(player, value: any)
		if type(value) == "number" then
			PlayerStats.setHealth(player, value)
		end
	end)
	DebugService.register("money", function(player, delta: any)
		if type(delta) == "number" then
			PlayerStats.addMoney(player, delta)
		end
	end)
end

return PlayerStats

--!strict
-- Client mirror of server state: world clock/calendar/weather and the local
-- player's stats. UI and effects read from here; nothing here is trusted by
-- the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Signal = require(ReplicatedStorage.Util.Signal)

local T = Config.Time

export type World = {
	minutes: number,
	day: number,
	season: number,
	year: number,
	weather: string,
	tomorrow: string,
	luck: number,
	paused: boolean,
}

export type Stats = { energy: number, maxEnergy: number, health: number, maxHealth: number, money: number }

local ClientState = {}

ClientState.world = {
	minutes = T.DayStart,
	day = 1,
	season = 1,
	year = 1,
	weather = "Sunny",
	tomorrow = "Sunny",
	luck = 0,
	paused = false,
} :: World

ClientState.stats = {
	energy = Config.Energy.Max,
	maxEnergy = Config.Energy.Max,
	health = Config.Health.Max,
	maxHealth = Config.Health.Max,
	money = 0,
} :: Stats

ClientState.sleep = { asleep = {}, awake = {} } :: { asleep: { string }, awake: { string } }

ClientState.WorldChanged = Signal.new() -- (world)
ClientState.StatsChanged = Signal.new() -- (stats)
ClientState.SleepChanged = Signal.new() -- (sleep)

local lastStepAt = os.clock()

-- Smooth time estimate for lighting: the last server minute plus progress
-- toward the next 10-minute step (stops while paused).
function ClientState.exactMinutes(): number
	local w = ClientState.world
	if w.paused then
		return w.minutes
	end
	local progress = math.clamp((os.clock() - lastStepAt) / T.SecondsPerStep, 0, 1)
	return math.min(w.minutes + progress * T.MinutesPerStep, T.DayEnd)
end

function ClientState.isExhausted(): boolean
	return ClientState.stats.energy <= 0
end

function ClientState.init()
	Remotes.get("WorldState").OnClientEvent:Connect(function(w: World)
		if w.minutes ~= ClientState.world.minutes then
			lastStepAt = os.clock()
		end
		ClientState.world = w
		ClientState.WorldChanged:Fire(w)
	end)
	Remotes.get("PlayerStats").OnClientEvent:Connect(function(s: Stats)
		ClientState.stats = s
		ClientState.StatsChanged:Fire(s)
	end)
	Remotes.get("SleepStatus").OnClientEvent:Connect(function(s)
		ClientState.sleep = s
		ClientState.SleepChanged:Fire(s)
	end)
end

return ClientState

--!strict
-- The in-game clock. Advances 10 game minutes every 7 real seconds from
-- 6:00 AM to 2:00 AM. Time pauses while a single player has a menu or
-- dialogue open (never in multiplayer, except when `hold()` is used for
-- cutscenes and day transitions). WorldState owns the calendar and reacts
-- to DayEndReached.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Signal = require(ReplicatedStorage.Util.Signal)

local T = Config.Time

local GameClock = {}

GameClock.minutes = T.DayStart
GameClock.Changed = Signal.new() -- (minutes) after every step or set
GameClock.DayEndReached = Signal.new() -- fired once when 2:00 AM arrives

local accum = 0
local pausedBy: { [Player]: boolean } = {}
local holds: { [string]: boolean } = {}
local dayEndFired = false

-- Single-player pause from menus/dialogue.
local function playerPaused(): boolean
	local players = Players:GetPlayers()
	return #players == 1 and pausedBy[players[1]] == true
end

function GameClock.isPaused(): boolean
	return next(holds) ~= nil or playerPaused()
end

-- Stops the clock for everyone until release(reason) (cutscenes, day change).
function GameClock.hold(reason: string)
	holds[reason] = true
	GameClock.Changed:Fire(GameClock.minutes)
end

function GameClock.release(reason: string)
	holds[reason] = nil
	GameClock.Changed:Fire(GameClock.minutes)
end

function GameClock.setMinutes(m: number)
	GameClock.minutes = math.clamp(m // T.MinutesPerStep * T.MinutesPerStep, T.DayStart, T.DayEnd)
	accum = 0
	dayEndFired = false
	GameClock.Changed:Fire(GameClock.minutes)
	if GameClock.minutes >= T.DayEnd then
		dayEndFired = true
		GameClock.DayEndReached:Fire()
	end
end

-- Called by WorldState when a new day begins.
function GameClock.resetForNewDay()
	GameClock.setMinutes(T.DayStart)
end

local function step()
	if GameClock.minutes >= T.DayEnd then
		return
	end
	GameClock.minutes += T.MinutesPerStep
	GameClock.Changed:Fire(GameClock.minutes)
	if GameClock.minutes >= T.DayEnd and not dayEndFired then
		dayEndFired = true
		GameClock.DayEndReached:Fire()
	end
end

function GameClock.start()
	RunService.Heartbeat:Connect(function(dt)
		if GameClock.isPaused() then
			return
		end
		accum += dt
		if accum >= T.SecondsPerStep then
			accum -= T.SecondsPerStep
			step()
		end
	end)

	Remotes.get("SetPaused").OnServerEvent:Connect(function(player: Player, paused: any)
		local was = GameClock.isPaused()
		pausedBy[player] = paused == true or nil
		if GameClock.isPaused() ~= was then
			GameClock.Changed:Fire(GameClock.minutes)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		pausedBy[p] = nil
	end)
end

return GameClock

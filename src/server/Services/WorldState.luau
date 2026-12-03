--!strict
-- Calendar, weather, daily luck and the overnight pipeline.
--
-- Later phases hook the night with:
--   WorldState.onOvernight("Crops", function(ctx) ... end)   -- Phase 4
-- Handlers run in registration order before the date changes; ctx has
-- `from` (the day that ended) and `to` (the day about to start).
-- DayStarted fires after the new date, weather and luck are set.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Signal = require(ReplicatedStorage.Util.Signal)
local Calendar = require(ReplicatedStorage.Util.Calendar)
local GameClock = require(script.Parent.GameClock)
local PlayerService = require(script.Parent.PlayerService)
local DebugService = require(script.Parent.DebugService)

local W = Config.Weather

local WorldState = {}

WorldState.date = { day = 1, season = 1, year = 1 } :: Calendar.Date
WorldState.weather = "Sunny"
WorldState.tomorrow = "Sunny"
WorldState.luck = 0

WorldState.DayStarted = Signal.new() -- (date)
WorldState.LightningStruck = Signal.new() -- (mapId, tx, ty); Phase 4 burns crops / charges rods

type Handler = { name: string, fn: (ctx: { from: Calendar.Date, to: Calendar.Date }) -> () }
local overnight: { Handler } = {}
local weatherOverrides: { (Calendar.Date) -> string? } = {}
local rng = Random.new()

function WorldState.onOvernight(name: string, fn: (ctx: { from: Calendar.Date, to: Calendar.Date }) -> ())
	table.insert(overnight, { name = name, fn = fn })
end

-- Lets festivals (Phase 18) force the weather for specific dates.
function WorldState.addWeatherOverride(fn: (Calendar.Date) -> string?)
	table.insert(weatherOverrides, fn)
end

function WorldState.export(): { [string]: any }
	return { date = WorldState.date, weather = WorldState.weather, tomorrow = WorldState.tomorrow, luck = WorldState.luck }
end

function WorldState.import(data: { [string]: any })
	if type(data) ~= "table" then
		return
	end
	local d = data.date
	if type(d) == "table" and type(d.day) == "number" and type(d.season) == "number" and type(d.year) == "number" then
		WorldState.date = { day = d.day, season = d.season, year = d.year }
	end
	WorldState.weather = if type(data.weather) == "string" then data.weather else "Sunny"
	WorldState.tomorrow = if type(data.tomorrow) == "string" then data.tomorrow else "Sunny"
	WorldState.luck = tonumber(data.luck) or 0
	WorldState.broadcast()
end

function WorldState.isRaining(): boolean
	return WorldState.weather == "Rainy" or WorldState.weather == "Stormy"
end

function WorldState.packet()
	local d = WorldState.date
	return {
		minutes = GameClock.minutes,
		day = d.day,
		season = d.season,
		year = d.year,
		weather = WorldState.weather,
		tomorrow = WorldState.tomorrow,
		luck = WorldState.luck,
		paused = GameClock.isPaused(),
	}
end

function WorldState.broadcast()
	Remotes.get("WorldState"):FireAllClients(WorldState.packet())
end

-- Picks the weather for a date: overrides first, then season odds.
function WorldState.rollWeather(date: Calendar.Date): string
	for _, fn in weatherOverrides do
		local w = fn(date)
		if w then
			return w
		end
	end
	if date.day == 1 then
		return "Sunny"
	end
	local chances = W.Chances[Calendar.seasonName(date.season)]
	local r = rng:NextNumber()
	for _, name in W.Types do
		local c = chances[name]
		if c then
			if r < c then
				return name
			end
			r -= c
		end
	end
	return "Sunny"
end

-- Runs the overnight pipeline and starts the next day.
function WorldState.advanceDay()
	local from = WorldState.date
	local to = Calendar.nextDay(from)
	for _, h in overnight do
		local ok, err = pcall(h.fn, { from = from, to = to })
		if not ok then
			warn(`[WorldState] Overnight handler {h.name} failed: {err}`)
		end
	end
	WorldState.date = to
	WorldState.weather = if to.day == 1 then WorldState.rollWeather(to) else WorldState.tomorrow
	WorldState.tomorrow = WorldState.rollWeather(Calendar.nextDay(to))
	WorldState.luck = rng:NextNumber(-W.LuckRange, W.LuckRange)
	GameClock.resetForNewDay()
	WorldState.broadcast()
	WorldState.DayStarted:Fire(to)
end

-- Random lightning while it storms. Clients flash the screen; Phase 4 uses
-- LightningStruck to hit crops on the farm (or charge lightning rods).
local function stormLoop()
	while true do
		local range = W.StormStrikeEvery
		task.wait(rng:NextNumber(range[1], range[2]))
		if WorldState.weather == "Stormy" and not GameClock.isPaused() then
			local tx, ty = rng:NextInteger(0, 79), rng:NextInteger(0, 64)
			Remotes.get("WeatherEvent"):FireAllClients("lightning", "Farm", tx, ty)
			WorldState.LightningStruck:Fire("Farm", tx, ty)
		end
	end
end

local function registerDebug()
	DebugService.register("time", function(_, minutes: any)
		if type(minutes) == "number" then
			GameClock.setMinutes(minutes)
		end
	end)
	DebugService.register("addTime", function(_, delta: any)
		if type(delta) == "number" then
			GameClock.setMinutes(GameClock.minutes + delta)
		end
	end)
	DebugService.register("weather", function(_, which: any, name: any)
		if type(name) == "string" and table.find(W.Types, name) then
			if which == "tomorrow" then
				WorldState.tomorrow = name
			else
				WorldState.weather = name
			end
			WorldState.broadcast()
		end
	end)
	DebugService.register("season", function(_, season: any)
		if type(season) == "number" and season >= 1 and season <= 4 then
			WorldState.date = { day = WorldState.date.day, season = math.floor(season), year = WorldState.date.year }
			WorldState.broadcast()
		end
	end)
	DebugService.register("day", function(_, day: any)
		if type(day) == "number" and day >= 1 and day <= Config.Time.DaysPerSeason then
			WorldState.date = { day = math.floor(day), season = WorldState.date.season, year = WorldState.date.year }
			WorldState.broadcast()
		end
	end)
	DebugService.register("hold", function(_, on: any)
		if on then
			GameClock.hold("debug")
		else
			GameClock.release("debug")
		end
	end)
end

function WorldState.start()
	WorldState.tomorrow = WorldState.rollWeather(Calendar.nextDay(WorldState.date))
	WorldState.luck = rng:NextNumber(-W.LuckRange, W.LuckRange)
	GameClock.Changed:Connect(WorldState.broadcast)
	PlayerService.Ready:Connect(function(player: Player)
		Remotes.get("WorldState"):FireClient(player, WorldState.packet())
	end)
	Players.PlayerAdded:Connect(WorldState.broadcast)
	registerDebug()
	task.spawn(stormLoop)
end

return WorldState

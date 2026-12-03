--!strict
-- Ending the day: going to bed, waiting for everyone (multiplayer), passing
-- out at 2:00 AM, and the overnight transition. The day ends when every
-- player is in bed, or at 2:00 AM for everyone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Calendar = require(ReplicatedStorage.Util.Calendar)
local GameClock = require(script.Parent.GameClock)
local WorldState = require(script.Parent.WorldState)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local DebugService = require(script.Parent.DebugService)

local E = Config.Energy

local SleepService = {}

local HOME_MAP, HOME_SPAWN = "Farmhouse", "Start"

local asleep: { [Player]: number } = {} -- player -> minute they went to bed
local transitioning = false

local function broadcastStatus()
	local a, w = {}, {}
	for _, p in Players:GetPlayers() do
		table.insert(if asleep[p] then a else w, p.DisplayName)
	end
	Remotes.get("SleepStatus"):FireAllClients({ asleep = a, awake = w })
end

-- The player must be on the home map within 2 tiles of a bed.
local function nearBed(player: Player): boolean
	local st = PlayerService.get(player)
	if not st or st.map ~= HOME_MAP then
		return false
	end
	local map = MapLoader.get(st.map)
	if not map then
		return false
	end
	local tx, ty = TileMap.tileAt(st.x, st.y - Config.Player.HitboxHeight / 2)
	for _, it in map.interactables do
		if it.kind == "bed" and math.abs(it.x - tx) <= 2 and math.abs(it.y - ty) <= 2 then
			return true
		end
	end
	return false
end

local function wakeFraction(player: Player, passedOut: boolean): number
	if passedOut then
		return E.WakePassedOut
	end
	if PlayerStats.isExhausted(player) then
		return E.WakeExhausted
	end
	local bedtime = asleep[player]
	if bedtime and bedtime >= Config.Time.Midnight then
		return E.WakeLate
	end
	return E.WakeFull
end

-- Ends the day for everyone. `atDayEnd` = triggered by 2:00 AM, so anyone
-- not in bed passes out.
-- Other services add to each player's morning screen (Phase 5: sales summary).
local morningInfo: { (Player, { [string]: any }) -> () } = {}
function SleepService.addMorningInfo(fn: (Player, { [string]: any }) -> ())
	table.insert(morningInfo, fn)
end

function SleepService.endDay(atDayEnd: boolean)
	if transitioning then
		return
	end
	transitioning = true
	GameClock.hold("dayTransition")
	Remotes.get("DayTransition"):FireAllClients("start")
	task.wait(1.2) -- let clients fade to black

	local messages: { [Player]: { string } } = {}
	local fractions: { [Player]: number } = {}
	for _, p in Players:GetPlayers() do
		local passedOut = atDayEnd and asleep[p] == nil
		local msgs = {}
		if passedOut then
			local s = PlayerStats.get(p)
			local loss = 0
			if s then
				loss = math.min(math.floor(s.money * Config.PassOut.MoneyLossFraction), Config.PassOut.MoneyLossMax)
				PlayerStats.addMoney(p, -loss)
			end
			table.insert(msgs, "You passed out from staying up too late.")
			table.insert(msgs, if loss > 0 then `Someone carried you home. It cost ${loss}.` else "Someone carried you home.")
		end
		fractions[p] = wakeFraction(p, passedOut)
		messages[p] = msgs
	end

	WorldState.advanceDay()

	for _, p in Players:GetPlayers() do
		local s = PlayerStats.get(p)
		if s then
			PlayerStats.setEnergy(p, math.floor(s.maxEnergy * (fractions[p] or 1)))
			PlayerStats.setHealth(p, s.maxHealth)
		end
		PlayerService.teleportToSpawn(p, HOME_MAP, HOME_SPAWN)
	end

	table.clear(asleep)
	task.wait(0.4)
	local d = WorldState.date
	for _, p in Players:GetPlayers() do
		local info: { [string]: any } = {
			date = Calendar.formatLong(d),
			weekday = Calendar.weekdayName(d.day),
			weather = WorldState.weather,
			messages = messages[p] or {},
		}
		for _, fn in morningInfo do
			fn(p, info)
		end
		Remotes.get("DayTransition"):FireClient(p, "end", info)
	end
	broadcastStatus()
	GameClock.release("dayTransition")
	transitioning = false
end

local function checkAllAsleep()
	local players = Players:GetPlayers()
	if #players == 0 then
		return
	end
	for _, p in players do
		if not asleep[p] then
			return
		end
	end
	task.spawn(SleepService.endDay, false)
end

function SleepService.start()
	Remotes.get("RequestSleep").OnServerEvent:Connect(function(player: Player, want: any)
		if transitioning then
			return
		end
		if want == true then
			if not nearBed(player) then
				Remotes.get("Notify"):FireClient(player, "You need to be next to your bed.")
				return
			end
			asleep[player] = GameClock.minutes
		else
			asleep[player] = nil
		end
		broadcastStatus()
		checkAllAsleep()
	end)
	Players.PlayerRemoving:Connect(function(p)
		asleep[p] = nil
		task.defer(function()
			broadcastStatus()
			checkAllAsleep()
		end)
	end)
	GameClock.DayEndReached:Connect(function()
		task.spawn(SleepService.endDay, true)
	end)
	DebugService.register("nextDay", function()
		task.spawn(SleepService.endDay, false)
	end)
end

return SleepService

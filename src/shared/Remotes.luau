--!strict
-- Single list of every RemoteEvent. The server creates them on startup;
-- clients wait for them. Add new remotes to the list, then use
-- Remotes.get("Name") on either side.
--
-- Direction notes (all validated on the server):
--   MoveUpdate     C->S  (x, y, facing, moving) predicted feet position in source pixels
--   PlayerStates   S->C  { [userId] = {map, x, y, facing, moving} } for other players
--   RequestWarp    C->S  (warpIndex) player stepped on a warp on their current map
--   MapChanged     S->C  (mapId, x, y, facing) authoritative map + spawn position
--   DebugCommand   C->S  (command, ...) developer-only, checked by UserId
--   Notify         S->C  (text) short toast message
--   WorldState     S->C  { minutes, day, season, year, weather, tomorrow, luck, paused }
--   PlayerStats    S->C  { energy, maxEnergy, health, maxHealth, money }
--   RequestSleep   C->S  (wantSleep: boolean) at the bed
--   SleepStatus    S->C  { asleep = {names}, awake = {names} }
--   DayTransition  S->C  ("start") or ("end", { date, messages })
--   SetPaused      C->S  (paused: boolean) menus/dialogue open (single player only)
--   WeatherEvent   S->C  ("lightning", mapId?, tx?, ty?)

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NAMES = {
	"MoveUpdate",
	"PlayerStates",
	"RequestWarp",
	"MapChanged",
	"DebugCommand",
	"Notify",
	"WorldState",
	"PlayerStats",
	"RequestSleep",
	"SleepStatus",
	"DayTransition",
	"SetPaused",
	"WeatherEvent",
}

local FOLDER = "RemoteEvents"

local Remotes = {}

local folder: Folder
if RunService:IsServer() then
	local existing = ReplicatedStorage:FindFirstChild(FOLDER)
	if existing then
		folder = existing :: Folder
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild(FOLDER) :: Folder
end

function Remotes.get(name: string): RemoteEvent
	assert(table.find(NAMES, name), `Unknown remote {name}`)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes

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
--   InventoryAction C->S (action, ...) move/trash/select/eat/place/chest ops
--   InventoryUpdate S->C { slots, equip, capacity, selected }
--   ContainerUpdate S->C (key, slots | nil, info) an open chest's contents
--   ItemGained     S->C  (id, count, quality) pickup feed
--   ObjectChanged  S->C  (mapId, tx, ty, tileName | false) placed objects
--   ObjectsSync    S->C  { {mapId, tx, ty, tileName} } all placed objects
--   RequestShuttle C->S  (destMapId) fast travel from a shuttle stop
--   FarmAction     C->S  ("use", tx, ty, charge) / ("harvest", tx, ty) tools, seeds, fertilizer
--   TilesChanged   S->C  { {mapId, x, y, layer, name | false} } runtime tile changes (farm)
--   FeaturesChanged S->C (mapId, key, feature | false) runtime features (giant crops)
--   ShopAction     C->S  (action, shopId, ...) open / buy / sell / backpack / upgrade / collect
--   ShopUpdate     S->C  (packet | false) the open shop's stock and services
--   WaterAction    C->S  ("fill" / "drink" / "wish") at a well or fountain
--   WaterFX        S->C  (mapId, sourceKind, "fill" / "drink" / "wish" / "coin")
--   ShipAction     C->S  ("open") / ("ship", slotIndex) / ("undo") at the delivery box
--   ShipUpdate     S->C  { items, value } what is in your bin tonight
--   SaveAction     C->S  ("list") / ("new", slot, form) / ("load", slot) / ("join", form)
--   SaveUpdate     S->C  { mode = host | wait | farmhand | playing | error, ... }
--   FishAction     C->S  ("cast", tx, ty) / ("hook") / ("result", caught, perfect, treasure) / ("cancel")
--   FishEvent      S->C  ("cast"|"bite"|"missed"|"caught"|"escaped"|"cancel", ...)
--   TreeFX         S->C  (mapId, x, y, "chop" | "shake" | "fall") tree trunk at x, y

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
	"InventoryAction",
	"InventoryUpdate",
	"ContainerUpdate",
	"ItemGained",
	"ObjectChanged",
	"ObjectsSync",
	"RequestShuttle",
	"FarmAction",
	"TilesChanged",
	"FeaturesChanged",
	"ShopAction",
	"ShopUpdate",
	"ShipAction",
	"ShipUpdate",
	"SaveAction",
	"SaveUpdate",
	"TreeFX",
	"WaterAction",
	"WaterFX",
	"FishAction",
	"FishEvent",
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

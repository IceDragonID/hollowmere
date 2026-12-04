--!strict
-- Server bootstrap. Each service exposes start(); later phases add theirs
-- here in dependency order (GameClock, WorldState, InventoryService, ...).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage.Remotes) -- creates the RemoteEvents folder

local Services = script.Parent:WaitForChild("Services")
local ORDER = {
	"PlayerService",
	"DebugService",
	"PlayerStats",
	"GameClock",
	"WorldState",
	"SleepService",
	"ObjectService",
	"InventoryService",
	"ChestService",
	"FarmTiles",
	"FarmService",
	"FarmGrowth",
	"TreeService",
	"ForageService",
	"WaterService",
	"FishingService",
	"ShopService",
	"ShippingService",
	"SaveService",
}

for _, name in ORDER do
	local mod = Services:FindFirstChild(name)
	if mod then
		local ok, err = pcall(function()
			(require(mod) :: any).start()
		end)
		if not ok then
			warn(`[Main] {name} failed to start: {err}`)
		end
	end
end

print("[Hollowmere] Server started")

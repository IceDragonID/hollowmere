--!strict
-- Wells and fountains. Standing at one (or watering it) fills the watering
-- can. The farm well also gives a cold drink once a day; the town fountain
-- takes a coin for a wish, and now and then gives an old one back.
--
-- WaterAction (C->S): ("fill") / ("drink") / ("wish") next to a source.
-- WaterFX (S->C): (mapId, sourceKind, what) so everyone sees the splash.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Config = require(ReplicatedStorage.Config)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local InventoryService = require(script.Parent.InventoryService)
local WorldState = require(script.Parent.WorldState)

local WaterService = {}

local DRINK_ENERGY = 20
local WISH_COST = 10
local WISH_LUCK = 0.02
local COIN_CHANCE = 0.08

local rng = Random.new()
local drank: { [Player]: boolean } = {}
local wished: { [Player]: boolean } = {}

local WISHES = {
	"The coin spins down through the water and settles with the others.",
	"Plink! A small ring of ripples spreads across the basin.",
	"The coin catches the light on its way down. Somewhere, a wish is listening.",
	"You close your eyes and toss the coin. The fountain burbles agreeably.",
}

local function notify(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

-- The source the player is standing at, if any.
local function sourceAt(player: Player): (TileMap.Interactable?, string?)
	local st = PlayerService.get(player)
	local map = st and MapLoader.get(st.map)
	if not st or not map then
		return nil, nil
	end
	local tx, ty = TileMap.tileAt(st.x, st.y - 4)
	return TileMap.waterSourceNear(map, tx, ty, 2), st.map
end

-- The best watering can in the backpack.
local function canTier(player: Player): number?
	local inv = InventoryService.get(player)
	local best: number? = nil
	if inv then
		for _, stack in pairs(inv.slots) do
			local item = stack and Items.get(stack.id)
			local tool = item and item.tool
			if tool and tool.kind == "WateringCan" and (not best or tool.tier > best) then
				best = tool.tier
			end
		end
	end
	return best
end

local function onAction(player: Player, action: any)
	local source, mapId = sourceAt(player)
	if not source or not mapId then
		return
	end
	local fx = Remotes.get("WaterFX")
	if action == "fill" then
		local tier = canTier(player)
		if not tier then
			notify(player, "You'd need a watering can to carry any of this water.")
			return
		end
		local caps = Config.Farming.CanCapacity
		player:SetAttribute("CanWater", caps[tier] or caps[1])
		fx:FireAllClients(mapId, source.kind, "fill")
		notify(player, if source.kind == "well" then "You haul up a bucket and fill your watering can." else "You dip your watering can in the fountain.")
	elseif action == "drink" and source.kind == "well" then
		if drank[player] then
			notify(player, "You've had your fill of well water today.")
			return
		end
		drank[player] = true
		PlayerStats.restoreEnergy(player, DRINK_ENERGY)
		fx:FireAllClients(mapId, source.kind, "drink")
		notify(player, `The water is icy and sweet. You feel refreshed. (+{DRINK_ENERGY} energy)`)
	elseif action == "wish" and source.kind == "fountain" then
		if wished[player] then
			notify(player, "You've already made today's wish. Save your coins for tomorrow.")
			return
		end
		local s = PlayerStats.get(player)
		if not s or s.money < WISH_COST then
			notify(player, "You don't have a coin to spare.")
			return
		end
		PlayerStats.addMoney(player, -WISH_COST)
		wished[player] = true
		WorldState.luck = math.min(WorldState.luck + WISH_LUCK, Config.Weather.LuckRange + WISH_LUCK)
		fx:FireAllClients(mapId, source.kind, "wish")
		if rng:NextNumber() < COIN_CHANCE and InventoryService.room(player, "FounderCoin", 0) > 0 then
			task.delay(0.9, function()
				InventoryService.give(player, "FounderCoin", 1)
				fx:FireAllClients(mapId, source.kind, "coin")
				notify(player, "Something glints back at you from the bottom... an old Founder's Coin!")
			end)
		else
			notify(player, WISHES[rng:NextInteger(1, #WISHES)] .. " You feel a little luckier.")
		end
	end
end

function WaterService.start()
	Remotes.get("WaterAction").OnServerEvent:Connect(onAction)
	WorldState.DayStarted:Connect(function()
		table.clear(drank)
		table.clear(wished)
	end)
	Players.PlayerRemoving:Connect(function(p)
		drank[p] = nil
		wished[p] = nil
	end)
end

return WaterService

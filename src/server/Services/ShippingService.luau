--!strict
-- The Delivery Box on the farm (Phase 5). Items put in during the day are sold
-- overnight at full value (with quality bonus); the money arrives in the
-- morning with a sales summary grouped by category.
--
-- ShipAction: ("open") / ("ship", slotIndex) / ("undo") next to the bin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local InventoryService = require(script.Parent.InventoryService)
local WorldState = require(script.Parent.WorldState)
local SleepService = require(script.Parent.SleepService)

local ShippingService = {}

type Shipped = { id: string, count: number, quality: number }

local bins: { [Player]: { Shipped } } = {}
local summaries: { [Player]: any } = {}

-- Sales summary groups, in display order, with their category icons.
local GROUPS = {
	{ key = "Crops", icon = "Cat_Crops", cats = { Vegetable = true, Fruit = true, Flower = true } },
	{ key = "Forage", icon = "Cat_Forage", cats = { Forage = true } },
	{ key = "Fish", icon = "Cat_Fish", cats = { Fish = true } },
	{ key = "Minerals", icon = "Cat_Minerals", cats = { Resource = true, Mineral = true } },
	{ key = "Animal", icon = "Cat_Animal", cats = { Animal = true } },
	{ key = "Artisan", icon = "Cat_Artisan", cats = { Artisan = true } },
	{ key = "Other", icon = "Cat_Other", cats = {} },
}

local function value(s: Shipped): number
	local item = Items.get(s.id)
	return if item then Items.sellPrice(item, s.quality) * s.count else 0
end

local function nearBin(player: Player): boolean
	local st = PlayerService.get(player)
	local map = st and MapLoader.get(st.map)
	if not st or not map then
		return false
	end
	local tx, ty = TileMap.tileAt(st.x, st.y - 4)
	for _, it in map.interactables do
		if it.kind == "deliveryBox" and math.abs(it.x - tx) <= 2 and math.abs(it.y - ty) <= 2 then
			return true
		end
	end
	return false
end

local function push(player: Player)
	local bin = bins[player] or {}
	local total = 0
	for _, s in bin do
		total += value(s)
	end
	local last = bin[#bin]
	Remotes.get("ShipUpdate"):FireClient(player, { count = #bin, value = total, last = last })
end

local function onAction(player: Player, action: any, index: any)
	if not nearBin(player) then
		return
	end
	bins[player] = bins[player] or {}
	local bin = bins[player]
	if action == "ship" and type(index) == "number" then
		local inv = InventoryService.get(player)
		local stack = inv and inv.slots[index]
		local item = stack and Items.get(stack.id)
		if not stack or not item then
			return
		end
		if item.category == "Tool" or item.price <= 0 then
			Remotes.get("Notify"):FireClient(player, "That can't go in the delivery box.")
			return
		end
		local shipped = { id = stack.id, count = stack.count, quality = stack.quality }
		if InventoryService.consumeSlot(player, index, stack.count) then
			table.insert(bin, shipped)
		end
	elseif action == "undo" then
		local last = bin[#bin]
		if last and InventoryService.room(player, last.id, last.quality) >= last.count then
			table.remove(bin)
			InventoryService.give(player, last.id, last.count, last.quality, true)
		end
	elseif action ~= "open" then
		return
	end
	push(player)
end

-- Overnight: pay everyone for their bin and build the morning summary.
local function payout()
	for _, player in Players:GetPlayers() do
		local bin = bins[player]
		if bin and #bin > 0 then
			local groups = {}
			local total = 0
			for _, s in bin do
				local item = Items.get(s.id)
				local v = value(s)
				total += v
				local g = GROUPS[#GROUPS]
				for _, cand in GROUPS do
					if item and cand.cats[item.category] then
						g = cand
						break
					end
				end
				groups[g.key] = (groups[g.key] or 0) + v
			end
			local list = {}
			for _, g in GROUPS do
				if groups[g.key] then
					table.insert(list, { name = g.key, icon = g.icon, total = groups[g.key] })
				end
			end
			PlayerStats.addMoney(player, total)
			summaries[player] = { total = total, groups = list }
			bins[player] = {}
		end
	end
end

function ShippingService.export(player: Player): { any }?
	return bins[player]
end

function ShippingService.import(player: Player, bin: any)
	if type(bin) ~= "table" then
		return
	end
	local list = {}
	for _, s in bin do
		if type(s) == "table" and Items.get(s.id) then
			table.insert(list, { id = s.id, count = s.count, quality = s.quality or 0 })
		end
	end
	bins[player] = list
end

function ShippingService.start()
	Remotes.get("ShipAction").OnServerEvent:Connect(onAction)
	WorldState.onOvernight("Shipping", function()
		payout()
	end)
	SleepService.addMorningInfo(function(player: Player, info: { [string]: any })
		local s = summaries[player]
		if s then
			info.sales = s
			summaries[player] = nil
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local old = bins[p]
		summaries[p] = nil
		task.delay(10, function()
			if bins[p] == old then
				bins[p] = nil
			end
		end)
	end)
end

return ShippingService

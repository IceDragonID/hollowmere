--!strict
-- Shops (Phase 5): opening hours, buying, selling, the backpack upgrade and
-- tool upgrades at the forge. Shop data lives in ReplicatedStorage.Shops.
--
-- Client asks with ShopAction:
--   ("open", shopId)                 at the counter; replies with ShopUpdate
--   ("buy", shopId, itemId, count)
--   ("sell", shopId, slotIndex, count)
--   ("backpack", shopId)
--   ("upgrade", shopId, toolKind)    hands a tool in; ready in 2 days
--   ("collect", shopId)              picks a finished tool up

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Shops = require(ReplicatedStorage.Shops)
local Calendar = require(ReplicatedStorage.Util.Calendar)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local InventoryService = require(script.Parent.InventoryService)
local GameClock = require(script.Parent.GameClock)
local WorldState = require(script.Parent.WorldState)
local DebugService = require(script.Parent.DebugService)

local ShopService = {}

local TIER_NAMES = { [2] = "Copper", [3] = "Iron", [4] = "Gold", [5] = "Starfall" }

-- Tools at the forge, per player: { item = id, ready = totalDays }.
-- (Saved with the player profile in Phase 6.)
local upgrading: { [Player]: { item: string, ready: number } } = {}

local function notify(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

local function weekday(): number
	return Calendar.weekday(WorldState.date.day)
end

function ShopService.isOpen(s: Shops.Shop): boolean
	return Shops.isOpen(s, GameClock.minutes, weekday())
end

-- Item id of a tool kind at a tier (tier 1 is the starting tool).
function ShopService.toolItem(kind: string, tier: number): string
	if tier <= 1 then
		return kind
	end
	if kind == "Pan" then
		return TIER_NAMES[tier] .. "Pan"
	end
	return `{kind}_{TIER_NAMES[tier]}`
end

-- The player must be on the shop's map, near its counter.
local function atCounter(player: Player, s: Shops.Shop): boolean
	local st = PlayerService.get(player)
	local map = MapLoader.get(s.map)
	if not st or st.map ~= s.map or not map then
		return false
	end
	local tx, ty = TileMap.tileAt(st.x, st.y - 4)
	for _, it in map.interactables do
		if it.kind == "shop" and math.abs(it.x - tx) <= 2 and math.abs(it.y - ty) <= 2 then
			return true
		end
	end
	return false
end

-- Upgradable tools the player carries: { kind, from tier, to item, price, bar, bars }.
local function upgradeOffers(player: Player): { { any } }
	local st = InventoryService.get(player)
	local out = {}
	if not st then
		return out
	end
	for _, kind in Shops.ToolUpgrade.kinds do
		local best = 0
		for _, s in st.slots do
			local it = s and Items.get(s.id)
			if it and it.tool and it.tool.kind == kind then
				best = math.max(best, it.tool.tier)
			end
		end
		local nxt = Shops.ToolUpgrade.tiers[best + 1]
		if best >= 1 and nxt then
			table.insert(out, { kind = kind, to = ShopService.toolItem(kind, best + 1), price = nxt.price, bar = nxt.bar, bars = nxt.bars })
		end
	end
	return out
end

local function push(player: Player, s: Shops.Shop)
	local stock = {}
	for _, line in Shops.stockFor(s, WorldState.date.season) do
		table.insert(stock, { item = line.item, price = line.price })
	end
	local extras = s.extras or {}
	local inv = InventoryService.get(player)
	local packet: { [string]: any } = {
		shop = s.id,
		name = s.name,
		keeper = s.keeper,
		hours = Shops.hoursText(s),
		stock = stock,
	}
	if table.find(extras, "backpack") and inv and inv.capacity < Shops.Backpack.capacity then
		packet.backpack = { price = Shops.Backpack.price, capacity = Shops.Backpack.capacity }
	end
	if table.find(extras, "toolUpgrade") then
		local job = upgrading[player]
		packet.upgrades = upgradeOffers(player)
		if job then
			local left = job.ready - Calendar.totalDays(WorldState.date)
			packet.job = { item = job.item, daysLeft = math.max(0, left) }
		end
	end
	Remotes.get("ShopUpdate"):FireClient(player, packet)
end

local function money(player: Player): number
	local s = PlayerStats.get(player)
	return s and s.money or 0
end

------------------------------------------------------------------ actions

local function buy(player: Player, s: Shops.Shop, itemId: any, count: any)
	if type(itemId) ~= "string" or type(count) ~= "number" then
		return
	end
	count = math.clamp(math.floor(count), 1, 999)
	local price
	for _, line in Shops.stockFor(s, WorldState.date.season) do
		if line.item == itemId then
			price = line.price
		end
	end
	if not price then
		return
	end
	local room = InventoryService.room(player, itemId)
	count = math.min(count, room)
	if count <= 0 then
		notify(player, "Your backpack is full.")
		return
	end
	if money(player) < price * count then
		count = money(player) // price
		if count <= 0 then
			notify(player, "Not enough money.")
			return
		end
	end
	PlayerStats.addMoney(player, -price * count)
	InventoryService.give(player, itemId, count)
end

local function sell(player: Player, s: Shops.Shop, index: any, count: any)
	if s.buys == false then
		notify(player, `{s.name} doesn't buy anything.`)
		return
	end
	local inv = InventoryService.get(player)
	if not inv or type(index) ~= "number" or type(count) ~= "number" then
		return
	end
	local stack = inv.slots[index]
	local item = stack and Items.get(stack.id)
	if not stack or not item then
		return
	end
	if item.category == "Tool" or item.price <= 0 then
		notify(player, "You can't sell that here.")
		return
	end
	count = math.clamp(math.floor(count), 1, stack.count)
	local each = Shops.sellPrice(s, item, stack.quality)
	if InventoryService.consumeSlot(player, index, count) then
		PlayerStats.addMoney(player, each * count)
	end
end

local function backpack(player: Player, s: Shops.Shop)
	local inv = InventoryService.get(player)
	local bp = Shops.Backpack
	if not inv or not table.find(s.extras or {}, "backpack") or inv.capacity >= bp.capacity then
		return
	end
	if money(player) < bp.price then
		notify(player, "Not enough money.")
		return
	end
	PlayerStats.addMoney(player, -bp.price)
	inv.capacity = bp.capacity
	InventoryService.push(player)
	notify(player, `Your backpack now holds {bp.capacity} items.`)
end

local function upgrade(player: Player, s: Shops.Shop, kind: any)
	if not table.find(s.extras or {}, "toolUpgrade") or type(kind) ~= "string" then
		return
	end
	if upgrading[player] then
		notify(player, "Bram is still working on your last tool.")
		return
	end
	for _, offer in upgradeOffers(player) do
		if offer.kind == kind then
			if money(player) < offer.price then
				notify(player, "Not enough money.")
				return
			end
			if InventoryService.count(player, offer.bar) < offer.bars then
				notify(player, `You need {offer.bars} {Items.get(offer.bar).name}s.`)
				return
			end
			-- Hand in the current tool (the best one of that kind).
			local inv = InventoryService.get(player)
			if not inv then
				return
			end
			local index
			local best = 0
			for i, st in inv.slots do
				local it = st and Items.get(st.id)
				if it and it.tool and it.tool.kind == kind and it.tool.tier > best then
					best, index = it.tool.tier, i
				end
			end
			if not index or not InventoryService.consumeSlot(player, index, 1) then
				return
			end
			InventoryService.take(player, offer.bar, offer.bars)
			PlayerStats.addMoney(player, -offer.price)
			upgrading[player] = { item = offer.to, ready = Calendar.totalDays(WorldState.date) + Shops.ToolUpgrade.days }
			notify(player, `Bram takes your tool. Come back in {Shops.ToolUpgrade.days} days.`)
			return
		end
	end
end

local function collect(player: Player)
	local job = upgrading[player]
	if not job or Calendar.totalDays(WorldState.date) < job.ready then
		return
	end
	if InventoryService.room(player, job.item) < 1 then
		notify(player, "Make room in your backpack first.")
		return
	end
	upgrading[player] = nil
	InventoryService.give(player, job.item, 1)
	notify(player, `Here's your {Items.get(job.item).name}!`)
end

local function onAction(player: Player, action: any, shopId: any, a: any, b: any)
	local s = type(shopId) == "string" and Shops.get(shopId)
	if not s or not atCounter(player, s) then
		return
	end
	if not ShopService.isOpen(s) then
		notify(player, `{s.name} is closed. {Shops.hoursText(s)}.`)
		Remotes.get("ShopUpdate"):FireClient(player, false)
		return
	end
	if action == "buy" then
		buy(player, s, a, b)
	elseif action == "sell" then
		sell(player, s, a, b)
	elseif action == "backpack" then
		backpack(player, s)
	elseif action == "upgrade" then
		upgrade(player, s, a)
	elseif action == "collect" then
		collect(player)
	elseif action ~= "open" then
		return
	end
	push(player, s)
end

function ShopService.export(player: Player): { item: string, ready: number }?
	return upgrading[player]
end

function ShopService.import(player: Player, job: any)
	if type(job) == "table" and type(job.item) == "string" and Items.get(job.item) and type(job.ready) == "number" then
		upgrading[player] = { item = job.item, ready = job.ready }
	end
end

function ShopService.start()
	Remotes.get("ShopAction").OnServerEvent:Connect(onAction)
	-- Shop doors stay locked outside opening hours.
	PlayerService.warpGuard = function(player: Player, mapId: string): string?
		local s = Shops.forMap(mapId)
		if s and not ShopService.isOpen(s) then
			return `{s.name} is closed. {Shops.hoursText(s)}.`
		end
		return nil
	end
	Players.PlayerRemoving:Connect(function(p)
		local old = upgrading[p]
		task.delay(10, function()
			if upgrading[p] == old then
				upgrading[p] = nil
			end
		end)
	end)
	-- upgradeready: finish a tool at the forge now.
	DebugService.register("upgradeready", function(player)
		local job = upgrading[player]
		if job then
			job.ready = 0
		end
	end)
end

return ShopService

--!strict
-- Placing items into the world (chests now; machines etc. later), and
-- chests: open/close, color, picking up an empty chest. While a player has
-- a chest open it is the "chest" container for InventoryService moves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Inventory = require(ReplicatedStorage.Util.Inventory)
local PlayerService = require(script.Parent.PlayerService)
local ObjectService = require(script.Parent.ObjectService)
local InventoryService = require(script.Parent.InventoryService)

local C = Config.Inventory
local CHEST_KINDS = { "Chest", "ChestRed", "ChestBlue", "ChestGreen", "ChestPurple", "ChestGold" }

type Open = { mapId: string, tx: number, ty: number }

local ChestService = {}

local open: { [Player]: Open } = {}

local function isChest(kind: string): boolean
	return table.find(CHEST_KINDS, kind) ~= nil
end

local function isInt(v: any): boolean
	return type(v) == "number" and v % 1 == 0
end

-- Sends the chest's contents to everyone who has it open.
local function pushChest(o: Open)
	local obj = ObjectService.get(o.mapId, o.tx, o.ty)
	for p, other in open do
		if other.mapId == o.mapId and other.tx == o.tx and other.ty == o.ty then
			if obj then
				Remotes.get("ContainerUpdate"):FireClient(p, "chest", Inventory.snapshot(obj.data.slots), { kind = obj.kind })
			else
				Remotes.get("ContainerUpdate"):FireClient(p, "chest", nil)
			end
		end
	end
end

local function close(player: Player)
	if open[player] then
		open[player] = nil
		Remotes.get("ContainerUpdate"):FireClient(player, "chest", nil)
	end
end

-- The open chest as a container, re-checking range on every use.
InventoryService.registerContainer("chest", function(player)
	local o = open[player]
	if not o then
		return nil
	end
	local obj = ObjectService.get(o.mapId, o.tx, o.ty)
	if not obj or not isChest(obj.kind) or ObjectService.playerDistance(player, o.mapId, o.tx, o.ty) > C.ChestRange then
		close(player)
		return nil
	end
	return {
		slots = obj.data.slots,
		limit = C.ChestSlots,
		changed = function()
			pushChest(o)
		end,
	}
end)

-- place(index, tx, ty): put the item in that inventory slot into the world.
InventoryService.registerAction("place", function(player, index, tx, ty)
	local st = InventoryService.get(player)
	local ps = PlayerService.get(player)
	if not st or not ps or not isInt(index) or not isInt(tx) or not isInt(ty) then
		return
	end
	local s = st.slots[index]
	local item = s and Items.get(s.id)
	if not s or not item or not item.place then
		return
	end
	if ObjectService.playerDistance(player, ps.map, tx, ty) > C.PlaceRange then
		return
	end
	local ok, why = ObjectService.canPlace(ps.map, tx, ty)
	if not ok then
		Remotes.get("Notify"):FireClient(player, why or "Can't place that here.")
		return
	end
	if not InventoryService.consumeSlot(player, index, 1) then
		return
	end
	local data = if item.place == "Chest" then { slots = Inventory.new(C.ChestSlots) } else {}
	ObjectService.place(ps.map, tx, ty, item.place, data)
end)

InventoryService.registerAction("openChest", function(player, tx, ty)
	local ps = PlayerService.get(player)
	if not ps or not isInt(tx) or not isInt(ty) then
		return
	end
	local obj = ObjectService.get(ps.map, tx, ty)
	if not obj or not isChest(obj.kind) or ObjectService.playerDistance(player, ps.map, tx, ty) > C.ChestRange then
		return
	end
	open[player] = { mapId = ps.map, tx = tx, ty = ty }
	pushChest(open[player])
end)

InventoryService.registerAction("closeChest", function(player)
	close(player)
end)

InventoryService.registerAction("chestColor", function(player, kind)
	local o = open[player]
	if not o or type(kind) ~= "string" or not isChest(kind) then
		return
	end
	ObjectService.setKind(o.mapId, o.tx, o.ty, kind)
	pushChest(o)
end)

-- pickupObject(tx, ty): Use on an empty chest returns it to the backpack.
InventoryService.registerAction("pickupObject", function(player, tx, ty)
	local ps = PlayerService.get(player)
	if not ps or not isInt(tx) or not isInt(ty) then
		return
	end
	local obj = ObjectService.get(ps.map, tx, ty)
	if not obj or ObjectService.playerDistance(player, ps.map, tx, ty) > C.PlaceRange then
		return
	end
	if not isChest(obj.kind) then
		-- Sprinklers, scarecrows and other placeables go back as their item.
		local itemId
		for _, it in Items.all() do
			if it.place == obj.kind then
				itemId = it.id
				break
			end
		end
		if not itemId then
			return
		end
		if InventoryService.room(player, itemId) < 1 then
			Remotes.get("Notify"):FireClient(player, "Your backpack is full.")
			return
		end
		ObjectService.remove(ps.map, tx, ty)
		InventoryService.give(player, itemId, 1)
		return
	end
	for _, s in obj.data.slots do
		if s then
			Remotes.get("Notify"):FireClient(player, "Empty the chest before picking it up.")
			return
		end
	end
	if InventoryService.room(player, "Chest") < 1 then
		Remotes.get("Notify"):FireClient(player, "Your backpack is full.")
		return
	end
	ObjectService.remove(ps.map, tx, ty)
	InventoryService.give(player, "Chest", 1)
	for p, o in open do
		if o.mapId == ps.map and o.tx == tx and o.ty == ty then
			close(p)
		end
	end
end)

function ChestService.start()
	Players.PlayerRemoving:Connect(function(p)
		open[p] = nil
	end)
end

return ChestService

--!strict
-- Client mirror of the local player's inventory, equipment, the open chest,
-- and the visible toolbar row. Requests go to the server through act();
-- the UI redraws when the server answers with InventoryUpdate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Signal = require(ReplicatedStorage.Util.Signal)
local Items = require(ReplicatedStorage.Items)
local Inventory = require(ReplicatedStorage.Util.Inventory)

local HOTBAR = Config.Inventory.HotbarSize

local ClientInventory = {}

ClientInventory.slots = Inventory.new(Config.Inventory.MaxCapacity) :: Inventory.Slots
ClientInventory.equip = Inventory.new(6) :: Inventory.Slots
ClientInventory.capacity = Config.Inventory.StartCapacity
ClientInventory.selected = 1
ClientInventory.row = 0 -- toolbar row shown in the hotbar (0-based)
ClientInventory.chest = nil :: { slots: Inventory.Slots, kind: string }?

ClientInventory.Changed = Signal.new()
ClientInventory.ChestChanged = Signal.new()
ClientInventory.Gained = Signal.new() -- (id, count, quality)

function ClientInventory.act(action: string, ...: any)
	Remotes.get("InventoryAction"):FireServer(action, ...)
end

function ClientInventory.selectedStack(): (Inventory.Stack?, Items.Item?)
	local s = ClientInventory.slots[ClientInventory.selected]
	if not s then
		return nil, nil
	end
	return s, Items.get(s.id)
end

-- Selects hotbar column `col` (1..12) in the current row.
function ClientInventory.selectColumn(col: number)
	local index = ClientInventory.row * HOTBAR + col
	if index > ClientInventory.capacity then
		return
	end
	ClientInventory.selected = index
	ClientInventory.act("select", index)
	ClientInventory.Changed:Fire()
end

function ClientInventory.cycle(dir: number)
	local col = (ClientInventory.selected - 1) % HOTBAR + 1
	ClientInventory.selectColumn((col - 1 + dir) % HOTBAR + 1)
end

-- Tab: show the next toolbar row, keeping the selected column.
function ClientInventory.nextRow()
	local rows = math.ceil(ClientInventory.capacity / HOTBAR)
	ClientInventory.row = (ClientInventory.row + 1) % rows
	local col = (ClientInventory.selected - 1) % HOTBAR + 1
	ClientInventory.selectColumn(col)
end

function ClientInventory.init()
	Remotes.get("InventoryUpdate").OnClientEvent:Connect(function(data)
		ClientInventory.slots = data.slots
		ClientInventory.equip = data.equip
		ClientInventory.capacity = data.capacity
		ClientInventory.Changed:Fire()
	end)
	Remotes.get("ContainerUpdate").OnClientEvent:Connect(function(key: string, slots: Inventory.Slots?, info: any)
		if key == "chest" then
			ClientInventory.chest = if slots then { slots = slots, kind = info and info.kind or "Chest" } else nil
			ClientInventory.ChestChanged:Fire()
		end
	end)
	Remotes.get("ItemGained").OnClientEvent:Connect(function(id: string, count: number, quality: number)
		ClientInventory.Gained:Fire(id, count, quality)
	end)
end

return ClientInventory

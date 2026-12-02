--!strict
-- Menu tab: the 36-slot backpack (first row = toolbar row 1), equipment
-- (hat, shirt, pants, boots, two rings), trash can, sort, and money.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local ClientState = require(script.Parent.Parent.Engine.ClientState)
local Theme = require(script.Parent.Theme)
local SlotGrid = require(script.Parent.SlotGrid)
local Held = require(script.Parent.Held)

local InventoryPage = {}

function InventoryPage.build(parent: Frame): () -> ()
	local px = Theme.scale
	local size, gap = 16 * px, px

	local inv = SlotGrid.new(parent, "inv", Config.Inventory.MaxCapacity, Config.Inventory.HotbarSize, size, gap, {
		splitAfter = 1,
		limit = function()
			return ClientInventory.capacity
		end,
	})
	inv.frame.Position = UDim2.fromOffset(0, 0)

	local y = inv.frame.Size.Y.Offset + 5 * px
	local label = Theme.text(parent, "Equipment", 3.2)
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.fromOffset(80 * px, 6 * px)
	local equip = SlotGrid.new(parent, "equip", 6, 6, size, gap, {
		placeholder = { "Hat", "Shirt", "Pants", "Boots", "Ring", "Ring" },
	})
	equip.frame.Position = UDim2.fromOffset(0, y + 7 * px)

	-- Trash can: click it while holding a stack to delete that stack.
	local trash = Theme.button(parent, "Trash", Held.trash)
	trash.Size = UDim2.fromOffset(size + 8 * px, size)
	trash.Position = UDim2.fromOffset(inv.frame.Size.X.Offset - (size + 8 * px), y + 7 * px)
	Theme.setTone(trash, "danger")

	local sort = Theme.button(parent, "Sort", function()
		ClientInventory.act("sort", "inv")
	end)
	sort.Size = UDim2.fromOffset(28 * px, size)
	sort.Position = UDim2.fromOffset(inv.frame.Size.X.Offset - (size + 8 * px) - 31 * px, y + 7 * px)

	local info = Theme.text(parent, "", 3)
	info.Position = UDim2.fromOffset(6 * (size + gap) + 4 * px, y + 9 * px)
	info.Size = UDim2.fromOffset(60 * px, 14 * px)

	local hint = Theme.text(parent, "Click to pick up, click to place. Right click: half. Shift+click: move across.", 2.4, Color3.fromRGB(120, 90, 60))
	hint.Position = UDim2.fromOffset(0, y + 7 * px + size + 3 * px)
	hint.Size = UDim2.fromOffset(inv.frame.Size.X.Offset, 8 * px)

	local function refresh()
		inv:refresh()
		equip:refresh()
		info.Text = `${ClientState.stats.money}\n{ClientInventory.capacity} slots`
	end
	ClientInventory.Changed:Connect(refresh)
	Held.Changed:Connect(refresh)
	ClientState.StatsChanged:Connect(refresh)
	refresh()
	return refresh
end

return InventoryPage

--!strict
-- Chest screen: the chest's 36 slots on top, your backpack below, color
-- swatches, sort, close. Opens when the server confirms the chest is open
-- (ContainerUpdate) and closes when it says otherwise or you walk away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Signal = require(ReplicatedStorage.Util.Signal)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local Theme = require(script.Parent.Theme)
local SlotGrid = require(script.Parent.SlotGrid)
local Held = require(script.Parent.Held)
local Tooltip = require(script.Parent.Tooltip)

local ChestUI = {}

ChestUI.OpenChanged = Signal.new()

local COLORS = {
	{ "Chest", Color3.fromRGB(168, 112, 63) },
	{ "ChestRed", Color3.fromRGB(192, 74, 68) },
	{ "ChestBlue", Color3.fromRGB(74, 114, 192) },
	{ "ChestGreen", Color3.fromRGB(74, 154, 80) },
	{ "ChestPurple", Color3.fromRGB(138, 90, 176) },
	{ "ChestGold", Color3.fromRGB(224, 176, 64) },
}

local root: Frame
local chestGrid: SlotGrid.Grid
local invGrid: SlotGrid.Grid
local swatches: { [string]: TextButton } = {}

function ChestUI.isOpen(): boolean
	return root ~= nil and root.Visible
end

function ChestUI.close()
	if ChestUI.isOpen() then
		ClientInventory.act("closeChest")
	end
end

local function refresh()
	local c = ClientInventory.chest
	local wasOpen = root.Visible
	root.Visible = c ~= nil
	if not c then
		if wasOpen then
			Held.clear()
			Tooltip.hide()
			ChestUI.OpenChanged:Fire(false)
		end
		return
	end
	if not wasOpen then
		ChestUI.OpenChanged:Fire(true)
	end
	chestGrid:refresh()
	invGrid:refresh()
	for kind, b in swatches do
		local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
		stroke.Thickness = if kind == c.kind then Theme.scale else 1
		stroke.Color = if kind == c.kind then Color3.new(1, 1, 1) else Theme.colors.woodDark
	end
end

function ChestUI.init(gui: ScreenGui)
	local px = Theme.scale
	local size, gap = 16 * px, px
	root = Instance.new("Frame")
	root.Name = "ChestUI"
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0.45
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 60
	root.Visible = false
	root.Active = true
	root.Parent = gui

	local panel, inner = Theme.panel(root, UDim2.fromOffset(240 * px, 130 * px), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	panel.Name = "Panel"

	local title = Theme.text(inner, "Chest", 4)
	title.Size = UDim2.fromOffset(60 * px, 7 * px)

	chestGrid = SlotGrid.new(inner, "chest", Config.Inventory.ChestSlots, 12, size, gap)
	chestGrid.frame.Position = UDim2.fromOffset(0, 8 * px)
	local y = 8 * px + chestGrid.frame.Size.Y.Offset + 5 * px
	invGrid = SlotGrid.new(inner, "inv", Config.Inventory.MaxCapacity, 12, size, gap, {
		splitAfter = 1,
		limit = function()
			return ClientInventory.capacity
		end,
	})
	invGrid.frame.Position = UDim2.fromOffset(0, y)

	-- Side column: colors, sort, close.
	local sx = chestGrid.frame.Size.X.Offset + 4 * px
	for i, c in COLORS do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = true
		b.BackgroundColor3 = c[2]
		b.Size = UDim2.fromOffset(7 * px, 7 * px)
		b.Position = UDim2.fromOffset(sx + ((i - 1) % 2) * 9 * px, 8 * px + ((i - 1) // 2) * 9 * px)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = b
		b.Activated:Connect(function()
			ClientInventory.act("chestColor", c[1])
		end)
		b.Parent = inner
		swatches[c[1]] = b
	end
	local sort = Theme.button(inner, "Sort", function()
		ClientInventory.act("sort", "chest")
	end)
	sort.Size = UDim2.fromOffset(17 * px, 8 * px)
	sort.Position = UDim2.fromOffset(sx, 38 * px)
	local close = Theme.button(inner, "Close", ChestUI.close)
	close.Size = UDim2.fromOffset(17 * px, 8 * px)
	close.Position = UDim2.fromOffset(sx, y)
	local trash = Theme.button(inner, "Trash", Held.trash)
	trash.Size = UDim2.fromOffset(17 * px, 8 * px)
	trash.Position = UDim2.fromOffset(sx, y + 10 * px)
	Theme.setTone(trash, "danger")

	ClientInventory.ChestChanged:Connect(refresh)
	ClientInventory.Changed:Connect(function()
		if root.Visible then
			invGrid:refresh()
		end
	end)
	Held.Changed:Connect(function()
		if root.Visible then
			chestGrid:refresh()
			invGrid:refresh()
		end
	end)
end

return ChestUI

--!strict
-- The toolbar: 12 slots bottom-center showing one backpack row (Tab swaps
-- rows). Click/tap a slot or press 1–0, -, = to select; mouse wheel and
-- gamepad bumpers cycle. Hidden while menus or dialogue are open.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local Input = require(script.Parent.Parent.Engine.Input)
local Theme = require(script.Parent.Theme)
local ItemSlot = require(script.Parent.ItemSlot)
local Tooltip = require(script.Parent.Tooltip)

local HOTBAR = Config.Inventory.HotbarSize

local Hotbar = {}

local frame: Frame
local slots: { ItemSlot.Slot } = {}
local rowLabel: TextLabel

local function absIndex(col: number): number
	return ClientInventory.row * HOTBAR + col
end

function Hotbar.refresh()
	for col, slot in slots do
		local i = absIndex(col)
		local locked = i > ClientInventory.capacity
		ItemSlot.set(slot, if locked then nil else ClientInventory.slots[i], if locked then "locked" elseif i == ClientInventory.selected then "selected" else "normal")
	end
	local rows = math.ceil(ClientInventory.capacity / HOTBAR)
	rowLabel.Text = if rows > 1 then tostring(ClientInventory.row + 1) else ""
end

function Hotbar.setVisible(on: boolean)
	frame.Visible = on
	if not on then
		Tooltip.hide()
	end
end

function Hotbar.init(gui: ScreenGui)
	local px = Theme.scale
	-- Slots are 20 art pixels (a 16px icon plus a recessed border) at the UI
	-- scale; narrow (touch) screens shrink them to fit the stick and buttons.
	local screenW = gui.AbsoluteSize.X
	local side = if Input.lastDevice == "touch" then 220 else 40
	local gap = px
	local border = 5 * px -- the bar skin's frame thickness
	local size = math.clamp(math.floor((screenW - side * 2 - border * 2) / HOTBAR) - gap, 28, 20 * px)

	frame = Instance.new("Frame")
	frame.Name = "Hotbar"
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -3 * px)
	frame.Size = UDim2.fromOffset(HOTBAR * (size + gap) - gap + border * 2, size + border * 2)
	frame.BackgroundColor3 = Theme.colors.wood
	frame.BorderSizePixel = 0
	frame.ZIndex = 6
	if not Theme.skin(frame, "UI_Bar") then
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.colors.woodDark
		stroke.Thickness = px
		stroke.Parent = frame
	end
	local holder = Instance.new("Frame") -- the well the slots sit in
	holder.Name = "Slots"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(border, border)
	holder.Size = UDim2.new(1, -border * 2, 1, -border * 2)
	holder.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = holder
	frame.Parent = gui

	for col = 1, HOTBAR do
		local s = ItemSlot.create(holder, size)
		s.button.LayoutOrder = col
		s.button.Activated:Connect(function()
			ClientInventory.selectColumn(col)
		end)
		Tooltip.attach(s.button, function()
			return ClientInventory.slots[absIndex(col)]
		end)
		slots[col] = s
	end

	-- Backpack row number (only with 2+ rows): a small tag left of the bar.
	local tag = Instance.new("Frame")
	tag.Name = "RowTag"
	tag.AnchorPoint = Vector2.new(1, 0.5)
	tag.Position = UDim2.new(0, px, 0.5, 0)
	tag.Size = UDim2.fromOffset(9 * px, 12 * px)
	tag.BackgroundColor3 = Theme.colors.woodDark
	tag.BorderSizePixel = 0
	Theme.skin(tag, "UI_Button")
	tag.Parent = frame
	rowLabel = Theme.text(tag, "", 3.4, Theme.colors.ink)
	rowLabel.Size = UDim2.new(1, 0, 1, -2 * px)
	rowLabel.TextXAlignment = Enum.TextXAlignment.Center
	rowLabel.TextYAlignment = Enum.TextYAlignment.Center
	rowLabel.ZIndex = 2
	rowLabel:GetPropertyChangedSignal("Text"):Connect(function()
		tag.Visible = rowLabel.Text ~= ""
	end)
	tag.Visible = false

	ClientInventory.Changed:Connect(Hotbar.refresh)
	game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("CanWater"):Connect(Hotbar.refresh)
	Input.HotbarSlot:Connect(function(n: number)
		if frame.Visible then
			ClientInventory.selectColumn(n)
		end
	end)
	Input.HotbarCycle:Connect(function(dir: number)
		if frame.Visible then
			ClientInventory.cycle(dir)
		end
	end)
	Input.SwapRow:Connect(function()
		if frame.Visible then
			ClientInventory.nextRow()
		end
	end)
	Hotbar.refresh()
end

return Hotbar

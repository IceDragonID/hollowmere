--!strict
-- Delivery Box screen (Phase 5): click a stack in your backpack to put it in
-- the box. The lid opens, the item arcs from its slot into the box, the lid
-- snaps shut with a little bounce and the value floats up. Everything in the
-- box is collected overnight and paid for in the morning. "Take back"
-- returns the last stack you put in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Config = require(ReplicatedStorage.Config)
local Signal = require(ReplicatedStorage.Util.Signal)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local SpriteView = require(script.Parent.Parent.Engine.SpriteView)
local Theme = require(script.Parent.Theme)
local ItemSlot = require(script.Parent.ItemSlot)
local Tooltip = require(script.Parent.Tooltip)

local ShipUI = {}
ShipUI.OpenChanged = Signal.new()

local root: Frame
local inner: Frame
local info: TextLabel
local box: ImageLabel
local undo: TextButton
local invSlots: { ItemSlot.Slot } = {}
local busy = 0 -- animations in flight (the lid stays open while > 0)

function ShipUI.isOpen(): boolean
	return root ~= nil and root.Visible
end

function ShipUI.close()
	if root and root.Visible then
		root.Visible = false
		Tooltip.hide()
		ShipUI.OpenChanged:Fire(false)
	end
end

local function renderInv()
	for i, s in invSlots do
		local stack = ClientInventory.slots[i]
		ItemSlot.set(s, if i > ClientInventory.capacity then nil else (stack or nil), if i > ClientInventory.capacity then "locked" else "normal")
	end
end

local function onUpdate(packet: any)
	if not root.Visible then
		root.Visible = true
		ShipUI.OpenChanged:Fire(true)
	end
	info.Text = if packet.count > 0
		then `In the box: worth ${packet.value}. Collected overnight.`
		else "Click an item to put it in the Delivery Box."
	undo.Visible = packet.last ~= nil
	renderInv()
end

local function tween(obj: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Lid open, item arcs in, lid shuts, value pops up.
local function animateDrop(fromSlot: ItemSlot.Slot, stack: any)
	local item = Items.get(stack.id)
	if not item then
		return
	end
	local px = Theme.scale
	busy += 1
	SpriteView.apply(box, "DeliveryBoxOpen", 4 * px // 3)

	local start = fromSlot.button.AbsolutePosition - inner.AbsolutePosition
	local mouth = Vector2.new(box.Position.X.Offset + box.Size.X.Offset / 2, box.Position.Y.Offset + box.Size.Y.Offset * 0.38)
	local fly = SpriteView.create(nil)
	SpriteView.apply(fly, item.sprite, math.max(1, math.floor(px)))
	fly.AnchorPoint = Vector2.new(0.5, 0.5)
	fly.Size = UDim2.fromOffset(14 * px, 14 * px)
	fly.Position = UDim2.fromOffset(start.X + fromSlot.button.AbsoluteSize.X / 2, start.Y + fromSlot.button.AbsoluteSize.Y / 2)
	fly.ZIndex = 80
	fly.Parent = inner

	-- An arc: rise toward a point above the box, then drop into it shrinking.
	local peak = Vector2.new((fly.Position.X.Offset + mouth.X) / 2, math.min(fly.Position.Y.Offset, mouth.Y) - 22 * px)
	tween(fly, 0.22, { Position = UDim2.fromOffset(peak.X, peak.Y), Rotation = -20 }).Completed:Wait()
	tween(fly, 0.2, { Position = UDim2.fromOffset(mouth.X, mouth.Y), Size = UDim2.fromOffset(7 * px, 7 * px), Rotation = 15 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
	fly:Destroy()

	-- Lid shuts with a bounce.
	busy -= 1
	if busy == 0 then
		SpriteView.apply(box, "DeliveryBox", 4 * px // 3)
	end
	local size = box.Size
	box.Size = UDim2.fromOffset(size.X.Offset * 1.08, size.Y.Offset * 0.9)
	tween(box, 0.25, { Size = size }, Enum.EasingStyle.Back)

	-- The value floats up and fades.
	local value = Items.sellPrice(item, stack.quality) * stack.count
	local pop = Theme.text(inner, `+${value}`, 4.4, Color3.fromRGB(255, 226, 110))
	pop.TextXAlignment = Enum.TextXAlignment.Center
	pop.AnchorPoint = Vector2.new(0.5, 1)
	pop.Size = UDim2.fromOffset(50 * px, 8 * px)
	pop.Position = UDim2.fromOffset(mouth.X, box.Position.Y.Offset)
	pop.TextStrokeTransparency = 0.3
	pop.ZIndex = 81
	tween(pop, 0.9, { Position = UDim2.fromOffset(mouth.X, box.Position.Y.Offset - 14 * px), TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(0.95, function()
		pop:Destroy()
	end)
end

function ShipUI.open()
	Remotes.get("ShipAction"):FireServer("open")
end

function ShipUI.init(gui: ScreenGui)
	local px = Theme.scale
	root = Instance.new("Frame")
	root.Name = "ShipUI"
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0.45
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 60
	root.Visible = false
	root.Active = true
	root.Parent = gui

	local _, inr = Theme.panel(root, UDim2.fromOffset(262 * px, 92 * px), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	inner = inr
	local title = Theme.text(inner, "Delivery Box", 4)
	title.Size = UDim2.fromOffset(80 * px, 7 * px)
	info = Theme.text(inner, "", 3)
	info.Position = UDim2.fromOffset(0, 8 * px)
	info.Size = UDim2.fromOffset(200 * px, 6 * px)

	local size, gap = 16 * px, px
	for i = 1, Config.Inventory.MaxCapacity do
		local s = ItemSlot.create(inner, size)
		local col, r = (i - 1) % 12, (i - 1) // 12
		s.button.Position = UDim2.fromOffset(col * (size + gap), 16 * px + r * (size + gap))
		s.button.Activated:Connect(function()
			local stack = ClientInventory.slots[i]
			if i <= ClientInventory.capacity and stack then
				local item = Items.get(stack.id)
				if item and item.category ~= "Tool" and item.price > 0 then
					task.spawn(animateDrop, s, { id = stack.id, count = stack.count, quality = stack.quality })
				end
				Remotes.get("ShipAction"):FireServer("ship", i)
			end
		end)
		Tooltip.attach(s.button, function()
			return if i <= ClientInventory.capacity then ClientInventory.slots[i] or nil else nil
		end)
		table.insert(invSlots, s)
	end

	-- The box itself, big, on the right.
	local x = 12 * (size + gap) + 4 * px
	box = SpriteView.create(nil)
	SpriteView.apply(box, "DeliveryBox", 4 * px // 3)
	box.Size = UDim2.fromOffset(42 * px, 32 * px)
	box.Position = UDim2.fromOffset(x, 14 * px)
	box.ZIndex = 70
	box.Parent = inner
	undo = Theme.button(inner, "Take back", function()
		Remotes.get("ShipAction"):FireServer("undo")
	end)
	undo.Size = UDim2.fromOffset(30 * px, 9 * px)
	undo.Position = UDim2.fromOffset(x + 6 * px, 50 * px)
	local close = Theme.button(inner, "Close", ShipUI.close)
	close.Size = UDim2.fromOffset(30 * px, 9 * px)
	close.Position = UDim2.fromOffset(x + 6 * px, 62 * px)

	Remotes.get("ShipUpdate").OnClientEvent:Connect(onUpdate)
	ClientInventory.Changed:Connect(function()
		if root.Visible then
			renderInv()
		end
	end)
end

return ShipUI

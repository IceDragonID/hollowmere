--!strict
-- One inventory slot button: recessed wooden slot skin, item icon, stack count and a
-- quality marker (silver / gold / iridescent). Used by the hotbar, the
-- inventory page and the chest screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Items = require(ReplicatedStorage.Items)
local SpriteView = require(script.Parent.Parent.Engine.SpriteView)
local Theme = require(script.Parent.Theme)

export type Slot = {
	button: TextButton,
	icon: ImageLabel,
	count: TextLabel,
	star: Frame,
	stackId: string?,
}

local ItemSlot = {}

local QUALITY_COLORS = {
	[1] = Color3.fromRGB(200, 210, 225),
	[2] = Color3.fromRGB(245, 200, 60),
	[3] = Color3.fromRGB(200, 110, 240),
}

-- `size` is the slot's side in screen pixels. The slot skin is 20 art pixels
-- (a 16px icon with a 2px recessed border), scaled to fit.
function ItemSlot.create(parent: Instance, size: number): Slot
	local px = Theme.scale
	local unit = math.max(1, size / 20) -- screen pixels per slot-art pixel
	local b = Instance.new("TextButton")
	b.Name = "Slot"
	b.AutoButtonColor = false
	b.Text = ""
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = Color3.fromRGB(214, 180, 128)
	b.BorderSizePixel = 0
	if not Theme.skin(b, "UI_Slot", unit) then
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Border"
		stroke.Color = Theme.colors.woodDark
		stroke.Thickness = math.max(1, px // 2)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = b
	end

	local icon = SpriteView.create(b)
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	-- Whole-pixel icon scale so item art stays crisp, leaving the border visible.
	local iconScale = math.max(1, math.floor((size - 4 * unit) / 16))
	local iconSize = if size - 4 * unit >= 16 then iconScale * 16 else size - 4
	icon.Size = UDim2.fromOffset(iconSize, iconSize)
	icon.ZIndex = 1
	icon.Visible = false

	local count = Instance.new("TextLabel")
	count.Name = "Count"
	count.BackgroundTransparency = 1
	count.FontFace = Theme.font
	count.Text = ""
	count.TextSize = math.max(10, math.floor(size * 0.28))
	count.TextColor3 = Color3.fromRGB(255, 246, 222)
	count.TextStrokeColor3 = Color3.fromRGB(46, 26, 14)
	count.TextStrokeTransparency = 0
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.TextYAlignment = Enum.TextYAlignment.Bottom
	count.AnchorPoint = Vector2.new(1, 1)
	count.Position = UDim2.new(1, -math.floor(2 * unit), 1, -math.floor(2.5 * unit))
	count.Size = UDim2.fromScale(1, 0.5)
	count.ZIndex = 3
	count.Parent = b

	local q = math.max(4, math.floor(3 * unit))
	local star = Instance.new("Frame")
	star.Name = "Quality"
	star.Size = UDim2.fromOffset(q, q)
	star.Position = UDim2.fromOffset(math.floor(2.5 * unit), size - q - math.floor(2.5 * unit))
	star.BorderSizePixel = 0
	star.Rotation = 45
	star.ZIndex = 3
	star.Visible = false
	local ss = Instance.new("UIStroke")
	ss.Color = Color3.fromRGB(46, 26, 14)
	ss.Thickness = math.max(1, math.floor(unit / 2))
	ss.Parent = star
	star.Parent = b

	-- Water level for the watering can: a slim bar along the bottom.
	local meter = Instance.new("Frame")
	meter.Name = "Water"
	meter.AnchorPoint = Vector2.new(0.5, 1)
	meter.Position = UDim2.new(0.5, 0, 1, -math.floor(2 * unit))
	meter.Size = UDim2.new(1, -math.floor(6 * unit), 0, math.max(2, math.floor(1.5 * unit)))
	meter.BackgroundColor3 = Color3.fromRGB(46, 26, 14)
	meter.BorderSizePixel = 0
	meter.ZIndex = 3
	meter.Visible = false
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.fromRGB(96, 170, 230)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 4
	fill.Parent = meter
	meter.Parent = b

	b:SetAttribute("Unit", unit)
	b.Parent = parent
	return { button = b, icon = icon, count = count, star = star, stackId = nil }
end

-- Shows a stack (or empty). `state`: "normal", "selected", "locked", "held".
function ItemSlot.set(slot: Slot, stack: any, state: string?)
	local s = state or "normal"
	local skin = slot.button:FindFirstChild("Skin")
	if skin then
		Theme.skin(slot.button, if s == "selected" then "UI_SlotSelected" elseif s == "locked" then "UI_SlotLocked" else "UI_Slot", slot.button:GetAttribute("Unit") :: number)
	else
		slot.button.BackgroundColor3 = if s == "selected"
			then Color3.fromRGB(250, 226, 150)
			elseif s == "locked" then Color3.fromRGB(120, 100, 80)
			else Color3.fromRGB(214, 180, 128)
		local stroke = slot.button:FindFirstChild("Border") :: UIStroke?
		if stroke then
			stroke.Color = if s == "selected" then Color3.fromRGB(200, 60, 40) else Theme.colors.woodDark
		end
	end
	local item = stack and Items.get(stack.id)
	local meter = slot.button:FindFirstChild("Water") :: Frame?
	if meter then
		local can = item and item.tool and item.tool.kind == "WateringCan"
		meter.Visible = can == true
		if can and item and item.tool then
			local cap = Config.Farming.CanCapacity[item.tool.tier] or Config.Farming.CanCapacity[1]
			local left = Players.LocalPlayer:GetAttribute("CanWater") :: number? or 0
			local fill = meter:FindFirstChild("Fill") :: Frame
			fill.Size = UDim2.fromScale(math.clamp(left / cap, 0, 1), 1)
		end
	end
	if not stack or not item then
		slot.icon.Visible = false
		slot.count.Text = ""
		slot.star.Visible = false
		slot.stackId = nil
		return
	end
	slot.stackId = stack.id
	SpriteView.apply(slot.icon, item.sprite, math.max(1, slot.icon.Size.X.Offset // 16))
	slot.icon.Visible = true
	slot.icon.ImageTransparency = if s == "held" then 0.6 else 0
	slot.count.Text = if stack.count > 1 then tostring(stack.count) else ""
	local qc = QUALITY_COLORS[stack.quality]
	slot.star.Visible = qc ~= nil
	if qc then
		slot.star.BackgroundColor3 = qc
	end
end

return ItemSlot

--!strict
-- Pixel UI building blocks: wooden panels with a chunky 2px border around a
-- parchment inside, pixel font text, and buttons. Sizes are in UI pixels and
-- scale with Theme.scale (set from the pixel scale).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)

local Theme = {}

Theme.font = Font.new(Config.Render.FontFamily)
Theme.scale = 3 -- UI pixel scale; Main keeps it equal to the render scale

Theme.colors = {
	woodDark = Color3.fromRGB(74, 44, 26),
	wood = Color3.fromRGB(150, 96, 52),
	parchment = Color3.fromRGB(246, 226, 180),
	ink = Color3.fromRGB(60, 36, 20),
	button = Color3.fromRGB(200, 140, 70),
	buttonHover = Color3.fromRGB(226, 166, 92),
	buttonOn = Color3.fromRGB(120, 170, 80),
	disabled = Color3.fromRGB(150, 140, 120),
}

-- A wooden panel; returns (outer, inner). Put content in `inner`.
function Theme.panel(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2?): (Frame, Frame)
	local px = Theme.scale
	local outer = Instance.new("Frame")
	outer.Size = size
	outer.Position = position
	outer.AnchorPoint = anchor or Vector2.zero
	outer.BackgroundColor3 = Theme.colors.woodDark
	outer.BorderSizePixel = 0
	local wood = Instance.new("Frame")
	wood.Name = "Wood"
	wood.BackgroundColor3 = Theme.colors.wood
	wood.BorderSizePixel = 0
	wood.Position = UDim2.fromOffset(px * 2, px * 2)
	wood.Size = UDim2.new(1, -px * 4, 1, -px * 4)
	wood.Parent = outer
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundColor3 = Theme.colors.parchment
	inner.BorderSizePixel = 0
	inner.Position = UDim2.fromOffset(px * 2, px * 2)
	inner.Size = UDim2.new(1, -px * 4, 1, -px * 4)
	inner.Parent = wood
	local pad = Instance.new("UIPadding")
	local p = UDim.new(0, px * 3)
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = p, p, p, p
	pad.Parent = inner
	outer.Parent = parent
	return outer, inner
end

function Theme.text(parent: Instance, text: string, size: number?, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Theme.font
	l.Text = text
	l.TextSize = math.floor((size or 3) * Theme.scale)
	l.TextColor3 = color or Theme.colors.ink
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextWrapped = true
	l.Size = UDim2.new(1, 0, 0, l.TextSize + 4)
	l.Parent = parent
	return l
end

function Theme.button(parent: Instance, text: string, onClick: () -> (), enabled: boolean?): TextButton
	local px = Theme.scale
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = if enabled == false then Theme.colors.disabled else Theme.colors.button
	b.BorderSizePixel = 0
	b.FontFace = Theme.font
	b.Text = text
	b.TextSize = math.floor(3 * px)
	b.TextColor3 = Theme.colors.ink
	b.Size = UDim2.new(1, 0, 0, math.floor(7 * px))
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.colors.woodDark
	stroke.Thickness = math.max(1, px // 2)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	if enabled ~= false then
		b.MouseEnter:Connect(function()
			if b:GetAttribute("On") ~= true then
				b.BackgroundColor3 = Theme.colors.buttonHover
			end
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = if b:GetAttribute("On") == true then Theme.colors.buttonOn else Theme.colors.button
		end)
		b.Activated:Connect(onClick)
	end
	b.Parent = parent
	return b
end

-- Marks a toggle button on/off (green when on).
function Theme.setOn(b: TextButton, on: boolean)
	b:SetAttribute("On", on)
	b.BackgroundColor3 = if on then Theme.colors.buttonOn else Theme.colors.button
end

function Theme.list(parent: Instance, gap: number?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, math.floor((gap or 2) * Theme.scale))
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

return Theme

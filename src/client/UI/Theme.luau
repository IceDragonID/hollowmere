--!strict
-- Pixel UI building blocks: wooden panels with a chunky 2px border around a
-- parchment inside, pixel font text, and buttons. Sizes are in UI pixels and
-- scale with Theme.scale (set from the pixel scale).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Sprites = require(ReplicatedStorage.Sprites)
local ArtAtlas = require(ReplicatedStorage.ArtAtlas)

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

-- 9-slice skins drawn in tools/art/ui_frames.py (slice centers in sprite pixels).
local SLICES: { [string]: Rect } = {
	UI_Bar = Rect.new(7, 7, 17, 17),
	UI_Panel = Rect.new(6, 6, 18, 18),
	UI_Slot = Rect.new(5, 5, 15, 15),
	UI_SlotSelected = Rect.new(5, 5, 15, 15),
	UI_SlotLocked = Rect.new(5, 5, 15, 15),
	UI_Button = Rect.new(4, 4, 8, 7),
	UI_ButtonHover = Rect.new(4, 4, 8, 7),
	UI_ButtonOn = Rect.new(4, 4, 8, 7),
	UI_ButtonOff = Rect.new(4, 4, 8, 7),
	UI_ButtonDanger = Rect.new(4, 4, 8, 7),
}

-- Puts 9-slice skin `name` behind `obj`'s children (a "Skin" ImageLabel) and
-- hides obj's flat background. Returns nil when the art isn't uploaded yet,
-- so callers keep their flat-color look.
function Theme.skin(obj: GuiObject, name: string, sliceScale: number?): ImageLabel?
	local sprite = Sprites.get(name)
	if not sprite.image then
		return nil
	end
	local img = obj:FindFirstChild("Skin") :: ImageLabel?
	if not img then
		local new = Instance.new("ImageLabel")
		new.Name = "Skin"
		new.BackgroundTransparency = 1
		new.Size = UDim2.fromScale(1, 1)
		new.ZIndex = 0
		new.ResampleMode = Enum.ResamplerMode.Pixelated
		new.ScaleType = Enum.ScaleType.Slice
		new.Parent = obj
		img = new
	end
	local view = img :: ImageLabel
	view.ImageContent = ArtAtlas.content(sprite.image :: string)
	view.ImageRectOffset = sprite.rectOffset or Vector2.zero
	view.ImageRectSize = sprite.rectSize or Vector2.zero
	view.SliceCenter = SLICES[name]
	view.SliceScale = sliceScale or Theme.scale
	obj.BackgroundTransparency = 1
	return view
end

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
	if Theme.skin(outer, "UI_Panel") then
		wood.BackgroundTransparency = 1
		inner.BackgroundTransparency = 1
	end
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

local function buttonSkin(b: TextButton, hover: boolean)
	if b:GetAttribute("Disabled") == true then
		return "UI_ButtonOff"
	elseif b:GetAttribute("On") == true then
		return "UI_ButtonOn"
	elseif hover then
		return "UI_ButtonHover"
	elseif b:GetAttribute("Tone") == "danger" then
		return "UI_ButtonDanger"
	end
	return "UI_Button"
end

local function flatColor(b: TextButton, hover: boolean): Color3
	if b:GetAttribute("Disabled") == true then
		return Theme.colors.disabled
	elseif b:GetAttribute("On") == true then
		return Theme.colors.buttonOn
	elseif hover then
		return Theme.colors.buttonHover
	elseif b:GetAttribute("Tone") == "danger" then
		return Color3.fromRGB(150, 70, 60)
	end
	return Theme.colors.button
end

-- Redraws a button for its state (normal / hover / on / disabled / tone).
local function paint(b: TextButton, hover: boolean)
	if b:FindFirstChild("Skin") then
		Theme.skin(b, buttonSkin(b, hover))
	else
		b.BackgroundColor3 = flatColor(b, hover)
	end
end

-- A chunky wooden button. Change its text with Theme.setText (skinned
-- buttons draw the text in a child label so it sits above the skin).
function Theme.button(parent: Instance, text: string, onClick: () -> (), enabled: boolean?): TextButton
	local px = Theme.scale
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.FontFace = Theme.font
	b.Text = text
	b.TextSize = math.floor(3 * px)
	b.TextColor3 = Theme.colors.ink
	b.Size = UDim2.new(1, 0, 0, math.floor(7 * px))
	b:SetAttribute("Disabled", enabled == false)
	if Theme.skin(b, buttonSkin(b, false)) then
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 1, -2 * px) -- centered on the face, above the 2px lip
		label.FontFace = Theme.font
		label.Text = text
		label.TextSize = b.TextSize
		label.TextColor3 = if enabled == false then Color3.fromRGB(90, 80, 70) else Theme.colors.ink
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.ZIndex = 2
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 2 * px)
		pad.PaddingRight = UDim.new(0, 2 * px)
		pad.Parent = label
		label.Parent = b
		b.Text = ""
		-- Callers may restyle the button itself; mirror that onto the label.
		b:GetPropertyChangedSignal("Text"):Connect(function()
			if b.Text ~= "" then
				label.Text = b.Text
				b.Text = ""
			end
		end)
		b:GetPropertyChangedSignal("TextSize"):Connect(function()
			label.TextSize = b.TextSize
		end)
		b:GetPropertyChangedSignal("TextXAlignment"):Connect(function()
			label.TextXAlignment = b.TextXAlignment
		end)
	else
		b.BackgroundColor3 = flatColor(b, false)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.colors.woodDark
		stroke.Thickness = math.max(1, px // 2)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = b
	end
	if enabled ~= false then
		b.MouseEnter:Connect(function()
			paint(b, true)
		end)
		b.MouseLeave:Connect(function()
			paint(b, false)
		end)
		b.Activated:Connect(onClick)
	end
	b.Parent = parent
	return b
end

function Theme.setText(b: TextButton, text: string)
	local label = b:FindFirstChild("Label") :: TextLabel?
	if label then
		label.Text = text
	else
		b.Text = text
	end
end

-- Marks a toggle button on/off (green when on).
function Theme.setOn(b: TextButton, on: boolean)
	b:SetAttribute("On", on)
	paint(b, false)
end

-- A colored variant: "danger" (red, e.g. Trash) or nil for the default.
function Theme.setTone(b: TextButton, tone: string?)
	b:SetAttribute("Tone", tone)
	local label = b:FindFirstChild("Label") :: TextLabel?
	if label then
		label.TextColor3 = if tone == "danger" then Theme.colors.parchment else Theme.colors.ink
	end
	paint(b, false)
end

function Theme.list(parent: Instance, gap: number?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, math.floor((gap or 2) * Theme.scale))
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

return Theme

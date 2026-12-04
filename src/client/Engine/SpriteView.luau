--!strict
-- One on-screen sprite. Each view is an ImageLabel that can show either a real
-- image (sheet rect, animation frame) or a placeholder: a colored box with a
-- 1px darker outline and a 1–2 letter label. The renderer reuses views from
-- pools, so apply() skips work when nothing changed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sprites = require(ReplicatedStorage.Sprites)
local CoastalArt = require(ReplicatedStorage.CoastalArt)
local ArtAtlas = require(ReplicatedStorage.ArtAtlas)
local Config = require(ReplicatedStorage.Config)

local SpriteView = {}

local FONT = Font.new(Config.Render.FontFamily)

type ViewState = { id: string?, scale: number, frame: number, labelSize: number, transparency: number, variant: number }
local states: { [ImageLabel]: ViewState } = setmetatable({}, { __mode = "k" }) :: any

local function darker(c: Color3): Color3
	return Color3.new(c.R * 0.7, c.G * 0.7, c.B * 0.7)
end

function SpriteView.create(parent: Instance?): ImageLabel
	local view = Instance.new("ImageLabel")
	view.BorderSizePixel = 0
	view.ResampleMode = Enum.ResamplerMode.Pixelated
	view.ScaleType = Enum.ScaleType.Stretch
	view.Image = ""
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Parent = view
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.ZIndex = 2
	label.Parent = view
	states[view] = { id = nil, scale = 0, frame = 0, labelSize = 0, transparency = -1, variant = 0 }
	view.Parent = parent
	return view
end

-- Shows sprite `id` at pixel `scale`. `labelScale` grows labels on big sprites.
-- `variant` (any integer, e.g. a tile-position hash) picks one of the sprite's
-- alternate rects so repeated tiles don't look stamped.
function SpriteView.apply(view: ImageLabel, id: string, scale: number, labelScale: number?, variant: number?)
	local st = states[view]
	local ls = math.floor((labelScale or 1) * 5 * scale)
	local vi = variant or 0
	if st.id == id and st.scale == scale and st.labelSize == ls and st.variant == vi then
		return
	end
	local drawing = view:FindFirstChild("CoastalArt")
	if drawing and st.id ~= id then drawing:Destroy() end
	st.id, st.scale, st.labelSize, st.frame, st.transparency, st.variant = id, scale, ls, 0, -1, vi
	local sprite = Sprites.get(id)
	local fill = view:FindFirstChild("Fill") :: Frame
	local label = view:FindFirstChild("Label") :: TextLabel
	if CoastalArt.drawings[id] then
		view.Image = ""
		view.BackgroundTransparency = 1
		fill.Visible = false
		label.Visible = false
		if not view:FindFirstChild("CoastalArt") then CoastalArt.mount(view,id) end
		return
	end
	if sprite.image then
		view.ImageContent = ArtAtlas.content(sprite.image)
		view.BackgroundTransparency = 1
		view.ImageTransparency = 0
		if sprite.variants then
			view.ImageRectOffset = sprite.variants[vi % #sprite.variants + 1]
		elseif sprite.frames then
			view.ImageRectOffset = sprite.rectOffset or sprite.frames[1]
		else
			view.ImageRectOffset = sprite.rectOffset or Vector2.zero
		end
		view.ImageRectSize = sprite.rectSize or Vector2.zero
		fill.Visible = false
		label.Visible = false
	else
		local color = sprite.color or Color3.new(1, 0, 1)
		view.Image = ""
		view.BackgroundColor3 = sprite.outline or darker(color)
		view.BackgroundTransparency = sprite.transparency or 0
		fill.Visible = true
		fill.BackgroundColor3 = color
		fill.BackgroundTransparency = sprite.transparency or 0
		fill.Position = UDim2.fromOffset(scale, scale)
		fill.Size = UDim2.new(1, -2 * scale, 1, -2 * scale)
		local text = sprite.label or ""
		label.Visible = text ~= ""
		label.Text = text
		label.TextSize = ls
		label.TextColor3 = sprite.labelColor or Color3.new(1, 1, 1)
	end
end

-- Shows animation frame `n` (1-based, wraps); 0 = the base rect (standing
-- pose for characters). No-op for placeholders.
function SpriteView.setFrame(view: ImageLabel, n: number)
	local st = states[view]
	if not st.id or st.frame == n then
		return
	end
	st.frame = n
	local drawing = view:FindFirstChild("CoastalArt")
	if drawing and drawing:IsA("Frame") then
		if st.id == "Fountain" then
			local phase = (math.max(1,math.floor(n))-1)%4+1
			for i=1,4 do
				local spray = drawing:FindFirstChild("Spray"..i) :: Frame
				spray.Visible = i == phase
			end
		end
		if string.sub(st.id, 1, 9) == "FruitTop_" then drawing.Rotation = if n == 2 then 1 else 0 end
		return
	end
	local sprite = Sprites.get(st.id)
	if sprite.image and sprite.frames then
		view.ImageRectOffset = if n == 0
			then (sprite.rectOffset or sprite.frames[1])
			else sprite.frames[(n - 1) % #sprite.frames + 1]
	end
end

function SpriteView.spriteId(view: ImageLabel): string?
	local st = states[view]
	return st and st.id
end

-- Number of animation frames for a sprite (1 for still/placeholder sprites).
function SpriteView.frameCount(id: string): number
	local sprite = Sprites.get(id)
	return if sprite.image and sprite.frames then #sprite.frames else 1
end

function SpriteView.setTransparency(view: ImageLabel, t: number)
	local st = states[view]
	if st.transparency == t then
		return
	end
	st.transparency = t
	local drawing = view:FindFirstChild("CoastalArt")
	if drawing then
		for _, pixel in drawing:GetChildren() do
			if pixel:IsA("Frame") and string.sub(pixel.Name,1,5) ~= "Spray" then pixel.BackgroundTransparency = t end
		end
		return
	end
	local sprite = Sprites.get(st.id or "Missing")
	local base = sprite.transparency or 0
	local combined = 1 - (1 - base) * (1 - t)
	if sprite.image then
		view.ImageTransparency = t
	else
		view.BackgroundTransparency = combined
		local fill = view:FindFirstChild("Fill") :: Frame
		fill.BackgroundTransparency = combined
		local label = view:FindFirstChild("Label") :: TextLabel
		label.TextTransparency = t
		label.TextStrokeTransparency = 0.4 + 0.6 * t
	end
end

return SpriteView

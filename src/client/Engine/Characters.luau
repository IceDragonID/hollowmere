--!strict
-- Draws 2D characters (local player, other players; NPCs and animals later)
-- in the y-sorted Objects layer. Player characters are layered sprites
-- (body, shoes, pants, shirt, face, hair) tinted from their Appearance.
-- A character is positioned by its feet point in source pixels.
--
-- If the Characters sheet isn't available, falls back to one placeholder
-- sprite per facing ("PlayerDown", ...) with a 1px walking bob.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Appearance = require(ReplicatedStorage.Appearance)
local Sprites = require(ReplicatedStorage.Sprites)
local SpriteView = require(script.Parent.SpriteView)
local Renderer = require(script.Parent.Renderer)

local P = Config.Player
local FONT = Font.new(Config.Render.FontFamily)
local LAYER_COUNT = 6
local WHITE = Color3.new(1, 1, 1)

export type Character = {
	x: number, -- feet, source px
	y: number,
	facing: string, -- "Up" | "Down" | "Left" | "Right"
	moving: boolean,
	look: Appearance.Look,
	animTime: number,
	frame: Frame,
	layers: { ImageLabel },
	shadow: ImageLabel,
	nameLabel: TextLabel?,
	layerKey: string, -- facing + look, to skip re-applying sprites
}

local Characters = {}

local all: { Character } = {}

local function hasLayeredArt(): boolean
	local s = Sprites.Sprites["Char_Masc_Body_Down"]
	return s ~= nil and s.image ~= nil
end

function Characters.new(look: Appearance.Look?, displayName: string?): Character
	local frame = Instance.new("Frame")
	frame.Name = "Character"
	frame.BackgroundTransparency = 1
	local shadow = SpriteView.create(frame)
	shadow.Name = "Shadow"
	shadow.ZIndex = 1
	local layers = {}
	for i = 1, LAYER_COUNT do
		local v = SpriteView.create(frame)
		v.Name = "Layer" .. i
		v.ZIndex = 1 + i
		layers[i] = v
	end
	local nameLabel: TextLabel? = nil
	if displayName then
		local l = Instance.new("TextLabel")
		l.Name = "Name"
		l.BackgroundTransparency = 1
		l.FontFace = FONT
		l.Text = displayName
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.2
		l.ZIndex = 10
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Parent = frame
		nameLabel = l
	end
	frame.Parent = Renderer.layers.Objects
	local c: Character = {
		x = 0,
		y = 0,
		facing = "Down",
		moving = false,
		look = look or Appearance.Default,
		animTime = 0,
		frame = frame,
		layers = layers,
		shadow = shadow,
		nameLabel = nameLabel,
		layerKey = "",
	}
	table.insert(all, c)
	Characters.layout(c)
	return c
end

function Characters.setLook(c: Character, look: Appearance.Look)
	c.look = look
	c.layerKey = ""
end

function Characters.destroy(c: Character)
	local i = table.find(all, c)
	if i then
		table.remove(all, i)
	end
	c.frame:Destroy()
end

-- Re-applies sizes after a pixel-scale change.
function Characters.layout(c: Character)
	local s = Renderer.scale
	c.frame.Size = UDim2.fromOffset(P.SpriteWidth * s, P.SpriteHeight * s)
	for _, v in c.layers do
		v.Size = UDim2.fromOffset(P.SpriteWidth * s, P.SpriteHeight * s)
	end
	c.shadow.Size = UDim2.fromOffset(12 * s, 4 * s)
	c.shadow.Position = UDim2.fromOffset(2 * s, (P.SpriteHeight - 3) * s)
	SpriteView.apply(c.shadow, "Shadow", s)
	if c.nameLabel then
		c.nameLabel.TextSize = 3 * s
		c.nameLabel.Position = UDim2.new(0.5, 0, 0, 2 * s)
	end
	c.layerKey = ""
end

function Characters.relayoutAll()
	for _, c in all do
		Characters.layout(c)
	end
end

-- Sprite rect in source px: {left, top, right, bottom}.
function Characters.box(c: Character): { number }
	local left = c.x - P.SpriteWidth / 2
	local top = c.y - P.SpriteHeight + 2
	return { left, top, left + P.SpriteWidth, top + P.SpriteHeight }
end

-- Applies sprites + tints for the current facing/look (only when changed).
local function applyLayers(c: Character, s: number)
	local key = `{c.facing}|{c.look.body}|{c.look.hair}|{c.look.skin}|{c.look.hairColor}|{c.look.shirt}|{c.look.pants}|{c.look.shoes}|{s}`
	if key == c.layerKey then
		return
	end
	c.layerKey = key
	if hasLayeredArt() then
		for i, layer in Appearance.layers(c.look, c.facing) do
			local v = c.layers[i]
			SpriteView.apply(v, layer[1], s)
			v.ImageColor3 = layer[2] or WHITE
			v.Visible = true
		end
	else
		SpriteView.apply(c.layers[1], "Player" .. c.facing, s)
		c.layers[1].ImageColor3 = WHITE
		for i = 2, LAYER_COUNT do
			c.layers[i].Visible = false
		end
	end
end

function Characters.update(dt: number)
	local s = Renderer.scale
	local layered = hasLayeredArt()
	for _, c in all do
		if c.moving then
			c.animTime += dt
		else
			c.animTime = 0
		end
		applyLayers(c, s)
		local step = math.floor(c.animTime / P.WalkFrameTime)
		local bob = 0
		if layered then
			local n = if c.moving then step % 4 + 1 else 0
			for _, v in c.layers do
				SpriteView.setFrame(v, n)
			end
		elseif c.moving then
			bob = step % 2 -- placeholder walk: 1px bob
		end
		c.layers[1].Position = UDim2.fromOffset(0, -bob * s)
		local box = Characters.box(c)
		c.frame.Position = UDim2.fromOffset(math.floor(box[1]) * s, math.floor(box[2]) * s)
		c.frame.ZIndex = math.floor(c.y)
	end
end

return Characters

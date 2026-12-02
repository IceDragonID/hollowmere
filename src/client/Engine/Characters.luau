--!strict
-- Draws 2D characters (the local player, other players, and later NPCs and
-- animals) in the y-sorted Objects layer. A character is positioned by its
-- feet point in source pixels; its sprite is `spriteBase .. facing`
-- (e.g. "PlayerDown"). Real art can supply walk `frames`; placeholders bob 1px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local SpriteView = require(script.Parent.SpriteView)
local Renderer = require(script.Parent.Renderer)

local P = Config.Player
local FONT = Font.new(Config.Render.FontFamily)

export type Character = {
	x: number, -- feet, source px
	y: number,
	facing: string, -- "Up" | "Down" | "Left" | "Right"
	moving: boolean,
	spriteBase: string,
	animTime: number,
	frame: Frame,
	body: ImageLabel,
	shadow: ImageLabel,
	nameLabel: TextLabel?,
}

local Characters = {}

local all: { Character } = {}

function Characters.new(spriteBase: string, displayName: string?): Character
	local frame = Instance.new("Frame")
	frame.Name = "Character"
	frame.BackgroundTransparency = 1
	local shadow = SpriteView.create(frame)
	shadow.Name = "Shadow"
	shadow.ZIndex = 1
	local body = SpriteView.create(frame)
	body.Name = "Body"
	body.ZIndex = 2
	local nameLabel: TextLabel? = nil
	if displayName then
		local l = Instance.new("TextLabel")
		l.Name = "Name"
		l.BackgroundTransparency = 1
		l.FontFace = FONT
		l.Text = displayName
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.2
		l.ZIndex = 3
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
		spriteBase = spriteBase,
		animTime = 0,
		frame = frame,
		body = body,
		shadow = shadow,
		nameLabel = nameLabel,
	}
	table.insert(all, c)
	Characters.layout(c)
	return c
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
	c.body.Size = UDim2.fromOffset(P.SpriteWidth * s, P.SpriteHeight * s)
	c.shadow.Size = UDim2.fromOffset(12 * s, 4 * s)
	c.shadow.Position = UDim2.fromOffset(2 * s, (P.SpriteHeight - 3) * s)
	SpriteView.apply(c.shadow, "Shadow", s)
	if c.nameLabel then
		c.nameLabel.TextSize = 3 * s
		c.nameLabel.Position = UDim2.new(0.5, 0, 0, -s)
	end
	c.animTime = -1 -- force a sprite refresh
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

function Characters.update(dt: number)
	local s = Renderer.scale
	for _, c in all do
		if c.moving then
			c.animTime = math.max(0, c.animTime) + dt
		else
			c.animTime = 0
		end
		local id = c.spriteBase .. c.facing
		SpriteView.apply(c.body, id, s)
		local frames = SpriteView.frameCount(id)
		local step = math.floor(c.animTime / P.WalkFrameTime)
		local bob = 0
		if frames > 1 then
			SpriteView.setFrame(c.body, if c.moving then step % frames + 1 else 1)
		elseif c.moving then
			bob = step % 2 -- placeholder walk: 1px bob
		end
		c.body.Position = UDim2.fromOffset(0, -bob * s)
		local box = Characters.box(c)
		c.frame.Position = UDim2.fromOffset(math.floor(box[1]) * s, math.floor(box[2]) * s)
		c.frame.ZIndex = math.floor(c.y)
	end
end

return Characters

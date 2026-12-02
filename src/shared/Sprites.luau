--!strict
-- Sprite registry. Every visual in the game is looked up here by id.
--
-- Placeholder sprites (no `image`): drawn as a colored rectangle with a 1px
-- darker outline and a short label, e.g. { color = ..., label = "Tu" }.
--
-- Real sprites: set `image` (rbxassetid://...). For sprite sheets also set
-- `rectOffset`/`rectSize` (in sheet pixels). For animations give `frames`, a
-- list of rect offsets on the same sheet, plus `frameTime` in seconds.
--   Tree = { image = "rbxassetid://123", rectSize = Vector2.new(48, 80),
--            rectOffset = Vector2.new(0, 0) }
--   PlayerWalkDown = { image = "rbxassetid://456", rectSize = Vector2.new(16, 32),
--            frames = { Vector2.new(0,0), Vector2.new(16,0), Vector2.new(32,0) }, frameTime = 0.14 }
-- Swapping placeholder art for real art means editing only this file.

export type Sprite = {
	color: Color3?,
	outline: Color3?, -- defaults to color darkened 30%
	label: string?, -- 1–2 letters drawn on placeholders
	labelColor: Color3?,
	transparency: number?,
	image: string?,
	rectOffset: Vector2?,
	rectSize: Vector2?,
	frames: { Vector2 }?,
	frameTime: number?,
	variants: { Vector2 }?, -- alternate rects; tiles pick one by map position
}

local rgb = Color3.fromRGB

local Sprites: { [string]: Sprite } = {
	Missing = { color = rgb(255, 0, 255), label = "??" },

	------------------------------------------------------------------ ground
	-- Ground tiles get a subtle outline so the map doesn't look like a grid.
	Grass = { color = rgb(106, 168, 79), outline = rgb(98, 158, 72) },
	GrassDark = { color = rgb(86, 146, 64), outline = rgb(80, 138, 60) },
	Dirt = { color = rgb(160, 120, 80), outline = rgb(150, 112, 74) },
	Path = { color = rgb(196, 170, 120), outline = rgb(184, 160, 112) },
	Cobble = { color = rgb(150, 150, 160), outline = rgb(132, 132, 142) },
	Sand = { color = rgb(232, 214, 150), outline = rgb(222, 204, 140) },
	Water = { color = rgb(64, 130, 200), outline = rgb(58, 120, 188) },
	DeepWater = { color = rgb(40, 96, 170), outline = rgb(36, 88, 160) },
	WoodFloor = { color = rgb(170, 120, 72), outline = rgb(140, 96, 56) },
	Wall = { color = rgb(120, 86, 60), outline = rgb(90, 62, 42), label = "" },
	Bridge = { color = rgb(150, 104, 60), outline = rgb(110, 74, 40) },
	Void = { color = rgb(0, 0, 0), outline = rgb(0, 0, 0) },

	------------------------------------------------------------------ decor
	Flowers = { color = rgb(230, 120, 170), label = "fl", transparency = 0 },
	Tuft = { color = rgb(80, 140, 60), label = "," },
	Rug = { color = rgb(170, 60, 60), outline = rgb(130, 40, 40) },

	------------------------------------------------------------------ objects (1x1)
	TreeTrunk = { color = rgb(110, 72, 40), label = "Tr" },
	Rock = { color = rgb(140, 140, 140), label = "St" },
	Weed = { color = rgb(70, 130, 40), label = "We" },
	Stump = { color = rgb(130, 90, 50), label = "Su" },
	Twig = { color = rgb(150, 110, 70), label = "Tw" },
	Fence = { color = rgb(180, 140, 90), label = "Fe" },
	Bush = { color = rgb(50, 120, 60), label = "Bu" },
	Sign = { color = rgb(200, 160, 100), label = "Si" },
	Lamp = { color = rgb(240, 220, 120), label = "La" },
	Mailbox = { color = rgb(200, 60, 60), label = "Mb" },
	Shell = { color = rgb(250, 220, 210), label = "Sh" },

	------------------------------------------------------------------ features (multi-tile)
	TreeTop = { color = rgb(40, 110, 50), label = "Tr" },
	PineTop = { color = rgb(30, 90, 60), label = "Pi" },
	Boulder = { color = rgb(110, 110, 120), label = "Bo" },
	Log = { color = rgb(120, 80, 40), label = "Lg" },
	Farmhouse = { color = rgb(180, 110, 80), label = "FH" },
	Roof = { color = rgb(150, 60, 50), label = "" },
	Greenhouse = { color = rgb(150, 190, 180), label = "GH" },
	ShippingBin = { color = rgb(150, 100, 50), label = "SB" },
	Shop = { color = rgb(200, 170, 120), label = "Sp" },
	House = { color = rgb(190, 150, 120), label = "Hs" },
	Fountain = { color = rgb(120, 170, 220), label = "Fo" },
	NoticeBoard = { color = rgb(160, 120, 70), label = "NB" },
	Bed = { color = rgb(90, 120, 200), label = "Be" },
	TV = { color = rgb(60, 60, 70), label = "TV" },
	Table = { color = rgb(160, 110, 60), label = "Tb" },
	Dock = { color = rgb(140, 100, 60), label = "" },
	Door = { color = rgb(90, 60, 30), label = "Dr" },

	------------------------------------------------------------------ characters
	-- Placeholder characters use one sprite per facing; the renderer adds a
	-- 1px bob while walking. Real art should provide `frames` per facing.
	PlayerDown = { color = rgb(60, 110, 190), label = "v", labelColor = rgb(255, 255, 255) },
	PlayerUp = { color = rgb(50, 90, 160), label = "^", labelColor = rgb(255, 255, 255) },
	PlayerLeft = { color = rgb(55, 100, 175), label = "<", labelColor = rgb(255, 255, 255) },
	PlayerRight = { color = rgb(55, 100, 175), label = ">", labelColor = rgb(255, 255, 255) },
	OtherPlayerDown = { color = rgb(190, 110, 60), label = "v", labelColor = rgb(255, 255, 255) },
	OtherPlayerUp = { color = rgb(160, 90, 50), label = "^", labelColor = rgb(255, 255, 255) },
	OtherPlayerLeft = { color = rgb(175, 100, 55), label = "<", labelColor = rgb(255, 255, 255) },
	OtherPlayerRight = { color = rgb(175, 100, 55), label = ">", labelColor = rgb(255, 255, 255) },
	Shadow = { color = rgb(0, 0, 0), outline = rgb(0, 0, 0), transparency = 0.7 },

	------------------------------------------------------------------ debug
	DebugSolid = { color = rgb(255, 40, 40), outline = rgb(255, 40, 40), transparency = 0.6 },
}

-- Real art from the generated sheet overrides the placeholders above. Sprites
-- without sheet art (shops, houses, ...) keep their placeholder look.
local ArtAssets = require(script.Parent.ArtAssets)
local SpriteArt = require(script.Parent.SpriteArt)
if ArtAssets.Sheet ~= "" then
	for id, art in SpriteArt.sprites do
		local s: Sprite = Sprites[id] or {}
		s.image = ArtAssets.Sheet
		s.rectOffset = art.rectOffset
		s.rectSize = art.rectSize
		s.frames = (art :: any).frames
		s.variants = (art :: any).variants
		Sprites[id] = s
	end
end

-- Returns the sprite for an id, or the magenta Missing sprite so typos are visible.
local function get(id: string): Sprite
	return Sprites[id] or Sprites.Missing
end

return {
	Sprites = Sprites,
	get = get,
}

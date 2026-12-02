--!strict
-- Every tunable number in the game lives here. Later phases add their own
-- sections (Time, Energy, Farming, ...) instead of hard-coding values.

local Config = {}

Config.Version = "0.1.0-phase1"

-- Developers who can open the debug panel outside Studio. In Studio every
-- user gets it so playtests work. The server re-checks every command.
Config.DebugUserIds = {
	[5232005859] = true,
}

Config.Render = {
	TileSize = 16, -- source pixels per tile
	DefaultScale = 3, -- whole-number pixel scale
	LargeScreenScale = 4, -- used when the viewport is at least this tall:
	LargeScreenMinHeight = 1000,
	MinScale = 2,
	MaxScale = 6,
	ViewMarginTiles = 1, -- extra tiles rendered around the viewport
	FontFamily = "rbxasset://fonts/families/PressStart2P.json",
	-- ZIndex bands inside the World frame (ZIndexBehavior = Sibling).
	LayerZ = {
		Ground = 1,
		Decor = 2,
		Objects = 3, -- objects + characters, y-sorted inside
		Above = 4,
		Highlight = 5,
		Weather = 6,
		Tint = 7,
	},
	AboveFadeTransparency = 0.55, -- tree tops / roofs fade when the player is under them
}

Config.Player = {
	WalkSpeed = 5, -- tiles per second
	SlowSpeed = 2, -- while Shift / slow walking is held
	ExhaustedSpeed = 2.5, -- used by Phase 2 when energy < 0
	-- Collision box at the feet, in source pixels, relative to the feet point.
	HitboxWidth = 10,
	HitboxHeight = 6,
	SpriteWidth = 16,
	SpriteHeight = 24,
	WalkFrameTime = 0.14, -- seconds per walk animation frame
	InteractRange = 1, -- tiles; clicked tiles must be this close
}

Config.Camera = {
	ShakeDecay = 8, -- per second
}

Config.Warp = {
	FadeTime = 0.18,
	Cooldown = 0.6,
}

Config.Network = {
	MoveSendRate = 10, -- client position updates per second
	MaxSpeedTolerance = 1.6, -- server allows this multiple of WalkSpeed before rejecting
	RemoteLerp = 12, -- smoothing for other players' sprites
}

Config.Mobile = {
	ThumbstickRadius = 60, -- screen pixels
	ButtonSize = 72,
	TapToMove = true,
}

return Config

--!strict
-- Every tunable number in the game lives here. Later phases add their own
-- sections (Time, Energy, Farming, ...) instead of hard-coding values.

local Config = {}

Config.Version = "0.7.0-phase7"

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
		Edge = 2, -- soft transitions (grass over paths, banks over water)
		Decor = 3,
		Objects = 4, -- objects + characters, y-sorted inside
		Above = 5,
		Highlight = 6,
		Weather = 7,
		Tint = 8,
		Glow = 9, -- night lights drawn above the tint so they stay bright
	},
	AnimFrameTime = 0.45, -- water shimmer
	SwayFrameTime = 0.9, -- tree canopies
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
	SpriteHeight = 32,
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

------------------------------------------------------------------ Phase 2

-- Clock: minutes since midnight of the current day. 2:00 AM is 26 * 60.
Config.Time = {
	DayStart = 6 * 60, -- 6:00 AM
	DayEnd = 26 * 60, -- 2:00 AM (next calendar day): everyone still up passes out
	Midnight = 24 * 60,
	MinutesPerStep = 10,
	SecondsPerStep = 7, -- real seconds per 10 game minutes
	DaysPerSeason = 28,
	Seasons = { "Spring", "Summer", "Fall", "Winter" },
	Weekdays = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" },
	StartMoney = 500,
}

Config.Energy = {
	Max = 270,
	-- Wake-up energy as a fraction of max:
	WakeFull = 1, -- went to bed before midnight
	WakeLate = 0.75, -- went to bed after midnight
	WakeExhausted = 0.5, -- went to bed with energy <= 0
	WakePassedOut = 0.5, -- passed out at 2 AM
}

Config.Farming = {
	ToolReach = 1.9, -- tiles from the player's feet to the target tile
	-- Energy per swing (before skills). Charged swings cost Energy x (level + 1).
	Energy = { Hoe = 2, WateringCan = 2, Axe = 2, Pickaxe = 2, Scythe = 0 },
	-- Watering can capacity by tier: Basic, Copper, Iron, Gold, Starfall.
	CanCapacity = { 40, 55, 70, 85, 100 },
	ChargeTime = 0.55, -- seconds of holding per charge level
	-- Hits needed to clear farm debris with a basic tool, and what it drops.
	Debris = {
		Weed = { tool = "Scythe", hits = 1, drop = { "Fiber", 1, 1 } },
		Twig = { tool = "Axe", hits = 1, drop = { "Wood", 1, 2 } },
		Rock = { tool = "Pickaxe", hits = 1, drop = { "Stone", 1, 2 } },
		Stump = { tool = "Axe", hits = 4, drop = { "Hardwood", 1, 2 } },
	},
	TallGrassFiberChance = 0.5,
	GrassReturnChance = 0.1, -- empty tilled soil turning back to grass each night
	-- Fertilizer effects. quality = quality level used in the harvest roll;
	-- speed = fraction of growing days saved; keepWet = chance soil stays watered.
	Fertilizers = {
		BasicFertilizer = { tile = "Fert_Basic", quality = 1 },
		QualityFertilizer = { tile = "Fert_Quality", quality = 2 },
		PremiumFertilizer = { tile = "Fert_Premium", quality = 3 },
		SpeedGro = { tile = "Fert_Speed", speed = 0.1 },
		RapidGro = { tile = "Fert_Rapid", speed = 0.25 },
		MoistureMulch = { tile = "Fert_Mulch", keepWet = 0.5 },
	},
	-- Sprinkler reach: "plus" = the 4 orthogonal tiles, a number = square radius.
	Sprinklers = { Sprinkler = "plus", QualitySprinkler = 1, DeluxeSprinkler = 2, StarfallSprinkler = 3 },
	ScarecrowRadius = 8,
	Scarecrows = { Scarecrow = true, ScarecrowPumpkin = true, ScarecrowKnight = true, ScarecrowBird = true },
	CrowMinCrops = 16, -- fewer crops than this and crows ignore the farm
	CrowChance = 0.4, -- chance per night that crows visit an unguarded farm
	CrowEats = { 1, 3 },
	GiantChance = 0.01, -- per night, per 3x3 patch of a giant-capable crop
	GiantDrops = { 15, 21 },
	GiantHits = 3,
	FarmingLevel = 0, -- placeholder until skills (Phase 10)
}

Config.Health = {
	Max = 100,
}

Config.PassOut = {
	MoneyLossFraction = 0.1,
	MoneyLossMax = 1000,
}

-- Chance of each weather for TOMORROW, per season. Day 1 of a season is
-- always Sunny. Festivals (Phase 18) override through WorldState.
Config.Weather = {
	Types = { "Sunny", "Rainy", "Stormy", "Windy", "Snowy" },
	Chances = {
		Spring = { Sunny = 0.6, Rainy = 0.22, Stormy = 0.06, Windy = 0.12 },
		Summer = { Sunny = 0.65, Rainy = 0.17, Stormy = 0.18 },
		Fall = { Sunny = 0.58, Rainy = 0.22, Stormy = 0.05, Windy = 0.15 },
		Winter = { Sunny = 0.5, Snowy = 0.5 },
	},
	StormStrikeEvery = { 8, 25 }, -- seconds between lightning strikes
	Particles = { Rainy = 110, Stormy = 160, Snowy = 90, Windy = 22 },
	LuckRange = 0.1, -- daily luck is uniform in [-range, range]
}

-- Screen tint over the day. Each key: minute of day, color, overlay
-- transparency (1 = no tint). Values between keys are interpolated.
Config.Lighting = {
	Keys = {
		{ 6 * 60, Color3.fromRGB(255, 190, 140), 0.82 },
		{ 7 * 60 + 30, Color3.fromRGB(255, 255, 255), 1 },
		{ 17 * 60, Color3.fromRGB(255, 255, 255), 1 },
		{ 18 * 60 + 30, Color3.fromRGB(255, 130, 60), 0.78 },
		{ 20 * 60, Color3.fromRGB(40, 40, 120), 0.55 },
		{ 22 * 60, Color3.fromRGB(16, 16, 64), 0.42 },
		{ 26 * 60, Color3.fromRGB(6, 6, 40), 0.36 },
	},
	RainTint = Color3.fromRGB(60, 70, 96),
	RainTransparency = { Rainy = 0.78, Stormy = 0.68, Snowy = 0.88 },
	IndoorLighten = 0.3, -- indoor tint is this much more transparent
	GlowStart = 17 * 60 + 30, -- lights fade in from here...
	GlowFull = 19 * 60 + 30, -- ...to fully on
	GlowRainyDay = 0.35, -- lights on during dark rainy days
}

------------------------------------------------------------------ Phase 3

Config.Inventory = {
	StartCapacity = 24, -- backpack upgrade (Phase 5 shop) raises it to 36
	MaxCapacity = 36,
	HotbarSize = 12, -- one toolbar row; Tab swaps rows
	ChestSlots = 36,
	PlaceRange = 1.6, -- tiles from the player to a placed object
	ChestRange = 2.5, -- tiles from the player to an open chest
	EatCooldown = 0.4,
	-- Items in a new player's backpack: { id, count }.
	Starter = {
		{ "Hoe", 1 },
		{ "WateringCan", 1 },
		{ "Axe", 1 },
		{ "Pickaxe", 1 },
		{ "Scythe", 1 },
		{ "TurnipSeeds", 15 },
	},
	StarterEquip = { Shirt = "FarmShirt", Pants = "Overalls" },
}

Config.Mobile = {
	ThumbstickRadius = 60, -- screen pixels
	ButtonSize = 72,
	TapToMove = true,
}

return Config

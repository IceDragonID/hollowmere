--!strict
-- Audio ids. Placeholder ids (0) are skipped by the audio player, so the game
-- runs silently until real ids are filled in. The Audio controller (later
-- phase) picks music by context: festival > mines > location > rain > night > season.

local Sounds = {}

Sounds.SFX = {
	Footstep = 0,
	Warp = 0,
	DoorOpen = 0,
	MenuOpen = 0,
	MenuClose = 0,
	Select = 0,
	Error = 0,
	Hoe = 0,
	Water = 0,
	Axe = 0,
	Pickaxe = 0,
	Scythe = 0,
	Harvest = 0,
	Pickup = 0,
	Ship = 0,
	Coin = 0,
	Eat = 0,
	FishCast = 0,
	FishBite = 0,
	FishReel = 0,
	FishCatch = 0,
	Hit = 0,
	Hurt = 0,
	Explosion = 0,
	LevelUp = 0,
	Mail = 0,
	Thunder = 0,
}

Sounds.Music = {
	Season = { Spring = 0, Summer = 0, Fall = 0, Winter = 0 },
	Location = { Town = 0, Forest = 0, Beach = 0, Mountain = 0, Farmhouse = 0, Amberdune = 0, Skyreach = 0, Hollow = 0 },
	Night = 0,
	Rain = 0,
	Mines = { Earth = 0, Ice = 0, Lava = 0, Deeproot = 0 },
	Festival = {
		KiteDay = 0,
		SeedlingFair = 0,
		FireflyNight = 0,
		Regatta = 0,
		LanternParade = 0,
		GourdWeighIn = 0,
		IceCarving = 0,
		LongNight = 0,
	},
	CrossfadeTime = 1.5,
}

return Sounds

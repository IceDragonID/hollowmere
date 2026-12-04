--!strict
-- Uploaded sprite sheet asset ids, by sheet name (see tools/art/build.py).
-- Set a sheet to "" to fall back to placeholder boxes for its sprites.
-- After rebuilding art, re-upload the changed sheet(s) and update the id.

return {
	Main = "rbxassetid://76188295442928", -- tiles, objects, items, HUD
	Buildings = "rbxassetid://76183259313101", -- farmhouse, shops, houses
	Farming = "rbxassetid://117706600776033", -- soil, crop stages, sprinklers, scarecrows, tool tiers (set after upload)
	Interiors = "rbxassetid://124982049118036", -- shop interiors, economy icons, UI skins
	Characters = "rbxassetid://126588277905933", -- layered player parts
}

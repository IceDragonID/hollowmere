--!strict
-- Uploaded sprite sheet asset ids, by sheet name (see tools/art/build.py).
-- Set a sheet to "" to fall back to placeholder boxes for its sprites.
-- After rebuilding art, re-upload the changed sheet(s) and update the id.

return {
	Main = "rbxassetid://129571022996900", -- tiles, objects, items, HUD
	Buildings = "rbxassetid://84712558897623", -- farmhouse, shops, houses
	Farming = "rbxassetid://89997288745722", -- soil, crop stages, sprinklers, scarecrows, tool tiers (set after upload)
	Interiors = "rbxassetid://130494092962298", -- shop interiors, economy icons, UI skins
	Characters = "rbxassetid://117893886007565", -- layered player parts
}

--!strict
-- Uploaded sprite sheet asset ids, by sheet name (see tools/art/build.py).
-- Set a sheet to "" to fall back to placeholder boxes for its sprites.
-- After rebuilding art, re-upload the changed sheet(s) and update the id.

return {
	Main = "rbxassetid://126572095385972", -- tiles, objects, items, HUD
	Buildings = "rbxassetid://112401333518511", -- farmhouse, shops, houses
	Farming = "rbxassetid://83635180144847", -- soil, crop stages, sprinklers, scarecrows, tool tiers (set after upload)
	Interiors = "rbxassetid://130494092962298", -- shop interiors, economy icons, UI skins
	Characters = "rbxassetid://140280837564919", -- layered player parts
}

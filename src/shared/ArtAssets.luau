--!strict
-- Uploaded sprite sheet asset ids, by sheet name (see tools/art/build.py).
-- Set a sheet to "" to fall back to placeholder boxes for its sprites.
-- After rebuilding art, re-upload the changed sheet(s) and update the id.

return {
	Main = "rbxassetid://100243234332826", -- tiles, objects, items, HUD
	Buildings = "rbxassetid://102049684185514", -- farmhouse, shops, houses
	Farming = "rbxassetid://111578237620161", -- soil, crop stages, sprinklers, scarecrows, tool tiers (set after upload)
	Interiors = "rbxassetid://136052524062649", -- shop interiors, economy icons, UI skins
	Characters = "rbxassetid://140280837564919", -- layered player parts
}

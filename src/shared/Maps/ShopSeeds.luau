--!strict
-- HAZEL'S SEED SHOP interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Seeds".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopSeeds",
	name = "Hazel's Seed Shop",
	shop = "Seeds",
	wall = "Seed",
	floor = "Floor_Checker",
	exitMap = "Town",
	exitSpawn = "FromSeeds",
	props = {
		{ sprite = "Int_ShelfSeeds", x = 1, y = 2, w = 2, h = 2 },
		{ sprite = "Int_SeedRack", x = 9, y = 2, w = 2, h = 2 },
		{ sprite = "Int_Calendar", x = 7, y = 1, w = 2, h = 2, layer = "Decor" },
		{ sprite = "Int_ShelfGoods", x = 1, y = 6, w = 2, h = 2 },
	},
	tiles = {
		{ "Objects", "PottedPlant", 10, 7 },
		{ "Objects", "PottedPlant", 10, 8 },
	},
})

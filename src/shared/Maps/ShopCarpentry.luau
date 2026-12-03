--!strict
-- PELL'S CARPENTRY interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Carpentry".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopCarpentry",
	name = "Pell's Carpentry",
	shop = "Carpentry",
	wall = "Carpentry",
	floor = "WoodFloor",
	exitMap = "Forest",
	exitSpawn = "FromCarpentry",
	props = {
		{ sprite = "Int_Workbench", x = 8, y = 5, w = 2, h = 2 },
		{ sprite = "Int_Lumber", x = 1, y = 7, w = 2, h = 1 },
		{ sprite = "Int_ToolWall", x = 8, y = 1, w = 2, h = 2, layer = "Decor" },
		{ sprite = "Int_ShelfGoods", x = 1, y = 3, w = 2, h = 2 },
	},
	tiles = {
		{ "Objects", "Crate", 10, 7 },
		{ "Objects", "Crate", 10, 8 },
	},
})

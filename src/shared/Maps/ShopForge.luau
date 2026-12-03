--!strict
-- BRAM'S FORGE interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Forge".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopForge",
	name = "Bram's Forge",
	shop = "Forge",
	wall = "Forge",
	floor = "Floor_Stone",
	exitMap = "Town",
	exitSpawn = "FromForge",
	props = {
		{ sprite = "Int_Furnace", x = 9, y = 2, w = 2, h = 3, light = 2.6 },
		{ sprite = "Int_Anvil", x = 8, y = 5, w = 1, h = 1 },
		{ sprite = "Int_ToolWall", x = 1, y = 1, w = 2, h = 2, layer = "Decor" },
		{ sprite = "Int_ShelfGoods", x = 1, y = 4, w = 2, h = 2 },
	},
	tiles = {
		{ "Objects", "Barrel", 1, 7 },
		{ "Objects", "Crate", 2, 7 },
	},
})

--!strict
-- ROWAN'S RANCH interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Ranch".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopRanch",
	name = "Rowan's Ranch",
	shop = "Ranch",
	wall = "Ranch",
	floor = "Floor_Straw",
	exitMap = "Forest",
	exitSpawn = "FromRanch",
	props = {
		{ sprite = "Int_HayBale", x = 1, y = 4, w = 1, h = 1 },
		{ sprite = "Int_HayBale", x = 2, y = 4, w = 1, h = 1 },
		{ sprite = "Int_FeedSack", x = 9, y = 3, w = 1, h = 1 },
		{ sprite = "Int_FeedSack", x = 10, y = 3, w = 1, h = 1 },
		{ sprite = "Int_MilkCan", x = 9, y = 7, w = 1, h = 1 },
		{ sprite = "Int_ShelfGoods", x = 1, y = 6, w = 2, h = 2 },
	},
	tiles = {
	},
})

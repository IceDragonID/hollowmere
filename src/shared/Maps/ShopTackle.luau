--!strict
-- JUNIPER'S BAIT & TACKLE interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Tackle".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopTackle",
	name = "Juniper's Bait & Tackle",
	shop = "Tackle",
	wall = "Tackle",
	floor = "WoodFloor",
	exitMap = "Beach",
	exitSpawn = "FromTackle",
	props = {
		{ sprite = "Int_RodRack", x = 1, y = 3, w = 2, h = 2 },
		{ sprite = "Int_FishTank", x = 9, y = 3, w = 2, h = 2, light = 1.6 },
		{ sprite = "Int_BaitBarrel", x = 8, y = 7, w = 1, h = 1 },
		{ sprite = "Int_ShelfGoods", x = 1, y = 6, w = 2, h = 2 },
	},
	tiles = {
	},
})

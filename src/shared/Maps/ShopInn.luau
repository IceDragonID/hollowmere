--!strict
-- THE LANTERN INN interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Inn".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopInn",
	name = "The Lantern Inn",
	shop = "Inn",
	wall = "Inn",
	floor = "WoodFloor",
	exitMap = "Town",
	exitSpawn = "FromInn",
	counterX = 2,
	props = {
		{ sprite = "Int_RoundTable", x = 7, y = 4, w = 2, h = 2 },
		{ sprite = "Int_Stool", x = 6, y = 5, w = 1, h = 1 },
		{ sprite = "Int_Stool", x = 9, y = 5, w = 1, h = 1 },
		{ sprite = "Int_RoundTable", x = 8, y = 7, w = 2, h = 2 },
		{ sprite = "Int_Jukebox", x = 10, y = 2, w = 1, h = 2 },
		{ sprite = "Int_Keg", x = 1, y = 3, w = 1, h = 1 },
		{ sprite = "Int_Arcade", x = 9, y = 2, w = 1, h = 2 },
	},
	tiles = {
	},
})

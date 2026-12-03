--!strict
-- CLINIC interior (Phase 5). Layout comes from Util.ShopInterior;
-- stock and hours live in Shops.luau under "Clinic".
local ShopInterior = require(script.Parent.Parent.Util.ShopInterior)

return ShopInterior({
	id = "ShopClinic",
	name = "Clinic",
	shop = "Clinic",
	wall = "Clinic",
	floor = "Floor_Checker",
	exitMap = "Town",
	exitSpawn = "FromClinic",
	props = {
		{ sprite = "Int_ClinicBed", x = 9, y = 3, w = 1, h = 2 },
		{ sprite = "Int_ClinicBed", x = 10, y = 3, w = 1, h = 2 },
		{ sprite = "Int_MedicineCabinet", x = 1, y = 2, w = 2, h = 2 },
	},
	tiles = {
		{ "Objects", "PottedPlant", 1, 7 },
	},
})

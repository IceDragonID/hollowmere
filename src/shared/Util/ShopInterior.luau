--!strict
-- Builds a shop interior (Phase 5): a 12x10 room with a styled back wall,
-- a floor, a counter the shopkeeper works behind (its front row is the "shop"
-- interactable), props, and a doorway back outside. Each shop map file only
-- lists its style and furniture.

local MapBuilder = require(script.Parent.MapBuilder)

export type Prop = { sprite: string, x: number, y: number, w: number, h: number, solid: boolean?, layer: string?, light: number? }
export type Spec = {
	id: string, -- map id, e.g. "ShopSeeds"
	name: string,
	shop: string, -- Shops id
	wall: string, -- Wall_<wall> / WallBase_<wall>
	floor: string, -- ground tile name
	music: string?,
	exitMap: string,
	exitSpawn: string,
	counterX: number?, -- left tile of the 3-wide counter (default 4)
	props: { Prop },
	tiles: { { any } }?, -- { layer, name, x, y } extra single tiles
}

local W, H = 12, 10
local DOOR_X = 6

return function(spec: Spec)
	local b = MapBuilder.new(spec.id, spec.name, W, H, { outdoor = false, music = spec.music or "Town", ground = spec.floor })

	-- walls: dark beam on top and the sides, styled back wall, doorway at the bottom
	b:fill("Ground", "WallTop", 0, 0, W, 1)
	b:fill("Ground", "Wall_" .. spec.wall, 1, 1, W - 2, 1)
	b:fill("Ground", "WallBase_" .. spec.wall, 1, 2, W - 2, 1)
	b:fill("Ground", "WallTop", 0, 0, 1, H)
	b:fill("Ground", "WallTop", W - 1, 0, 1, H)
	b:fill("Ground", "WallTop", 0, H - 1, W, 1)
	b:fill("Decor", "WallShadow", 1, 3, W - 2, 1)
	b:set("Ground", spec.floor, DOOR_X, H - 1)
	b:set("Decor", "DoorMat", DOOR_X, H - 2)
	b:warp(DOOR_X, H - 1, 1, 1, spec.exitMap, spec.exitSpawn)

	-- the counter: the keeper stands behind it, customers in front
	local cx = spec.counterX or 4
	local cy = 4
	b:prop("Int_Counter", cx, cy, 3, 2)
	b:feature({ sprite = "Int_Register", x = cx + 2, y = cy - 0.35, w = 1, h = 1, layer = "Objects", sortY = (cy + 2) * 16 + 1 })
	for x = cx, cx + 2 do
		b:interact(x, cy + 1, "shop", spec.shop)
	end
	b:feature({ sprite = "Int_SignOpen", x = cx, y = 1, w = 2, h = 1, layer = "Decor" })

	for _, p in spec.props do
		local layer = p.layer or "Objects"
		b:feature({
			sprite = p.sprite,
			x = p.x,
			y = p.y,
			w = p.w,
			h = p.h,
			layer = layer,
			solid = if p.solid == false or layer ~= "Objects" then nil else { x = math.floor(p.x), y = math.floor(p.y), w = p.w, h = p.h },
		})
		if p.light then
			b:light(p.x + p.w / 2, p.y + p.h / 2, p.light)
		end
	end
	for _, t in spec.tiles or {} do
		b:set(t[1], t[2], t[3], t[4])
	end

	b:spawn("Door", DOOR_X, H - 2, "Up")
	b:spawn("Default", DOOR_X, H - 2, "Up")
	return b:build()
end

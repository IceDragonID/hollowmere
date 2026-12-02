--!strict
-- A character's look: body style, skin tone, hairstyle + color, outfit
-- colors. The art is layered (see tools/art/characters.py): gray layers are
-- tinted with these palette colors, so every combination works.
--
-- Stored on the Player as a JSON attribute "Appearance" (replicates to all
-- clients). Phase 6's character creator edits it and saves it.

local HttpService = game:GetService("HttpService")

export type Look = {
	body: string, -- "Masc" | "Fem"
	skin: number, -- index into Appearance.Skin
	hair: string, -- "Short" | "Long" | "Ponytail" | "Curly"
	hairColor: number,
	shirt: number, -- indices into Appearance.Clothes
	pants: number,
	shoes: number,
}

local rgb = Color3.fromRGB

local Appearance = {}

Appearance.Bodies = { "Masc", "Fem" }
Appearance.Hairs = { "Short", "Long", "Ponytail", "Curly" }

Appearance.Skin = {
	rgb(255, 224, 196),
	rgb(244, 200, 160),
	rgb(222, 170, 128),
	rgb(190, 136, 96),
	rgb(150, 100, 68),
	rgb(108, 72, 50),
}

Appearance.HairColors = {
	rgb(52, 38, 34), -- near black
	rgb(110, 66, 40), -- brown
	rgb(170, 110, 60), -- light brown
	rgb(236, 196, 110), -- blonde
	rgb(200, 84, 48), -- red
	rgb(220, 220, 228), -- silver
	rgb(110, 150, 220), -- blue
	rgb(230, 130, 170), -- pink
}

Appearance.Clothes = {
	rgb(58, 143, 160), -- teal
	rgb(200, 84, 72), -- red
	rgb(96, 158, 84), -- green
	rgb(80, 96, 160), -- blue
	rgb(150, 100, 180), -- purple
	rgb(236, 196, 96), -- mustard
	rgb(240, 236, 224), -- cream
	rgb(70, 70, 82), -- charcoal
	rgb(140, 96, 62), -- brown
	rgb(232, 140, 160), -- pink
	rgb(74, 80, 126), -- denim
	rgb(88, 64, 48), -- dark leather
}

Appearance.Default = {
	body = "Masc",
	skin = 2,
	hair = "Short",
	hairColor = 2,
	shirt = 1,
	pants = 11,
	shoes = 12,
} :: Look

-- Clamps every field to a valid value (server uses this on client input).
function Appearance.sanitize(raw: any): Look
	local d = Appearance.Default
	local t = if type(raw) == "table" then raw else {}
	local function idx(v: any, max: number, fallback: number): number
		return if type(v) == "number" and v % 1 == 0 and v >= 1 and v <= max then v else fallback
	end
	return {
		body = if table.find(Appearance.Bodies, t.body) then t.body else d.body,
		skin = idx(t.skin, #Appearance.Skin, d.skin),
		hair = if table.find(Appearance.Hairs, t.hair) then t.hair else d.hair,
		hairColor = idx(t.hairColor, #Appearance.HairColors, d.hairColor),
		shirt = idx(t.shirt, #Appearance.Clothes, d.shirt),
		pants = idx(t.pants, #Appearance.Clothes, d.pants),
		shoes = idx(t.shoes, #Appearance.Clothes, d.shoes),
	}
end

-- A varied but stable look per player until they make their own (Phase 6).
function Appearance.forUserId(userId: number): Look
	local r = Random.new(math.abs(userId) + 7)
	return {
		body = Appearance.Bodies[r:NextInteger(1, 2)],
		skin = r:NextInteger(1, #Appearance.Skin),
		hair = Appearance.Hairs[r:NextInteger(1, #Appearance.Hairs)],
		hairColor = r:NextInteger(1, 5),
		shirt = r:NextInteger(1, 10),
		pants = r:NextInteger(8, 11),
		shoes = 12,
	}
end

function Appearance.encode(look: Look): string
	return HttpService:JSONEncode(look)
end

function Appearance.decode(s: any): Look
	if type(s) ~= "string" then
		return Appearance.Default
	end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, s)
	return Appearance.sanitize(if ok then t else nil)
end

-- Layer list (back to front) for a facing: { spriteId, tint? }.
function Appearance.layers(look: Look, facing: string): { { any } }
	local b = look.body
	return {
		{ `Char_{b}_Body_{facing}`, Appearance.Skin[look.skin] },
		{ `Char_Shoes_{facing}`, Appearance.Clothes[look.shoes] },
		{ `Char_{b}_Pants_{facing}`, Appearance.Clothes[look.pants] },
		{ `Char_{b}_Shirt_{facing}`, Appearance.Clothes[look.shirt] },
		{ `Char_{b}_Face_{facing}`, nil },
		{ `Char_Hair_{look.hair}_{facing}`, Appearance.HairColors[look.hairColor] },
	}
end

return Appearance

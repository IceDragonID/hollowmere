--!strict
-- Title screen and character creator (Phase 6).
--   Host:     three save slots: Load a farm, or New Farm -> creator.
--   Joining:  "waiting for the host", or the farmhand creator if the farm is
--             already open and you have no profile in it.
-- The creator shows a live preview of your farmer and, for a new farm, the
-- pet and the farm layout. Everything is checked again on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Appearance = require(ReplicatedStorage.Appearance)
local Signal = require(ReplicatedStorage.Util.Signal)
local Engine = script.Parent.Parent.Engine
local SpriteView = require(Engine.SpriteView)
local PlayerController = require(Engine.PlayerController)
local Theme = require(script.Parent.Theme)

local TitleUI = {}
TitleUI.Closed = Signal.new()

local LAYOUTS = {
	{ "Meadow", "Big open fields. The classic start." },
	{ "Riverside", "A river runs through. Less field, better fishing." },
	{ "Woodland", "Groves and stumps everywhere. Rich foraging." },
	{ "Cliffside", "A rocky terrace in the south. Ore in the stones." },
	{ "Orchard", "Rows of trees in the east field. Less open space." },
}
local PETS = { { "Cat", { "Ginger", "Gray", "Black" } }, { "Dog", { "Golden", "Brown", "Spotted" } } }

local root: Frame
local page: Frame
local mode = ""

function TitleUI.isOpen(): boolean
	return root ~= nil and root.Visible
end

local function clear()
	for _, c in page:GetChildren() do
		c:Destroy()
	end
end

local function label(text: string, size: number, x: number, y: number, w: number, color: Color3?): TextLabel
	local px = Theme.scale
	local l = Theme.text(page, text, size, color or Theme.colors.parchment)
	l.Position = UDim2.fromOffset(x * px, y * px)
	l.Size = UDim2.fromOffset(w * px, (size + 3) * px)
	l.ZIndex = 302
	return l
end

local function button(text: string, x: number, y: number, w: number, fn: () -> ()): TextButton
	local px = Theme.scale
	local b = Theme.button(page, text, fn)
	b.Position = UDim2.fromOffset(x * px, y * px)
	b.Size = UDim2.fromOffset(w * px, 10 * px)
	b.ZIndex = 302
	return b
end

local function title(sub: string)
	local t = label("HOLLOWMERE", 12, 0, 6, 300, Color3.fromRGB(246, 214, 120))
	t.TextXAlignment = Enum.TextXAlignment.Center
	local s = label(sub, 4, 0, 22, 300)
	s.TextXAlignment = Enum.TextXAlignment.Center
end

------------------------------------------------------------------ slots

local function showSlots(slots: { [string]: any }, count: number)
	clear()
	title("Choose a farm")
	for i = 1, count do
		local info = slots[tostring(i)]
		local y = 36 + (i - 1) * 26
		local card = Instance.new("Frame")
		card.BackgroundColor3 = Color3.fromRGB(246, 226, 180)
		card.BorderSizePixel = 0
		card.Position = UDim2.fromOffset(60 * Theme.scale, y * Theme.scale)
		card.Size = UDim2.fromOffset(180 * Theme.scale, 22 * Theme.scale)
		card.ZIndex = 301
		card.Parent = page
		if info then
			local a = label(`{info.farm}  -  {info.farmer}`, 4, 64, y + 2, 120, Theme.colors.ink)
			a.ZIndex = 303
			local b = label(`{info.date}   ${info.money}   {info.layout}`, 3, 64, y + 10, 120, Theme.colors.ink)
			b.ZIndex = 303
			local go = button("Load", 196, y + 6, 40, function()
				Remotes.get("SaveAction"):FireServer("load", i)
				clear()
				title("Loading...")
			end)
			go.ZIndex = 303
		else
			local a = label(`Empty slot {i}`, 4, 64, y + 6, 120, Theme.colors.ink)
			a.ZIndex = 303
			local go = button("New Farm", 186, y + 6, 50, function()
				TitleUI.creator("new", i)
			end)
			go.ZIndex = 303
		end
	end
end

------------------------------------------------------------------ creator

local function preview(parent: Instance, x: number, y: number, scale: number): (Appearance.Look) -> ()
	local px = Theme.scale
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromRGB(110, 160, 90)
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(x * px, y * px)
	frame.Size = UDim2.fromOffset(16 * scale, 32 * scale)
	frame.ZIndex = 302
	frame.Parent = parent
	local views = {}
	for i = 1, 6 do
		local v = SpriteView.create(frame)
		v.Size = UDim2.fromScale(1, 1)
		v.ZIndex = 302 + i
		views[i] = v
	end
	return function(look: Appearance.Look)
		for i, layer in Appearance.layers(look, "Down") do
			local v = views[i]
			SpriteView.apply(v, layer[1], scale)
			SpriteView.setFrame(v, 0)
			v.ImageColor3 = layer[2] or Color3.new(1, 1, 1)
		end
	end
end

local function textBox(placeholder: string, x: number, y: number, w: number, maxLen: number): TextBox
	local px = Theme.scale
	local box = Instance.new("TextBox")
	box.PlaceholderText = placeholder
	box.Text = ""
	box.ClearTextOnFocus = false
	box.FontFace = Theme.font
	box.TextSize = math.floor(3.4 * px)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.BackgroundColor3 = Theme.colors.parchment
	box.TextColor3 = Theme.colors.ink
	box.BorderSizePixel = 0
	box.Position = UDim2.fromOffset(x * px, y * px)
	box.Size = UDim2.fromOffset(w * px, 9 * px)
	box.ZIndex = 302
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 2 * px)
	pad.Parent = box
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > maxLen then
			box.Text = string.sub(box.Text, 1, maxLen)
		end
	end)
	box.Parent = page
	return box
end

-- "◀ value ▶" picker. `get`/`set` read and change one field.
local function picker(name: string, x: number, y: number, count: () -> number, get: () -> number, set: (number) -> (), show: (number) -> string)
	label(name, 3.4, x, y + 1, 40)
	local value = label("", 3.4, x + 52, y + 1, 50)
	value.TextXAlignment = Enum.TextXAlignment.Center
	local function refresh()
		value.Text = show(get())
	end
	button("<", x + 40, y, 10, function()
		set((get() - 2) % count() + 1)
		refresh()
	end)
	button(">", x + 104, y, 10, function()
		set(get() % count() + 1)
		refresh()
	end)
	refresh()
	return refresh
end

function TitleUI.creator(kind: string, slot: number?)
	clear()
	title(if kind == "new" then "A new farm" else "Join this farm as a farmhand")
	local look: Appearance.Look = table.clone(Appearance.Default)
	local pet = { kind = 1, coat = 1 }
	local layout = 1
	local px = Theme.scale
	local draw = preview(page, 20, 44, 2 * px)

	local name = textBox("Your name", 60, 36, 70, 16)
	local favorite = textBox("Favorite thing", 136, 36, 80, 20)
	local farmName, petName
	if kind == "new" then
		farmName = textBox("Farm name", 60, 48, 70, 18)
		petName = textBox("Pet's name", 136, 48, 80, 14)
	end

	local y = if kind == "new" then 62 else 50
	local function field(n: string, f: string, count: number, show: (number) -> string)
		picker(n, 60, y, function()
			return count
		end, function()
			return (look :: any)[f]
		end, function(v)
			(look :: any)[f] = v
			draw(look)
		end, show)
		y += 11
	end
	picker("Body", 60, y, function()
		return #Appearance.Bodies
	end, function()
		return table.find(Appearance.Bodies, look.body) or 1
	end, function(v)
		look.body = Appearance.Bodies[v]
		draw(look)
	end, function(v)
		return if Appearance.Bodies[v] == "Masc" then "Style A" else "Style B"
	end)
	y += 11
	field("Skin", "skin", #Appearance.Skin, function(v)
		return `Tone {v}`
	end)
	picker("Hair", 60, y, function()
		return #Appearance.Hairs
	end, function()
		return table.find(Appearance.Hairs, look.hair) or 1
	end, function(v)
		look.hair = Appearance.Hairs[v]
		draw(look)
	end, function(v)
		return Appearance.Hairs[v]
	end)
	y += 11
	field("Hair color", "hairColor", #Appearance.HairColors, function(v)
		return `Color {v}`
	end)
	field("Shirt", "shirt", #Appearance.Clothes, function(v)
		return `Color {v}`
	end)
	field("Pants", "pants", #Appearance.Clothes, function(v)
		return `Color {v}`
	end)

	if kind == "new" then
		-- Pet and farm layout in a second column.
		local refreshCoat: () -> ()
		picker("Pet", 182, 62, function()
			return #PETS
		end, function()
			return pet.kind
		end, function(v)
			pet.kind = v
			pet.coat = 1
			refreshCoat()
		end, function(v)
			return PETS[v][1]
		end)
		refreshCoat = picker("Coat", 182, 73, function()
			return #PETS[pet.kind][2]
		end, function()
			return pet.coat
		end, function(v)
			pet.coat = v
		end, function(v)
			return PETS[pet.kind][2][math.min(v, #PETS[pet.kind][2])]
		end)
		local desc = label("", 3, 182, 97, 118)
		desc.TextWrapped = true
		desc.Size = UDim2.fromOffset(118 * px, 14 * px)
		picker("Farm", 182, 86, function()
			return #LAYOUTS
		end, function()
			return layout
		end, function(v)
			layout = v
			desc.Text = LAYOUTS[v][2]
		end, function(v)
			return LAYOUTS[v][1]
		end)
		desc.Text = LAYOUTS[layout][2]
	end

	local status = label("", 3.4, 60, 144, 200, Color3.fromRGB(255, 200, 160))
	button(if kind == "new" then "Start farming" else "Join", 60, 132, 60, function()
		if #name.Text == 0 then
			status.Text = "Pick a name for your farmer."
			return
		end
		local form = {
			name = name.Text,
			favorite = favorite.Text,
			look = look,
			farmName = farmName and farmName.Text or nil,
			petName = petName and petName.Text or nil,
			petKind = PETS[pet.kind][1],
			petCoat = PETS[pet.kind][2][pet.coat],
			layout = LAYOUTS[layout][1],
		}
		status.Text = "Starting..."
		if kind == "new" then
			Remotes.get("SaveAction"):FireServer("new", slot, form)
		else
			Remotes.get("SaveAction"):FireServer("join", form)
		end
	end)
	if kind == "new" then
		button("Back", 124, 132, 40, function()
			Remotes.get("SaveAction"):FireServer("list")
		end)
	end
	draw(look)
end

------------------------------------------------------------------ flow

local function onUpdate(packet: any)
	mode = packet.mode
	if mode == "playing" then
		root.Visible = false
		PlayerController.setFrozen("title", false)
		TitleUI.Closed:Fire()
		return
	end
	root.Visible = true
	PlayerController.setFrozen("title", true)
	if mode == "host" then
		showSlots(packet.slots or {}, packet.count or 3)
	elseif mode == "farmhand" then
		TitleUI.creator("farmhand")
	elseif mode == "wait" then
		clear()
		title(`Waiting for {packet.host} to open a farm...`)
		task.delay(3, function()
			if mode == "wait" then
				Remotes.get("SaveAction"):FireServer("list")
			end
		end)
	elseif mode == "error" then
		clear()
		title(packet.text or "Something went wrong.")
		button("Try again", 125, 40, 50, function()
			Remotes.get("SaveAction"):FireServer("list")
		end)
	end
end

function TitleUI.init(gui: ScreenGui)
	root = Instance.new("Frame")
	root.Name = "Title"
	root.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 300
	root.Active = true
	root.Parent = gui
	page = Instance.new("Frame")
	page.BackgroundTransparency = 1
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.Position = UDim2.fromScale(0.5, 0.5)
	page.Size = UDim2.fromOffset(300 * Theme.scale, 160 * Theme.scale)
	page.ZIndex = 300
	page.Parent = root
	PlayerController.setFrozen("title", true)
	Remotes.get("SaveUpdate").OnClientEvent:Connect(onUpdate)
	Remotes.get("SaveAction"):FireServer("list")
end

return TitleUI

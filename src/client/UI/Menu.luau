--!strict
-- The game menu (E / Esc / gamepad B / MENU button). Tabs: Inventory,
-- Skills, Social, Map, Crafting, Cooking, Collections, Quests, Options,
-- Exit. Tabs whose phase isn't built yet show what's coming. Later phases
-- replace a placeholder with Menu.setPage(name, builder).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Util.Signal)
local Theme = require(script.Parent.Theme)
local Tooltip = require(script.Parent.Tooltip)
local Held = require(script.Parent.Held)
local InventoryPage = require(script.Parent.InventoryPage)
local OptionsPage = require(script.Parent.OptionsPage)

local Menu = {}

Menu.OpenChanged = Signal.new()

local TABS = {
	{ "Inventory", "Items" },
	{ "Skills", "Skills" },
	{ "Social", "Social" },
	{ "Map", "Map" },
	{ "Crafting", "Craft" },
	{ "Cooking", "Cook" },
	{ "Collections", "Collect" },
	{ "Quests", "Quests" },
	{ "Options", "Options" },
	{ "Exit", "Exit" },
}

local COMING = {
	Skills = "Skills and levels arrive in Phase 10.",
	Social = "Townspeople and friendship arrive in Phase 15.",
	Map = "The world map arrives in a later phase.",
	Crafting = "Crafting arrives in Phase 11.",
	Cooking = "Cooking arrives in Phase 12.",
	Collections = "Collections arrive in Phase 17.",
	Quests = "Quests arrive in Phase 17.",
	Exit = "Saving and the title screen arrive in Phase 6.",
}

local root: Frame
local pages: { [string]: Frame } = {}
local tabButtons: { [string]: TextButton } = {}
local refreshers: { [string]: () -> () } = {}
local current = "Inventory"

function Menu.isOpen(): boolean
	return root ~= nil and root.Visible
end

function Menu.show(tab: string)
	current = tab
	for name, page in pages do
		page.Visible = name == tab
	end
	for name, b in tabButtons do
		Theme.setOn(b, name == tab)
	end
	local r = refreshers[tab]
	if r then
		r()
	end
	Tooltip.hide()
	Held.clear()
end

function Menu.open(tab: string?)
	root.Visible = true
	Menu.show(tab or current)
	Menu.OpenChanged:Fire(true)
end

function Menu.close()
	if not Menu.isOpen() then
		return
	end
	root.Visible = false
	Tooltip.hide()
	Held.clear()
	Menu.OpenChanged:Fire(false)
end

function Menu.toggle()
	if Menu.isOpen() then
		Menu.close()
	else
		Menu.open()
	end
end

function Menu.init(gui: ScreenGui, options: OptionsPage.Context)
	local px = Theme.scale
	root = Instance.new("Frame")
	root.Name = "Menu"
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0.45
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 60
	root.Visible = false
	root.Active = true -- swallow clicks so they don't reach the world
	root.Parent = gui

	local W, H = 214, 104
	local panel, inner = Theme.panel(root, UDim2.fromOffset((W + 14) * px, (H + 20) * px), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	panel.Name = "Panel"

	local tabs = Instance.new("Frame")
	tabs.Name = "Tabs"
	tabs.BackgroundTransparency = 1
	tabs.Size = UDim2.new(1, 0, 0, 9 * px)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, px)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = tabs
	tabs.Parent = inner
	local tabW = math.floor((W - #TABS) / #TABS)
	for i, t in TABS do
		local b = Theme.button(tabs, t[2], function()
			Menu.show(t[1])
		end)
		b.LayoutOrder = i
		b.Size = UDim2.fromOffset(tabW * px, 9 * px)
		b.TextSize = math.floor(2.8 * px)
		tabButtons[t[1]] = b
	end

	local close = Theme.button(panel, "X", Menu.close)
	close.Size = UDim2.fromOffset(9 * px, 9 * px)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 2 * px, 0, -2 * px)

	for _, t in TABS do
		local page = Instance.new("Frame")
		page.Name = t[1]
		page.BackgroundTransparency = 1
		page.Position = UDim2.fromOffset(0, 12 * px)
		page.Size = UDim2.new(1, 0, 1, -12 * px)
		page.Visible = false
		page.Parent = inner
		pages[t[1]] = page
		local msg = COMING[t[1]]
		if msg then
			local l = Theme.text(page, `{t[1]}\n\n{msg}`, 4)
			l.Size = UDim2.fromScale(1, 1)
			l.LineHeight = 1.3
		end
	end
	refreshers.Inventory = InventoryPage.build(pages.Inventory)
	refreshers.Options = OptionsPage.build(pages.Options, options)
end

-- Replaces a tab's content (used by later phases: Skills, Social, ...).
function Menu.setPage(tab: string, build: (Frame) -> () -> ())
	local page = pages[tab]
	if page then
		page:ClearAllChildren()
		refreshers[tab] = build(page)
	end
end

return Menu

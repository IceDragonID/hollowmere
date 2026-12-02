--!strict
-- Bottom-left list of items just received ("+3 Wood"). Repeated pickups of
-- the same item add to the existing line.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Items = require(ReplicatedStorage.Items)
local SpriteView = require(script.Parent.Parent.Engine.SpriteView)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local Theme = require(script.Parent.Theme)

local PickupFeed = {}

local LIFETIME = 3.5

type Entry = { frame: Frame, label: TextLabel, count: number, expires: number }

local list: Frame
local entries: { [string]: Entry } = {}

local function remove(id: string, e: Entry)
	if entries[id] == e then
		entries[id] = nil
	end
	local tw = TweenService:Create(e.frame, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
	TweenService:Create(e.label, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	tw:Play()
	tw.Completed:Wait()
	e.frame:Destroy()
end

function PickupFeed.add(id: string, count: number, quality: number)
	local item = Items.get(id)
	if not item then
		return
	end
	local key = id .. "#" .. quality
	local e = entries[key]
	local px = Theme.scale
	if not e then
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Theme.colors.woodDark
		f.BackgroundTransparency = 0.25
		f.BorderSizePixel = 0
		f.Size = UDim2.fromOffset(80 * px, 12 * px)
		local icon = SpriteView.create(f)
		SpriteView.apply(icon, item.sprite, px)
		icon.Size = UDim2.fromOffset(10 * px, 10 * px)
		icon.Position = UDim2.fromOffset(px, px)
		local label = Theme.text(f, "", 3.4, Theme.colors.parchment)
		label.Position = UDim2.fromOffset(13 * px, 0)
		label.Size = UDim2.new(1, -14 * px, 1, 0)
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.TextStrokeTransparency = 0.6
		f.Parent = list
		e = { frame = f, label = label, count = 0, expires = 0 }
		entries[key] = e
	end
	local entry = e :: Entry
	entry.count += count
	entry.expires = os.clock() + LIFETIME
	local q = if quality > 0 then Items.QualityNames[quality] .. " " else ""
	entry.label.Text = `+{entry.count} {q}{item.name}`
	local myExpiry = entry.expires
	task.delay(LIFETIME, function()
		if entries[key] == entry and entry.expires == myExpiry then
			remove(key, entry)
		end
	end)
end

function PickupFeed.init(gui: ScreenGui)
	local px = Theme.scale
	list = Instance.new("Frame")
	list.Name = "PickupFeed"
	list.BackgroundTransparency = 1
	list.AnchorPoint = Vector2.new(0, 1)
	list.Position = UDim2.new(0, 4 * px, 1, -30 * px)
	list.Size = UDim2.fromOffset(80 * px, 80 * px)
	local layout = Theme.list(list, 1)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.Parent = gui
	ClientInventory.Gained:Connect(PickupFeed.add)
end

return PickupFeed

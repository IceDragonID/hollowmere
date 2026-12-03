--!strict
-- Shop screen (Phase 5): the shop's stock on the left (buy 1 or 5), your
-- backpack on the right (pick a slot, sell 1 or all), and the shop's
-- services underneath the stock: the backpack upgrade at the seed shop and
-- tool upgrades at the forge. The server sends ShopUpdate after every action.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Shops = require(ReplicatedStorage.Shops)
local Config = require(ReplicatedStorage.Config)
local Signal = require(ReplicatedStorage.Util.Signal)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local Theme = require(script.Parent.Theme)
local ItemSlot = require(script.Parent.ItemSlot)
local Tooltip = require(script.Parent.Tooltip)

local ShopUI = {}
ShopUI.OpenChanged = Signal.new()

local root: Frame
local title: TextLabel
local hours: TextLabel
local list: ScrollingFrame
local sellInfo: TextLabel
local sellOne: TextButton
local sellAll: TextButton
local invSlots: { ItemSlot.Slot } = {}
local current: { [string]: any }? = nil
local picked: number? = nil

function ShopUI.isOpen(): boolean
	return root ~= nil and root.Visible
end

function ShopUI.close()
	if root and root.Visible then
		root.Visible = false
		current = nil
		picked = nil
		Tooltip.hide()
		ShopUI.OpenChanged:Fire(false)
	end
end

local function act(...)
	if current then
		Remotes.get("ShopAction"):FireServer(...)
	end
end

local function row(order: number, iconId: string?, text: string, buttons: { { any } }): Frame
	local px = Theme.scale
	local r = Instance.new("Frame")
	r.BackgroundColor3 = Color3.fromRGB(240, 214, 168)
	r.BackgroundTransparency = if order % 2 == 0 then 0.35 else 0.7
	r.BorderSizePixel = 0
	r.Size = UDim2.new(1, -2 * px, 0, 12 * px)
	r.LayoutOrder = order
	if iconId then
		local slot = ItemSlot.create(r, 11 * px)
		slot.button.Position = UDim2.fromOffset(0, math.floor(0.5 * px))
		local stack = { id = iconId, count = 1, quality = 0 }
		ItemSlot.set(slot, stack)
		Tooltip.attach(slot.button, function()
			return stack
		end)
	end
	-- Buttons are sized to their label and laid out from the right edge.
	local widths, used = {}, 0
	for i, bdef in buttons do
		widths[i] = math.max(14, #bdef[1] * 3 + 5)
		used += widths[i] + 1
	end
	local label = Theme.text(r, text, 3)
	label.Position = UDim2.fromOffset(13 * px, 0)
	label.Size = UDim2.new(1, -(14 + used) * px, 1, 0)
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	local right = 0
	for i = #buttons, 1, -1 do
		local bdef = buttons[i]
		local b = Theme.button(r, bdef[1], bdef[2])
		b.Size = UDim2.fromOffset(widths[i] * px, 9 * px)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -right * px, 0.5, 0)
		right += widths[i] + 1
	end
	r.Parent = list
	return r
end

local function renderStock()
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local p = current
	if not p then
		return
	end
	local order = 0
	for _, line in p.stock do
		local item = Items.get(line.item)
		if item then
			order += 1
			row(order, item.id, `{item.name}   ${line.price}`, {
				{ "Buy", function()
					act("buy", p.shop, line.item, 1)
				end },
				{ "x5", function()
					act("buy", p.shop, line.item, 5)
				end },
			})
		end
	end
	if p.backpack then
		order += 1
		row(order, "LargePack", `Large Pack: {p.backpack.capacity} slots   ${p.backpack.price}`, {
			{ "Buy", function()
				act("backpack", p.shop)
			end },
		})
	end
	if p.job then
		local item = Items.get(p.job.item)
		order += 1
		if p.job.daysLeft <= 0 then
			row(order, p.job.item, `{item and item.name or "Tool"} is ready!`, {
				{ "Take", function()
					act("collect", p.shop)
				end },
			})
		else
			row(order, p.job.item, `{item and item.name or "Tool"}: ready in {p.job.daysLeft} day{if p.job.daysLeft == 1 then "" else "s"}`, {})
		end
	end
	for _, offer in p.upgrades or {} do
		local to = Items.get(offer.to)
		local bar = Items.get(offer.bar)
		if to and bar then
			order += 1
			row(order, offer.to, `Upgrade to {to.name}: ${offer.price} + {offer.bars} {bar.name}`, {
				{ "Upgrade", function()
					act("upgrade", p.shop, offer.kind)
				end },
			})
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, order * 13 * Theme.scale)
end

local function renderSell()
	local p = current
	local shop = p and Shops.get(p.shop)
	local buys = shop and shop.buys ~= false
	for i, s in invSlots do
		local stack = ClientInventory.slots[i]
		local state = if i > ClientInventory.capacity then "locked" elseif i == picked then "selected" else "normal"
		ItemSlot.set(s, if i > ClientInventory.capacity then nil else (stack or nil), state)
	end
	local stack = picked and ClientInventory.slots[picked]
	local item = stack and Items.get(stack.id)
	if not buys then
		sellInfo.Text = "This shop doesn't buy anything."
	elseif shop and stack and item then
		if item.category == "Tool" or item.price <= 0 then
			sellInfo.Text = `{item.name} can't be sold.`
		else
			local each = Shops.sellPrice(shop, item, stack.quality)
			sellInfo.Text = `{item.name}: ${each} each`
		end
	else
		sellInfo.Text = "Pick an item to sell."
	end
	sellOne.Visible = buys == true and stack ~= nil
	sellAll.Visible = buys == true and stack ~= nil
end

local function onUpdate(packet: any)
	if not packet then
		ShopUI.close()
		return
	end
	local wasOpen = root.Visible
	current = packet
	title.Text = `{packet.name}`
	hours.Text = `{packet.keeper}  -  {packet.hours}`
	root.Visible = true
	renderStock()
	renderSell()
	if not wasOpen then
		ShopUI.OpenChanged:Fire(true)
	end
end

function ShopUI.open(shopId: string)
	Remotes.get("ShopAction"):FireServer("open", shopId)
end

function ShopUI.init(gui: ScreenGui)
	local px = Theme.scale
	root = Instance.new("Frame")
	root.Name = "ShopUI"
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0.45
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 60
	root.Visible = false
	root.Active = true
	root.Parent = gui

	local panel, inner = Theme.panel(root, UDim2.fromOffset(250 * px, 140 * px), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.Name = "Panel"
	title = Theme.text(inner, "", 4)
	title.Size = UDim2.fromOffset(150 * px, 7 * px)
	hours = Theme.text(inner, "", 2.6)
	hours.Position = UDim2.fromOffset(0, 7 * px)
	hours.Size = UDim2.fromOffset(150 * px, 5 * px)

	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 14 * px)
	list.Size = UDim2.fromOffset(140 * px, 112 * px)
	list.ScrollBarThickness = 2 * px
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = inner
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, px)
	layout.Parent = list

	-- Backpack to sell from.
	local sx = 144 * px
	local sellTitle = Theme.text(inner, "Sell", 4)
	sellTitle.Position = UDim2.fromOffset(sx, 0)
	sellTitle.Size = UDim2.fromOffset(60 * px, 7 * px)
	local size, gap = 10 * px, px
	for i = 1, Config.Inventory.MaxCapacity do
		local s = ItemSlot.create(inner, size)
		local col, r = (i - 1) % 8, (i - 1) // 8
		s.button.Position = UDim2.fromOffset(sx + col * (size + gap), 9 * px + r * (size + gap))
		s.button.Activated:Connect(function()
			if i <= ClientInventory.capacity and ClientInventory.slots[i] then
				picked = i
				renderSell()
			end
		end)
		Tooltip.attach(s.button, function()
			return if i <= ClientInventory.capacity then ClientInventory.slots[i] or nil else nil
		end)
		table.insert(invSlots, s)
	end
	local y = 9 * px + 5 * (size + gap) + 2 * px
	sellInfo = Theme.text(inner, "", 3)
	sellInfo.Position = UDim2.fromOffset(sx, y)
	sellInfo.Size = UDim2.fromOffset(88 * px, 6 * px)
	sellOne = Theme.button(inner, "Sell 1", function()
		if current and picked then
			act("sell", current.shop, picked, 1)
		end
	end)
	sellOne.Size = UDim2.fromOffset(22 * px, 9 * px)
	sellOne.Position = UDim2.fromOffset(sx, y + 8 * px)
	sellAll = Theme.button(inner, "Sell all", function()
		if current and picked then
			local st = ClientInventory.slots[picked]
			act("sell", current.shop, picked, st and st.count or 1)
		end
	end)
	sellAll.Size = UDim2.fromOffset(24 * px, 9 * px)
	sellAll.Position = UDim2.fromOffset(sx + 24 * px, y + 8 * px)
	local close = Theme.button(inner, "Close", ShopUI.close)
	close.Size = UDim2.fromOffset(22 * px, 9 * px)
	close.Position = UDim2.fromOffset(sx + 64 * px, y + 8 * px)

	Remotes.get("ShopUpdate").OnClientEvent:Connect(onUpdate)
	ClientInventory.Changed:Connect(function()
		if root.Visible then
			local st = picked and ClientInventory.slots[picked]
			if not st then
				picked = nil
			end
			renderSell()
		end
	end)
end

return ShopUI

--!strict
-- Item tooltip: name (with quality), category, description, sell price,
-- energy/health when edible, and tool/equipment details. Shown next to the
-- hovered (mouse) or held (touch/gamepad) slot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage.Items)
local Theme = require(script.Parent.Theme)

local Tooltip = {}

local TIERS = { "Basic", "Copper", "Iron", "Gold", "Starfall" }

local outer: Frame
local nameLabel: TextLabel
local body: TextLabel
local owner: Instance? = nil

function Tooltip.init(gui: ScreenGui)
	local px = Theme.scale
	local o, inner = Theme.panel(gui, UDim2.fromOffset(92 * px, 40 * px), UDim2.new(), Vector2.zero)
	outer = o
	outer.Name = "Tooltip"
	outer.Visible = false
	outer.ZIndex = 150
	outer.AutomaticSize = Enum.AutomaticSize.Y
	local list = Theme.list(inner, 1)
	list.Padding = UDim.new(0, px)
	inner.AutomaticSize = Enum.AutomaticSize.Y
	inner.Size = UDim2.new(1, -px * 4, 0, 0)
	local wood = outer:FindFirstChild("Wood") :: Frame
	wood.AutomaticSize = Enum.AutomaticSize.Y
	wood.Size = UDim2.new(1, -px * 4, 0, 0)
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, px * 2)
	pad.Parent = wood
	local padOuter = Instance.new("UIPadding")
	padOuter.PaddingBottom = UDim.new(0, px * 2)
	padOuter.Parent = outer
	outer.Size = UDim2.fromOffset(92 * px, 0)

	nameLabel = Theme.text(inner, "", 4.2)
	nameLabel.LayoutOrder = 1
	nameLabel.AutomaticSize = Enum.AutomaticSize.Y
	body = Theme.text(inner, "", 3)
	body.LayoutOrder = 2
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.LineHeight = 1.25
end

function Tooltip.describe(stack: any): (string, string)
	local item = Items.get(stack.id)
	if not item then
		return "?", ""
	end
	local q = if item.quality then stack.quality or 0 else 0
	local title = if q > 0 then `{Items.QualityNames[q]} {item.name}` else item.name
	local lines = { item.category, "", item.description }
	if item.tool then
		table.insert(lines, `Tier: {TIERS[item.tool.tier] or item.tool.tier}`)
	end
	if item.equip and item.equip.defense then
		table.insert(lines, `Defense +{item.equip.defense}`)
	end
	if item.edible then
		local e, h = Items.edibleValues(item, q)
		table.insert(lines, "")
		table.insert(lines, `+{e} Energy   +{h} Health`)
	end
	local price = Items.sellPrice(item, q)
	if price > 0 then
		table.insert(lines, "")
		table.insert(lines, if stack.count > 1 then `Sells for ${price} each (${price * stack.count})` else `Sells for ${price}`)
	end
	return title, table.concat(lines, "\n")
end

-- Shows the tooltip for `stack` next to `anchor` (a slot button).
function Tooltip.show(stack: any, anchor: GuiObject)
	if not stack then
		Tooltip.hide(anchor)
		return
	end
	local title, text = Tooltip.describe(stack)
	nameLabel.Text = title
	body.Text = text
	owner = anchor
	outer.Visible = true
	local pos = anchor.AbsolutePosition + Vector2.new(anchor.AbsoluteSize.X + 6, 0)
	local gui = outer.Parent :: ScreenGui
	local screen = gui.AbsoluteSize
	if pos.X + outer.AbsoluteSize.X > screen.X then
		pos = Vector2.new(anchor.AbsolutePosition.X - outer.AbsoluteSize.X - 6, pos.Y)
	end
	pos = Vector2.new(pos.X, math.clamp(pos.Y, 0, math.max(0, screen.Y - outer.AbsoluteSize.Y)))
	-- AbsolutePosition is measured below the top bar; this GUI ignores it.
	outer.Position = UDim2.fromOffset(pos.X, pos.Y - (gui.AbsolutePosition.Y))
end

-- Hides it (only if `from` is the slot that showed it, when given).
function Tooltip.hide(from: Instance?)
	if from == nil or from == owner then
		outer.Visible = false
		owner = nil
	end
end

-- Hooks hover tooltips onto a slot button. `getStack` returns its stack.
function Tooltip.attach(button: GuiButton, getStack: () -> any)
	button.MouseEnter:Connect(function()
		Tooltip.show(getStack(), button)
	end)
	button.MouseLeave:Connect(function()
		Tooltip.hide(button)
	end)
end

return Tooltip

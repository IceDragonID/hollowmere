--!strict
-- A grid of item slots bound to one container key ("inv", "equip", "chest").
-- Clicks go to Held (pick up / drop / swap); hovering shows tooltips.

local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local ItemSlot = require(script.Parent.ItemSlot)
local Tooltip = require(script.Parent.Tooltip)
local Held = require(script.Parent.Held)
local Theme = require(script.Parent.Theme)

export type Grid = {
	frame: Frame,
	slots: { ItemSlot.Slot },
	key: string,
	refresh: (self: Grid) -> (),
	limit: () -> number, -- slots past this are locked
	placeholder: { string }?, -- labels for empty slots (equipment)
}

local SlotGrid = {}

local function refresh(self: Grid)
	local limit = self.limit()
	for i, s in self.slots do
		local stack = Held.stackAt(self.key, i)
		local state = if i > limit then "locked" elseif Held.isHeld(self.key, i) then "held" else "normal"
		if self.key == "inv" and i == ClientInventory.selected and state == "normal" then
			state = "selected"
		end
		ItemSlot.set(s, if i > limit then nil else stack, state)
		local ph = self.placeholder
		if ph then
			local hint = s.button:FindFirstChild("Hint") :: TextLabel?
			if hint then
				hint.Visible = not stack -- empty slots are `false`
			end
		end
	end
end

-- cols x rows grid, `size` px per slot, `gap` px between, `splitAfter` adds
-- an extra gap after that many rows (separates the hotbar row).
function SlotGrid.new(parent: Instance, key: string, count: number, cols: number, size: number, gap: number, opts: { splitAfter: number?, limit: (() -> number)?, placeholder: { string }? }?): Grid
	local o = opts or {}
	local frame = Instance.new("Frame")
	frame.Name = key .. "Grid"
	frame.BackgroundTransparency = 1
	local rows = math.ceil(count / cols)
	local extra = if o.splitAfter and rows > o.splitAfter then gap * 2 else 0
	frame.Size = UDim2.fromOffset(cols * (size + gap) - gap, rows * (size + gap) - gap + extra)
	frame.Parent = parent
	local grid: Grid = {
		frame = frame,
		slots = {},
		key = key,
		refresh = refresh,
		limit = o.limit or function()
			return count
		end,
		placeholder = o.placeholder,
	}
	for i = 1, count do
		local col, row = (i - 1) % cols, (i - 1) // cols
		local s = ItemSlot.create(frame, size)
		local y = row * (size + gap) + (if o.splitAfter and row >= o.splitAfter then gap * 2 else 0)
		s.button.Position = UDim2.fromOffset(col * (size + gap), y)
		if o.placeholder and o.placeholder[i] then
			local hint = Instance.new("TextLabel")
			hint.Name = "Hint"
			hint.BackgroundTransparency = 1
			hint.Size = UDim2.fromScale(1, 1)
			hint.Text = o.placeholder[i]
			hint.TextColor3 = Color3.fromRGB(150, 120, 80)
			hint.TextSize = math.max(8, size // 5)
			hint.FontFace = Theme.font
			hint.Parent = s.button
		end
		s.button.Activated:Connect(function()
			if i <= grid.limit() then
				Held.click(key, i, false)
			end
		end)
		s.button.MouseButton2Click:Connect(function()
			if i <= grid.limit() then
				Held.click(key, i, true)
			end
		end)
		Tooltip.attach(s.button, function()
			return Held.stackAt(key, i)
		end)
		grid.slots[i] = s
	end
	return grid
end

return SlotGrid

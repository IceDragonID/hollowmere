--!strict
-- Click-to-move for inventory screens. Click a slot to pick its stack up
-- (right-click: half), click another slot to drop/swap/merge it there,
-- click the trash to delete it. Shift-click moves a stack straight across
-- (backpack <-> chest, or hotbar <-> backpack). Works the same for mouse,
-- touch (tap) and gamepad (A on the selected slot).
--
-- The server owns the items: picking up only remembers the source slot;
-- dropping sends one "move" request.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Signal = require(ReplicatedStorage.Util.Signal)
local Items = require(ReplicatedStorage.Items)
local ClientInventory = require(script.Parent.Parent.Engine.ClientInventory)
local SpriteView = require(script.Parent.Parent.Engine.SpriteView)
local Theme = require(script.Parent.Theme)

export type HeldStack = { key: string, index: number, amount: number? }

local Held = {}

Held.current = nil :: HeldStack?
Held.Changed = Signal.new()

local cursorIcon: ImageLabel

function Held.stackAt(key: string, index: number): any
	if key == "inv" then
		return ClientInventory.slots[index]
	elseif key == "equip" then
		return ClientInventory.equip[index]
	elseif key == "chest" then
		local c = ClientInventory.chest
		return c and c.slots[index]
	end
	return nil
end

function Held.clear()
	if Held.current then
		Held.current = nil
		cursorIcon.Visible = false
		Held.Changed:Fire()
	end
end

function Held.isHeld(key: string, index: number): boolean
	local h = Held.current
	return h ~= nil and h.key == key and h.index == index
end

-- A slot was clicked. `half` = right click.
function Held.click(key: string, index: number, half: boolean?)
	local h = Held.current
	if not h then
		local stack = Held.stackAt(key, index)
		if not stack then
			return
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
			ClientInventory.act("quick", key, index)
			return
		end
		Held.current = { key = key, index = index, amount = if half and stack.count > 1 then math.ceil(stack.count / 2) else nil }
		local item = Items.get(stack.id)
		if item then
			SpriteView.apply(cursorIcon, item.sprite, Theme.scale)
			cursorIcon.Visible = true
		end
		Held.Changed:Fire()
		return
	end
	if h.key ~= key or h.index ~= index then
		ClientInventory.act("move", h.key, h.index, key, index, h.amount)
	end
	Held.clear()
end

function Held.trash()
	local h = Held.current
	if h then
		ClientInventory.act("trash", h.key, h.index)
		Held.clear()
	end
end

function Held.init(gui: ScreenGui)
	cursorIcon = SpriteView.create(gui)
	cursorIcon.Name = "HeldItem"
	cursorIcon.Size = UDim2.fromOffset(16 * Theme.scale, 16 * Theme.scale)
	cursorIcon.ZIndex = 160
	cursorIcon.Visible = false
	cursorIcon.Active = false
	RunService.RenderStepped:Connect(function()
		if cursorIcon.Visible then
			local m = UserInputService:GetMouseLocation() -- includes the top bar
			cursorIcon.Position = UDim2.fromOffset(m.X + 4, m.Y + 4)
		end
	end)
end

return Held

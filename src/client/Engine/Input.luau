--!strict
-- Turns keyboard, mouse, gamepad and touch into game actions. Gameplay code
-- listens to these signals and never reads raw input, so remapping (Options,
-- later phase) only touches the BINDINGS table.
--
-- Signals (all fire with the input source, "mouse" actions also pass a screen point):
--   Use(screenPos?)        left click / C / gamepad X / mobile Use button
--   Interact(screenPos?)   right click / X / gamepad A / mobile Interact button
--   Menu, Journal, Map, SwapRow, DebugToggle
--   HotbarSlot(n)          1..12 (keys 1–0, -, =)
--   HotbarCycle(dir)       mouse wheel / bumpers (+1 / -1)
--   TapWorld(screenPos)    short touch tap on the world (tap-to-move)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Signal = require(ReplicatedStorage.Util.Signal)

local Input = {}

Input.Use = Signal.new()
Input.UseReleased = Signal.new() -- Use button let go (charged tools)
Input.Interact = Signal.new()
Input.Menu = Signal.new()
Input.Journal = Signal.new()
Input.Map = Signal.new()
Input.SwapRow = Signal.new()
Input.DebugToggle = Signal.new()
Input.HotbarSlot = Signal.new()
Input.HotbarCycle = Signal.new()
Input.TapWorld = Signal.new()

-- Last input family used: "keyboard", "gamepad" or "touch". UI uses it to show
-- mobile controls and button hints.
Input.lastDevice = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keyboard"
Input.DeviceChanged = Signal.new()

-- Pointer (mouse) position for targeting; nil when the mouse isn't in use.
Input.pointer = nil :: Vector2?

-- Set by MobileControls: thumbstick vector in [-1, 1] (y down).
Input.touchMove = Vector2.zero

-- Set while a modal UI (message box, menus) owns input; movement stops.
Input.blocked = false

local KC = Enum.KeyCode

local MOVE_KEYS: { [Enum.KeyCode]: Vector2 } = {
	[KC.W] = Vector2.new(0, -1),
	[KC.Up] = Vector2.new(0, -1),
	[KC.S] = Vector2.new(0, 1),
	[KC.Down] = Vector2.new(0, 1),
	[KC.A] = Vector2.new(-1, 0),
	[KC.Left] = Vector2.new(-1, 0),
	[KC.D] = Vector2.new(1, 0),
	[KC.Right] = Vector2.new(1, 0),
	[KC.DPadUp] = Vector2.new(0, -1),
	[KC.DPadDown] = Vector2.new(0, 1),
	[KC.DPadLeft] = Vector2.new(-1, 0),
	[KC.DPadRight] = Vector2.new(1, 0),
}

local BINDINGS: { [Enum.KeyCode]: string } = {
	[KC.C] = "Use",
	[KC.ButtonX] = "Use",
	[KC.X] = "Interact",
	[KC.ButtonA] = "Interact",
	[KC.E] = "Menu",
	[KC.Escape] = "Menu",
	[KC.ButtonB] = "Menu",
	[KC.ButtonStart] = "Menu",
	[KC.F] = "Journal",
	[KC.ButtonY] = "Journal",
	[KC.M] = "Map",
	[KC.ButtonSelect] = "Map",
	[KC.Tab] = "SwapRow",
	[KC.Backquote] = "DebugToggle",
	[KC.F2] = "DebugToggle",
}

local HOTBAR_KEYS = { KC.One, KC.Two, KC.Three, KC.Four, KC.Five, KC.Six, KC.Seven, KC.Eight, KC.Nine, KC.Zero, KC.Minus, KC.Equals }

local held: { [Enum.KeyCode]: boolean } = {}
local gamepadStick = Vector2.zero

local function setDevice(d: string)
	if Input.lastDevice ~= d then
		Input.lastDevice = d
		Input.DeviceChanged:Fire(d)
	end
end

-- Combined movement direction (not normalized beyond length 1), y down.
function Input.moveVector(): Vector2
	if Input.blocked then
		return Vector2.zero
	end
	local v = Vector2.zero
	for key, dir in MOVE_KEYS do
		if held[key] then
			v += dir
		end
	end
	if gamepadStick.Magnitude > 0.2 then
		v += gamepadStick
	end
	if Input.touchMove.Magnitude > 0.15 then
		v += Input.touchMove
	end
	if v.Magnitude > 1 then
		v = v.Unit
	end
	return v
end

function Input.isSlow(): boolean
	return held[KC.LeftShift] == true or held[KC.RightShift] == true
end

local function fireAction(name: string, pos: Vector2?)
	local sig = (Input :: any)[name]
	if sig then
		sig:Fire(pos)
	end
end

UserInputService.InputBegan:Connect(function(io: InputObject, processed: boolean)
	local t = io.UserInputType
	if t == Enum.UserInputType.Keyboard then
		setDevice("keyboard")
	elseif t.Name:sub(1, 7) == "Gamepad" then
		setDevice("gamepad")
	elseif t == Enum.UserInputType.Touch then
		setDevice("touch")
	end
	if processed then
		return
	end

	local key = io.KeyCode
	if MOVE_KEYS[key] or key == KC.LeftShift or key == KC.RightShift then
		held[key] = true
	end
	local action = BINDINGS[key]
	if action then
		fireAction(action)
	end
	local slot = table.find(HOTBAR_KEYS, key)
	if slot then
		Input.HotbarSlot:Fire(slot)
	end
	if key == KC.ButtonL1 then
		Input.HotbarCycle:Fire(-1)
	elseif key == KC.ButtonR1 then
		Input.HotbarCycle:Fire(1)
	end

	if t == Enum.UserInputType.MouseButton1 then
		setDevice("keyboard")
		Input.Use:Fire(Vector2.new(io.Position.X, io.Position.Y))
	elseif t == Enum.UserInputType.MouseButton2 then
		setDevice("keyboard")
		Input.Interact:Fire(Vector2.new(io.Position.X, io.Position.Y))
	end
end)

UserInputService.InputEnded:Connect(function(io: InputObject)
	held[io.KeyCode] = nil
	if io.UserInputType == Enum.UserInputType.MouseButton1 or BINDINGS[io.KeyCode] == "Use" then
		Input.UseReleased:Fire()
	end
end)

UserInputService.InputChanged:Connect(function(io: InputObject, processed: boolean)
	local t = io.UserInputType
	if t == Enum.UserInputType.MouseMovement then
		Input.pointer = Vector2.new(io.Position.X, io.Position.Y)
		if Input.lastDevice ~= "keyboard" and io.Delta.Magnitude > 2 then
			setDevice("keyboard")
		end
	elseif t == Enum.UserInputType.MouseWheel and not processed then
		Input.HotbarCycle:Fire(if io.Position.Z > 0 then -1 else 1)
	elseif io.KeyCode == KC.Thumbstick1 then
		gamepadStick = Vector2.new(io.Position.X, -io.Position.Y)
		if gamepadStick.Magnitude > 0.2 then
			setDevice("gamepad")
			Input.pointer = nil
		end
	end
end)

-- Pointer targeting only makes sense with a mouse.
Input.DeviceChanged:Connect(function(d)
	if d ~= "keyboard" then
		Input.pointer = nil
	end
end)

-- Drops held keys when the window loses focus so the player doesn't keep walking.
UserInputService.WindowFocusReleased:Connect(function()
	table.clear(held)
end)

return Input

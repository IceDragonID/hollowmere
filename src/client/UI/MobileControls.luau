--!strict
-- Touch controls: a thumbstick (bottom-left), Use and Interact buttons
-- (bottom-right), a Menu button (top-left), and tap-to-move on the world.
-- Shown only while the last input device is touch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Config)
local Input = require(script.Parent.Parent.Engine.Input)
local Theme = require(script.Parent.Theme)

local MobileControls = {}

local root: Frame
local knob: Frame
local stickTouch: InputObject? = nil
local stickCenter = Vector2.zero
local worldTouches: { [InputObject]: { pos: Vector3, t: number } } = {}

local function roundButton(parent: Instance, text: string, size: number, pos: UDim2, onPress: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(size, size)
	b.Position = pos
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = Theme.colors.wood
	b.BackgroundTransparency = 0.15
	b.Text = text
	b.FontFace = Theme.font
	b.TextSize = math.floor(size / 5)
	b.TextColor3 = Theme.colors.parchment
	b.AutoButtonColor = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.colors.woodDark
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	b.Activated:Connect(onPress)
	b.Parent = parent
	return b
end

function MobileControls.init(gui: ScreenGui)
	local m = Config.Mobile
	root = Instance.new("Frame")
	root.Name = "MobileControls"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 20
	root.Parent = gui

	-- Thumbstick base.
	local r = m.ThumbstickRadius
	local base = Instance.new("Frame")
	base.Name = "Thumbstick"
	base.Size = UDim2.fromOffset(r * 2, r * 2)
	base.Position = UDim2.new(0, r + 30, 1, -(r + 30))
	base.AnchorPoint = Vector2.new(0.5, 0.5)
	base.BackgroundColor3 = Theme.colors.woodDark
	base.BackgroundTransparency = 0.5
	base.Active = true
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0.5, 0)
	c1.Parent = base
	knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(r, r)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.BackgroundColor3 = Theme.colors.parchment
	knob.BackgroundTransparency = 0.2
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0.5, 0)
	c2.Parent = knob
	knob.Parent = base
	base.Parent = root

	base.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch and not stickTouch then
			stickTouch = io
			stickCenter = base.AbsolutePosition + base.AbsoluteSize / 2
		end
	end)

	local s = m.ButtonSize
	roundButton(root, "USE", s, UDim2.new(1, -(s * 0.6 + 20), 1, -(s * 0.6 + 30)), function()
		Input.Use:Fire(nil)
	end)
	roundButton(root, "ACT", s, UDim2.new(1, -(s * 1.7 + 30), 1, -(s * 0.6 + 20)), function()
		Input.Interact:Fire(nil)
	end)
	roundButton(root, "MENU", math.floor(s * 0.7), UDim2.new(0, s * 0.5 + 10, 0, s * 0.5 + 60), function()
		Input.Menu:Fire(nil)
	end)

	UserInputService.TouchMoved:Connect(function(io)
		if io == stickTouch then
			local delta = Vector2.new(io.Position.X, io.Position.Y) - stickCenter
			if delta.Magnitude > r then
				delta = delta.Unit * r
			end
			knob.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
			Input.touchMove = delta / r
		end
	end)
	UserInputService.TouchEnded:Connect(function(io)
		if io == stickTouch then
			stickTouch = nil
			knob.Position = UDim2.fromScale(0.5, 0.5)
			Input.touchMove = Vector2.zero
		end
		-- Short, still touches on the world count as taps.
		local start = worldTouches[io]
		if start then
			worldTouches[io] = nil
			if os.clock() - start.t < 0.3 and (io.Position - start.pos).Magnitude < 12 then
				Input.TapWorld:Fire(Vector2.new(io.Position.X, io.Position.Y))
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(io, processed)
		if io.UserInputType == Enum.UserInputType.Touch and not processed and io ~= stickTouch then
			worldTouches[io] = { pos = io.Position, t = os.clock() }
		end
	end)

	local function refresh()
		root.Visible = Input.lastDevice == "touch"
	end
	Input.DeviceChanged:Connect(refresh)
	refresh()
end

return MobileControls

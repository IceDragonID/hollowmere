--!strict
-- Modal message box (signs, beds, TV) with optional choices, plus toasts.
-- Phase 15 replaces the box with the full Dialogue UI (portraits, names);
-- callers only use show()/ask()/isOpen()/advance()/close().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Signal = require(ReplicatedStorage.Util.Signal)
local Theme = require(script.Parent.Theme)

local MessageBox = {}

MessageBox.OpenChanged = Signal.new() -- (isOpen)

type Choices = { buttons: { TextButton }, selected: number, callback: (number?) -> () }

local gui: ScreenGui
local box: Frame?
local textLabel: TextLabel?
local fullText = ""
local typing: thread? = nil
local openedAt = 0
local toastLabel: TextLabel
local choices: Choices? = nil

local function highlight()
	local c = choices
	if not c then
		return
	end
	for i, b in c.buttons do
		Theme.setOn(b, i == c.selected)
		Theme.setText(b, (if i == c.selected then "> " else "  ") .. (b:GetAttribute("Label") :: string))
	end
end

function MessageBox.init(screenGui: ScreenGui)
	gui = screenGui
	toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "Toast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 70) -- below the Roblox top bar
	toastLabel.AutomaticSize = Enum.AutomaticSize.XY
	toastLabel.BackgroundColor3 = Theme.colors.woodDark
	toastLabel.BackgroundTransparency = 1
	toastLabel.TextTransparency = 1
	toastLabel.TextColor3 = Theme.colors.parchment
	toastLabel.FontFace = Theme.font
	toastLabel.ZIndex = 50
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = toastLabel
	toastLabel.Parent = gui

	-- Choice navigation with keys / d-pad (movement is blocked while open).
	UserInputService.InputBegan:Connect(function(io)
		local c = choices
		if not c then
			return
		end
		local k = io.KeyCode
		local dir = 0
		if k == Enum.KeyCode.W or k == Enum.KeyCode.Up or k == Enum.KeyCode.DPadUp then
			dir = -1
		elseif k == Enum.KeyCode.S or k == Enum.KeyCode.Down or k == Enum.KeyCode.DPadDown then
			dir = 1
		elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.Space then
			MessageBox.advance()
			return
		end
		if dir ~= 0 then
			c.selected = (c.selected - 1 + dir) % #c.buttons + 1
			highlight()
		end
	end)
end

function MessageBox.isOpen(): boolean
	return box ~= nil
end

-- Closes the box. A pending question answers nil (cancelled).
function MessageBox.close()
	if typing then
		task.cancel(typing)
		typing = nil
	end
	local pending = choices
	choices = nil
	if box then
		box:Destroy()
		box = nil
		textLabel = nil
		MessageBox.OpenChanged:Fire(false)
	end
	if pending then
		task.spawn(pending.callback, nil)
	end
end

local function open(text: string): Frame
	MessageBox.close()
	local px = Theme.scale
	local outer, inner = Theme.panel(gui, UDim2.new(0.9, 0, 0, 40 * px), UDim2.new(0.5, 0, 1, -6 * px), Vector2.new(0.5, 1))
	outer.Name = "MessageBox"
	outer.ZIndex = 40
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(300 * px, math.huge)
	constraint.Parent = outer
	local label = Theme.text(inner, "", 5)
	label.LineHeight = 1.3
	label.Size = UDim2.fromScale(1, 1)
	box, textLabel, fullText = outer, label, text
	openedAt = os.clock()
	typing = task.spawn(function()
		for i = 1, #text do
			label.Text = string.sub(text, 1, i)
			task.wait(0.012)
		end
		typing = nil
	end)
	MessageBox.OpenChanged:Fire(true)
	return outer
end

-- Shows text with a quick typewriter effect. Use/Interact finishes the
-- text, then closes the box (see advance()).
function MessageBox.show(text: string)
	open(text)
end

-- Asks a question. `callback(index)` gets the chosen option, or nil if the
-- box was closed without choosing (Menu key).
function MessageBox.ask(text: string, options: { string }, callback: (number?) -> ())
	local outer = open(text)
	local px = Theme.scale
	local list = Instance.new("Frame")
	list.Name = "Choices"
	list.BackgroundTransparency = 1
	list.AnchorPoint = Vector2.new(1, 1)
	list.Position = UDim2.new(1, -4 * px, 0, -2 * px)
	list.Size = UDim2.fromOffset(70 * px, #options * 10 * px)
	Theme.list(list, 1)
	list.Parent = outer
	local c: Choices = { buttons = {}, selected = 1, callback = callback }
	for i, label in options do
		local b = Theme.button(list, label, function()
			if choices == c then
				c.selected = i
				MessageBox.advance()
			end
		end)
		b:SetAttribute("Label", label)
		b.TextSize = math.floor(3.5 * px)
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.Size = UDim2.new(1, 0, 0, 9 * px)
		b.LayoutOrder = i
		table.insert(c.buttons, b)
	end
	choices = c
	highlight()
end

-- Called on Use/Interact while open: finish typing, else confirm/close.
function MessageBox.advance()
	if not box or os.clock() - openedAt < 0.1 then
		return
	end
	if typing then
		task.cancel(typing)
		typing = nil
		if textLabel then
			textLabel.Text = fullText
		end
		return
	end
	local c = choices
	if c then
		choices = nil
		MessageBox.close()
		task.spawn(c.callback, c.selected)
	else
		MessageBox.close()
	end
end

function MessageBox.toast(text: string, seconds: number?)
	toastLabel.Text = text
	toastLabel.TextSize = math.floor(4.5 * Theme.scale)
	toastLabel.BackgroundTransparency = 0.15
	toastLabel.TextTransparency = 0
	local token = {}
	toastLabel:SetAttribute("Token", tostring(token))
	task.delay(seconds or 2.5, function()
		if toastLabel:GetAttribute("Token") == tostring(token) then
			local info = TweenInfo.new(0.4)
			TweenService:Create(toastLabel, info, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		end
	end)
end

return MessageBox

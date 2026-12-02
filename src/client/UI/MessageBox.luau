--!strict
-- Simple modal message box (signs, placeholder doors) and toast messages.
-- Phase 15 replaces the box with the full Dialogue UI (portraits, choices);
-- callers only use show()/isOpen()/close(), so they won't need to change.

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local MessageBox = {}

local gui: ScreenGui
local box: Frame?
local textLabel: TextLabel?
local fullText = ""
local typing: thread? = nil
local openedAt = 0
local toastLabel: TextLabel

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
end

function MessageBox.isOpen(): boolean
	return box ~= nil
end

function MessageBox.close()
	if typing then
		task.cancel(typing)
		typing = nil
	end
	if box then
		box:Destroy()
		box = nil
		textLabel = nil
	end
end

-- Shows text with a quick typewriter effect. Pressing Use/Interact while it
-- types finishes the text; pressing again closes it (see advance()).
function MessageBox.show(text: string)
	MessageBox.close()
	local px = Theme.scale
	local outer, inner = Theme.panel(gui, UDim2.new(0.9, 0, 0, 40 * px), UDim2.new(0.5, 0, 1, -6 * px), Vector2.new(0.5, 1))
	outer.Name = "MessageBox"
	outer.ZIndex = 40
	local w = outer:FindFirstChild("Wood") :: Frame
	w.ZIndex = 40
	inner.ZIndex = 40
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(300 * px, math.huge)
	constraint.Parent = outer
	local label = Theme.text(inner, "", 5)
	label.LineHeight = 1.3
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 41
	box, textLabel, fullText = outer, label, text
	openedAt = os.clock()
	typing = task.spawn(function()
		for i = 1, #text do
			label.Text = string.sub(text, 1, i)
			task.wait(0.012)
		end
		typing = nil
	end)
end

-- Called on Use/Interact while open: skip typing, then close.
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

--!strict
-- The overnight screen: fades to black when the day ends, then shows the new
-- date, the weather and any messages (passed out, later: level-ups, shipping
-- summary) before fading back in at home.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Remotes)
local Engine = script.Parent.Parent.Engine
local PlayerController = require(Engine.PlayerController)
local Theme = require(script.Parent.Theme)
local MessageBox = require(script.Parent.MessageBox)

local DayTransition = {}

DayTransition.active = false

local screen: Frame
local title: TextLabel
local body: TextLabel

local function tween(obj: Instance, t: number, props: { [string]: any })
	local tw = TweenService:Create(obj, TweenInfo.new(t), props)
	tw:Play()
	return tw
end

function DayTransition.init(gui: ScreenGui)
	screen = Instance.new("Frame")
	screen.Name = "DayTransition"
	screen.BackgroundColor3 = Color3.fromRGB(10, 8, 20)
	screen.BackgroundTransparency = 1
	screen.BorderSizePixel = 0
	screen.Size = UDim2.fromScale(1, 1)
	screen.ZIndex = 200
	screen.Visible = false
	screen.Parent = gui

	title = Theme.text(screen, "", 7, Theme.colors.parchment)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.42)
	title.Size = UDim2.new(0.9, 0, 0, 12 * Theme.scale)
	title.TextTransparency = 1
	body = Theme.text(screen, "", 4, Color3.fromRGB(220, 210, 190))
	body.TextXAlignment = Enum.TextXAlignment.Center
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.new(0.9, 0, 0, 40 * Theme.scale)
	body.TextTransparency = 1

	Remotes.get("DayTransition").OnClientEvent:Connect(function(phase: string, info: any)
		if phase == "start" then
			DayTransition.active = true
			MessageBox.close()
			PlayerController.setFrozen("day", true)
			title.Text, body.Text = "", ""
			screen.Visible = true
			tween(screen, 1, { BackgroundTransparency = 0 })
		elseif phase == "end" then
			local lines = { `{info.weekday}  -  {info.weather}` }
			for _, m in info.messages do
				table.insert(lines, "")
				table.insert(lines, m)
			end
			title.Text = info.date
			body.Text = table.concat(lines, "\n")
			screen.BackgroundTransparency = 0
			tween(title, 0.4, { TextTransparency = 0 })
			tween(body, 0.4, { TextTransparency = 0 })
			task.wait(1.6 + #info.messages * 1.2)
			tween(title, 0.4, { TextTransparency = 1 })
			tween(body, 0.4, { TextTransparency = 1 })
			tween(screen, 0.8, { BackgroundTransparency = 1 }).Completed:Wait()
			screen.Visible = false
			PlayerController.setFrozen("day", false)
			PlayerController.setFrozen("sleep", false)
			DayTransition.active = false
		end
	end)
end

return DayTransition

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
local SpriteView = require(Engine.SpriteView)

local DayTransition = {}

DayTransition.active = false

local screen: Frame
local sales: Frame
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

	sales = Instance.new("Frame")
	sales.Name = "Sales"
	sales.BackgroundTransparency = 1
	sales.AnchorPoint = Vector2.new(0.5, 0)
	sales.Size = UDim2.fromOffset(110 * Theme.scale, 80 * Theme.scale)
	sales.Visible = false
	sales.ZIndex = 201
	sales.Parent = screen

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
			local extra = 0
			for _, c in sales:GetChildren() do
				c:Destroy()
			end
			if info.sales then
				-- Delivery box summary: rows appear one at a time, then the total.
				local px = Theme.scale
				local rows = info.sales.groups
				sales.Position = UDim2.new(0.5, 0, 0.5, (#lines + 2) * 4 * px)
				sales.Visible = true
				for i, g in rows do
					local r = Instance.new("Frame")
					r.BackgroundTransparency = 1
					r.Size = UDim2.fromOffset(110 * px, 11 * px)
					r.Position = UDim2.fromOffset(0, (i - 1) * 12 * px)
					r.ZIndex = 201
					r.Parent = sales
					local icon = SpriteView.create(nil)
					SpriteView.apply(icon, g.icon, math.max(1, math.floor(px * 0.6)))
					icon.Size = UDim2.fromOffset(10 * px, 10 * px)
					icon.ZIndex = 202
					icon.Parent = r
					local name = Theme.text(r, g.name, 3.6, Theme.colors.parchment)
					name.Position = UDim2.fromOffset(13 * px, 0)
					name.Size = UDim2.fromOffset(50 * px, 10 * px)
					name.ZIndex = 202
					local amt = Theme.text(r, `${g.total}`, 3.6, Color3.fromRGB(246, 210, 90))
					amt.TextXAlignment = Enum.TextXAlignment.Right
					amt.Position = UDim2.fromOffset(60 * px, 0)
					amt.Size = UDim2.fromOffset(50 * px, 10 * px)
					amt.ZIndex = 202
					task.wait(0.35)
				end
				local total = Theme.text(sales, `Delivered: ${info.sales.total}`, 4.4, Color3.fromRGB(255, 226, 110))
				total.TextXAlignment = Enum.TextXAlignment.Center
				total.Position = UDim2.fromOffset(0, #rows * 12 * px + 4 * px)
				total.Size = UDim2.fromOffset(110 * px, 12 * px)
				total.ZIndex = 202
				extra = 2.5
			end
			task.wait(1.6 + #info.messages * 1.2 + extra)
			sales.Visible = false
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

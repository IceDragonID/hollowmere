--!strict
-- Heads-up display:
--   top-right   date panel: sun/moon dial, weekday + day, season + weather
--               icon, clock (10-minute steps), money counter below
--   bottom-right energy bar (and health bar when hurt)
--   under money  "waiting for..." while you're in bed in multiplayer
-- Buff icons (Phase 12), pickup feed (Phase 3) and the mine floor (Phase 9)
-- get their own slots here later.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Calendar = require(ReplicatedStorage.Util.Calendar)
local Engine = script.Parent.Parent.Engine
local SpriteView = require(Engine.SpriteView)
local ClientState = require(Engine.ClientState)
local Theme = require(script.Parent.Theme)

local T = Config.Time

local HUD = {}

HUD.GetUpRequested = nil :: (() -> ())?

local root: Frame
local dialMarker: ImageLabel
local dateLabel: TextLabel
local seasonLabel: TextLabel
local weatherIcon: ImageLabel
local clockLabel: TextLabel
local moneyLabel: TextLabel
local energyFill: Frame
local energyBar: Frame
local healthBar: Frame
local healthFill: Frame
local sleepPanel: Frame
local sleepLabel: TextLabel
local markerIsMoon: boolean? = nil

local function icon(parent: Instance, id: string, w: number, h: number): ImageLabel
	local v = SpriteView.create(parent)
	SpriteView.apply(v, id, Theme.scale)
	v.Size = UDim2.fromOffset(w * Theme.scale, h * Theme.scale)
	return v
end

local function bar(parent: Instance, letter: string, color: Color3, xFromRight: number): (Frame, Frame)
	local px = Theme.scale
	local outer = Instance.new("Frame")
	outer.Name = letter .. "Bar"
	outer.AnchorPoint = Vector2.new(1, 1)
	outer.Position = UDim2.new(1, -xFromRight * px, 1, -6 * px)
	outer.Size = UDim2.fromOffset(10 * px, 64 * px)
	outer.BackgroundColor3 = Theme.colors.woodDark
	outer.BorderSizePixel = 0
	local inner = Instance.new("Frame")
	inner.BackgroundColor3 = Color3.fromRGB(40, 28, 20)
	inner.BorderSizePixel = 0
	inner.Position = UDim2.fromOffset(2 * px, 9 * px)
	inner.Size = UDim2.new(1, -4 * px, 1, -11 * px)
	inner.Parent = outer
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = inner
	local l = Theme.text(outer, letter, 3.5, Theme.colors.parchment)
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.Position = UDim2.fromOffset(0, 2 * px)
	l.Size = UDim2.new(1, 0, 0, 6 * px)
	outer.Parent = parent
	return outer, fill
end

function HUD.init(gui: ScreenGui)
	local px = Theme.scale
	root = Instance.new("Frame")
	root.Name = "HUD"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 5
	root.Parent = gui

	-- Date panel.
	local panel, inner = Theme.panel(root, UDim2.fromOffset(96 * px, 48 * px), UDim2.new(1, -4 * px, 0, 4 * px), Vector2.new(1, 0))
	panel.Name = "DatePanel"
	local dial = icon(inner, "Dial", 34, 18)
	dial.Position = UDim2.fromOffset(0, 0)
	dialMarker = icon(dial, "DialSun", 7, 7)
	dialMarker.AnchorPoint = Vector2.new(0.5, 0.5)
	dialMarker.ZIndex = 3

	dateLabel = Theme.text(inner, "", 4.6)
	dateLabel.Position = UDim2.fromOffset(37 * px, 0)
	dateLabel.Size = UDim2.new(1, -37 * px, 0, 7 * px)
	seasonLabel = Theme.text(inner, "", 3.8)
	seasonLabel.Position = UDim2.fromOffset(37 * px, 9 * px)
	seasonLabel.Size = UDim2.new(1, -50 * px, 0, 6 * px)
	weatherIcon = icon(inner, "IconSunny", 12, 12)
	weatherIcon.AnchorPoint = Vector2.new(1, 0)
	weatherIcon.Position = UDim2.new(1, 0, 0, 8 * px)

	clockLabel = Theme.text(inner, "", 6)
	clockLabel.TextXAlignment = Enum.TextXAlignment.Center
	clockLabel.Position = UDim2.fromOffset(0, 22 * px)
	clockLabel.Size = UDim2.new(1, 0, 0, 9 * px)

	-- Money.
	local mPanel, mInner = Theme.panel(root, UDim2.fromOffset(96 * px, 20 * px), UDim2.new(1, -4 * px, 0, 53 * px), Vector2.new(1, 0))
	mPanel.Name = "MoneyPanel"
	moneyLabel = Theme.text(mInner, "", 5.5, Color3.fromRGB(150, 90, 20))
	moneyLabel.TextXAlignment = Enum.TextXAlignment.Right
	moneyLabel.Size = UDim2.fromScale(1, 1)

	-- Sleep status (multiplayer).
	local sp, sInner = Theme.panel(root, UDim2.fromOffset(96 * px, 30 * px), UDim2.new(1, -4 * px, 0, 75 * px), Vector2.new(1, 0))
	sleepPanel = sp
	sleepPanel.Visible = false
	sleepLabel = Theme.text(sInner, "", 3.4)
	sleepLabel.Size = UDim2.new(1, 0, 0, 12 * px)
	local getUp = Theme.button(sInner, "Get up", function()
		if HUD.GetUpRequested then
			HUD.GetUpRequested()
		end
	end)
	getUp.Position = UDim2.fromOffset(0, 13 * px)

	energyBar, energyFill = bar(root, "E", Color3.fromRGB(110, 200, 70), 4)
	healthBar, healthFill = bar(root, "H", Color3.fromRGB(220, 60, 60), 16)

	ClientState.WorldChanged:Connect(HUD.refreshWorld)
	ClientState.StatsChanged:Connect(HUD.refreshStats)
	ClientState.SleepChanged:Connect(HUD.refreshSleep)
	HUD.refreshWorld(ClientState.world)
	HUD.refreshStats(ClientState.stats)
end

function HUD.refreshWorld(w: ClientState.World)
	local date = { day = w.day, season = w.season, year = w.year }
	dateLabel.Text = Calendar.formatDate(date)
	seasonLabel.Text = Calendar.seasonName(w.season)
	clockLabel.Text = Calendar.formatTime(w.minutes) .. (if w.paused then "  II" else "")
	SpriteView.apply(weatherIcon, "Icon" .. w.weather, Theme.scale)
end

function HUD.refreshStats(s: ClientState.Stats)
	moneyLabel.Text = "$ " .. tostring(s.money)
	local e = math.clamp(s.energy / s.maxEnergy, 0, 1)
	energyFill.Size = UDim2.fromScale(1, e)
	energyFill.BackgroundColor3 = if e > 0.5
		then Color3.fromRGB(110, 200, 70)
		elseif e > 0.2 then Color3.fromRGB(230, 200, 60)
		else Color3.fromRGB(220, 80, 50)
	healthBar.Visible = s.health < s.maxHealth
	healthFill.Size = UDim2.fromScale(1, math.clamp(s.health / s.maxHealth, 0, 1))
end

function HUD.refreshSleep(st: { asleep: { string }, awake: { string } })
	local me = Players.LocalPlayer.DisplayName
	local inBed = table.find(st.asleep, me) ~= nil
	sleepPanel.Visible = inBed and #st.awake > 0
	sleepLabel.Text = "Waiting for:\n" .. table.concat(st.awake, ", ")
end

-- Per frame: move the sun/moon along the dial and blink the energy bar
-- when exhausted.
function HUD.update()
	local m = ClientState.exactMinutes()
	local f = math.clamp((m - T.DayStart) / (T.DayEnd - T.DayStart), 0, 1)
	local angle = math.pi * (1 - f) -- left (morning) to right (night)
	local px = Theme.scale
	dialMarker.Position = UDim2.fromOffset((17 + math.cos(angle) * 12) * px, (17 - math.sin(angle) * 12) * px)
	local moon = m >= 18 * 60
	if moon ~= markerIsMoon then
		markerIsMoon = moon
		SpriteView.apply(dialMarker, if moon then "DialMoon" else "DialSun", px)
	end
	energyBar.BackgroundColor3 = if ClientState.isExhausted() and os.clock() % 1 < 0.5
		then Color3.fromRGB(200, 60, 40)
		else Theme.colors.woodDark
end

return HUD

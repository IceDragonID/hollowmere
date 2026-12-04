--!strict
-- Fishing on the client (Phase 8).
--
--   1. Hold Use with a rod: a power meter fills and empties over the player.
--      Let go (or tap Use again on touch) to cast that far in the facing
--      direction. The bobber arcs out on its line and settles in the water.
--   2. Wait. A "!" pops up when something bites; press Use quickly to hook it.
--      Pressing Use before that reels the line back in.
--   3. The reel: hold Use to lift the green catch bar, let go to let it sink.
--      Keep the fish inside the bar until the meter fills. A treasure chest
--      sometimes drifts in the water too; keep it in the bar to grab it.
--
-- The server picks the fish and checks the fight; this only draws it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Remotes = require(ReplicatedStorage.Remotes)
local Config = require(ReplicatedStorage.Config)
local Items = require(ReplicatedStorage.Items)
local Sprites = require(ReplicatedStorage.Sprites)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local Input = require(script.Parent.Input)
local Renderer = require(script.Parent.Renderer)
local PlayerController = require(script.Parent.PlayerController)
local SpriteView = require(script.Parent.SpriteView)
local World = require(script.Parent.World)
local Theme = require(script.Parent.Parent.UI.Theme)

local C = Config.Fishing
local TS = Config.Render.TileSize

local FishingClient = {}

type Fight = {
	difficulty: number,
	behavior: string,
	treasure: boolean,
	legendary: boolean,
	tier: number,
	tackle: string?,
}

-- idle -> charging -> casting -> waiting -> bite -> reeling -> idle
local state = "idle"
local rodItem: Items.Item? = nil
local power = 0
local chargeStart = 0
local castTx, castTy = 0, 0
local stateToken = 0

local gui: ScreenGui
local touches: { [InputObject]: boolean } = {}

-- World visuals (in the renderer's Above layer, world px * scale).
local rodView: ImageLabel? = nil
local bobber: Frame? = nil
local line: Frame? = nil
local meter: Frame? = nil
local bob = { x = 0, y = 0, dip = 0 } -- bobber position in world px

local function setState(s: string)
	state = s
	stateToken += 1
end

local function rodTier(): number
	return rodItem and rodItem.tool and rodItem.tool.tier or 1
end

local function character()
	return PlayerController.character
end

------------------------------------------------------------------ little helpers

local function floatText(text: string, color: Color3?, wx: number?, wy: number?)
	local c = character()
	local layer = Renderer.layers.Above
	if not c or not layer then
		return
	end
	local s = Renderer.scale
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Theme.font
	l.Text = text
	l.TextSize = 7 * s
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.2
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.Size = UDim2.fromOffset(160 * s, 9 * s)
	l.Position = UDim2.fromOffset((wx or c.x) * s, ((wy or c.y) - 30) * s)
	l.ZIndex = 80
	l.Parent = layer
	TweenService:Create(l, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = l.Position - UDim2.fromOffset(0, 10 * s),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.5, function()
		l:Destroy()
	end)
end

local function hasSprite(id: string): boolean
	local sp = Sprites.Sprites[id]
	return sp ~= nil and sp.image ~= nil
end

-- A tiny ring of ripples on the water at a world point.
local function ripple(wx: number, wy: number)
	local layer = Renderer.layers.Above
	if not layer then
		return
	end
	local s = Renderer.scale
	local r = Instance.new("Frame")
	r.BackgroundTransparency = 1
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromOffset(wx * s, wy * s)
	r.Size = UDim2.fromOffset(4 * s, 2 * s)
	r.ZIndex = 40
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(220, 240, 255)
	stroke.Thickness = math.max(1, s * 0.6)
	stroke.Parent = r
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = r
	r.Parent = layer
	TweenService:Create(r, TweenInfo.new(0.7), { Size = UDim2.fromOffset(16 * s, 7 * s) }):Play()
	TweenService:Create(stroke, TweenInfo.new(0.7), { Transparency = 1 }):Play()
	task.delay(0.75, function()
		r:Destroy()
	end)
end

------------------------------------------------------------------ rod, line, bobber

-- Rod tip in world px, from the player's feet and facing.
local function rodTip(): (number, number)
	local c = character()
	if not c then
		return 0, 0
	end
	local f = c.facing
	if f == "Left" then
		return c.x - 15, c.y - 26
	elseif f == "Right" then
		return c.x + 15, c.y - 26
	elseif f == "Up" then
		return c.x + 6, c.y - 34
	end
	return c.x + 8, c.y - 22
end

local function clearWorld()
	for _, v in { rodView, bobber, line, meter } do
		if v then
			v:Destroy()
		end
	end
	rodView, bobber, line, meter = nil, nil, nil, nil
end

local function ensureRod()
	if rodView or not rodItem then
		return
	end
	local v = SpriteView.create(nil)
	v.AnchorPoint = Vector2.new(0.5, 0.9)
	v.ZIndex = 45
	v.Parent = Renderer.layers.Above
	rodView = v
end

local function ensureBobber()
	if bobber then
		return
	end
	local layer = Renderer.layers.Above
	local b = Instance.new("Frame")
	b.Name = "Bobber"
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0.5, 0.75)
	b.ZIndex = 47
	if hasSprite("Bobber") then
		local v = SpriteView.create(b)
		v.Name = "Art"
		v.Size = UDim2.fromScale(1, 1)
		v.ZIndex = 47
	else
		-- Flat fallback until the art is uploaded: red cap over white.
		local top = Instance.new("Frame")
		top.BackgroundColor3 = Color3.fromRGB(214, 58, 48)
		top.BorderSizePixel = 0
		top.Size = UDim2.fromScale(1, 0.5)
		top.ZIndex = 47
		top.Parent = b
		local bot = top:Clone()
		bot.BackgroundColor3 = Color3.fromRGB(245, 240, 230)
		bot.Position = UDim2.fromScale(0, 0.5)
		bot.Parent = b
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = top
		corner:Clone().Parent = bot
	end
	b.Parent = layer
	bobber = b
	local l = Instance.new("Frame")
	l.Name = "Line"
	l.BorderSizePixel = 0
	l.BackgroundColor3 = Color3.fromRGB(236, 236, 228)
	l.BackgroundTransparency = 0.25
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.ZIndex = 46
	l.Parent = layer
	line = l
end

local function drawWorld()
	local c = character()
	local s = Renderer.scale
	if not c then
		return
	end
	if rodView and rodItem then
		SpriteView.apply(rodView, rodItem.sprite, s)
		local f = c.facing
		local ox = if f == "Left" then -8 elseif f == "Right" then 8 else 5
		local oy = if f == "Up" then -14 else -8
		rodView.Size = UDim2.fromOffset(TS * s, TS * s)
		rodView.Position = UDim2.fromOffset((c.x + ox) * s, (c.y + oy) * s)
		local tilt = if state == "charging" then -20 - power * 25 elseif state == "reeling" then 25 + math.sin(os.clock() * 30) * 4 else 30
		rodView.Rotation = if f == "Left" then -tilt else tilt
	end
	if bobber and line then
		local bs = (if hasSprite("Bobber") then 8 else 4) * s
		bobber.Size = UDim2.fromOffset(bs, bs)
		local art = bobber:FindFirstChild("Art") :: ImageLabel?
		if art then
			SpriteView.apply(art, "Bobber", s)
			art.Size = UDim2.fromScale(1, 1)
		end
		local bobY = bob.y + bob.dip + (if state == "waiting" then math.sin(os.clock() * 2.4) * 0.6 else 0)
		bobber.Position = UDim2.fromOffset(bob.x * s, bobY * s)
		local tx, ty = rodTip()
		local dx, dy = bob.x - tx, bobY - 2 - ty
		local len = math.sqrt(dx * dx + dy * dy)
		line.Size = UDim2.fromOffset(len * s, math.max(1, math.floor(s * 0.5)))
		line.Position = UDim2.fromOffset((tx + dx / 2) * s, (ty + dy / 2) * s)
		line.Rotation = math.deg(math.atan2(dy, dx))
	end
end

------------------------------------------------------------------ power meter

local function showMeter()
	local layer = Renderer.layers.Above
	local s = Renderer.scale
	local m = Instance.new("Frame")
	m.Name = "CastMeter"
	m.BackgroundColor3 = Color3.fromRGB(60, 36, 20)
	m.BorderSizePixel = 0
	m.AnchorPoint = Vector2.new(0.5, 1)
	m.ZIndex = 60
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.ZIndex = 61
	fill.Parent = m
	m.Parent = layer
	meter = m
	local _ = s
end

local function drawMeter()
	local m = meter
	local c = character()
	if not m or not c then
		return
	end
	local s = Renderer.scale
	m.Size = UDim2.fromOffset(5 * s, 22 * s)
	m.Position = UDim2.fromOffset((c.x + 12) * s, (c.y - 14) * s)
	local fill = m:FindFirstChild("Fill") :: Frame
	fill.Position = UDim2.new(0, s, 1, -s)
	fill.Size = UDim2.new(1, -2 * s, power, -2 * s * power)
	fill.BackgroundColor3 = Color3.fromRGB(230, 80, 60):Lerp(Color3.fromRGB(110, 210, 90), power)
end

------------------------------------------------------------------ casting

local DIRS = { Up = Vector2.new(0, -1), Down = Vector2.new(0, 1), Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0) }

local function finish()
	setState("idle")
	clearWorld()
	PlayerController.setFrozen("fishing", false)
end

local function reelIn(send: boolean)
	if send then
		Remotes.get("FishAction"):FireServer("cancel")
	end
	finish()
end

-- The tile the cast lands on: as far as the power says, pulled back to the
-- furthest water tile along the line if it would land on the bank.
local function castTarget(): (number?, number?)
	local c = character()
	local map = World.map()
	if not c or not map then
		return nil, nil
	end
	local fx, fy = PlayerController.feetTile()
	local d = DIRS[c.facing]
	local range = C.CastRange[rodTier()] or C.CastRange[1]
	local want = math.max(1, math.floor(1 + power * (range - 1) + 0.5))
	for n = want, 1, -1 do
		local x, y = fx + d.X * n, fy + d.Y * n
		if TileMap.waterKind(map, x, y) then
			return x, y
		end
	end
	return fx + d.X * want, fy + d.Y * want
end

local function release()
	if state ~= "charging" then
		return
	end
	if meter then
		meter:Destroy()
		meter = nil
	end
	local tx, ty = castTarget()
	local map = World.map()
	if not tx or not ty or not map then
		finish()
		return
	end
	castTx, castTy = tx, ty
	setState("casting")
	ensureBobber()
	-- Arc the bobber from the rod tip to the tile.
	local sx, sy = rodTip()
	local ex, ey = TileMap.tileCenter(tx, ty)
	local token = stateToken
	local t0 = os.clock()
	local dur = 0.45
	bob.x, bob.y, bob.dip = sx, sy, 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - t0) / dur, 0, 1)
		if stateToken ~= token and state ~= "waiting" then
			conn:Disconnect()
			return
		end
		bob.x = sx + (ex - sx) * t
		bob.y = sy + (ey - sy) * t - math.sin(t * math.pi) * 22
		if t >= 1 then
			conn:Disconnect()
			bob.x, bob.y = ex, ey
			if TileMap.waterKind(map, tx, ty) then
				ripple(ex, ey)
			end
		end
	end)
	if not TileMap.waterKind(map, tx, ty) then
		task.delay(dur + 0.25, function()
			if stateToken == token then
				floatText("Cast into the water.", Color3.fromRGB(255, 230, 190))
				finish()
			end
		end)
		return
	end
	Remotes.get("FishAction"):FireServer("cast", tx, ty)
	-- If the server never answers (no rod, too tired...), give up.
	task.delay(3, function()
		if stateToken == token and state == "casting" then
			finish()
		end
	end)
end

function FishingClient.isRod(item: Items.Item?): boolean
	return item ~= nil and item.tool ~= nil and item.tool.kind == "FishingRod"
end

function FishingClient.busy(): boolean
	return state ~= "idle"
end

-- Use pressed with a rod in hand (from Main while idle).
function FishingClient.start(item: Items.Item)
	if state ~= "idle" then
		return
	end
	rodItem = item
	setState("charging")
	power = 0
	chargeStart = os.clock()
	PlayerController.setFrozen("fishing", true)
	ensureRod()
	showMeter()
end

------------------------------------------------------------------ the reel minigame

local game_: {
	root: Frame,
	track: Frame,
	bar: Frame,
	fish: GuiObject,
	progress: Frame,
	chest: GuiObject?,
	conn: RBXScriptConnection?,
}? = nil

local function holding(): boolean
	if next(touches) ~= nil then
		return true
	end
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		return true
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.C) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		return true
	end
	return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonX)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2)
end

local function iconOrText(parent: Instance, sprite: string, fallback: string, color: Color3): GuiObject
	if hasSprite(sprite) then
		local v = SpriteView.create(parent)
		SpriteView.apply(v, sprite, Theme.scale)
		return v
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Theme.font
	l.Text = fallback
	l.TextColor3 = color
	l.TextScaled = true
	l.Parent = parent
	return l
end

local function closeGame()
	local g = game_
	if g then
		if g.conn then
			g.conn:Disconnect()
		end
		g.root:Destroy()
		game_ = nil
	end
end

local function buildGame(): typeof(game_)
	local px = Theme.scale
	local W, H = 46, 150 -- UI px
	local root = Instance.new("Frame")
	root.Name = "FishingGame"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0, 0.5)
	root.Position = UDim2.new(0.5, 26 * px, 0.5, -10 * px)
	root.Size = UDim2.fromOffset(W * px, (H + 12) * px)
	root.ZIndex = 200
	root.Parent = gui
	-- Wooden frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Theme.colors.woodDark
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 200
	frame.Parent = root
	local wood = Instance.new("Frame")
	wood.BackgroundColor3 = Theme.colors.wood
	wood.BorderSizePixel = 0
	wood.Position = UDim2.fromOffset(2 * px, 2 * px)
	wood.Size = UDim2.new(1, -4 * px, 1, -4 * px)
	wood.ZIndex = 201
	wood.Parent = frame
	-- Water column
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Color3.new(1, 1, 1) -- the gradient below gives the water colour
	track.Position = UDim2.fromOffset(4 * px, 4 * px)
	track.Size = UDim2.new(0, 22 * px, 1, -8 * px)
	track.ClipsDescendants = true
	track.ZIndex = 202
	track.Parent = frame
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(110, 190, 220), Color3.fromRGB(26, 64, 110))
	grad.Parent = track
	-- Sand at the bottom, a bit of weed
	local sand = Instance.new("Frame")
	sand.BorderSizePixel = 0
	sand.BackgroundColor3 = Color3.fromRGB(200, 170, 110)
	sand.AnchorPoint = Vector2.new(0, 1)
	sand.Position = UDim2.fromScale(0, 1)
	sand.Size = UDim2.new(1, 0, 0, 3 * px)
	sand.ZIndex = 203
	sand.Parent = track
	-- Catch bar
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = Color3.fromRGB(120, 220, 100)
	bar.BackgroundTransparency = 0.1
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Size = UDim2.fromScale(1, 0.3)
	bar.ZIndex = 204
	bar.Parent = track
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(40, 110, 40)
	edge.Thickness = px
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = bar
	-- Fish
	local fish = iconOrText(track, "UI_FishIcon", "><>", Color3.fromRGB(255, 200, 90))
	fish.Name = "Fish"
	fish.AnchorPoint = Vector2.new(0.5, 0.5)
	fish.Size = UDim2.fromOffset(16 * px, 16 * px)
	fish.ZIndex = 206
	-- Progress meter
	local meterBack = Instance.new("Frame")
	meterBack.BorderSizePixel = 0
	meterBack.BackgroundColor3 = Color3.fromRGB(40, 26, 16)
	meterBack.Position = UDim2.new(0, 30 * px, 0, 4 * px)
	meterBack.Size = UDim2.new(0, 8 * px, 1, -8 * px)
	meterBack.ZIndex = 202
	meterBack.Parent = frame
	local progress = Instance.new("Frame")
	progress.Name = "Progress"
	progress.BorderSizePixel = 0
	progress.AnchorPoint = Vector2.new(0, 1)
	progress.Position = UDim2.new(0, px, 1, -px)
	progress.Size = UDim2.new(1, -2 * px, 0.3, 0)
	progress.ZIndex = 203
	progress.Parent = meterBack
	-- Label
	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.FontFace = Theme.font
	hint.Text = if Input.lastDevice == "touch" then "Hold to reel" else "Hold Use to reel"
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.TextStrokeTransparency = 0.3
	hint.TextSize = 6 * px
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 1, 2 * px)
	hint.Size = UDim2.fromOffset(90 * px, 8 * px)
	hint.ZIndex = 205
	hint.Parent = root
	-- Pop in
	local scaler = Instance.new("UIScale")
	scaler.Scale = 0.2
	scaler.Parent = root
	TweenService:Create(scaler, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	return { root = root, track = track, bar = bar, fish = fish, progress = progress, chest = nil, conn = nil }
end

-- Fish motion: a target the fish swims toward, picked often for hard fish.
-- Behaviours: smooth (steady glides), dart (sudden jumps), sinker (hugs the
-- bottom), floater (hugs the top), mixed (a bit of everything).
local rng = Random.new()

local function newTarget(f: Fight, pos: number): number
	local d = math.clamp(f.difficulty / 100, 0.1, 1.2)
	local swing = (0.25 + d * 0.6) * (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(0.4, 1)
	local t = pos + swing
	if f.behavior == "sinker" then
		t = t * 0.7 - 0.05
	elseif f.behavior == "floater" then
		t = t * 0.7 + 0.35
	end
	return math.clamp(t, 0.03, 0.97)
end

local function startGame(f: Fight)
	setState("reeling")
	local g = buildGame() :: any
	game_ = g
	local token = stateToken
	local d = math.clamp(f.difficulty / 100, 0.1, 1.2)
	local barSize = (C.BarSize[f.tier] or C.BarSize[1]) + (if f.tackle == "cork" then C.CorkBonus else 0)
	local barPos, barVel = 0, 0 -- bottom of the bar, 0..1-barSize
	local fishPos, fishVel = 0.15, 0
	local target = newTarget(f, fishPos)
	local nextTurn = os.clock() + 0.5
	local progress = C.StartProgress
	local perfect = true
	local chestPos, chestProg, chestAt, gotChest = 0, 0, os.clock() + rng:NextNumber(0.8, 2.2), false
	local drain = C.DrainRate * (if f.tackle == "trap" then C.TrapDrain else 1)
	local started = os.clock()
	local done = false
	local trackH = 1

	local function over(caught: boolean)
		if done then
			return
		end
		done = true
		Remotes.get("FishAction"):FireServer("result", caught, caught and perfect, gotChest)
		task.delay(0.35, function()
			closeGame()
		end)
		if not caught then
			task.delay(0.35, function()
				if stateToken == token then
					floatText("It got away...", Color3.fromRGB(200, 220, 255))
					finish()
				end
			end)
		end
	end

	g.conn = RunService.RenderStepped:Connect(function(dt: number)
		if done or stateToken ~= token then
			return
		end
		dt = math.min(dt, 1 / 20)
		local now = os.clock()
		-- Catch bar physics
		local up = holding()
		barVel += (if up then C.Lift else -C.Gravity) * dt
		barVel = math.clamp(barVel, -1.6, 1.6)
		barPos += barVel * dt
		if barPos < 0 then
			barPos = 0
			barVel = if f.tackle == "lead" then 0 else -barVel * 0.35
		elseif barPos > 1 - barSize then
			barPos = 1 - barSize
			barVel = 0
		end
		-- Fish motion
		if now >= nextTurn then
			target = newTarget(f, fishPos)
			local calm = if f.behavior == "smooth" then 1.4 elseif f.behavior == "dart" then 0.55 else 1
			nextTurn = now + rng:NextNumber(0.35, 1.3) * calm / (0.5 + d)
		end
		local accel = (if f.behavior == "dart" then 9 elseif f.behavior == "smooth" then 2.5 else 4.5) * (0.4 + d)
		fishVel += (target - fishPos) * accel * dt
		fishVel *= math.exp(-(if f.behavior == "smooth" then 2.2 else 3.2) * dt)
		if f.legendary then
			fishVel += math.sin(now * 7) * 0.4 * dt
		end
		fishPos = math.clamp(fishPos + fishVel * dt, 0.02, 0.98)
		-- In the bar?
		local inBar = fishPos >= barPos and fishPos <= barPos + barSize
		if inBar then
			progress += C.FillRate * dt
			if f.tackle == "barbed" then
				barVel += (fishPos - (barPos + barSize / 2)) * 3 * dt
			end
		else
			progress -= drain * dt
			if now - started > 0.4 then
				perfect = false
			end
		end
		-- Treasure
		if f.treasure and not gotChest and now >= chestAt then
			if not g.chest then
				local ch = iconOrText(g.track, "UI_Treasure", "$", Color3.fromRGB(255, 215, 80))
				ch.AnchorPoint = Vector2.new(0.5, 0.5)
				ch.Size = UDim2.fromOffset(11 * Theme.scale, 11 * Theme.scale)
				ch.ZIndex = 205
				g.chest = ch
				chestPos = rng:NextNumber(0.1, 0.85)
			end
			if chestPos >= barPos and chestPos <= barPos + barSize then
				chestProg += C.TreasureFill * dt
			else
				chestProg = math.max(0, chestProg - C.TreasureFill * 0.5 * dt)
			end
			if chestProg >= 1 then
				gotChest = true
				local ch = g.chest :: GuiObject
				TweenService:Create(ch, TweenInfo.new(0.3), { Size = UDim2.fromOffset(0, 0) }):Play()
			end
		end
		-- Keep the panel beside the player (right side, or left near the edge)
		local _ = trackH
		local rv = rodView
		if rv then
			local guiPos = gui.AbsolutePosition
			local p = rv.AbsolutePosition - guiPos
			local w = g.root.AbsoluteSize.X
			local x = p.X + 26 * Theme.scale
			if p.X > gui.AbsoluteSize.X / 2 or x + w > gui.AbsoluteSize.X - 8 then
				x = p.X - 20 * Theme.scale - w
			end
			g.root.Position = UDim2.fromOffset(x, math.clamp(p.Y - 10 * Theme.scale, g.root.AbsoluteSize.Y / 2 + 8, gui.AbsoluteSize.Y - g.root.AbsoluteSize.Y / 2 - 8))
		end
		-- Draw
		g.bar.Size = UDim2.fromScale(1, barSize)
		g.bar.Position = UDim2.fromScale(0, 1 - barPos)
		g.bar.BackgroundColor3 = if inBar then Color3.fromRGB(110, 210, 80) else Color3.fromRGB(170, 200, 120)
		local shake = if inBar then 0 else math.sin(now * 50) * 1.5
		g.fish.Position = UDim2.new(0.5, shake * Theme.scale, 1 - fishPos, 0)
		g.progress.Size = UDim2.new(1, -2 * Theme.scale, math.clamp(progress, 0, 1), -Theme.scale)
		g.progress.BackgroundColor3 = Color3.fromRGB(230, 80, 60):Lerp(Color3.fromRGB(110, 210, 90), math.clamp(progress, 0, 1))
		if g.chest then
			(g.chest :: GuiObject).Position = UDim2.fromScale(0.5, 1 - chestPos)
			local sz = (11 + math.clamp(chestProg, 0, 1) * 4) * Theme.scale
			if not gotChest then
				(g.chest :: GuiObject).Size = UDim2.fromOffset(sz, sz)
			end
		end
		-- Bobber jiggles in the world while you reel
		bob.dip = math.sin(now * 25) * 1.2
		if progress >= 1 then
			over(true)
		elseif progress <= 0 then
			over(false)
		end
	end)
end

------------------------------------------------------------------ catch popup

local QUALITY = { [1] = "Silver", [2] = "Gold", [3] = "Iridescent" }
local QCOLOR = {
	[1] = Color3.fromRGB(210, 220, 230),
	[2] = Color3.fromRGB(255, 210, 80),
	[3] = Color3.fromRGB(220, 150, 255),
}

local function showCatch(p: any)
	local item = Items.get(p.id)
	if not item then
		return
	end
	local px = Theme.scale
	local outer, inner = Theme.panel(gui, UDim2.fromOffset(120 * px, 66 * px), UDim2.new(0.5, 0, 0.3, 0), Vector2.new(0.5, 0.5))
	outer.ZIndex = 210
	local icon = SpriteView.create(inner)
	SpriteView.apply(icon, item.sprite, px * 2)
	icon.Size = UDim2.fromOffset(32 * px, 32 * px)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 0, 0.5, 0)
	local lines = {}
	table.insert(lines, item.name)
	if p.size and p.size > 0 then
		table.insert(lines, `{p.size} in`)
	end
	if p.quality and p.quality > 0 then
		table.insert(lines, `{QUALITY[p.quality]} quality`)
	end
	if p.count and p.count > 1 then
		table.insert(lines, "Caught 2!")
	end
	local tags = {}
	if p.new then
		table.insert(tags, "NEW!")
	end
	if p.record then
		table.insert(tags, "Record!")
	end
	if p.perfect then
		table.insert(tags, "Perfect!")
	end
	if p.legendary then
		table.insert(tags, "Legendary!")
	end
	local text = Theme.text(inner, table.concat(lines, "\n"), 7, Theme.colors.ink)
	text.Position = UDim2.fromOffset(36 * px, 0)
	text.Size = UDim2.new(1, -36 * px, 0.75, 0)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Center
	text.TextWrapped = true
	if #tags > 0 then
		local tag = Theme.text(inner, table.concat(tags, "  "), 7, if p.legendary then QCOLOR[3] else Color3.fromRGB(200, 90, 40))
		tag.Position = UDim2.new(0, 36 * px, 0.75, 0)
		tag.Size = UDim2.new(1, -36 * px, 0.25, 0)
		tag.TextXAlignment = Enum.TextXAlignment.Left
	end
	if p.quality and QCOLOR[p.quality] then
		local star = Instance.new("TextLabel")
		star.BackgroundTransparency = 1
		star.FontFace = Theme.font
		star.Text = "*"
		star.TextColor3 = QCOLOR[p.quality]
		star.TextStrokeTransparency = 0
		star.TextSize = 14 * px
		star.Size = UDim2.fromOffset(10 * px, 10 * px)
		star.Position = UDim2.new(0, 0, 0.5, 6 * px)
		star.Parent = inner
	end
	local scaler = Instance.new("UIScale")
	scaler.Scale = 0.3
	scaler.Parent = outer
	TweenService:Create(scaler, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.6, function()
		TweenService:Create(scaler, TweenInfo.new(0.2), { Scale = 0 }):Play()
		task.delay(0.22, function()
			outer:Destroy()
		end)
	end)
	if p.treasure then
		local names = {}
		for _, t in p.treasure do
			local it = Items.get(t[1])
			table.insert(names, `{it and it.name or t[1]} x{t[2]}`)
		end
		task.delay(0.4, function()
			floatText("Treasure! " .. table.concat(names, ", "), Color3.fromRGB(255, 215, 80))
		end)
	end
end

------------------------------------------------------------------ server events

local function onEvent(kind: string, a: any, b: any, c: any)
	if kind == "cast" then
		if state == "casting" then
			setState("waiting")
			local info = c or {}
			if info.bait then
				floatText(`{info.bait}{if info.baitLeft then ` ({info.baitLeft} left)` else ""}`, Color3.fromRGB(230, 220, 190))
			end
		end
	elseif kind == "bite" then
		if state ~= "waiting" then
			return
		end
		setState("bite")
		local f = a :: any
		bob.dip = 3
		ripple(bob.x, bob.y)
		local c2 = character()
		floatText("!", Color3.fromRGB(255, 240, 90), c2 and c2.x, c2 and c2.y - 4)
		local token = stateToken
		task.delay(C.BiteWindow, function()
			if stateToken == token and state == "bite" then
				bob.dip = 0
			end
		end)
		FishingClient.pendingFight = if f.junk then nil else f
	elseif kind == "missed" then
		if state == "bite" or state == "waiting" then
			floatText("Too slow... it got away.", Color3.fromRGB(200, 220, 255))
			finish()
		end
	elseif kind == "caught" then
		closeGame()
		showCatch(a)
		finish()
	elseif kind == "escaped" then
		closeGame()
		if state ~= "idle" then
			floatText("It got away...", Color3.fromRGB(200, 220, 255))
			finish()
		end
	elseif kind == "cancel" then
		closeGame()
		if a == "land" then
			floatText("Cast into the water.", Color3.fromRGB(255, 230, 190))
		end
		if state ~= "idle" then
			finish()
		end
	end
end

FishingClient.pendingFight = nil :: Fight?

-- Use pressed while a line is out.
local function onUse()
	if state == "charging" then
		if os.clock() - chargeStart > 0.15 and Input.lastDevice == "touch" then
			release()
		end
	elseif state == "waiting" then
		reelIn(true)
	elseif state == "bite" then
		local f = FishingClient.pendingFight
		Remotes.get("FishAction"):FireServer("hook")
		bob.dip = 0
		if f then
			startGame(f)
		else
			setState("reeling") -- junk: the server answers with "caught"
			local token = stateToken
			task.delay(3, function()
				if stateToken == token then
					finish()
				end
			end)
		end
	end
end

function FishingClient.init(screenGui: ScreenGui)
	gui = screenGui
	Remotes.get("FishEvent").OnClientEvent:Connect(onEvent)
	Input.Use:Connect(onUse)
	Input.UseReleased:Connect(release)
	UserInputService.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch then
			touches[io] = true
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		touches[io] = nil
	end)
	World.MapLoaded:Connect(function()
		if state ~= "idle" then
			closeGame()
			reelIn(true)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if state == "idle" then
			return
		end
		if state == "charging" then
			-- Power swings up and down while held.
			local t = (os.clock() - chargeStart) / C.ChargeTime
			power = 1 - math.abs((t % 2) - 1)
			drawMeter()
		end
		drawWorld()
	end)
end

return FishingClient

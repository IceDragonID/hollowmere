--!strict
-- Client bootstrap: hides the 3D world, builds the 2D screen, wires input to
-- the player, and runs the per-frame loop:
--   PlayerController -> World (network) -> Camera2D -> Renderer -> Characters
--   -> Lighting2D -> WeatherFX -> HUD

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local TileMap = require(ReplicatedStorage.Util.TileMap)

local Engine = script.Parent:WaitForChild("Engine")
local UI = script.Parent:WaitForChild("UI")
local Renderer = require(Engine.Renderer)
local Camera2D = require(Engine.Camera2D)
local Input = require(Engine.Input)
local Characters = require(Engine.Characters)
local PlayerController = require(Engine.PlayerController)
local World = require(Engine.World)
local ClientState = require(Engine.ClientState)
local Lighting2D = require(Engine.Lighting2D)
local WeatherFX = require(Engine.WeatherFX)
local Interactions = require(Engine.Interactions)
local Theme = require(UI.Theme)
local MessageBox = require(UI.MessageBox)
local MobileControls = require(UI.MobileControls)
local DebugPanel = require(UI.DebugPanel)
local DebugSections = require(UI.DebugSections)
local HUD = require(UI.HUD)
local DayTransition = require(UI.DayTransition)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

------------------------------------------------------------------ 3D world off
-- The Roblox character stays hidden/anchored on the server; turn off its
-- controls and point the 3D camera at nothing.
-- Some places have no PlayerModule at all; the character is anchored on the
-- server anyway, so default controls can't move it.
task.spawn(function()
	local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)
	if module then
		local ok, err = pcall(function()
			(require(module :: ModuleScript) :: any):GetControls():Disable()
		end)
		if not ok then
			warn("[Main] Could not disable default controls:", err)
		end
	end
end)
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.new(0, 10000, 0)
for _, core in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, core, false)
end

-- Start downloading the sprite sheet right away so tiles don't pop in.
task.spawn(function()
	local ArtAssets = require(ReplicatedStorage.ArtAssets)
	if ArtAssets.Sheet ~= "" then
		local img = Instance.new("ImageLabel")
		img.Image = ArtAssets.Sheet
		game:GetService("ContentProvider"):PreloadAsync({ img })
	end
end)

------------------------------------------------------------------ screens
local function screen(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = order
	g.Parent = playerGui
	return g
end
local worldGui = screen("HollowmereWorld", 0)
local uiGui = screen("HollowmereUI", 10)

Renderer.init(worldGui)
local root = Renderer.root :: Frame
Renderer.scale = Renderer.autoScale(root.AbsoluteSize)
Theme.scale = Renderer.scale
Renderer.onViewportChanged()

local me = Characters.new("Player", nil)
PlayerController.init(me)
ClientState.init() -- listen before World.init tells the server we're ready
MessageBox.init(uiGui)
HUD.init(uiGui)
DayTransition.init(uiGui)
Lighting2D.init()
WeatherFX.init()
World.init(uiGui)
MobileControls.init(uiGui)

-- Single player: the clock pauses while a dialogue/menu is open.
MessageBox.OpenChanged:Connect(function(open: boolean)
	Remotes.get("SetPaused"):FireServer(open)
end)

-- Exhausted players walk slowly until they sleep.
ClientState.StatsChanged:Connect(function()
	PlayerController.speedOverride = if ClientState.isExhausted() then Config.Player.ExhaustedSpeed else nil
end)

HUD.GetUpRequested = Interactions.getUp

local forcedScale: number? = nil
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	Renderer.scale = forcedScale or Renderer.autoScale(root.AbsoluteSize)
	Renderer.onViewportChanged()
	Characters.relayoutAll()
end)

------------------------------------------------------------------ targeting & actions
-- Input positions and GuiObject.AbsolutePosition share one space (both
-- measured below the top bar), so no inset correction is needed.
local function toWorld(screenPos: Vector2): (number, number)
	return Renderer.screenToWorld(screenPos, Camera2D.x, Camera2D.y)
end

local function pointerTile(pos: Vector2?): (number?, number?)
	local p = pos or Input.pointer
	if not p then
		return nil, nil
	end
	local wx, wy = toWorld(p)
	return TileMap.tileAt(wx, wy)
end

local function interactAt(tx: number, ty: number): boolean
	local map = World.map()
	if not map then
		return false
	end
	local it = TileMap.interactableAt(map, tx, ty)
	if it then
		PlayerController.faceTile(tx, ty)
		return Interactions.run(it)
	end
	return false
end

Input.Interact:Connect(function(pos: Vector2?)
	if MessageBox.isOpen() then
		MessageBox.advance()
		return
	end
	if PlayerController.isFrozen() then
		return
	end
	local ptx, pty = pointerTile(pos)
	local tx, ty = PlayerController.targetTile(ptx, pty)
	interactAt(tx, ty)
end)

Input.Use:Connect(function(pos: Vector2?)
	if MessageBox.isOpen() then
		MessageBox.advance()
		return
	end
	if PlayerController.isFrozen() then
		return
	end
	local ptx, pty = pointerTile(pos)
	local tx, ty = PlayerController.targetTile(ptx, pty)
	PlayerController.faceTile(tx, ty)
	-- Tools arrive in Phases 3–4; they will hook in here with the target tile.
	MessageBox.toast(`No tool equipped (tile {tx}, {ty})`, 1.2)
end)

-- Tap-to-move: tap a tile in reach to interact, or walk there (then interact).
Input.TapWorld:Connect(function(pos: Vector2)
	if MessageBox.isOpen() then
		MessageBox.advance()
		return
	end
	if PlayerController.isFrozen() then
		return
	end
	local tx, ty = pointerTile(pos)
	if not tx or not ty then
		return
	end
	local map = World.map()
	if not map then
		return
	end
	local fx, fy = PlayerController.feetTile()
	if math.abs(tx - fx) <= 1 and math.abs(ty - fy) <= 1 and interactAt(tx, ty) then
		return
	end
	if TileMap.isSolid(map, tx, ty) then
		-- Walk next to a solid target (e.g. a sign), then interact with it.
		for _, d in { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } } do
			local nx, ny = tx + d[1], ty + d[2]
			if not TileMap.isSolid(map, nx, ny) and PlayerController.walkTo(nx, ny, function()
				PlayerController.faceTile(tx, ty)
				interactAt(tx, ty)
			end) then
				return
			end
		end
	else
		PlayerController.walkTo(tx, ty)
	end
end)

Input.Menu:Connect(function()
	if MessageBox.isOpen() then
		MessageBox.close()
	else
		MessageBox.toast("Menus arrive in Phase 3", 1.5)
	end
end)
Input.Journal:Connect(function()
	MessageBox.toast("Journal arrives in Phase 17", 1.5)
end)
Input.Map:Connect(function()
	MessageBox.toast("Map arrives in a later phase", 1.5)
end)

Remotes.get("Notify").OnClientEvent:Connect(function(text: string)
	MessageBox.toast(text)
end)

------------------------------------------------------------------ debug panel
local fps = 60
DebugSections.register()
DebugPanel.init(uiGui, {
	getInfo = function()
		local tx, ty = PlayerController.feetTile()
		return string.format(
			"%d FPS  map %s\ntile %d,%d  px %d,%d\nscale %dx  cells %d\nfeatures %d/%d  v%s",
			math.floor(fps),
			World.mapId or "-",
			tx,
			ty,
			math.floor(me.x),
			math.floor(me.y),
			Renderer.scale,
			Renderer.stats.cells,
			Renderer.stats.visibleFeatures,
			Renderer.stats.features,
			Config.Version
		)
	end,
	setNoclip = function(on)
		PlayerController.noclip = on
	end,
	setSpeed = function(mult)
		PlayerController.speedMultiplier = mult
	end,
	changeScale = function(delta)
		forcedScale = math.clamp(Renderer.scale + delta, Config.Render.MinScale, Config.Render.MaxScale)
		Renderer.setScale(forcedScale :: number)
		Theme.scale = Renderer.scale
		Characters.relayoutAll()
	end,
	setCollisionOverlay = function(on)
		Renderer.setDebugSolid(on)
	end,
	shake = function()
		Camera2D.shake(4)
	end,
})
Input.DebugToggle:Connect(DebugPanel.toggle)
if DebugPanel.isAllowed() then
	local b = Theme.button(uiGui, "DBG", DebugPanel.toggle)
	b.Size = UDim2.fromOffset(16 * Theme.scale, 8 * Theme.scale)
	b.TextSize = 3 * Theme.scale
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Position = UDim2.new(0, 4 * Theme.scale, 0.5, 0)
	b.ZIndex = 30
end

------------------------------------------------------------------ frame loop
RunService.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 1 / 15) -- avoid huge steps after a hitch
	fps += (1 / math.max(dt, 1e-3) - fps) * 0.05
	Input.blocked = MessageBox.isOpen()

	PlayerController.update(dt)
	World.update(dt)

	local map = World.map()
	if map then
		local vw, vh = Renderer.viewSize()
		Camera2D.update(dt, me.x, me.y - 8, map.width, map.height, vw, vh)
		Renderer.update(Camera2D.x, Camera2D.y, Characters.box(me))
		Characters.update(dt)
		Lighting2D.update()
		WeatherFX.update(dt)

		-- Target highlight: hovered tile in reach (mouse), else the facing tile.
		if PlayerController.isFrozen() or MessageBox.isOpen() then
			Renderer.setHighlight(nil, nil)
		else
			local ptx, pty = pointerTile(nil)
			Renderer.setHighlight(PlayerController.targetTile(ptx, pty))
		end
	end
	HUD.update()
end)

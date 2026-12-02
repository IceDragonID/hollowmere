--!strict
-- Developer debug panel. Toggle with ` or F2 (or the DBG button on touch).
-- Only built for developers (Config.DebugUserIds, or anyone in Studio); the
-- server re-checks every DebugCommand, so hiding this UI is not the security.
--
-- Later phases add sections with DebugPanel.addSection(title, builder) instead
-- of editing this file.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Config)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local Remotes = require(ReplicatedStorage.Remotes)
local Theme = require(script.Parent.Theme)

export type Context = {
	getInfo: () -> string,
	setNoclip: (boolean) -> (),
	setSpeed: (number) -> (),
	changeScale: (number) -> (),
	setCollisionOverlay: (boolean) -> (),
	shake: () -> (),
}

local DebugPanel = {}

local panel: Frame?
local content: ScrollingFrame
local infoLabel: TextLabel
local pendingSections: { { title: string, build: (Frame) -> () } } = {}

function DebugPanel.isAllowed(): boolean
	return RunService:IsStudio() or Config.DebugUserIds[Players.LocalPlayer.UserId] == true
end

local function section(title: string): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.fromScale(1, 0)
	f.LayoutOrder = #content:GetChildren()
	Theme.list(f, 1)
	local t = Theme.text(f, title, 4, Theme.colors.woodDark)
	t.LayoutOrder = 0
	f.Parent = content
	return f
end

local function grid(parent: Instance): Frame
	local g = Instance.new("Frame")
	g.BackgroundTransparency = 1
	g.AutomaticSize = Enum.AutomaticSize.Y
	g.Size = UDim2.fromScale(1, 0)
	g.LayoutOrder = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -Theme.scale, 0, math.floor(9 * Theme.scale))
	layout.CellPadding = UDim2.fromOffset(Theme.scale, Theme.scale)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = g
	g.Parent = parent
	return g
end

local function command(...: any)
	Remotes.get("DebugCommand"):FireServer(...)
end

-- Registers an extra section. Safe to call before or after init().
function DebugPanel.addSection(title: string, build: (Frame) -> ())
	if panel then
		local s = section(title)
		build(grid(s))
	else
		table.insert(pendingSections, { title = title, build = build })
	end
end

function DebugPanel.init(gui: ScreenGui, ctx: Context)
	if not DebugPanel.isAllowed() then
		return
	end
	local px = Theme.scale
	local outer, inner = Theme.panel(gui, UDim2.fromOffset(150 * px, 190 * px), UDim2.new(1, -4 * px, 0, 40 * px), Vector2.new(1, 0))
	outer.Name = "DebugPanel"
	outer.Visible = false
	outer.ZIndex = 30
	panel = outer

	infoLabel = Theme.text(inner, "", 3.5)
	infoLabel.Size = UDim2.new(1, 0, 0, 26 * px)

	content = Instance.new("ScrollingFrame")
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(0, 27 * px)
	content.Size = UDim2.new(1, 0, 1, -27 * px)
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.CanvasSize = UDim2.new()
	content.ScrollBarThickness = px * 2
	content.Parent = inner
	Theme.list(content, 3)

	-- Warp to any map's default spawn.
	local warp = grid(section("Warp"))
	for _, id in MapLoader.list() do
		Theme.button(warp, id, function()
			command("warp", id)
		end)
	end

	-- Engine toggles.
	local eng = grid(section("Engine"))
	local noclip, overlay, fast = false, false, false
	local noclipBtn: TextButton, overlayBtn: TextButton, fastBtn: TextButton
	noclipBtn = Theme.button(eng, "Noclip", function()
		noclip = not noclip
		ctx.setNoclip(noclip)
		Theme.setOn(noclipBtn, noclip)
	end)
	overlayBtn = Theme.button(eng, "Collision", function()
		overlay = not overlay
		ctx.setCollisionOverlay(overlay)
		Theme.setOn(overlayBtn, overlay)
	end)
	fastBtn = Theme.button(eng, "Speed x3", function()
		fast = not fast
		ctx.setSpeed(if fast then 3 else 1)
		Theme.setOn(fastBtn, fast)
	end)
	Theme.button(eng, "Shake", ctx.shake)
	Theme.button(eng, "Scale -", function()
		ctx.changeScale(-1)
	end)
	Theme.button(eng, "Scale +", function()
		ctx.changeScale(1)
	end)

	-- Placeholders so the panel shows what's coming; later phases replace these.
	local later = grid(section("Later phases"))
	for _, name in { "Time (P2)", "Items (P3)", "Money (P5)", "Friends (P15)", "Floors (P9)" } do
		Theme.button(later, name, function() end, false)
	end

	for _, s in pendingSections do
		DebugPanel.addSection(s.title, s.build)
	end
	table.clear(pendingSections)

	RunService.RenderStepped:Connect(function()
		if outer.Visible then
			infoLabel.Text = ctx.getInfo()
		end
	end)
end

function DebugPanel.toggle()
	if panel then
		panel.Visible = not panel.Visible
	end
end

return DebugPanel

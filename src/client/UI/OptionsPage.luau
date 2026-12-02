--!strict
-- Menu tab: options. Volumes are stored on this device and used by the
-- Audio controller (later phase); pixel scale applies immediately.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Util.Signal)
local Theme = require(script.Parent.Theme)

local OptionsPage = {}

OptionsPage.settings = { music = 70, sfx = 80 }
OptionsPage.Changed = Signal.new() -- (settings)

export type Context = { changeScale: (number) -> (), getScale: () -> number }

local CONTROLS = table.concat({
	"WASD / arrows: move     Shift: walk slowly",
	"Left click / C: use tool or item",
	"Right click / X: interact, open, eat",
	"E: menu   1-0, -, =: toolbar   Wheel: cycle",
	"Tab: next toolbar row   F: journal   M: map",
	"Gamepad: A interact, X use, B menu, LB/RB toolbar",
}, "\n")

function OptionsPage.build(parent: Frame, ctx: Context): () -> ()
	local px = Theme.scale
	local rows: { { label: TextLabel, value: () -> string } } = {}

	local function row(y: number, name: string, value: () -> string, minus: () -> (), plus: () -> ())
		local l = Theme.text(parent, name, 3.4)
		l.Position = UDim2.fromOffset(0, y)
		l.Size = UDim2.fromOffset(70 * px, 8 * px)
		l.TextYAlignment = Enum.TextYAlignment.Center
		local m = Theme.button(parent, "-", minus)
		m.Size = UDim2.fromOffset(10 * px, 8 * px)
		m.Position = UDim2.fromOffset(72 * px, y)
		local v = Theme.text(parent, "", 3.4)
		v.Position = UDim2.fromOffset(84 * px, y)
		v.Size = UDim2.fromOffset(22 * px, 8 * px)
		v.TextXAlignment = Enum.TextXAlignment.Center
		v.TextYAlignment = Enum.TextYAlignment.Center
		local p = Theme.button(parent, "+", plus)
		p.Size = UDim2.fromOffset(10 * px, 8 * px)
		p.Position = UDim2.fromOffset(108 * px, y)
		table.insert(rows, { label = v, value = value })
	end

	local function refresh()
		for _, r in rows do
			r.label.Text = r.value()
		end
	end

	local function vol(key: string, delta: number)
		local s = OptionsPage.settings :: any
		s[key] = math.clamp(s[key] + delta, 0, 100)
		OptionsPage.Changed:Fire(OptionsPage.settings)
		refresh()
	end

	row(0, "Music volume", function()
		return `{OptionsPage.settings.music}%`
	end, function()
		vol("music", -10)
	end, function()
		vol("music", 10)
	end)
	row(10 * px, "Sound volume", function()
		return `{OptionsPage.settings.sfx}%`
	end, function()
		vol("sfx", -10)
	end, function()
		vol("sfx", 10)
	end)
	row(20 * px, "Pixel scale", function()
		return `{ctx.getScale()}x`
	end, function()
		ctx.changeScale(-1)
		refresh()
	end, function()
		ctx.changeScale(1)
		refresh()
	end)

	local c = Theme.text(parent, "Controls\n" .. CONTROLS, 2.8)
	c.Position = UDim2.fromOffset(0, 34 * px)
	c.Size = UDim2.new(1, 0, 0, 60 * px)
	c.LineHeight = 1.3
	refresh()
	return refresh
end

return OptionsPage

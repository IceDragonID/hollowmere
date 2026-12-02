--!strict
-- Phase 2 debug panel sections: clock, calendar, weather, player stats.
-- Every button sends a DebugCommand; the server checks the UserId.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local ClientState = require(script.Parent.Parent.Engine.ClientState)
local Theme = require(script.Parent.Theme)
local DebugPanel = require(script.Parent.DebugPanel)

local DebugSections = {}

local function cmd(...: any)
	Remotes.get("DebugCommand"):FireServer(...)
end

function DebugSections.register()
	DebugPanel.addSection("Time", function(g)
		Theme.button(g, "+1 hour", function()
			cmd("addTime", 60)
		end)
		Theme.button(g, "Next day", function()
			cmd("nextDay")
		end)
		for _, t in { { "6:00 am", 360 }, { "12:00 pm", 720 }, { "6:00 pm", 1080 }, { "8:00 pm", 1200 }, { "11:50 pm", 1430 }, { "1:50 am", 1550 } } do
			Theme.button(g, t[1], function()
				cmd("time", t[2])
			end)
		end
		local held = false
		local b: TextButton
		b = Theme.button(g, "Hold clock", function()
			held = not held
			cmd("hold", held)
			Theme.setOn(b, held)
		end)
	end)

	DebugPanel.addSection("Calendar", function(g)
		for i, name in Config.Time.Seasons do
			Theme.button(g, name, function()
				cmd("season", i)
			end)
		end
		Theme.button(g, "Day +7", function()
			cmd("day", math.min(ClientState.world.day + 7, Config.Time.DaysPerSeason))
		end)
		Theme.button(g, "Day 28", function()
			cmd("day", Config.Time.DaysPerSeason)
		end)
	end)

	DebugPanel.addSection("Weather (today)", function(g)
		for _, name in Config.Weather.Types do
			Theme.button(g, name, function()
				cmd("weather", "today", name)
			end)
		end
	end)

	DebugPanel.addSection("Player", function(g)
		Theme.button(g, "Energy full", function()
			cmd("energy", ClientState.stats.maxEnergy)
		end)
		Theme.button(g, "Energy 20", function()
			cmd("energy", 20)
		end)
		Theme.button(g, "Exhausted", function()
			cmd("energy", -5)
		end)
		Theme.button(g, "Health -30", function()
			cmd("health", ClientState.stats.health - 30)
		end)
		Theme.button(g, "+$1000", function()
			cmd("money", 1000)
		end)
		Theme.button(g, "-$1000", function()
			cmd("money", -1000)
		end)
	end)
end

return DebugSections

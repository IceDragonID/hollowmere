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

	DebugPanel.addSection("Items", function(g)
		-- Type an item id (e.g. Turnip, CopperOre, Chest) and an optional count.
		local box = Instance.new("TextBox")
		box.PlaceholderText = "item id [count] [quality]"
		box.Text = ""
		box.ClearTextOnFocus = false
		box.FontFace = Theme.font
		box.TextSize = math.floor(2.6 * Theme.scale)
		box.BackgroundColor3 = Theme.colors.parchment
		box.TextColor3 = Theme.colors.ink
		box.Parent = g
		Theme.button(g, "Give", function()
			local parts = string.split(box.Text, " ")
			cmd("give", parts[1], tonumber(parts[2]) or 1, tonumber(parts[3]) or 0)
		end)
		Theme.button(g, "Chest x3", function()
			cmd("give", "Chest", 3)
		end)
		Theme.button(g, "Food pack", function()
			for _, id in { "Strawberry", "Salmonberry", "CrystalFruit", "Melon" } do
				cmd("give", id, 5, 2)
			end
		end)
		Theme.button(g, "Resources", function()
			for _, id in { "Wood", "Stone", "Fiber", "CopperOre", "Coal", "Hardwood" } do
				cmd("give", id, 50)
			end
		end)
		Theme.button(g, "Gear", function()
			for _, id in { "StrawHat", "WorkBoots", "GlowRing", "GlowRing", "BambooRod" } do
				cmd("give", id, 1)
			end
		end)
		Theme.button(g, "Backpack 36", function()
			cmd("capacity", 36)
		end)
		Theme.button(g, "Clear items", function()
			cmd("clearInventory")
		end)
	end)

	DebugPanel.addSection("Farm", function(g)
		Theme.button(g, "Seed pack", function()
			for _, id in { "TurnipSeeds", "StrawberrySeeds", "CauliflowerSeeds", "GreenBeanSeeds", "MixedSeeds" } do
				cmd("give", id, 20)
			end
		end)
		Theme.button(g, "Farm kit", function()
			for _, id in { "Sprinkler", "QualitySprinkler", "Scarecrow", "BasicFertilizer", "SpeedGro" } do
				cmd("give", id, 5)
			end
		end)
		Theme.button(g, "Grow +1", function()
			cmd("grow", 1)
		end)
		Theme.button(g, "Grow +4", function()
			cmd("grow", 4)
		end)
		Theme.button(g, "Water all", function()
			cmd("waterall")
		end)
	end)

	-- Preview looks (the real character creator is Phase 6).
	DebugPanel.addSection("Look", function(g)
		local Players = game:GetService("Players")
		local Appearance = require(ReplicatedStorage.Appearance)
		local function current(): any
			return Appearance.decode(Players.LocalPlayer:GetAttribute("Appearance"))
		end
		local function cycle(field: string, list: { any }?, count: number?)
			local look = current()
			if list then
				local i = table.find(list, look[field]) or 1
				cmd("look", field, list[i % #list + 1])
			else
				cmd("look", field, look[field] % (count :: number) + 1)
			end
		end
		Theme.button(g, "Body style", function()
			cycle("body", Appearance.Bodies)
		end)
		Theme.button(g, "Hairstyle", function()
			cycle("hair", Appearance.Hairs)
		end)
		Theme.button(g, "Hair color", function()
			cycle("hairColor", nil, #Appearance.HairColors)
		end)
		Theme.button(g, "Skin tone", function()
			cycle("skin", nil, #Appearance.Skin)
		end)
		Theme.button(g, "Shirt", function()
			cycle("shirt", nil, #Appearance.Clothes)
		end)
		Theme.button(g, "Pants", function()
			cycle("pants", nil, #Appearance.Clothes)
		end)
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

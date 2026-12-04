--!strict
-- What happens when the player interacts with a map interactable. Each
-- `kind` can register a handler; anything without one shows its text.
-- Later phases register more kinds (mailbox, noticeBoard...).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Shuttle = require(ReplicatedStorage.Shuttle)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local ClientState = require(script.Parent.ClientState)
local PlayerController = require(script.Parent.PlayerController)
local MessageBox = require(script.Parent.Parent.UI.MessageBox)
local DayTransition = require(script.Parent.Parent.UI.DayTransition)

local Interactions = {}

local handlers: { [string]: (TileMap.Interactable) -> () } = {}

function Interactions.register(kind: string, fn: (TileMap.Interactable) -> ())
	handlers[kind] = fn
end

-- Returns true if something was interacted with.
function Interactions.run(it: TileMap.Interactable): boolean
	local fn = handlers[it.kind]
	if fn then
		fn(it)
		return true
	end
	if it.text then
		MessageBox.show(it.text)
		return true
	end
	return false
end

------------------------------------------------------------------ bed

local function inBed(): boolean
	return table.find(ClientState.sleep.asleep, Players.LocalPlayer.DisplayName) ~= nil
end

function Interactions.getUp()
	Remotes.get("RequestSleep"):FireServer(false)
	PlayerController.setFrozen("sleep", false)
end

Interactions.register("bed", function()
	MessageBox.ask("Go to bed for the night?", { "Yes", "No" }, function(choice)
		if choice ~= 1 then
			return
		end
		PlayerController.setFrozen("sleep", true)
		Remotes.get("RequestSleep"):FireServer(true)
		-- If the server refused (not near the bed), don't stay stuck.
		task.delay(1.5, function()
			if not inBed() and not DayTransition.active then
				PlayerController.setFrozen("sleep", false)
			end
		end)
	end)
end)

------------------------------------------------------------------ TV

local FORECAST = {
	Sunny = "Clear skies all day tomorrow. Perfect weather for working the fields!",
	Rainy = "Rain rolls in off the sea tomorrow. Your crops will get a free watering.",
	Stormy = "Storm warning for tomorrow! Thunder and lightning across the coast. Stay safe.",
	Windy = "A brisk wind is coming tomorrow. Watch the leaves dance through the valley.",
	Snowy = "Snow is on the way tomorrow. Bundle up, Hollowmere!",
}

local function fortune(luck: number): string
	if luck > 0.07 then
		return "Madame Oriel gazes into the shell... 'The tides favor you tomorrow! A very lucky day.'"
	elseif luck > 0.02 then
		return "Madame Oriel smiles. 'The spirits are in a cheerful mood. Good fortune follows you.'"
	elseif luck > -0.02 then
		return "Madame Oriel shrugs. 'An ordinary day. The spirits are busy elsewhere.'"
	elseif luck > -0.07 then
		return "Madame Oriel frowns. 'The spirits are a little grumpy. Tread carefully.'"
	end
	return "Madame Oriel gasps. 'Stormy spirits! Maybe stay in and tidy the house tomorrow.'"
end

Interactions.register("tv", function()
	MessageBox.ask("What do you want to watch?", { "Weather", "Fortune Hour", "Turn off" }, function(choice)
		local w = ClientState.world
		if choice == 1 then
			MessageBox.show("HOLLOWMERE WEATHER\n" .. (FORECAST[w.tomorrow] or "The forecast is unclear."))
		elseif choice == 2 then
			MessageBox.show("FORTUNE HOUR\n" .. fortune(w.luck))
		end
	end)
end)

------------------------------------------------------------------ shops and shipping (Phase 5)

Interactions.register("shop", function(it)
	local ShopUI = require(script.Parent.Parent.UI.ShopUI) :: any
	ShopUI.open(it.text)
end)

Interactions.register("deliveryBox", function()
	local ShipUI = require(script.Parent.Parent.UI.ShipUI) :: any
	ShipUI.open()
end)

------------------------------------------------------------------ the farm pet (Phase 6)

Interactions.register("pet", function()
	local name = game:GetService("ReplicatedStorage"):GetAttribute("PetName")
	if type(name) == "string" then
		MessageBox.show(`You give {name} a good scratch. They look very happy to see you.`)
	end
end)

------------------------------------------------------------------ wells and fountains (Phase 7)

local function hasCan(): boolean
	local Items = require(ReplicatedStorage.Items) :: any
	local ClientInventory = require(script.Parent.ClientInventory) :: any
	for _, stack in pairs(ClientInventory.slots) do
		local item = stack and Items.get(stack.id)
		if item and item.tool and item.tool.kind == "WateringCan" then
			return true
		end
	end
	return false
end

Interactions.register("well", function(it)
	MessageBox.ask(it.text or "An old stone well.", { "Fill watering can", "Take a drink", "Leave" }, function(choice)
		if choice == 1 then
			Remotes.get("WaterAction"):FireServer("fill")
		elseif choice == 2 then
			Remotes.get("WaterAction"):FireServer("drink")
		end
	end)
end)

Interactions.register("fountain", function(it)
	local options = { "Toss a coin (10g)", "Leave" }
	if hasCan() then
		table.insert(options, 1, "Fill watering can")
	end
	MessageBox.ask(it.text or "The town fountain.", options, function(choice)
		local pick = choice and options[choice]
		if pick == "Fill watering can" then
			Remotes.get("WaterAction"):FireServer("fill")
		elseif pick == "Toss a coin (10g)" then
			Remotes.get("WaterAction"):FireServer("wish")
		end
	end)
end)

------------------------------------------------------------------ shuttle

Interactions.register("shuttle", function(it)
	local World = require(script.Parent.World) :: any
	local here = World.mapId
	local dests = {}
	local labels = {}
	for _, s in Shuttle.STOPS do
		if s.map ~= here then
			table.insert(dests, s.map)
			table.insert(labels, s.label)
		end
	end
	table.insert(labels, "Not now")
	MessageBox.ask(it.text or "VALLEY SHUTTLE\nWhere to?", labels, function(choice)
		local dest = choice and dests[choice]
		if dest then
			Remotes.get("RequestShuttle"):FireServer(dest)
		end
	end)
end)

return Interactions

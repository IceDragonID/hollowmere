--!strict
-- Saving (Phase 6). One save per farm, kept in DataStore under the host's
-- UserId in numbered slots, with every player's profile inside it (the host
-- and farmhands). Saved every night, when a player leaves and on shutdown.
-- The last 3 versions are kept as backups; a failed load never overwrites.
--
-- Flow: the server starts in the title state (clock held). The first player
-- is the host: they pick a slot to load or make a new farm. Anyone joining a
-- running farm loads their profile, or makes a farmhand if they have none.
--
-- SaveAction (C->S): ("list") / ("new", slot, form) / ("load", slot) / ("join", form)
-- SaveUpdate (S->C): { mode = "host" | "wait" | "farmhand" | "playing" | "error", ... }

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Appearance = require(ReplicatedStorage.Appearance)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local InventoryService = require(script.Parent.InventoryService)
local GameClock = require(script.Parent.GameClock)
local WorldState = require(script.Parent.WorldState)
local ObjectService = require(script.Parent.ObjectService)
local FarmTiles = require(script.Parent.FarmTiles)
local FarmService = require(script.Parent.FarmService)
local TreeService = require(script.Parent.TreeService)
local ForageService = require(script.Parent.ForageService)
local ShopService = require(script.Parent.ShopService)
local ShippingService = require(script.Parent.ShippingService)
local FishingService = require(script.Parent.FishingService)
local DebugService = require(script.Parent.DebugService)

local SaveService = {}

local VERSION = 1
local SLOTS = 3
local BACKUPS = 3
local LAYOUTS = { "Meadow", "Riverside", "Woodland", "Cliffside", "Orchard" }
local PETS = { Cat = { "Ginger", "Gray", "Black" }, Dog = { "Golden", "Brown", "Spotted" } }
local PET_SPOT = { x = 57, y = 15 }

------------------------------------------------------------------ storage

-- DataStore, or an in-memory stand-in when Studio has API access turned off.
local store: any = nil
local memory: { [string]: any } = {}
local usingMemory = false
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("HollowmereFarms_v1")
	end)
	if ok then
		store = ds
	end
end

-- The in-memory stand-in stores JSON so it behaves like a real DataStore
-- (anything that wouldn't survive DataStore encoding fails here too).
local function memRead(key: string): any
	local raw = memory[key]
	return if raw then HttpService:JSONDecode(raw) else nil
end

local function read(key: string): (boolean, any)
	if usingMemory or not store then
		return true, memRead(key)
	end
	local ok, value = pcall(function()
		return store:GetAsync(key)
	end)
	if not ok and tostring(value):find("403") or (not ok and tostring(value):find("API")) then
		warn("[SaveService] DataStore unavailable (enable Studio API access). Saves are kept in memory this session.")
		usingMemory = true
		return true, memRead(key)
	end
	return ok, value
end

local function write(key: string, value: any): boolean
	if usingMemory or not store then
		memory[key] = HttpService:JSONEncode(value)
		return true
	end
	local ok, err = pcall(function()
		store:SetAsync(key, value)
	end)
	if not ok then
		warn(`[SaveService] Could not write {key}: {err}`)
	end
	return ok
end

local function farmKey(hostId: number, slot: number): string
	return `farm_{hostId}_{slot}`
end

local function indexKey(hostId: number): string
	return `index_{hostId}`
end

-- Upgrades old saves to the current format, one version at a time.
local MIGRATIONS: { [number]: (any) -> () } = {}
local function migrate(data: any)
	local v = tonumber(data.version) or 1
	while v < VERSION do
		local step = MIGRATIONS[v]
		if step then
			step(data)
		end
		v += 1
	end
	data.version = VERSION
end

------------------------------------------------------------------ session

type Session = { hostId: number, slot: number, data: any }
local session: Session? = nil
local hostCandidate: Player? = nil

local function send(player: Player, packet: { [string]: any })
	Remotes.get("SaveUpdate"):FireClient(player, packet)
end

local function filter(player: Player, text: any, maxLen: number): string?
	if type(text) ~= "string" then
		return nil
	end
	text = string.sub(string.gsub(text, "^%s+", ""), 1, maxLen)
	text = string.gsub(text, "%s+$", "")
	if #text == 0 then
		return nil
	end
	local ok, result = pcall(function()
		local f = TextService:FilterStringAsync(text, player.UserId)
		return f:GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

local function validLook(look: any): Appearance.Look?
	if type(look) ~= "table" then
		return nil
	end
	local function idx(v: any, n: number): number
		return if type(v) == "number" and v >= 1 and v <= n and v % 1 == 0 then v else 1
	end
	return {
		body = if table.find(Appearance.Bodies, look.body) then look.body else "Masc",
		skin = idx(look.skin, #Appearance.Skin),
		hair = if table.find(Appearance.Hairs, look.hair) then look.hair else "Short",
		hairColor = idx(look.hairColor, #Appearance.HairColors),
		shirt = idx(look.shirt, #Appearance.Clothes),
		pants = idx(look.pants, #Appearance.Clothes),
		shoes = idx(look.shoes, #Appearance.Clothes),
	}
end

-- A player's profile in the save (look, name, bag, money, ...).
local function exportProfile(player: Player): { [string]: any }?
	local prof = session and session.data.players[tostring(player.UserId)]
	if not prof then
		return nil
	end
	prof.inventory = InventoryService.export(player) or prof.inventory
	prof.stats = PlayerStats.export(player) or prof.stats
	prof.can = player:GetAttribute("CanWater") or prof.can
	prof.forge = ShopService.export(player)
	prof.bin = ShippingService.export(player)
	prof.fishing = FishingService.export(player) or prof.fishing
	return prof
end

local function applyProfile(player: Player, prof: { [string]: any })
	player:SetAttribute("FarmerName", prof.name)
	PlayerService.setLook(player, prof.look)
	if prof.inventory then
		InventoryService.import(player, prof.inventory)
	end
	if prof.stats then
		PlayerStats.import(player, prof.stats)
	end
	if type(prof.can) == "number" then
		player:SetAttribute("CanWater", prof.can)
	end
	ShopService.import(player, prof.forge)
	ShippingService.import(player, prof.bin)
	FishingService.import(player, prof.fishing)
end

local function summary(data: any): { [string]: any }
	local host = data.players[tostring(data.hostId)]
	local d = data.world and data.world.date or { day = 1, season = 1, year = 1 }
	return {
		farm = data.farm.name,
		farmer = host and host.name or "?",
		layout = data.farm.layout,
		date = `{Config.Time.Seasons[d.season]} {d.day}, Year {d.year}`,
		money = host and host.stats and host.stats.money or 0,
	}
end

-- Writes the whole farm, rotating a backup of the previous version first.
function SaveService.save(reason: string): boolean
	local s = session
	if not s then
		return false
	end
	for _, p in Players:GetPlayers() do
		exportProfile(p)
	end
	local data = s.data
	data.version = VERSION
	data.world = WorldState.export()
	data.objects = ObjectService.export()
	data.tiles = FarmTiles.export()
	data.soil = FarmService.export()
	data.trees = TreeService.export()
	data.legends = FishingService.exportWorld()
	data.saves = (data.saves or 0) + 1
	data.savedAt = os.time()
	local key = farmKey(s.hostId, s.slot)
	local okOld, old = read(key)
	if okOld and old then
		write(`{key}_bak{(data.saves % BACKUPS) + 1}`, old)
	end
	local ok = write(key, data)
	if ok then
		local okIdx, index = read(indexKey(s.hostId))
		index = (okIdx and type(index) == "table") and index or {}
		index[tostring(s.slot)] = summary(data)
		write(indexKey(s.hostId), index)
	end
	print(`[SaveService] Saved slot {s.slot} ({reason}){if usingMemory then " in memory" else ""}`)
	return ok
end

local function placePet(data: any)
	local pet = data.farm.pet
	if not pet then
		return
	end
	ReplicatedStorage:SetAttribute("PetName", pet.name)
	FarmTiles.setFeature("Farm", "pet", {
		sprite = `Pet_{pet.kind}_{pet.coat}`,
		x = PET_SPOT.x,
		y = PET_SPOT.y,
		w = 1,
		h = 1,
		layer = "Objects",
		solid = { x = PET_SPOT.x, y = PET_SPOT.y, w = 1, h = 1 },
	})
end

-- Starts playing a farm: publish its layout, restore the world, wake everyone.
local function begin(hostId: number, slot: number, data: any)
	session = { hostId = hostId, slot = slot, data = data }
	ReplicatedStorage:SetAttribute("FarmLayout", data.farm.layout)
	ReplicatedStorage:SetAttribute("FarmName", data.farm.name)
	if data.world then
		WorldState.import(data.world)
	end
	FarmService.import(data.soil)
	FarmTiles.import(data.tiles)
	TreeService.import(data.trees)
	ObjectService.import(data.objects)
	FishingService.importWorld(data.legends)
	placePet(data)
	if not data.tiles then -- a brand-new farm: the first morning's forage
		ForageService.morning(WorldState.date)
	end
	for _, p in Players:GetPlayers() do
		local prof = data.players[tostring(p.UserId)]
		if prof then
			applyProfile(p, prof)
			PlayerService.teleportToSpawn(p, "Farmhouse", "Start")
			send(p, { mode = "playing" })
		else
			send(p, { mode = "farmhand", farm = data.farm.name })
		end
	end
	GameClock.release("title")
end

------------------------------------------------------------------ actions

local function readForm(player: Player, form: any): ({ [string]: any }?, string?)
	if type(form) ~= "table" then
		return nil, "Fill in the form."
	end
	local name = filter(player, form.name, 16)
	if not name then
		return nil, "Pick a name for your farmer."
	end
	local look = validLook(form.look)
	return {
		name = name,
		favorite = filter(player, form.favorite, 20) or "",
		look = look,
		inventory = nil,
		stats = nil,
	}, nil
end

local function onAction(player: Player, action: any, a: any, b: any)
	if action == "list" then
		if session then
			local prof = session.data.players[tostring(player.UserId)]
			send(player, if prof then { mode = "playing" } else { mode = "farmhand", farm = session.data.farm.name })
			return
		end
		if hostCandidate and hostCandidate ~= player and hostCandidate.Parent then
			send(player, { mode = "wait", host = hostCandidate.DisplayName })
			return
		end
		hostCandidate = player
		local ok, index = read(indexKey(player.UserId))
		if not ok then
			send(player, { mode = "error", text = "Couldn't reach Roblox's save service. Try again in a moment." })
			return
		end
		send(player, { mode = "host", slots = index or {}, count = SLOTS })
	elseif action == "load" and not session and player == hostCandidate then
		local slot = tonumber(a)
		if not slot or slot < 1 or slot > SLOTS then
			return
		end
		local ok, data = read(farmKey(player.UserId, slot))
		if not ok or type(data) ~= "table" then
			send(player, { mode = "error", text = "That farm couldn't be loaded. It hasn't been changed." })
			return
		end
		migrate(data)
		begin(player.UserId, slot, data)
	elseif action == "new" and not session and player == hostCandidate then
		local slot = tonumber(a)
		if not slot or slot < 1 or slot > SLOTS or type(b) ~= "table" then
			return
		end
		local prof, why = readForm(player, b)
		if not prof then
			send(player, { mode = "error", text = why or "Something went wrong." })
			return
		end
		local layout = if table.find(LAYOUTS, b.layout) then b.layout else "Meadow"
		local kind = if PETS[b.petKind] then b.petKind else "Cat"
		local coat = if table.find(PETS[kind], b.petCoat) then b.petCoat else PETS[kind][1]
		local data = {
			version = VERSION,
			hostId = player.UserId,
			created = os.time(),
			farm = {
				name = filter(player, b.farmName, 18) or (prof.name .. "'s Farm"),
				layout = layout,
				pet = { kind = kind, coat = coat, name = filter(player, b.petName, 14) or (if kind == "Cat" then "Biscuit" else "Pepper") },
			},
			players = { [tostring(player.UserId)] = prof },
		}
		begin(player.UserId, slot, data)
		SaveService.save("new farm")
	elseif action == "join" and session then
		if session.data.players[tostring(player.UserId)] then
			return
		end
		local prof, why = readForm(player, a)
		if not prof then
			send(player, { mode = "error", text = why or "Something went wrong." })
			return
		end
		session.data.players[tostring(player.UserId)] = prof
		applyProfile(player, prof)
		PlayerService.teleportToSpawn(player, "Farmhouse", "Start")
		send(player, { mode = "playing" })
	end
end

-- Re-reads the current slot's last save and restores everything from it, as a
-- load does. (Debug: proves a save round-trips without restarting the server.)
local function reloadFromSave(): boolean
	local s = session
	if not s then
		return false
	end
	local ok, data = read(farmKey(s.hostId, s.slot))
	if not ok or type(data) ~= "table" then
		return false
	end
	migrate(data)
	s.data = data
	if data.world then
		WorldState.import(data.world)
	end
	FarmService.import(data.soil)
	FarmTiles.import(data.tiles)
	TreeService.import(data.trees)
	ObjectService.import(data.objects)
	FishingService.importWorld(data.legends)
	for _, p in Players:GetPlayers() do
		local prof = data.players[tostring(p.UserId)]
		if prof then
			applyProfile(p, prof)
		end
	end
	return true
end

function SaveService.start()
	DebugService.register("reloadsave", function(player)
		local ok = reloadFromSave()
		Remotes.get("Notify"):FireClient(player, if ok then "Saved and reloaded from the save." else "Reload failed.")
	end)
	DebugService.register("save", function(player)
		local ok = SaveService.save("debug")
		Remotes.get("Notify"):FireClient(player, if ok then "Saved." else "Save failed.")
	end)
	GameClock.hold("title") -- nothing ticks until a farm is open
	Remotes.get("SaveAction").OnServerEvent:Connect(function(player, action, a, b)
		local ok, err = pcall(onAction, player, action, a, b)
		if not ok then
			warn(`[SaveService] {action} failed: {err}`)
			send(player, { mode = "error", text = "Something went wrong. Try again." })
		end
	end)
	-- Joining a running farm: load the profile straight away.
	PlayerService.Ready:Connect(function(player: Player)
		local s = session
		if s then
			local prof = s.data.players[tostring(player.UserId)]
			if prof then
				applyProfile(player, prof)
				PlayerService.teleportToSpawn(player, "Farmhouse", "Start")
				send(player, { mode = "playing" })
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		if session then
			exportProfile(player)
			task.spawn(SaveService.save, "player left")
		end
		if player == hostCandidate and not session then
			hostCandidate = nil
		end
	end)
	WorldState.DayStarted:Connect(function()
		task.spawn(SaveService.save, "night")
	end)
	game:BindToClose(function()
		if session then
			SaveService.save("shutdown")
		end
	end)
end

return SaveService

--!strict
-- Fishing (Phase 8). The server owns every cast: it checks the cast lands in
-- water, picks what bites (water kind, season, weather, hour, depth, bait,
-- tackle, luck), times the bite, and pays out the catch. The client runs the
-- reel minigame and reports the result; the server only accepts it if the
-- fight lasted long enough for that fish.
--
-- FishAction (C->S): ("cast", tx, ty) / ("hook") / ("result", caught, perfect, treasure) / ("cancel")
-- FishEvent  (S->C): ("cast", tx, ty, info) / ("bite", fight) / ("missed") / ("caught", packet)
--                    / ("escaped") / ("cancel", reason)
--
-- Crab pots live here too: placed on water by the bank, baited, and filled
-- overnight from Fish.CrabPot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = require(ReplicatedStorage.Remotes)
local Config = require(ReplicatedStorage.Config)
local Items = require(ReplicatedStorage.Items)
local Fish = require(ReplicatedStorage.Fish)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local InventoryService = require(script.Parent.InventoryService)
local ObjectService = require(script.Parent.ObjectService)
local WorldState = require(script.Parent.WorldState)
local GameClock = require(script.Parent.GameClock)
local DebugService = require(script.Parent.DebugService)
local FarmService = require(script.Parent.FarmService)

local C = Config.Fishing

local FishingService = {}

type Cast = {
	token: number,
	state: string, -- "waiting" / "bite" / "reeling"
	mapId: string,
	tx: number,
	ty: number,
	water: string,
	depth: number,
	tier: number,
	bait: Items.Item?,
	tackle: Items.Item?,
	fish: string?, -- fish id, or nil for junk
	junk: string?,
	treasure: boolean,
	biteAt: number,
	hookAt: number,
}

type Log = { caught: { [string]: { n: number, max: number } }, wear: { [string]: number } }

local rng = Random.new()
local casts: { [Player]: Cast } = {}
local logs: { [Player]: Log } = {}
local legendsCaught: { [string]: boolean } = {} -- one each per save
local nextToken = 0

local function event(player: Player, ...: any)
	Remotes.get("FishEvent"):FireClient(player, ...)
end

local function notify(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

local function logFor(player: Player): Log
	local l = logs[player]
	if not l then
		l = { caught = {}, wear = {} }
		logs[player] = l
	end
	return l
end

-- The first item in the backpack passing `test`, with its slot.
local function firstItem(player: Player, test: (Items.Item) -> boolean): (Items.Item?, number?)
	local inv = InventoryService.get(player)
	if not inv then
		return nil, nil
	end
	for i, stack in pairs(inv.slots) do
		local item = stack and Items.get(stack.id)
		if item and test(item) then
			return item, i
		end
	end
	return nil, nil
end

local function heldRod(player: Player): Items.Item?
	local stack = InventoryService.selected(player)
	local item = stack and Items.get(stack.id)
	return if item and item.tool and item.tool.kind == "FishingRod" then item else nil
end

------------------------------------------------------------------ choosing a bite

local function isRare(f: Fish.Fish): boolean
	return f.weight <= 3
end

function FishingService.candidates(water: string, depth: number, bait: Items.Item?, tackle: Items.Item?): { { any } }
	local season = WorldState.date.season
	local raining = WorldState.isRaining()
	local minutes = GameClock.minutes
	local out = {}
	for _, f in Fish.all() do
		if Fish.canBite(f, water, season, raining, minutes, depth) and not (f.legendary and legendsCaught[f.id]) and not f.floor then
			local w = f.weight
			if isRare(f) then
				if bait and bait.bait and bait.bait.rare then
					w *= bait.bait.rare
				end
				if tackle and tackle.tackle and tackle.tackle.kind == "curious" then
					w *= C.CuriousRare
				end
				w *= 1 + math.max(0, WorldState.luck) * 4 -- lucky days
			end
			if f.legendary then
				w *= 0.6
			end
			w *= 1 + depth * 0.08
			table.insert(out, { f.id, w })
		end
	end
	return out
end

local function pickWeighted(list: { { any } }): string?
	local total = 0
	for _, e in list do
		total += e[2]
	end
	if total <= 0 then
		return nil
	end
	local r = rng:NextNumber() * total
	for _, e in list do
		r -= e[2]
		if r <= 0 then
			return e[1]
		end
	end
	return list[#list][1]
end

local function pickJunk(water: string): string
	if water == "ocean" and rng:NextNumber() < 0.4 then
		return "Seaweed"
	elseif (water == "pond" or water == "river") and rng:NextNumber() < 0.35 then
		return "GreenAlgae"
	end
	return Fish.Trash[rng:NextInteger(1, 4)] -- the four true junk items
end

------------------------------------------------------------------ casting

local function cancel(player: Player, reason: string?)
	if casts[player] then
		casts[player] = nil
		event(player, "cancel", reason)
	end
end

local function scheduleBite(player: Player, cast: Cast)
	local wait = rng:NextNumber(C.BiteWait[1], C.BiteWait[2])
	if cast.bait and cast.bait.bait then
		wait *= cast.bait.bait.bite
	end
	if cast.tackle and cast.tackle.tackle and cast.tackle.tackle.kind == "bite" then
		wait *= C.TackleBite
	end
	local token = cast.token
	task.delay(wait, function()
		local c = casts[player]
		if not c or c.token ~= token or c.state ~= "waiting" then
			return
		end
		-- What bites, decided now so the hour and weather are current.
		if rng:NextNumber() < Fish.TrashChance then
			c.junk = pickJunk(c.water)
		else
			c.fish = pickWeighted(FishingService.candidates(c.water, c.depth, c.bait, c.tackle))
			if not c.fish then
				c.junk = pickJunk(c.water)
			end
		end
		c.state = "bite"
		c.biteAt = os.clock()
		local f = Fish.get(c.fish)
		c.treasure = f ~= nil and not f.legendary and rng:NextNumber() < Fish.TreasureChance + math.max(0, WorldState.luck)
		event(player, "bite", if f
			then {
				difficulty = f.difficulty,
				behavior = f.behavior,
				treasure = c.treasure,
				legendary = f.legendary == true,
				tier = c.tier,
				tackle = c.tackle and c.tackle.tackle and c.tackle.tackle.kind or nil,
			}
			else { junk = true })
		task.delay(C.BiteWindow + 0.6, function()
			local now = casts[player]
			if now and now.token == token and now.state == "bite" then
				casts[player] = nil
				event(player, "missed")
			end
		end)
	end)
end

local function onCast(player: Player, tx: any, ty: any)
	if type(tx) ~= "number" or type(ty) ~= "number" or tx % 1 ~= 0 or ty % 1 ~= 0 then
		return
	end
	local rod = heldRod(player)
	local st = PlayerService.get(player)
	local map = st and MapLoader.get(st.map)
	if not rod or not st or not map then
		return
	end
	if casts[player] then
		cancel(player)
	end
	local tier = (rod.tool :: any).tier
	local range = C.CastRange[tier] or C.CastRange[1]
	if ObjectService.playerDistance(player, st.map, tx, ty) > range + 1 then
		return
	end
	local water = TileMap.waterKind(map, tx, ty)
	if not water then
		event(player, "cancel", "land")
		return
	end
	if PlayerStats.isExhausted(player) then
		notify(player, "You're too tired to fish.")
		event(player, "cancel", "tired")
		return
	end
	PlayerStats.spendEnergy(player, C.CastEnergy)
	-- Bait (Fiberglass and Starfall) and tackle (Starfall) come from the backpack.
	local bait, tackle = nil, nil
	if tier >= 2 then
		bait = firstItem(player, function(it)
			return it.bait ~= nil
		end)
		if bait then
			InventoryService.take(player, bait.id, 1)
		end
	end
	if tier >= 5 then
		tackle = firstItem(player, function(it)
			return it.tackle ~= nil
		end)
	end
	nextToken += 1
	local cast: Cast = {
		token = nextToken,
		state = "waiting",
		mapId = st.map,
		tx = tx,
		ty = ty,
		water = water,
		depth = TileMap.waterDepth(map, tx, ty),
		tier = tier,
		bait = bait,
		tackle = tackle,
		fish = nil,
		junk = nil,
		treasure = false,
		biteAt = 0,
		hookAt = 0,
	}
	casts[player] = cast
	event(player, "cast", tx, ty, {
		bait = bait and bait.name or nil,
		tackle = tackle and tackle.name or nil,
		baitLeft = bait and InventoryService.count(player, bait.id) or nil,
	})
	scheduleBite(player, cast)
end

------------------------------------------------------------------ catching

local function wearTackle(player: Player, tackle: Items.Item?)
	if not tackle or not tackle.tackle then
		return
	end
	local l = logFor(player)
	l.wear[tackle.id] = (l.wear[tackle.id] or 0) + 1
	if l.wear[tackle.id] >= tackle.tackle.uses then
		l.wear[tackle.id] = 0
		if InventoryService.take(player, tackle.id, 1) then
			notify(player, `Your {tackle.name} wore out.`)
		end
	end
end

local function treasureLoot(): { { any } }
	local out = {}
	for _, t in Fish.Treasure do
		if #out < 3 and rng:NextNumber() < t.chance + math.max(0, WorldState.luck) then
			local n = if t.count then rng:NextInteger(t.count[1], t.count[2]) else 1
			table.insert(out, { t.item, n })
		end
	end
	if #out == 0 then
		table.insert(out, { "Bait", rng:NextInteger(5, 10) })
	end
	return out
end

-- Fish quality: deeper water and a perfect fight make better fish.
local function fishQuality(depth: number, perfect: boolean): number
	local q = 0
	local r = rng:NextNumber()
	if depth >= 3 and r < 0.25 or depth >= 2 and r < 0.12 then
		q = 1
	end
	if perfect then
		q += 1
	end
	if q >= 2 and rng:NextNumber() < 0.15 + math.max(0, WorldState.luck) * 2 then
		q = 3 -- iridescent, rarely
	end
	return math.min(q, 3)
end

local function give(player: Player, id: string, n: number, q: number?)
	if InventoryService.room(player, id, q or 0) < n then
		notify(player, "Your backpack is full, so it slipped back into the water.")
		return false
	end
	InventoryService.give(player, id, n, q or 0)
	return true
end

-- Walking off the map drops the line.
local function stillThere(player: Player, c: Cast): boolean
	local st = PlayerService.get(player)
	if st and st.map == c.mapId then
		return true
	end
	casts[player] = nil
	return false
end

local function onHook(player: Player)
	local c = casts[player]
	if not c or c.state ~= "bite" or not stillThere(player, c) then
		return
	end
	if os.clock() - c.biteAt > C.BiteWindow + 0.6 then
		casts[player] = nil
		event(player, "missed")
		return
	end
	if c.junk then
		casts[player] = nil
		give(player, c.junk, 1)
		event(player, "caught", { id = c.junk, junk = true })
		return
	end
	c.state = "reeling"
	c.hookAt = os.clock()
end

local function onResult(player: Player, caught: any, perfect: any, treasure: any)
	local c = casts[player]
	if not c or c.state ~= "reeling" or not stillThere(player, c) then
		return
	end
	casts[player] = nil
	local f = Fish.get(c.fish) :: Fish.Fish
	local fought = os.clock() - c.hookAt
	local minTime = 1.2 + f.difficulty / 55
	if caught ~= true or fought < minTime then
		event(player, "escaped")
		return
	end
	local q = fishQuality(c.depth, perfect == true)
	local span = f.size[2] - f.size[1]
	local size = math.floor(f.size[1] + span * math.clamp(rng:NextNumber() * 0.8 + c.depth * 0.06, 0, 1) + 0.5)
	local count = if c.bait and c.bait.bait and c.bait.bait.double and rng:NextNumber() < c.bait.bait.double and not f.legendary then 2 else 1
	if not give(player, f.id, count, q) then
		event(player, "escaped")
		return
	end
	local l = logFor(player)
	local rec = l.caught[f.id]
	local new = rec == nil
	local record = rec ~= nil and size > rec.max
	l.caught[f.id] = { n = (rec and rec.n or 0) + count, max = math.max(rec and rec.max or 0, size) }
	if f.legendary then
		legendsCaught[f.id] = true
	end
	wearTackle(player, c.tackle)
	local loot = nil
	if c.treasure and treasure == true then
		loot = treasureLoot()
		for _, l2 in loot do
			give(player, l2[1], l2[2])
		end
	end
	event(player, "caught", { id = f.id, size = size, quality = q, count = count, new = new, record = record, legendary = f.legendary == true, perfect = perfect == true, treasure = loot })
end

local function onAction(player: Player, action: any, a: any, b: any, c: any)
	if action == "cast" then
		onCast(player, a, b)
	elseif action == "hook" then
		onHook(player)
	elseif action == "result" then
		onResult(player, a, b, c)
	elseif action == "cancel" then
		casts[player] = nil
	end
end

------------------------------------------------------------------ crab pots

local POT, FULL = "CrabPot", "CrabPotFull"

local function isPot(obj: string?): boolean
	return obj == POT or obj == FULL
end

local function besideBank(map: TileMap.Map, x: number, y: number): boolean
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		if TileMap.inBounds(map, x + d[1], y + d[2]) and not TileMap.waterKind(map, x + d[1], y + d[2]) then
			return true
		end
	end
	return false
end

local function onUse(player: Player, index: number, item: Items.Item, map: TileMap.Map, mapId: string, x: number, y: number): boolean
	if item.crabPot then
		if not TileMap.waterKind(map, x, y) or not besideBank(map, x, y) then
			notify(player, "Crab pots go in the water, right next to the bank.")
			return true
		end
		if ObjectService.get(mapId, x, y) or TileMap.get(map, "objects", x, y) ~= 0 then
			notify(player, "Something is already there.")
			return true
		end
		if InventoryService.consumeSlot(player, index, 1) then
			ObjectService.place(mapId, x, y, POT, { bait = false })
			notify(player, "Now bait it: use any bait on the pot.")
		end
		return true
	end
	if item.bait then
		local obj = ObjectService.get(mapId, x, y)
		if obj and isPot(obj.kind) then
			if obj.data.bait or obj.data.catch then
				notify(player, if obj.data.catch then "Empty it first." else "It's already baited.")
			elseif InventoryService.consumeSlot(player, index, 1) then
				obj.data.bait = true
				notify(player, "Baited. Check back tomorrow morning.")
			end
			return true
		end
	end
	return false
end

local function onHarvest(player: Player, mapId: string, x: number, y: number): boolean
	local obj = ObjectService.get(mapId, x, y)
	if not obj or not isPot(obj.kind) then
		return false
	end
	local catch = obj.data.catch
	if not catch then
		notify(player, if obj.data.bait then "Nothing yet. Check it tomorrow morning." else "It's empty. Use bait on it to set it.")
		return true
	end
	if give(player, catch, 1, if Items.get(catch) and (Items.get(catch) :: Items.Item).quality then 0 else nil) then
		obj.data.catch = nil
		ObjectService.setKind(mapId, x, y, POT)
		local f = logFor(player)
		local rec = f.caught[catch]
		f.caught[catch] = { n = (rec and rec.n or 0) + 1, max = rec and rec.max or 0 }
	end
	return true
end

local function onSwing(player: Player, _kind: string, _tier: number, _map: TileMap.Map, mapId: string, x: number, y: number, obj: string?): boolean?
	if not isPot(obj) then
		return nil
	end
	local pot = ObjectService.get(mapId, x, y)
	if not pot then
		return nil
	end
	if InventoryService.room(player, "CrabPot") < 1 then
		notify(player, "Your backpack is full.")
		return true
	end
	if pot.data.catch then
		give(player, pot.data.catch, 1)
	end
	ObjectService.remove(mapId, x, y)
	InventoryService.give(player, "CrabPot", 1)
	return true
end

local function fillPots()
	for mapId, objs in ObjectService.export() do
		local map = MapLoader.get(mapId)
		for k, obj in objs do
			if obj.kind == POT and obj.data and obj.data.bait and not obj.data.catch and map then
				local x, y = string.match(k, "(-?%d+),(-?%d+)")
				local water = TileMap.waterKind(map, tonumber(x) :: number, tonumber(y) :: number)
				local pool = if water == "ocean" then Fish.CrabPot.ocean else Fish.CrabPot.fresh
				local id = pickWeighted(pool)
				if id == "trash" then
					id = pickJunk(water or "pond")
				end
				obj.data.catch = id
				obj.data.bait = false
				ObjectService.setKind(mapId, tonumber(x) :: number, tonumber(y) :: number, FULL)
			end
		end
	end
end

------------------------------------------------------------------ save + debug

function FishingService.export(player: Player): Log?
	return logs[player]
end

function FishingService.import(player: Player, data: any)
	if type(data) == "table" then
		logs[player] = { caught = if type(data.caught) == "table" then data.caught else {}, wear = if type(data.wear) == "table" then data.wear else {} }
	else
		logs[player] = nil
	end
end

function FishingService.exportWorld(): { [string]: boolean }
	return legendsCaught
end

function FishingService.importWorld(data: any)
	legendsCaught = if type(data) == "table" then data else {}
end

local function registerDebug()
	-- fish <id>: the next bite is this fish (if it can live in that water).
	DebugService.register("fishnow", function(player)
		local c = casts[player]
		if c and c.state == "waiting" then
			c.token += 0 -- keep the token; just bite now
			local token = c.token
			task.defer(function()
				local now = casts[player]
				if now and now.token == token and now.state == "waiting" then
					now.fish = pickWeighted(FishingService.candidates(now.water, now.depth, now.bait, now.tackle))
					now.junk = if now.fish then nil else pickJunk(now.water)
					now.state = "bite"
					now.biteAt = os.clock()
					local f = Fish.get(now.fish)
					now.treasure = f ~= nil and not f.legendary
					event(player, "bite", if f then { difficulty = f.difficulty, behavior = f.behavior, treasure = now.treasure, legendary = f.legendary == true, tier = now.tier } else { junk = true })
				end
			end)
		end
	end)
	DebugService.register("fillpots", function()
		fillPots()
	end)
	DebugService.register("fishlog", function(player)
		local n = 0
		for _ in logFor(player).caught do
			n += 1
		end
		notify(player, `Caught {n} kinds of fish.`)
	end)
end

function FishingService.start()
	Remotes.get("FishAction").OnServerEvent:Connect(onAction)
	table.insert(FarmService.useHooks, onUse)
	table.insert(FarmService.harvestHooks, onHarvest)
	table.insert(FarmService.swingHooks, onSwing)
	WorldState.onOvernight("CrabPots", function()
		fillPots()
	end)
	Players.PlayerRemoving:Connect(function(p)
		casts[p] = nil
		logs[p] = nil
	end)
	registerDebug()
end

return FishingService

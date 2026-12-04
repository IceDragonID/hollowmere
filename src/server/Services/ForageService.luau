--!strict
-- Foraging (Phase 7). Each morning seasonal forage appears on the outdoor
-- maps (more after rain) and now and then an artifact spot starts wiggling.
-- Forage is picked up by hand; artifact spots are dug with the hoe. During
-- the berry weeks the bushes fruit and can be picked once a day.
--
-- Everything lives in the map tiles (FarmTiles), so it is saved with them:
-- "Forage_<item>", "ArtifactSpot" and "Bush_<berry>" objects tiles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Tiles = require(ReplicatedStorage.Tiles)
local Forage = require(ReplicatedStorage.Forage)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local WorldState = require(script.Parent.WorldState)
local InventoryService = require(script.Parent.InventoryService)
local ObjectService = require(script.Parent.ObjectService)
local DebugService = require(script.Parent.DebugService)
local FarmTiles = require(script.Parent.FarmTiles)
local FarmService = require(script.Parent.FarmService)

local ForageService = {}

local rng = Random.new()
local picked: { [string]: boolean } = {} -- "map:x,y" berry bushes picked today

local function notify(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

local function ruleFor(mapId: string): Forage.MapRule?
	if mapId == "Farm" and ReplicatedStorage:GetAttribute("FarmLayout") == "Woodland" then
		return Forage.WoodlandFarm
	end
	return Forage.Maps[mapId]
end

local function objName(map: TileMap.Map, x: number, y: number): string?
	local def = Tiles.def("Objects", TileMap.get(map, "objects", x, y))
	return def and def.name
end

-- Every tile on a map whose object passes `test`.
local function scan(map: TileMap.Map, test: (string) -> boolean): { { number } }
	local out = {}
	for y = 0, map.height - 1 do
		for x = 0, map.width - 1 do
			local n = objName(map, x, y)
			if n and test(n) then
				table.insert(out, { x, y })
			end
		end
	end
	return out
end

------------------------------------------------------------------ spawning

local STONE_ID = Tiles.id("Decor", "SteppingStone")

-- A free tile for something to appear on: right ground, nothing on it, not
-- in a doorway, a warp, a planted field or a building's footprint.
local function freeTile(map: TileMap.Map, mapId: string, grounds: { string }): (number?, number?)
	for _ = 1, 80 do
		local x, y = rng:NextInteger(1, map.width - 2), rng:NextInteger(1, map.height - 2)
		local g = Tiles.def("Ground", TileMap.get(map, "ground", x, y))
		if g and table.find(grounds, g.name) and TileMap.get(map, "objects", x, y) == 0
			and not TileMap.isSolid(map, x, y) and TileMap.get(map, "decor", x, y) ~= STONE_ID
			and not TileMap.warpAt(map, x, y) and not TileMap.interactableAt(map, x, y)
			and not TileMap.interactableAt(map, x, y + 1) -- keep doors clear
			and not FarmService.get(mapId, x, y) and not ObjectService.get(mapId, x, y) then
			return x, y
		end
	end
	return nil, nil
end

local function spawnFor(mapId: string, rule: Forage.MapRule, season: number, raining: boolean)
	local map = MapLoader.get(mapId)
	if not map then
		return
	end
	local have = #scan(map, function(n)
		return Forage.itemOfTile(n) ~= nil
	end)
	local n = rng:NextInteger(rule.daily[1], rule.daily[2]) + (if raining and not rule.beach then Forage.RainBonus else 0)
	n = math.min(n, rule.cap - have)
	for _ = 1, n do
		local item
		if rule.beach then
			item = Forage.pick(rng, Forage.Shore, function(e)
				return not e.seasons or table.find(e.seasons, season) ~= nil
			end)
		else
			item = Forage.pick(rng, Forage.Pools[season], function(e)
				return not e.forest or rule.forest == true
			end)
		end
		local x, y = freeTile(map, mapId, rule.grounds)
		if item and x and y then
			FarmTiles.set(mapId, x, y, "objects", Forage.tileName(item))
		end
	end
	local spots = #scan(map, function(nm)
		return nm == "ArtifactSpot"
	end)
	if spots < rule.spots and rng:NextNumber() < Forage.SpotChance then
		local x, y = freeTile(map, mapId, rule.grounds)
		if x and y then
			FarmTiles.set(mapId, x, y, "objects", "ArtifactSpot")
		end
	end
end

-- Season turned: last season's forage wilts away (shells stay).
local function clearOutOfSeason(season: number)
	for mapId, rule in Forage.Maps do
		local map = MapLoader.get(mapId)
		if map and not rule.beach then
			local inSeason = {}
			for _, e in Forage.Pools[season] do
				inSeason[e.item] = true
			end
			for _, p in scan(map, function(n)
				local item = Forage.itemOfTile(n)
				return item ~= nil and not inSeason[item]
			end) do
				FarmTiles.set(mapId, p[1], p[2], "objects", nil)
			end
		end
	end
end

-- Berry weeks: every bush on the outdoor maps fruits; afterwards they're
-- plain bushes again. Picked bushes stay bare until tomorrow.
local function updateBushes(date: { day: number, season: number })
	local week = Forage.berryWeek(date)
	for mapId in Forage.Maps do
		local map = MapLoader.get(mapId)
		if map then
			for _, p in scan(map, function(n)
				return n == "Bush" or string.sub(n, 1, 5) == "Bush_"
			end) do
				local want = if week then week.tile else "Bush"
				if objName(map, p[1], p[2]) ~= want then
					FarmTiles.set(mapId, p[1], p[2], "objects", want)
				end
			end
		end
	end
	table.clear(picked)
end

function ForageService.morning(date: any)
	local raining = WorldState.isRaining()
	for mapId in Forage.Maps do
		local rule = ruleFor(mapId)
		if rule then
			spawnFor(mapId, rule, date.season, raining)
		end
	end
	updateBushes(date)
end

------------------------------------------------------------------ picking up

-- Forage quality: better with the foraging skill (Phase 10).
local FORAGING_LEVEL = 0
local function forageQuality(item: Items.Item): number
	if not item.quality then
		return 0
	end
	local r = rng:NextNumber()
	local gold = 0.02 + FORAGING_LEVEL * 0.02
	if r < gold then
		return 2
	elseif r < gold + 0.1 + FORAGING_LEVEL * 0.03 then
		return 1
	end
	return 0
end

local function pickUp(player: Player, mapId: string, x: number, y: number): boolean
	local map = MapLoader.get(mapId)
	if not map then
		return false
	end
	local name = objName(map, x, y)
	local itemId = Forage.itemOfTile(name)
	if itemId then
		local item = Items.get(itemId) :: Items.Item
		local q = forageQuality(item)
		if InventoryService.room(player, itemId, q) < 1 then
			notify(player, "Your backpack is full.")
			return true
		end
		FarmTiles.set(mapId, x, y, "objects", nil)
		InventoryService.give(player, itemId, 1, q)
		return true
	end
	if name and string.sub(name, 1, 5) == "Bush_" then
		local week
		for _, b in Forage.Berries do
			if b.tile == name then
				week = b
			end
		end
		local k = `{mapId}:{x},{y}`
		if not week or picked[k] then
			return false
		end
		local berry = Items.get(week.item) :: Items.Item
		if InventoryService.room(player, week.item, 0) < 2 then
			notify(player, "Your backpack is full.")
			return true
		end
		picked[k] = true
		FarmTiles.set(mapId, x, y, "objects", "Bush")
		for _ = 1, rng:NextInteger(1, 2) do
			InventoryService.give(player, week.item, 1, forageQuality(berry))
		end
		return true
	end
	return false
end

------------------------------------------------------------------ digging

local function digLoot(mapId: string, season: number): { { any } }
	for _, d in Forage.Dig do
		if (not d.seasons or table.find(d.seasons, season)) and rng:NextNumber() < d.chance then
			local id = d.item
			if id == "artifact" then
				local list = Forage.Artifacts[mapId] or Forage.Artifacts.default
				id = list[rng:NextInteger(1, #list)]
			end
			local n = if d.count then rng:NextInteger(d.count[1], d.count[2]) else 1
			local out = { { id, n } }
			if id ~= "Clay" and rng:NextNumber() < 0.5 then
				table.insert(out, { "Clay", 1 })
			end
			return out
		end
	end
	return { { "Clay", 1 } }
end

local function dig(player: Player, mapId: string, x: number, y: number): boolean
	FarmTiles.set(mapId, x, y, "objects", nil)
	for _, l in digLoot(mapId, WorldState.date.season) do
		InventoryService.give(player, l[1], l[2])
		local item = Items.get(l[1])
		if item and item.category == "Artifact" then
			notify(player, `You dug up something old: {item.name}!`)
		end
	end
	return true
end

local function onSwing(player: Player, kind: string, _tier: number, _map: TileMap.Map, mapId: string, x: number, y: number, obj: string?): boolean?
	if obj == "ArtifactSpot" then
		if kind == "Hoe" then
			return dig(player, mapId, x, y)
		end
		return false
	end
	if Forage.itemOfTile(obj) then
		return false -- tools pass over forage; pick it up by hand
	end
	return nil
end

------------------------------------------------------------------ debug

local function registerDebug()
	-- Spawn a morning's worth of forage (and a spot) everywhere right now.
	DebugService.register("forage", function(player)
		for mapId in Forage.Maps do
			local rule = ruleFor(mapId)
			if rule then
				local boosted = table.clone(rule)
				boosted.daily = { rule.cap, rule.cap }
				boosted.spots = rule.spots
				spawnFor(mapId, boosted, WorldState.date.season, false)
				local map = MapLoader.get(mapId)
				local x, y = if map then freeTile(map, mapId, rule.grounds) else nil, nil
				if x and y then
					FarmTiles.set(mapId, x, y, "objects", "ArtifactSpot")
				end
			end
		end
		notify(player, "Forage and artifact spots spawned.")
	end)
	-- Put an artifact spot right in front of the player.
	DebugService.register("spot", function(player, x: any, y: any)
		local PlayerService = require(script.Parent.PlayerService)
		local st = PlayerService.get(player)
		if st and type(x) == "number" and type(y) == "number" then
			FarmTiles.set(st.map, x, y, "objects", "ArtifactSpot")
		end
	end)
	DebugService.register("berries", function()
		local week = Forage.Berries[1]
		updateBushes({ day = week.from, season = week.season })
	end)
end

function ForageService.start()
	table.insert(FarmService.swingHooks, onSwing)
	table.insert(FarmService.harvestHooks, pickUp)
	WorldState.onOvernight("Forage", function(ctx)
		if ctx.from.season ~= ctx.to.season then
			clearOutOfSeason(ctx.to.season)
		end
	end)
	WorldState.DayStarted:Connect(ForageService.morning)
	registerDebug()
end

return ForageService

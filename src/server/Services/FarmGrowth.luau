--!strict
-- What happens to the farm overnight and each morning (Phase 4):
--   night:   watered crops grow a day; soil dries (mulch may keep it wet);
--            out-of-season crops wither when the season turns; bare soil can
--            go back to grass; crows eat unguarded crops; full 3x3 patches of
--            melon, pumpkin or cauliflower can merge into a giant crop.
--   morning: rain waters outdoor soil; sprinklers water their area.
--   storms:  lightning can strike a crop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Crops = require(ReplicatedStorage.Crops)
local MapLoader = require(ReplicatedStorage.Util.MapLoader)
local WorldState = require(script.Parent.WorldState)
local ObjectService = require(script.Parent.ObjectService)
local InventoryService = require(script.Parent.InventoryService)
local DebugService = require(script.Parent.DebugService)
local FarmTiles = require(script.Parent.FarmTiles)
local FarmService = require(script.Parent.FarmService)

local F = Config.Farming

local FarmGrowth = {}

local morningNews: { string } = {}

local function parse(k: string): (number, number)
	local x, y = string.match(k, "(-?%d+),(-?%d+)")
	return tonumber(x) :: number, tonumber(y) :: number
end

------------------------------------------------------------------ growth

local function growNight(from: { season: number }, to: { season: number })
	local seasonTurned = from.season ~= to.season
	for mapId, tiles in FarmService.soil do
		local map = MapLoader.get(mapId)
		local outdoor = map == nil or map.outdoor
		for k, soil in tiles do
			local cs = soil.crop
			if cs and not cs.dead then
				local c = Crops.get(cs.id)
				if c and outdoor and seasonTurned and not Crops.inSeason(c, to.season) then
					cs.dead = true
				elseif soil.wet then
					cs.age += 1
				end
			end
			-- Soil dries overnight unless mulch holds the water in.
			local f = soil.fert and F.Fertilizers[soil.fert]
			soil.wet = soil.wet and f ~= nil and f.keepWet ~= nil and math.random() < f.keepWet
			-- Bare soil slowly goes back to grass.
			if not soil.crop and not soil.fert then
				local chance = if to.season == 4 then 0.5 else F.GrassReturnChance
				if math.random() < chance then
					local x, y = parse(k)
					FarmService.untill(mapId, x, y)
					continue
				end
			end
			local x, y = parse(k)
			FarmService.refresh(mapId, x, y)
		end
	end
end

------------------------------------------------------------------ crows

local function guarded(mapId: string, x: number, y: number): boolean
	local r = F.ScarecrowRadius
	for k, obj in ObjectService.on(mapId) do
		if F.Scarecrows[obj.kind] then
			local sx, sy = parse(k)
			if (sx - x) ^ 2 + (sy - y) ^ 2 <= r * r then
				return true
			end
		end
	end
	return false
end

local function crows()
	for mapId, tiles in FarmService.soil do
		local map = MapLoader.get(mapId)
		if map and map.outdoor then
			local targets = {}
			local total = 0
			for k, soil in tiles do
				if soil.crop and not soil.crop.dead then
					total += 1
					local x, y = parse(k)
					if not guarded(mapId, x, y) then
						table.insert(targets, { x, y, soil })
					end
				end
			end
			if total >= F.CrowMinCrops and #targets > 0 and math.random() < F.CrowChance then
				local eaten = math.min(#targets, math.random(F.CrowEats[1], F.CrowEats[2]))
				for _ = 1, eaten do
					local t = table.remove(targets, math.random(1, #targets)) :: { any }
					t[3].crop = nil
					FarmService.refresh(mapId, t[1], t[2])
				end
				table.insert(morningNews, if eaten == 1 then "A crow ate one of your crops last night. A scarecrow keeps them away."
					else `Crows ate {eaten} of your crops last night. A scarecrow keeps them away.`)
			end
		end
	end
end

------------------------------------------------------------------ giant crops

local function makeGiant(mapId: string, id: string, x: number, y: number)
	for dy = 0, 2 do
		for dx = 0, 2 do
			local soil = FarmService.get(mapId, x + dx, y + dy) :: FarmService.Soil
			soil.crop = nil
			FarmService.refresh(mapId, x + dx, y + dy)
		end
	end
	local k = `{x},{y}`
	FarmService.giants[mapId] = FarmService.giants[mapId] or {}
	FarmService.giants[mapId][k] = { id = id, x = x, y = y, hits = 0 }
	FarmTiles.setFeature(mapId, "giant:" .. k, {
		sprite = "Giant_" .. id,
		x = x,
		y = y,
		w = 3,
		h = 3,
		layer = "Objects",
		solid = { x = x, y = y, w = 3, h = 3 },
	})
end

local function giants()
	for mapId, _ in FarmService.soil do
		local used: { [string]: boolean } = {}
		for k, soil in FarmService.soil[mapId] do
			local cs = soil.crop
			local c = cs and Crops.get(cs.id)
			if c and c.giant and not cs.dead and not used[k] and math.random() < F.GiantChance then
				local x, y = parse(k)
				local ok = true
				for dy = 0, 2 do
					for dx = 0, 2 do
						local s = FarmService.get(mapId, x + dx, y + dy)
						local key2 = `{x + dx},{y + dy}`
						if used[key2] or not s or not s.crop or s.crop.id ~= c.id or s.crop.dead
							or FarmService.stageOf(s) < Crops.ReadyStage then
							ok = false
						end
					end
				end
				if ok then
					for dy = 0, 2 do
						for dx = 0, 2 do
							used[`{x + dx},{y + dy}`] = true
						end
					end
					makeGiant(mapId, c.id, x, y)
				end
			end
		end
	end
end

-- Axe on a giant crop: a few hits, then a big pile of produce.
FarmService.hitGiant = function(player: Player, mapId: string, x: number, y: number): boolean
	local list = FarmService.giants[mapId]
	if not list then
		return false
	end
	for k, g in list do
		if x >= g.x and x < g.x + 3 and y >= g.y and y < g.y + 3 then
			g.hits += 1
			if g.hits >= F.GiantHits then
				list[k] = nil
				FarmTiles.setFeature(mapId, "giant:" .. k, nil)
				InventoryService.give(player, g.id, math.random(F.GiantDrops[1], F.GiantDrops[2]))
			end
			return true
		end
	end
	return false
end

------------------------------------------------------------------ morning

local function sprinklerTiles(kind: string, x: number, y: number): { { number } }
	local reach = F.Sprinklers[kind]
	local out = {}
	if reach == "plus" then
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			table.insert(out, { x + d[1], y + d[2] })
		end
	elseif type(reach) == "number" then
		for dy = -reach, reach do
			for dx = -reach, reach do
				if dx ~= 0 or dy ~= 0 then
					table.insert(out, { x + dx, y + dy })
				end
			end
		end
	end
	return out
end

local function morning()
	local raining = WorldState.isRaining()
	for mapId, tiles in FarmService.soil do
		local map = MapLoader.get(mapId)
		if raining and map and map.outdoor then
			for k, soil in tiles do
				if not soil.wet then
					soil.wet = true
					local x, y = parse(k)
					FarmService.refresh(mapId, x, y)
				end
			end
		end
		for k, obj in ObjectService.on(mapId) do
			if F.Sprinklers[obj.kind] then
				local sx, sy = parse(k)
				for _, p in sprinklerTiles(obj.kind, sx, sy) do
					local soil = FarmService.get(mapId, p[1], p[2])
					if soil and not soil.wet then
						soil.wet = true
						FarmService.refresh(mapId, p[1], p[2])
					end
				end
			end
		end
	end
	if #morningNews > 0 then
		local news = morningNews
		morningNews = {}
		task.delay(3, function()
			for _, text in news do
				Remotes.get("Notify"):FireAllClients(text)
			end
		end)
	end
end

------------------------------------------------------------------ lightning

local function strike(mapId: string)
	local tiles = FarmService.soil[mapId]
	if not tiles then
		return
	end
	local living = {}
	for k, soil in tiles do
		if soil.crop and not soil.crop.dead then
			table.insert(living, k)
		end
	end
	if #living > 0 and math.random() < 0.3 then
		local k = living[math.random(1, #living)]
		local x, y = parse(k)
		local soil = FarmService.get(mapId, x, y) :: FarmService.Soil
		;(soil.crop :: FarmService.CropState).dead = true
		FarmService.refresh(mapId, x, y)
	end
end

------------------------------------------------------------------ debug

local function registerDebug()
	-- grow [days]: grow every planted crop as if watered for that many nights.
	DebugService.register("grow", function(_, days: any)
		local n = if type(days) == "number" then math.clamp(math.floor(days), 1, 28) else 1
		for mapId, tiles in FarmService.soil do
			for k, soil in tiles do
				if soil.crop and not soil.crop.dead then
					soil.crop.age += n
					local x, y = parse(k)
					FarmService.refresh(mapId, x, y)
				end
			end
		end
	end)
	-- waterall: water every tilled tile.
	DebugService.register("waterall", function()
		for mapId, tiles in FarmService.soil do
			for k, soil in tiles do
				soil.wet = true
				local x, y = parse(k)
				FarmService.refresh(mapId, x, y)
			end
		end
	end)
end

function FarmGrowth.start()
	WorldState.onOvernight("Farming", function(ctx)
		growNight(ctx.from, ctx.to)
		crows()
		giants()
		FarmService.resetHits()
	end)
	WorldState.DayStarted:Connect(morning)
	WorldState.LightningStruck:Connect(function(mapId: string)
		strike(mapId)
	end)
	registerDebug()
end

return FarmGrowth

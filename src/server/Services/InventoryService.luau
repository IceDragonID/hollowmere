--!strict
-- Player inventories (backpack + equipment), the selected hotbar slot, and
-- every client inventory request. All actions arrive as
--   InventoryAction(action, ...)
-- and are validated here. Other services add actions with registerAction()
-- (ChestService: place/open/color/pickup) and extra containers with
-- registerContainer() (the open chest).
--
-- API for other services:
--   give(player, id, count, quality?) -> leftover     take(player, id, count) -> ok
--   count(player, id)     selected(player) -> stack?, index     consumeSlot(player, index, n)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local Remotes = require(ReplicatedStorage.Remotes)
local Items = require(ReplicatedStorage.Items)
local Inventory = require(ReplicatedStorage.Util.Inventory)
local Signal = require(ReplicatedStorage.Util.Signal)
local PlayerService = require(script.Parent.PlayerService)
local PlayerStats = require(script.Parent.PlayerStats)
local DebugService = require(script.Parent.DebugService)

local C = Config.Inventory

-- Equipment slot order (index -> accepted equip.slot).
local EQUIP_TYPES = { "Hat", "Shirt", "Pants", "Boots", "Ring", "Ring" }

type State = {
	slots: Inventory.Slots,
	equip: Inventory.Slots,
	capacity: number,
	selected: number,
	lastEat: number,
}

type Container = { slots: Inventory.Slots, limit: number, changed: () -> (), accepts: ((number, Inventory.Stack) -> boolean)? }

local InventoryService = {}

InventoryService.Changed = Signal.new() -- (player)

local states: { [Player]: State } = {}
local actions: { [string]: (Player, ...any) -> () } = {}
local providers: { [string]: (Player) -> Container? } = {}

function InventoryService.get(player: Player): State?
	return states[player]
end

function InventoryService.push(player: Player)
	local st = states[player]
	if not st then
		return
	end
	Remotes.get("InventoryUpdate"):FireClient(player, {
		slots = Inventory.snapshot(st.slots),
		equip = Inventory.snapshot(st.equip),
		capacity = st.capacity,
		selected = st.selected,
	})
	InventoryService.Changed:Fire(player)
end

function InventoryService.registerAction(name: string, fn: (Player, ...any) -> ())
	actions[name] = fn
end

-- Extra containers by key (e.g. "chest" = the chest this player has open).
function InventoryService.registerContainer(key: string, provider: (Player) -> Container?)
	providers[key] = provider
end

local function container(player: Player, key: any): Container?
	local st = states[player]
	if not st then
		return nil
	end
	if key == "inv" then
		return { slots = st.slots, limit = st.capacity, changed = function() end }
	elseif key == "equip" then
		return {
			slots = st.equip,
			limit = #EQUIP_TYPES,
			changed = function() end,
			accepts = function(i, stack)
				local item = Items.get(stack.id)
				return item ~= nil and item.equip ~= nil and item.equip.slot == EQUIP_TYPES[i]
			end,
		}
	end
	local p = type(key) == "string" and providers[key]
	return if p then p(player) else nil
end

local function validIndex(c: Container, i: any): boolean
	return type(i) == "number" and i % 1 == 0 and i >= 1 and i <= c.limit
end

------------------------------------------------------------------ public API

function InventoryService.give(player: Player, id: string, count: number, quality: number?, silent: boolean?): number
	local st = states[player]
	if not st or not Items.get(id) or count <= 0 then
		return count
	end
	local left = Inventory.add(st.slots, id, count, quality, st.capacity)
	local added = count - left
	if added > 0 then
		InventoryService.push(player)
		if not silent then
			Remotes.get("ItemGained"):FireClient(player, id, added, quality or 0)
		end
	end
	if left > 0 then
		Remotes.get("Notify"):FireClient(player, "Your backpack is full.")
	end
	return left
end

function InventoryService.room(player: Player, id: string, quality: number?): number
	local st = states[player]
	return if st then Inventory.room(st.slots, id, quality, st.capacity) else 0
end

function InventoryService.count(player: Player, id: string): number
	local st = states[player]
	return if st then Inventory.count(st.slots, id) else 0
end

function InventoryService.take(player: Player, id: string, count: number): boolean
	local st = states[player]
	if not st or Inventory.count(st.slots, id) < count then
		return false
	end
	Inventory.remove(st.slots, id, count)
	InventoryService.push(player)
	return true
end

function InventoryService.selected(player: Player): (Inventory.Stack?, number)
	local st = states[player]
	if not st then
		return nil, 0
	end
	return st.slots[st.selected] or nil, st.selected
end

function InventoryService.consumeSlot(player: Player, index: number, n: number): boolean
	local st = states[player]
	local s = st and st.slots[index]
	if not st or not s or s.count < n then
		return false
	end
	Inventory.take(st.slots, index, n)
	InventoryService.push(player)
	return true
end

------------------------------------------------------------------ actions

-- move(srcKey, srcIndex, dstKey, dstIndex, amount?)
actions.move = function(player, sk, si, dk, di, amount)
	local src, dst = container(player, sk), container(player, dk)
	if not src or not dst or not validIndex(src, si) or not validIndex(dst, di) then
		return
	end
	local a = src.slots[si]
	if not a then
		return
	end
	local n = if type(amount) == "number" then math.clamp(math.floor(amount), 1, a.count) else a.count
	-- Equipment rules: what lands in each container must be accepted there.
	if dst.accepts and not dst.accepts(di, a) then
		return
	end
	local b = dst.slots[di]
	if dst.accepts and n > 1 then
		n = 1
	end
	if b and not Inventory.sameKind(a, b) and src.accepts and not src.accepts(si, b) then
		return
	end
	if Inventory.move(src.slots, si, dst.slots, di, n) then
		src.changed()
		dst.changed()
		InventoryService.push(player)
	end
end

-- quick(srcKey, srcIndex): shift-click. Inventory <-> open chest; otherwise
-- hotbar row <-> backpack; equipment -> backpack.
actions.quick = function(player, sk, si)
	local st = states[player]
	local src = container(player, sk)
	if not st or not src or not validIndex(src, si) or not src.slots[si] then
		return
	end
	local stack = src.slots[si] :: Inventory.Stack
	local target: Container?
	local first, last = 1, 0
	local chest = container(player, "chest")
	if sk == "inv" and chest then
		target, first, last = chest, 1, chest.limit
	elseif sk == "inv" then
		target = container(player, "inv")
		if si <= C.HotbarSize then
			first, last = C.HotbarSize + 1, st.capacity
		else
			first, last = 1, C.HotbarSize
		end
	else
		target, first, last = container(player, "inv"), 1, st.capacity
	end
	if not target then
		return
	end
	-- Merge into matching stacks first, then the first empty slot.
	for pass = 1, 2 do
		for i = first, last do
			local d = target.slots[i]
			if stack.count > 0 and ((pass == 1 and d and Inventory.sameKind(d, stack)) or (pass == 2 and not d)) then
				if not (target.accepts and not target.accepts(i, stack)) then
					Inventory.move(src.slots, si, target.slots, i, stack.count)
					stack = src.slots[si] or { id = "", count = 0, quality = 0 }
				end
			end
		end
	end
	src.changed()
	target.changed()
	InventoryService.push(player)
end

-- trash(srcKey, srcIndex): deletes the stack (tools can't be trashed).
actions.trash = function(player, sk, si)
	local src = container(player, sk)
	if not src or not validIndex(src, si) then
		return
	end
	local s = src.slots[si]
	local item = s and Items.get(s.id)
	if not s or not item then
		return
	end
	if item.tool then
		Remotes.get("Notify"):FireClient(player, "You might need that!")
		return
	end
	src.slots[si] = false
	src.changed()
	InventoryService.push(player)
end

actions.select = function(player, index)
	local st = states[player]
	if st and type(index) == "number" and index % 1 == 0 and index >= 1 and index <= st.capacity then
		st.selected = index
	end
end

-- sort(key): stacks merge, then order by category and name. Inventory sorts
-- everything after the hotbar so tools stay where you put them.
actions.sort = function(player, key)
	local c = container(player, key)
	if not c or key == "equip" then
		return
	end
	local first = if key == "inv" then C.HotbarSize + 1 else 1
	local stacks = {}
	for i = first, c.limit do
		local s = c.slots[i]
		if s then
			table.insert(stacks, s)
			c.slots[i] = false
		end
	end
	local merged = Inventory.new(c.limit - first + 1)
	for _, s in stacks do
		Inventory.add(merged, s.id, s.count, s.quality)
	end
	local list = {}
	for _, s in merged do
		if s then
			table.insert(list, s)
		end
	end
	table.sort(list, function(a, b)
		local ia, ib = Items.get(a.id), Items.get(b.id)
		local ca, cb = ia and ia.category or "", ib and ib.category or ""
		if ca ~= cb then
			return ca < cb
		end
		if a.id ~= b.id then
			return a.id < b.id
		end
		return a.quality > b.quality
	end)
	for i, s in list do
		c.slots[first + i - 1] = s
	end
	c.changed()
	InventoryService.push(player)
end

-- eat(index): consume one edible item for energy and health.
actions.eat = function(player, index)
	local st = states[player]
	if not st or type(index) ~= "number" or os.clock() - st.lastEat < C.EatCooldown then
		return
	end
	local s = st.slots[index]
	local item = s and Items.get(s.id)
	if not s or not item or not item.edible then
		return
	end
	st.lastEat = os.clock()
	local energy, health = Items.edibleValues(item, s.quality)
	Inventory.take(st.slots, index, 1)
	PlayerStats.restoreEnergy(player, energy)
	local ps = PlayerStats.get(player)
	if ps then
		PlayerStats.setHealth(player, ps.health + health)
	end
	Remotes.get("Notify"):FireClient(player, `Ate {item.name}: +{energy} energy, +{health} health`)
	InventoryService.push(player)
end

------------------------------------------------------------------ saving (Phase 6)

function InventoryService.export(player: Player): { [string]: any }?
	local st = states[player]
	if not st then
		return nil
	end
	return { slots = st.slots, equip = st.equip, capacity = st.capacity, selected = st.selected }
end

function InventoryService.import(player: Player, data: { [string]: any })
	local st = states[player]
	if not st or type(data) ~= "table" then
		return
	end
	local function copy(src: any, size: number): Inventory.Slots
		local out = Inventory.new(size)
		for i = 1, size do
			local s = type(src) == "table" and src[i]
			if type(s) == "table" and Items.get(s.id) then
				out[i] = { id = s.id, count = s.count, quality = s.quality or 0 }
			end
		end
		return out
	end
	st.slots = copy(data.slots, C.MaxCapacity)
	st.equip = copy(data.equip, #EQUIP_TYPES)
	st.capacity = math.clamp(tonumber(data.capacity) or C.StartCapacity, 12, C.MaxCapacity)
	st.selected = math.clamp(tonumber(data.selected) or 1, 1, C.MaxCapacity)
	InventoryService.push(player)
end

------------------------------------------------------------------ lifecycle

local function onPlayerAdded(player: Player)
	local st: State = {
		slots = Inventory.new(C.MaxCapacity),
		equip = Inventory.new(#EQUIP_TYPES),
		capacity = C.StartCapacity,
		selected = 1,
		lastEat = 0,
	}
	for _, entry in C.Starter do
		Inventory.add(st.slots, entry[1], entry[2], 0, st.capacity)
	end
	for i, kind in EQUIP_TYPES do
		local id = C.StarterEquip[kind]
		if id and not st.equip[i] then
			st.equip[i] = { id = id, count = 1, quality = 0 }
		end
	end
	states[player] = st
end

local function registerDebug()
	DebugService.register("give", function(player, id: any, count: any, quality: any)
		if type(id) == "string" and Items.get(id) then
			InventoryService.give(player, id, if type(count) == "number" then math.clamp(count, 1, 999) else 1, if type(quality) == "number" then math.clamp(quality, 0, 3) else 0)
		else
			Remotes.get("Notify"):FireClient(player, `No item called {tostring(id)}`)
		end
	end)
	DebugService.register("clearInventory", function(player)
		local st = states[player]
		if st then
			for i = 1, #st.slots do
				local s = st.slots[i]
				local item = s and Items.get(s.id)
				if s and not (item and item.tool) then
					st.slots[i] = false
				end
			end
			InventoryService.push(player)
		end
	end)
	DebugService.register("capacity", function(player, n: any)
		local st = states[player]
		if st and type(n) == "number" then
			st.capacity = math.clamp(math.floor(n), 12, C.MaxCapacity)
			InventoryService.push(player)
		end
	end)
end

function InventoryService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		onPlayerAdded(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local old = states[p] -- kept a moment so the save can read it
		task.delay(10, function()
			if states[p] == old then
				states[p] = nil
			end
		end)
	end)
	PlayerService.Ready:Connect(InventoryService.push)
	Remotes.get("InventoryAction").OnServerEvent:Connect(function(player: Player, action: any, ...: any)
		local fn = type(action) == "string" and actions[action]
		if fn then
			local ok, err = pcall(fn, player, ...)
			if not ok then
				warn(`[InventoryService] {action} failed: {err}`)
			end
		end
	end)
	registerDebug()
end

return InventoryService

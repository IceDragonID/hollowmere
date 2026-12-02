--!strict
-- Pure slot-array helpers used by the server for player inventories and
-- chests. A container is an array of slots; an empty slot is `false` (not
-- nil) so arrays survive RemoteEvent serialization and saving.

local Items = require(script.Parent.Parent.Items)

export type Stack = { id: string, count: number, quality: number }
export type Slots = { Stack | false }

local Inventory = {}

function Inventory.new(size: number): Slots
	return table.create(size, false) :: Slots
end

local function maxStack(id: string): number
	local item = Items.get(id)
	return if item then item.stack else 1
end
Inventory.maxStack = maxStack

function Inventory.sameKind(a: Stack, b: Stack): boolean
	return a.id == b.id and a.quality == b.quality
end

-- Adds items, filling matching stacks first, then empty slots among the
-- first `capacity` slots. Returns how many could NOT be added.
function Inventory.add(slots: Slots, id: string, count: number, quality: number?, capacity: number?): number
	local q = quality or 0
	local cap = math.min(capacity or #slots, #slots)
	local max = maxStack(id)
	local left = count
	for i = 1, cap do
		local s = slots[i]
		if left <= 0 then
			break
		end
		if s and s.id == id and s.quality == q and s.count < max then
			local n = math.min(max - s.count, left)
			s.count += n
			left -= n
		end
	end
	for i = 1, cap do
		if left <= 0 then
			break
		end
		if not slots[i] then
			local n = math.min(max, left)
			slots[i] = { id = id, count = n, quality = q }
			left -= n
		end
	end
	return left
end

-- How many more of this item fit (for "inventory full" checks).
function Inventory.room(slots: Slots, id: string, quality: number?, capacity: number?): number
	local q = quality or 0
	local cap = math.min(capacity or #slots, #slots)
	local max = maxStack(id)
	local room = 0
	for i = 1, cap do
		local s = slots[i]
		if not s then
			room += max
		elseif s.id == id and s.quality == q then
			room += max - s.count
		end
	end
	return room
end

function Inventory.count(slots: Slots, id: string): number
	local n = 0
	for _, s in slots do
		if s and s.id == id then
			n += s.count
		end
	end
	return n
end

-- Removes up to `count` of an item (any quality, lowest quality first).
-- Returns how many were removed.
function Inventory.remove(slots: Slots, id: string, count: number): number
	local removed = 0
	for q = 0, 3 do
		for i, s in slots do
			if removed >= count then
				return removed
			end
			if s and s.id == id and s.quality == q then
				local n = math.min(s.count, count - removed)
				s.count -= n
				removed += n
				if s.count <= 0 then
					slots[i] = false
				end
			end
		end
	end
	return removed
end

-- Takes `amount` from one slot. Returns the taken stack (or nil).
function Inventory.take(slots: Slots, index: number, amount: number?): Stack?
	local s = slots[index]
	if not s then
		return nil
	end
	local n = math.clamp(amount or s.count, 1, s.count)
	s.count -= n
	if s.count <= 0 then
		slots[index] = false
	end
	return { id = s.id, count = n, quality = s.quality }
end

-- Moves `amount` from src[si] to dst[di]: merges into a matching stack (up to
-- the max), fills an empty slot, or swaps when moving a whole stack onto a
-- different item. Returns true if anything changed.
function Inventory.move(src: Slots, si: number, dst: Slots, di: number, amount: number?): boolean
	local a = src[si]
	if not a or (src == dst and si == di) then
		return false
	end
	local n = math.clamp(amount or a.count, 1, a.count)
	local b = dst[di]
	if not b then
		dst[di] = { id = a.id, count = n, quality = a.quality }
		a.count -= n
		if a.count <= 0 then
			src[si] = false
		end
		return true
	end
	if Inventory.sameKind(a, b) then
		local moved = math.min(n, maxStack(b.id) - b.count)
		if moved <= 0 then
			return false
		end
		b.count += moved
		a.count -= moved
		if a.count <= 0 then
			src[si] = false
		end
		return true
	end
	if n == a.count then
		src[si], dst[di] = b, a
		return true
	end
	return false
end

-- Copies slots for sending to clients.
function Inventory.snapshot(slots: Slots): Slots
	local out = table.create(#slots, false) :: Slots
	for i, s in slots do
		out[i] = if s then { id = s.id, count = s.count, quality = s.quality } else false
	end
	return out
end

return Inventory

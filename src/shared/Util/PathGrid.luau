--!strict
-- A* on the tile grid (4-directional). Used by tap-to-move now and by NPC
-- schedules in Phase 15. Returns a list of {x, y} tiles from start to goal
-- (excluding start), or nil if unreachable within `maxNodes`.

local TileMap = require(script.Parent.TileMap)

local PathGrid = {}

local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- Binary heap keyed by f-score.
local function push(heap: { { number } }, node: { number })
	table.insert(heap, node)
	local i = #heap
	while i > 1 do
		local p = i // 2
		if heap[p][1] <= heap[i][1] then
			break
		end
		heap[p], heap[i] = heap[i], heap[p]
		i = p
	end
end

local function pop(heap: { { number } }): { number }?
	local n = #heap
	if n == 0 then
		return nil
	end
	local top = heap[1]
	heap[1] = heap[n]
	heap[n] = nil
	n -= 1
	local i = 1
	while true do
		local l, r, s = i * 2, i * 2 + 1, i
		if l <= n and heap[l][1] < heap[s][1] then
			s = l
		end
		if r <= n and heap[r][1] < heap[s][1] then
			s = r
		end
		if s == i then
			break
		end
		heap[s], heap[i] = heap[i], heap[s]
		i = s
	end
	return top
end

function PathGrid.find(map: TileMap.Map, sx: number, sy: number, gx: number, gy: number, maxNodes: number?): { { number } }?
	if TileMap.isSolid(map, gx, gy) then
		return nil
	end
	local limit = maxNodes or 4000
	local w = map.width
	local startKey = sy * w + sx
	local goalKey = gy * w + gx
	local g: { [number]: number } = { [startKey] = 0 }
	local came: { [number]: number } = {}
	local heap = {}
	push(heap, { math.abs(gx - sx) + math.abs(gy - sy), startKey })
	local visited = 0
	while true do
		local node = pop(heap)
		if not node then
			return nil
		end
		local key = node[2]
		if key == goalKey then
			break
		end
		visited += 1
		if visited > limit then
			return nil
		end
		local x, y = key % w, key // w
		for _, d in DIRS do
			local nx, ny = x + d[1], y + d[2]
			if not TileMap.isSolid(map, nx, ny) then
				local nk = ny * w + nx
				local ng = g[key] + 1
				if g[nk] == nil or ng < g[nk] then
					g[nk] = ng
					came[nk] = key
					push(heap, { ng + math.abs(gx - nx) + math.abs(gy - ny), nk })
				end
			end
		end
	end
	local path = {}
	local k = goalKey
	while k ~= startKey do
		table.insert(path, 1, { k % w, k // w })
		k = came[k]
	end
	return path
end

return PathGrid

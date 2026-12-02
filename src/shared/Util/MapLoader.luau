--!strict
-- Loads maps from ReplicatedStorage.Maps by id. Each map module returns a
-- built map table; require() caches it, so every caller shares one copy
-- per side (client and server each have their own).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TileMap = require(script.Parent.TileMap)

local MapLoader = {}

function MapLoader.get(id: string): TileMap.Map?
	local mod = ReplicatedStorage:WaitForChild("Maps"):FindFirstChild(id)
	if not mod or not mod:IsA("ModuleScript") then
		return nil
	end
	return require(mod) :: any
end

-- Ids of every map module, sorted (used by the debug warp menu).
function MapLoader.list(): { string }
	local ids = {}
	for _, child in ReplicatedStorage:WaitForChild("Maps"):GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(ids, child.Name)
		end
	end
	table.sort(ids)
	return ids
end

return MapLoader

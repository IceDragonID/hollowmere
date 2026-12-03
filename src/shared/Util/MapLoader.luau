--!strict
-- Loads maps from ReplicatedStorage.Maps by id. Each map module returns a
-- built map table; require() caches it, so every caller shares one copy
-- per side (client and server each have their own).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TileMap = require(script.Parent.TileMap)

local MapLoader = {}

-- The farm has several layouts (Phase 6). The save's layout is published as
-- the ReplicatedStorage attribute "FarmLayout"; "Farm" resolves to it.
local function moduleName(id: string): string
	if id == "Farm" then
		local layout = ReplicatedStorage:GetAttribute("FarmLayout")
		if type(layout) == "string" and layout ~= "Meadow" then
			return "Farm_" .. layout
		end
	end
	return id
end

function MapLoader.get(id: string): TileMap.Map?
	local mod = ReplicatedStorage:WaitForChild("Maps"):FindFirstChild(moduleName(id))
	if not mod or not mod:IsA("ModuleScript") then
		return nil
	end
	return require(mod) :: any
end

-- Ids of every map module, sorted (used by the debug warp menu).
function MapLoader.list(): { string }
	local ids = {}
	for _, child in ReplicatedStorage:WaitForChild("Maps"):GetChildren() do
		if child:IsA("ModuleScript") and string.sub(child.Name, 1, 5) ~= "Farm_" then
			table.insert(ids, child.Name)
		end
	end
	table.sort(ids)
	return ids
end

return MapLoader

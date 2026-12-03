--!strict
-- The valley shuttle: fast travel between stops. The coach itself waits at
-- Briarwick Crossroads; every other stop has a post with a bell. Using any
-- stop offers a ride to all the others. New maps join the network by adding
-- a row here plus a "shuttle" interactable and a "Shuttle" spawn on the map.

export type Stop = { map: string, label: string }

local Shuttle = {}

Shuttle.STOPS = {
	{ map = "Crossroads", label = "Briarwick Crossroads" },
	{ map = "Farm", label = "Founder's Farm" },
	{ map = "Town", label = "Hollowmere Square" },
	{ map = "Beach", label = "Saltmarsh Beach" },
	{ map = "Forest", label = "Whisperwood Forest" },
} :: { Stop }

Shuttle.SPAWN = "Shuttle" -- spawn name on every stop's map
Shuttle.RANGE = 3 -- tiles from a shuttle interactable

function Shuttle.find(map: string): Stop?
	for _, s in Shuttle.STOPS do
		if s.map == map then
			return s
		end
	end
	return nil
end

return Shuttle

--!strict
-- Fishing gear and catches (Phase 8): bait, tackle, crab pots, what crab pots
-- bring up, and the junk that bites now and then. The fish themselves come
-- from Fish.luau (Items.luau makes one item per fish).
--
-- bait   = { bite = wait multiplier, rare = rare-fish bonus, double = chance of two }
-- tackle = { kind = what it does, uses = catches before it wears out }

local entries = {}

local function item(id: string, name: string, category: string, price: number, desc: string, extra: { [string]: any }?)
	local e = { id = id, name = name, category = category, price = price, description = desc }
	for k, v in extra or {} do
		e[k] = v
	end
	table.insert(entries, e)
end

-- BAIT: rods that take bait use the first bait in your backpack, one per cast.
item("Bait", "Worm Bait", "Bait", 1, "Fish bite sooner. The Fiberglass and Starfall rods use it from your backpack.", { bait = { bite = 0.55 }, stack = 999 })
item("WildBait", "Wild Bait", "Bait", 15, "Fish bite sooner, and now and then two bite at once.", { bait = { bite = 0.5, double = 0.15 }, stack = 999 })
item("GlimmerBait", "Glimmer Bait", "Bait", 25, "Glints in the water. Rare fish are more likely to bite.", { bait = { bite = 0.65, rare = 1.6 }, stack = 999 })

-- TACKLE: only the Starfall Rod holds tackle. Each lasts 20 catches.
item("Spinner", "Spinner", "Tackle", 250, "A flashing blade that makes fish bite sooner.", { tackle = { kind = "bite", uses = 20 }, stack = 1 })
item("TrapBobber", "Trap Bobber", "Tackle", 250, "Fish slip away more slowly when they leave the catch bar.", { tackle = { kind = "trap", uses = 20 }, stack = 1 })
item("CorkBobber", "Cork Bobber", "Tackle", 375, "A light float that makes the catch bar bigger.", { tackle = { kind = "cork", uses = 20 }, stack = 1 })
item("LeadBobber", "Lead Bobber", "Tackle", 100, "The catch bar stops dead at the bottom instead of bouncing.", { tackle = { kind = "lead", uses = 20 }, stack = 1 })
item("BarbedHook", "Barbed Hook", "Tackle", 500, "The catch bar drifts after the fish on its own.", { tackle = { kind = "barbed", uses = 20 }, stack = 1 })
item("CuriosityLure", "Curiosity Lure", "Tackle", 1250, "Rare fish can't resist it.", { tackle = { kind = "curious", uses = 20 }, stack = 1 })

-- CRAB POTS: set one in water by the bank, bait it, and check it each morning.
item("CrabPot", "Crab Pot", "Fishing", 750, "Place it in water next to the bank and bait it. Check it each morning. Hit it with a tool to pick it up.", { crabPot = true, stack = 99 })

-- Crab pot catches
item("Crab", "Crab", "Fish", 100, "Sidesteps everything, including dinner plans.", { quality = true, edible = { 25, 11 } })
item("Shrimp", "Shrimp", "Fish", 60, "Small, pink and very popular at the inn.", { quality = true, edible = { 20, 9 } })
item("Lobster", "Lobster", "Fish", 120, "Big claws, bigger price.", { quality = true, edible = { 30, 13 } })
item("Crayfish", "Crayfish", "Fish", 75, "A little freshwater lobster from under river stones.", { quality = true, edible = { 20, 9 } })
item("Snail", "Snail", "Fish", 65, "Takes its time. Tastes fine with garlic.", { quality = true, edible = { 15, 6 } })
item("Periwinkle", "Periwinkle", "Fish", 20, "A tiny spiral shell from the shallows.", { quality = true, edible = { 10, 4 } })

-- Junk (sometimes bites instead of a fish, or turns up in a crab pot)
item("SoggyPamphlet", "Soggy Pamphlet", "Trash", 0, "A notice about a town picnic. The date has washed away.")
item("OldBoot", "Old Boot", "Trash", 0, "Someone lost a boot. It's full of pond water.")
item("TangledLine", "Tangled Line", "Trash", 0, "A bird's nest of old fishing line.")
item("CrackedBottle", "Cracked Bottle", "Trash", 0, "No message inside, sadly.")
item("Driftwood", "Driftwood", "Resource", 0, "Bleached smooth by the water. Burns well.")
item("Seaweed", "Seaweed", "Fishing", 20, "Slippery and salty. Cooks into something better than it sounds.", { edible = { 15, 6 } })
item("GreenAlgae", "Green Algae", "Fishing", 15, "Slimy, green and good for very little.", { edible = { 10, 4 } })

return entries

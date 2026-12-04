--!strict
-- Tools, resources, forage, special seeds, equipment and placeables.
-- One item per line: item(id, name, category, sellPrice, description, extra).
-- `icon` = { shape, mainColor, accentColor } is read by tools/art/build.py.
-- Other extra fields: edible = { energy, health }, tool = { kind, tier },
-- equip = { slot, defense? }, place = "TileName", stack = max stack, quality = true.

local entries = {}

local function item(id: string, name: string, category: string, price: number, desc: string, extra: { [string]: any }?)
	local e = { id = id, name = name, category = category, price = price, description = desc }
	for k, v in extra or {} do
		e[k] = v
	end
	table.insert(entries, e)
end

-- TOOLS (tiers 1–5: Basic, Copper, Iron, Gold, Starfall; upgrades in Phase 4/5)
item("Hoe", "Hoe", "Tool", 0, "Tills soil for planting. Also digs up artifact spots.", { tool = { kind = "Hoe", tier = 1 }, stack = 1, icon = { "hoe", "#8a8a94", "#8c5a32" } })
item("WateringCan", "Watering Can", "Tool", 0, "Waters crops. Refill it at any water.", { tool = { kind = "WateringCan", tier = 1 }, stack = 1, icon = { "can", "#6a8ab0", "#3a5a80" } })
item("Axe", "Axe", "Tool", 0, "Chops trees, stumps and logs.", { tool = { kind = "Axe", tier = 1 }, stack = 1, icon = { "axe", "#a0a0aa", "#8c5a32" } })
item("Pickaxe", "Pickaxe", "Tool", 0, "Breaks rocks, ore and boulders.", { tool = { kind = "Pickaxe", tier = 1 }, stack = 1, icon = { "pickaxe", "#a0a0aa", "#8c5a32" } })
item("Scythe", "Scythe", "Tool", 0, "Cuts grass and weeds. Harvests some crops.", { tool = { kind = "Scythe", tier = 1 }, stack = 1, icon = { "scythe", "#c8c8d0", "#8c5a32" } })
item("BambooRod", "Bamboo Rod", "Tool", 25, "A simple rod. Hold to cast farther.", { tool = { kind = "FishingRod", tier = 1 }, stack = 1, icon = { "rod", "#c8b060", "#e8e0d0" } })
item("FiberglassRod", "Fiberglass Rod", "Tool", 900, "A springy rod that casts farther and can use bait.", { tool = { kind = "FishingRod", tier = 2 }, stack = 1 })
item("StarfallRod", "Starfall Rod", "Tool", 3750, "The finest rod there is. Takes bait and tackle.", { tool = { kind = "FishingRod", tier = 5 }, stack = 1 })
item("Pan", "Pan", "Tool", 0, "Swirl it in rivers to find gold flecks and ore.", { tool = { kind = "Pan", tier = 1 }, stack = 1 })
item("MilkPail", "Milk Pail", "Tool", 500, "Milks cows and goats.", { tool = { kind = "MilkPail", tier = 1 }, stack = 1 })
item("Shears", "Shears", "Tool", 500, "Shears wool from sheep.", { tool = { kind = "Shears", tier = 1 }, stack = 1 })
-- Upgraded tools (Bram's Forge, Phase 5). Ids: <Kind>_<Tier>; pans: <Tier>Pan.
do
	local NAMES = { [2] = "Copper", [3] = "Iron", [4] = "Gold", [5] = "Starfall" }
	local LABEL = { Hoe = "Hoe", WateringCan = "Watering Can", Axe = "Axe", Pickaxe = "Pickaxe" }
	for _, kind in { "Hoe", "WateringCan", "Axe", "Pickaxe" } do
		for tier = 2, 5 do
			item(`{kind}_{NAMES[tier]}`, `{NAMES[tier]} {LABEL[kind]}`, "Tool", 0, `An upgraded {string.lower(LABEL[kind])}. Hold the button to charge a wider swing.`, { tool = { kind = kind, tier = tier }, stack = 1 })
		end
	end
	for tier = 2, 5 do
		item(`{NAMES[tier]}Pan`, `{NAMES[tier]} Pan`, "Tool", 0, "An upgraded pan. Finds more with each swirl.", { tool = { kind = "Pan", tier = tier }, stack = 1 })
	end
end

-- RESOURCES
item("Wood", "Wood", "Resource", 2, "Sturdy wood for building and crafting.", { icon = { "log", "#a8703f", "#6b4425" } })
item("Stone", "Stone", "Resource", 2, "A common gray stone.", { icon = { "stone", "#9d9da6", "#6a6a74" } })
item("Fiber", "Fiber", "Resource", 1, "Tough plant fibers from weeds and grass.", { icon = { "fiber", "#9ac860", "#5a8a3a" } })
item("Sap", "Sap", "Resource", 2, "Sticky tree sap.", { icon = { "drop", "#d8a040", "#a87020" } })
item("Hardwood", "Hardwood", "Resource", 15, "Dense wood from big stumps and logs.", { icon = { "log", "#7a4a28", "#4a2a14" } })
item("Clay", "Clay", "Resource", 20, "Soft, wet earth for pottery and building.", { icon = { "lump", "#c0805a", "#8a5a3a" } })
item("Coal", "Coal", "Resource", 15, "Fuel for furnaces and kilns.", { icon = { "stone", "#3a3a44", "#202028" } })
item("CopperOre", "Copper Ore", "Resource", 5, "Smelt it into copper bars.", { icon = { "ore", "#c87a4a", "#7a7a84" } })
item("IronOre", "Iron Ore", "Resource", 10, "Smelt it into iron bars.", { icon = { "ore", "#d8c8c0", "#7a7a84" } })
item("GoldOre", "Gold Ore", "Resource", 25, "Smelt it into gold bars.", { icon = { "ore", "#f0c840", "#7a7a84" } })
item("StarfallOre", "Starfall Ore", "Resource", 100, "Rose-pink ore that glitters like frost, from deep below.", { icon = { "ore", "#f590cc", "#3a3a5a" } })
item("CopperBar", "Copper Bar", "Resource", 60, "A bar of smelted copper.", { icon = { "bar", "#d0804a", "#8a4a28" } })
item("IronBar", "Iron Bar", "Resource", 120, "A bar of smelted iron.", { icon = { "bar", "#c8c8d0", "#7a7a84" } })
item("GoldBar", "Gold Bar", "Resource", 250, "A bar of smelted gold.", { icon = { "bar", "#f6d04a", "#b08a20" } })
item("StarfallBar", "Starfall Bar", "Resource", 1000, "A cool pink bar that hums faintly in your hand.", { icon = { "bar", "#ee7fc0", "#a8407a" } })
item("BatteryCell", "Battery Cell", "Resource", 500, "Stores the power of a lightning strike.", { icon = { "cell", "#6ad0f0", "#3a3a44" } })
item("Acorn", "Acorn", "Seed", 20, "Plant it to grow an oak tree.", { icon = { "nut", "#a8703f", "#6b4425" } })
item("MapleSeed", "Maple Seed", "Seed", 5, "Plant it to grow a maple tree.", { icon = { "wing", "#c8803a", "#8a5a32" } })
item("PineCone", "Pine Cone", "Seed", 5, "Plant it to grow a pine tree.", { icon = { "cone", "#8a5a32", "#5a3a1e" } })
item("BirchSeed", "Birch Seed", "Seed", 8, "Papery wings and a tiny nut. Plant it to grow a silver birch.", { icon = { "wing", "#e8dcb0", "#8a6a40" } })
item("WillowCatkin", "Willow Catkin", "Seed", 8, "Soft as a kitten's tail. Plant it to grow a river willow.", { icon = { "wing", "#c4d0a0", "#6a4a2a" } })
item("BlossomSamara", "Blossom Samara", "Seed", 15, "A pink-winged key. Plant it to grow a blossom maple.", { icon = { "wing", "#e8a8b8", "#9a5a5a" } })
item("CedarCone", "Cedar Cone", "Seed", 10, "Smells of rain and resin. Plant it to grow a wind cedar.", { icon = { "cone", "#a07048", "#47746a" } })
item("MahoganySeed", "Mahogany Seed", "Seed", 80, "Plant it to grow a slow, sturdy mahogany tree.", { icon = { "nut", "#8a3a28", "#5a2418" } })

-- SPECIAL SEEDS
item("MixedSeeds", "Mixed Seeds", "Seed", 0, "Grows a random crop for the season.", { crop = "Mixed", icon = { "packet", "#c8b080", "#a06a3a" } })
item("SpringWildSeeds", "Spring Wild Seeds", "Seed", 18, "Grows into spring forage.", { crop = "WildSpring", icon = { "packet", "#9ad070", "#f08ab4" } })
item("SummerWildSeeds", "Summer Wild Seeds", "Seed", 25, "Grows into summer forage.", { crop = "WildSummer", icon = { "packet", "#f0c850", "#e0502a" } })
item("FallWildSeeds", "Fall Wild Seeds", "Seed", 23, "Grows into fall forage.", { crop = "WildFall", icon = { "packet", "#d8803a", "#8a4a28" } })
item("WinterWildSeeds", "Winter Wild Seeds", "Seed", 30, "Grows into winter forage.", { crop = "WildWinter", icon = { "packet", "#c8e0f0", "#6a9ad0" } })
item("MoonpetalSeed", "Moonpetal Seed", "Seed", 0, "Plant it in the floating ruins' soil.", { icon = { "packet", "#c8c8ff", "#e8e8ff" } })

-- FORAGE (edible values are energy, health)
item("WildLeek", "Wild Leek", "Forage", 60, "A slender green onion that grows wild in spring.", { quality = true, edible = { 40, 16 }, icon = { "stalk", "#e8f0d8", "#6fae58" } })
item("Dandelion", "Dandelion", "Forage", 40, "Not just a weed. A rather pretty one.", { quality = true, edible = { 25, 10 }, icon = { "flower", "#f6d84a", "#5aa64c" } })
item("Morel", "Morel", "Forage", 150, "A honeycombed mushroom prized by cooks.", { quality = true, edible = { 20, 8 }, icon = { "mushroom", "#b89060", "#e8d8c0" } })
item("Salmonberry", "Salmonberry", "Forage", 5, "A soft, coral-colored berry from bramble bushes.", { quality = true, edible = { 25, 10 }, icon = { "berry", "#f0806a", "#5aa64c" } })
item("SpringOnion", "Spring Onion", "Forage", 8, "Pulled straight from the riverbank mud.", { quality = true, edible = { 13, 5 }, icon = { "stalk", "#f4f0e8", "#7cc45e" } })
item("Fiddlehead", "Fiddlehead Fern", "Forage", 90, "A tightly curled young fern.", { quality = true, edible = { 25, 10 }, icon = { "curl", "#5fae4a", "#3f8a3a" } })
item("SweetPea", "Sweet Pea", "Forage", 50, "A fragrant summer wildflower.", { quality = true, icon = { "flower", "#e090d8", "#5aa64c" } })
item("SpiceBerry", "Spice Berry", "Forage", 80, "Warm and zingy, like a tiny ember.", { quality = true, edible = { 25, 10 }, icon = { "berry", "#e05028", "#5aa64c" } })
item("WildPlum", "Wild Plum", "Forage", 80, "Tart, purple and full of juice.", { quality = true, edible = { 25, 10 }, icon = { "round", "#7a3a8a", "#5aa64c" } })
item("Hazelnut", "Hazelnut", "Forage", 90, "A smooth brown nut from the hazel tree.", { quality = true, edible = { 30, 12 }, icon = { "nut", "#b07a40", "#7a4a28" } })
item("Chanterelle", "Chanterelle", "Forage", 160, "A golden, fruity-smelling mushroom.", { quality = true, edible = { 30, 12 }, icon = { "mushroom", "#f0b040", "#f6d890" } })
item("Blackberry", "Blackberry", "Forage", 20, "A dark, glossy berry from the brambles.", { quality = true, edible = { 25, 10 }, icon = { "berry", "#3a2050", "#5aa64c" } })
item("CommonMushroom", "Common Mushroom", "Forage", 40, "Plain, but it does the job.", { quality = true, edible = { 15, 6 }, icon = { "mushroom", "#c8a080", "#f0e8d8" } })
item("SnowYam", "Snow Yam", "Forage", 100, "Dug from the frozen earth.", { quality = true, edible = { 30, 12 }, icon = { "tuber", "#e8e0f0", "#a090b0" } })
item("WinterRoot", "Winter Root", "Forage", 70, "A starchy root that keeps all winter.", { quality = true, edible = { 25, 10 }, icon = { "tuber", "#c09060", "#7a5a38" } })
item("Holly", "Holly", "Forage", 80, "Glossy leaves and bright red berries. Not for eating.", { quality = true, icon = { "leaf", "#2f7a3a", "#d0303a" } })
item("CrystalFruit", "Crystal Fruit", "Forage", 150, "Cold, clear and sweet as winter air.", { quality = true, edible = { 60, 24 }, icon = { "round", "#a8e0f8", "#e8f8ff" } })
item("Crocus", "Crocus", "Forage", 60, "The first flower to push through the snow.", { quality = true, icon = { "flower", "#a070e0", "#5aa64c" } })
item("Clam", "Clam", "Forage", 50, "A clam, washed up with the tide.", { icon = { "shell", "#d8c8b0", "#a08a70" } })
item("Cockle", "Cockle", "Forage", 50, "A ridged little shell.", { icon = { "shell", "#e8d0a8", "#b0906a" } })
item("Mussel", "Mussel", "Forage", 30, "A blue-black shell from the rocks.", { icon = { "shell", "#3a3a5a", "#6a6a8a" } })
item("Oyster", "Oyster", "Forage", 40, "Rough outside, pearly within.", { icon = { "shell", "#b0b0a0", "#e8e8f0" } })
item("Coral", "Coral", "Forage", 80, "A branch of bright reef coral.", { icon = { "coral", "#f07a6a", "#c0503a" } })
item("SeaUrchin", "Sea Urchin", "Forage", 160, "Spiky! Handle with care.", { icon = { "urchin", "#5a2a6a", "#8a5a9a" } })
item("RainbowShell", "Rainbow Shell", "Forage", 300, "It shimmers with every color of the sea.", { icon = { "shell", "#f0a0c8", "#80d0f0" } })
item("NautilusShell", "Nautilus Shell", "Forage", 120, "A perfect spiral from the winter tides.", { icon = { "shell", "#f0e0c8", "#c0703a" } })
item("CactusFruit", "Cactus Fruit", "Forage", 75, "Sweet and juicy, once you get past the spines.", { quality = true, edible = { 50, 20 }, icon = { "round", "#e0406a", "#5aa64c" } })
item("Coconut", "Coconut", "Forage", 100, "A hairy brown nut full of sweet water.", { quality = true, icon = { "nut", "#7a5030", "#4a3018" } })
item("DesertRose", "Desert Rose", "Forage", 120, "A rose-shaped bloom of sand crystals.", { icon = { "flower", "#e8b898", "#b08060" } })

-- EQUIPMENT (more in Phases 9 and 13)
item("StrawHat", "Straw Hat", "Hat", 30, "Keeps the sun off your face.", { equip = { slot = "Hat" }, stack = 1, icon = { "hat", "#e8c870", "#c0303a" } })
item("FarmShirt", "Farm Shirt", "Shirt", 20, "A comfy cotton shirt.", { equip = { slot = "Shirt" }, stack = 1, icon = { "shirt", "#3a8fa0", "#2a6a78" } })
item("Overalls", "Overalls", "Pants", 20, "Plenty of pockets.", { equip = { slot = "Pants" }, stack = 1, icon = { "pants", "#4a5a8a", "#2a3a5a" } })
item("WorkBoots", "Work Boots", "Boots", 50, "Sturdy boots. Defense +1.", { equip = { slot = "Boots", defense = 1 }, stack = 1, icon = { "boots", "#7a4a28", "#4a2a14" } })
item("GlowRing", "Glow Ring", "Ring", 100, "Gives off a soft light around you.", { equip = { slot = "Ring" }, stack = 1, icon = { "ring", "#f6d04a", "#fff2b0" } })

-- PLACEABLES
item("Chest", "Chest", "Placeable", 0, "Stores 36 stacks of items. Use it to place, interact to open.", { place = "Chest", icon = { "chest", "#a8703f", "#6b4425" } })

-- SHOP FOOD AND MEDICINE (Phase 5). edible = { energy, health }.
item("Coffee", "Coffee", "Cooking", 150, "A strong cup from the Lantern Inn. Wakes you right up.", { edible = { 3, 1 }, quality = false, icon = { "round", "#5a3420", "#f0ece4" } })
item("Bread", "Bread", "Cooking", 60, "A crusty loaf, still warm.", { edible = { 50, 22 }, icon = { "lump", "#d89a50", "#a86a30" } })
item("GardenSalad", "Garden Salad", "Cooking", 110, "Crisp greens with a bright dressing.", { edible = { 113, 50 }, icon = { "leafy", "#5aa648", "#a8703f" } })
item("EnergyTonic", "Energy Tonic", "Cooking", 500, "Restores a lot of energy.", { edible = { 500, 0 }, icon = { "drop", "#4ac86a", "#a8703f" } })
item("Medicine", "Medicine", "Cooking", 100, "Patches you up after a rough day in the mines.", { edible = { 0, 100 }, icon = { "drop", "#f4f2ec", "#d04a3a" } })

-- FARMING (Phase 4). Fertilizer is worked into tilled soil; sprinklers water
-- nearby soil every morning; scarecrows keep crows off crops within 8 tiles.
item("BasicFertilizer", "Basic Fertilizer", "Fertilizer", 2, "Improves the soil a little. Better odds of quality crops.", { fertilizer = true })
item("QualityFertilizer", "Quality Fertilizer", "Fertilizer", 10, "Rich soil. Good odds of quality crops.", { fertilizer = true })
item("PremiumFertilizer", "Premium Fertilizer", "Fertilizer", 30, "The best soil there is. Can even grow iridescent crops.", { fertilizer = true })
item("SpeedGro", "Speed-Gro", "Fertilizer", 20, "Crops grow about 10% faster. Mix it in before planting.", { fertilizer = true })
item("RapidGro", "Rapid-Gro", "Fertilizer", 40, "Crops grow about 25% faster. Mix it in before planting.", { fertilizer = true })
item("MoistureMulch", "Moisture Mulch", "Fertilizer", 10, "Soil has a good chance to stay watered overnight.", { fertilizer = true })
item("Sprinkler", "Sprinkler", "Placeable", 100, "Waters the 4 tiles beside it every morning.", { place = "Sprinkler" })
item("QualitySprinkler", "Quality Sprinkler", "Placeable", 450, "Waters the 8 tiles around it every morning.", { place = "QualitySprinkler" })
item("DeluxeSprinkler", "Deluxe Sprinkler", "Placeable", 1000, "Waters the 24 tiles around it every morning.", { place = "DeluxeSprinkler" })
item("StarfallSprinkler", "Starfall Sprinkler", "Placeable", 2000, "Waters the 48 tiles around it every morning.", { place = "StarfallSprinkler" })
item("Scarecrow", "Scarecrow", "Placeable", 50, "Keeps crows away from crops within 8 tiles.", { place = "Scarecrow" })
item("ScarecrowPumpkin", "Pumpkin Scarecrow", "Placeable", 50, "A grinning guardian. Keeps crows away within 8 tiles.", { place = "ScarecrowPumpkin" })
item("ScarecrowKnight", "Knight Scarecrow", "Placeable", 50, "Rusty armor, stern posture. Keeps crows away within 8 tiles.", { place = "ScarecrowKnight" })
item("ScarecrowBird", "Owl Scarecrow", "Placeable", 50, "Crows hate owls. Keeps them away within 8 tiles.", { place = "ScarecrowBird" })

-- TREES (Phase 7). Saplings grow fruit trees (Trees.luau); a tapper on a
-- grown wild tree slowly fills with syrup, resin or tar.
item("CherrySapling", "Cherry Sapling", "Seed", 850, "Grows a cherry tree in 28 days. Needs open ground all around it. Fruits in spring.", { buyPrice = 3400, stack = 99, icon = { "sapling", "#d0303a", "#8a5a32" } })
item("ApricotSapling", "Apricot Sapling", "Seed", 500, "Grows an apricot tree in 28 days. Needs open ground all around it. Fruits in spring.", { buyPrice = 2000, stack = 99, icon = { "sapling", "#f0a040", "#8a5a32" } })
item("PeachSapling", "Peach Sapling", "Seed", 1500, "Grows a peach tree in 28 days. Needs open ground all around it. Fruits in summer.", { buyPrice = 6000, stack = 99, icon = { "sapling", "#f09080", "#8a5a32" } })
item("OrangeSapling", "Orange Sapling", "Seed", 1000, "Grows an orange tree in 28 days. Needs open ground all around it. Fruits in summer.", { buyPrice = 4000, stack = 99, icon = { "sapling", "#f08a20", "#8a5a32" } })
item("FigSapling", "Fig Sapling", "Seed", 1250, "Grows a fig tree in 28 days. Needs open ground all around it. Fruits in summer.", { buyPrice = 5000, stack = 99, icon = { "sapling", "#7a3a6a", "#8a5a32" } })
item("AppleSapling", "Apple Sapling", "Seed", 1000, "Grows an apple tree in 28 days. Needs open ground all around it. Fruits in fall.", { buyPrice = 4000, stack = 99, icon = { "sapling", "#d83a2a", "#8a5a32" } })
item("PomegranateSapling", "Pomegranate Sapling", "Seed", 1500, "Grows a pomegranate tree in 28 days. Needs open ground all around it. Fruits in fall.", { buyPrice = 6000, stack = 99, icon = { "sapling", "#b0203a", "#8a5a32" } })
item("PlumSapling", "Plum Sapling", "Seed", 750, "Grows a plum tree in 28 days. Needs open ground all around it. Fruits in fall.", { buyPrice = 3000, stack = 99, icon = { "sapling", "#6a3a9a", "#8a5a32" } })
item("Tapper", "Tapper", "Placeable", 100, "Use it on a grown oak, maple, pine or mahogany. Collect what it gathers.", { tapper = true, icon = { "drop", "#a8703f", "#6b4425" } })
item("MapleSyrup", "Maple Syrup", "Artisan", 200, "Sweet, golden and slow to pour.", { edible = { 50, 22 }, icon = { "drop", "#c8781e", "#7a4a18" } })
item("BirchSyrup", "Birch Syrup", "Artisan", 180, "Thin, dark and faintly tart. Tapped from a silver birch.", { edible = { 40, 18 }, icon = { "drop", "#a8401e", "#5a2010" } })
item("WillowBalm", "Willow Balm", "Artisan", 140, "A cool green salve from willow sap. Good for aches.", { icon = { "drop", "#9ab878", "#4a6a3a" } })
item("BlossomNectar", "Blossom Nectar", "Artisan", 220, "Pale pink and sweet as spring. Tapped from a blossom maple.", { edible = { 45, 20 }, icon = { "drop", "#f0a0b4", "#a05a70" } })
item("CedarOil", "Cedar Oil", "Artisan", 160, "A small bottle of fragrant golden oil.", { icon = { "drop", "#d8a040", "#7a5a20" } })
item("OakResin", "Oak Resin", "Artisan", 150, "Thick amber resin from an oak.", { icon = { "drop", "#d8a030", "#8a5a18" } })
item("PineTar", "Pine Tar", "Artisan", 100, "Dark, sticky and smells of the forest.", { icon = { "drop", "#3a2a20", "#1a120e" } })

-- ARTIFACTS (Phase 7): dug from artifact spots; the museum takes them later.
item("Arrowhead", "Flint Arrowhead", "Artifact", 40, "Knapped by hand long before the valley had a name.", { icon = { "stone", "#8a8478", "#5a5448" } })
item("FounderCoin", "Founder's Coin", "Artifact", 100, "A worn coin stamped with the valley's first seal.", { icon = { "round", "#d8b050", "#8a6a20" } })
item("ClayTablet", "Clay Tablet", "Artifact", 80, "Rows of tiny marks pressed into baked clay. A tally? A poem?", { icon = { "lump", "#c08a60", "#8a5a3a" } })
item("BoneFlute", "Bone Flute", "Artifact", 100, "It still plays one soft, breathy note.", { icon = { "stalk", "#ece4d0", "#b8a888" } })
item("ChippedAmphora", "Chipped Amphora", "Artifact", 40, "A two-handled jar. Whatever it held is long gone.", { icon = { "gourd", "#c8743a", "#8a4a20" } })
item("MossIdol", "Moss Idol", "Artifact", 150, "A small stone figure, green with age. It seems to be smiling.", { icon = { "stone", "#6a8a5a", "#3a5a3a" } })
item("LeafFossil", "Leaf Fossil", "Artifact", 70, "A leaf from a forest that grew here ages ago, pressed into stone.", { icon = { "stone", "#b0a890", "#6a6450" } })
item("RustySpoon", "Rusty Spoon", "Artifact", 25, "Someone's favorite spoon, once.", { icon = { "long", "#a86a40", "#6a4028" } })
item("SeaGlass", "Sea Glass", "Artifact", 30, "Bottle glass the tide has worn smooth and frosty.", { icon = { "round", "#8ad8c8", "#4a9a8a" } })
item("RagDoll", "Rag Doll", "Artifact", 60, "Faded, patched and clearly loved.", { icon = { "shirt", "#d89a7a", "#7a4a3a" } })

return entries

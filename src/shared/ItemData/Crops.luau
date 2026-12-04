--!strict
-- Crop produce and their seeds. Growth data (days, regrow, seasons) is
-- added by Phase 4's Crops module, keyed by the same ids.
--
-- Each line: produce(id, name, category, sellPrice, seedPrice, description, extra)
-- `icon` is read by tools/art/build.py: { shape, mainColor, accentColor }.
-- seedPrice 0 = the seed isn't sold in shops (found or bought elsewhere).
-- Set extra.inedible = true for things you can't eat.

local entries = {}

local function produce(id: string, name: string, category: string, price: number, seedPrice: number, desc: string, extra: { [string]: any })
	table.insert(entries, {
		id = id,
		name = name,
		category = category,
		price = price,
		description = desc,
		quality = true,
		inedible = extra.inedible,
		icon = extra.icon,
		seedPrice = seedPrice,
		seedName = extra.seedName,
		seedIcon = extra.seedIcon,
		noSeed = extra.noSeed,
	})
end

-- SPRING
produce("Turnip", "Turnip", "Vegetable", 38, 20, "A crisp, peppery root. The first crop of many farmers.", { icon = { "round", "#efe6f2", "#7cc45e" } })
produce("Radish", "Radish", "Vegetable", 90, 40, "Bright red and loud with flavor.", { icon = { "round", "#d8394a", "#7cc45e" } })
produce("Strawberry", "Strawberry", "Fruit", 60, 100, "Sweet, juicy and a little bit fancy.", { icon = { "berry", "#e0303c", "#5aa64c" } })
produce("Cauliflower", "Cauliflower", "Vegetable", 175, 80, "A pale, bumpy head. Valuable if you're patient.", { icon = { "leafy", "#f4f0dc", "#6fae58" } })
produce("Potato", "Potato", "Vegetable", 80, 50, "Earthy and dependable. Sometimes you dig up extras.", { icon = { "tuber", "#c69a5c", "#8a6236" } })
produce("GreenBean", "Green Bean", "Vegetable", 40, 60, "Grows up a trellis and keeps on giving.", { icon = { "pod", "#5fb44a", "#3f8a3a" } })
produce("Kale", "Kale", "Vegetable", 110, 70, "Curly, dark leaves. Good for you, allegedly.", { icon = { "leafy", "#3f8a4a", "#5fb460" } })
produce("Garlic", "Garlic", "Vegetable", 60, 40, "A papery bulb that keeps the gloom away.", { icon = { "tuber", "#f0e8d8", "#c8b8a0" } })
produce("Tulip", "Tulip", "Flower", 30, 20, "A cheerful cup of color.", { icon = { "flower", "#f05a7a", "#5aa64c" }, inedible = true })
produce("BlueIris", "Blue Iris", "Flower", 50, 30, "Its petals look like folded silk.", { icon = { "flower", "#6a7ae8", "#5aa64c" }, inedible = true })
produce("Rhubarb", "Rhubarb", "Fruit", 220, 0, "Tart red stalks from the desert traders.", { icon = { "stalk", "#d0405a", "#6fae58" } })
produce("Sweetleaf", "Sweetleaf", "Vegetable", 50, 0, "Fragrant leaves picked from a tea bush.", { icon = { "leaf", "#6fbf5a", "#3f8a3a" }, seedName = "Sweetleaf Sapling", seedIcon = { "sapling", "#6fbf5a", "#8a5a32" } })

-- SUMMER
produce("Tomato", "Tomato", "Vegetable", 40, 50, "Plump and sun-warmed.", { icon = { "round", "#e8402a", "#5aa64c" } })
produce("Melon", "Melon", "Fruit", 260, 80, "A heavy, striped summer prize.", { icon = { "gourd", "#d84a5a", "#5aa64c" } })
produce("Corn", "Corn", "Vegetable", 50, 120, "Golden kernels in a green jacket.", { icon = { "corn", "#f6d24a", "#6fae58" } })
produce("Blueberry", "Blueberry", "Fruit", 50, 80, "Tiny, tart and endlessly snackable.", { icon = { "berry", "#4a5ad8", "#5aa64c" } })
produce("HotPepper", "Hot Pepper", "Fruit", 40, 40, "Handle with care. Eat with more care.", { icon = { "pepper", "#e03a20", "#5aa64c" } })
produce("Wheat", "Wheat", "Vegetable", 25, 10, "Golden stalks for flour and brewing.", { icon = { "grain", "#e8c060", "#c09040" }, inedible = true })
produce("Radicchio", "Radicchio", "Vegetable", 80, 40, "Bitter, purple and proud of it.", { icon = { "leafy", "#a8305a", "#f0e0e8" } })
produce("Sunflower", "Sunflower", "Flower", 80, 150, "Always faces the sun. Drops seeds when harvested.", { icon = { "flower", "#f6c830", "#6a4020" }, inedible = true })
produce("Hops", "Hops", "Vegetable", 25, 60, "Fragrant cones for the brewer's kettle.", { icon = { "grain", "#9ad060", "#5a9a40" } })
produce("SummerPoppy", "Summer Poppy", "Flower", 140, 50, "Paper-thin petals the color of sunset.", { icon = { "flower", "#f07a2a", "#5aa64c" }, inedible = true })
produce("Sunburst", "Sunburst", "Fruit", 750, 0, "A glowing desert melon. Rare and dazzling.", { icon = { "gourd", "#f6c030", "#e07a20" } })

-- FALL
produce("Pumpkin", "Pumpkin", "Vegetable", 320, 100, "Big, round and perfect for the weigh-in.", { icon = { "gourd", "#e8802a", "#5aa64c" } })
produce("Sunroot", "Sunroot", "Vegetable", 130, 60, "A knobbly root that tastes faintly of honey.", { icon = { "tuber", "#e0b050", "#a07a38" } })
produce("Eggplant", "Eggplant", "Vegetable", 60, 20, "Glossy, purple and surprisingly versatile.", { icon = { "long", "#6a3a8a", "#5aa64c" } })
produce("Cranberry", "Cranberries", "Fruit", 75, 240, "Tart little gems from the bog.", { icon = { "berry", "#c02838", "#5aa64c" } })
produce("BokChoy", "Bok Choy", "Vegetable", 80, 50, "Crunchy white stalks, tender green leaves.", { icon = { "leafy", "#e8f0d8", "#5fb45a" } })
produce("Yam", "Yam", "Vegetable", 160, 60, "A sweet, starchy staple.", { icon = { "tuber", "#c0603a", "#8a4428" } })
produce("Beet", "Beet", "Vegetable", 100, 0, "Deep red and earthy. Sold by the desert traders.", { icon = { "round", "#8a1e3a", "#5aa64c" } })
produce("Grape", "Grapes", "Fruit", 80, 60, "Heavy purple bunches from the trellis.", { icon = { "bunch", "#7a3aa8", "#5aa64c" } })
produce("Artichoke", "Artichoke", "Vegetable", 160, 30, "Armored on the outside, tender at heart.", { icon = { "leafy", "#6a9a5a", "#a8c890" } })
produce("FairyBloom", "Fairy Bloom", "Flower", 290, 200, "Said to glow faintly on autumn nights.", { icon = { "flower", "#c8a0f0", "#5aa64c" }, inedible = true })
produce("Amaranth", "Amaranth", "Vegetable", 150, 70, "Tall crimson plumes full of tiny grains.", { icon = { "grain", "#c0305a", "#5aa64c" } })

-- WINTER
produce("Frostberry", "Frostberry", "Fruit", 55, 90, "Sweetest after the first frost.", { icon = { "berry", "#8ad0f0", "#5aa64c" } })
produce("IceLettuce", "Ice Lettuce", "Vegetable", 120, 70, "Crisp as fresh snow. Only grows in cold frames.", { icon = { "leafy", "#c8f0e8", "#7cc4a8" } })

-- SPECIAL
produce("Moonpetal", "Moonpetal", "Flower", 1200, 0, "A legendary bloom from the floating ruins.", { icon = { "flower", "#e8e8ff", "#8a9ae8" }, inedible = true })
produce("CoffeeBean", "Coffee Bean", "Seed", 15, 0, "Plant it to grow more, or brew it.", { icon = { "bean", "#6a3a20", "#3a2010" }, inedible = true, noSeed = true })
-- Tree fruit (Phase 7): grown on fruit trees from saplings, never from seeds.
produce("Cherry", "Cherry", "Fruit", 80, 0, "A pair of glossy cherries on one stem.", { icon = { "berry", "#c81e32", "#5aa64c" }, noSeed = true })
produce("Apricot", "Apricot", "Fruit", 50, 0, "Soft, blushing and sweet.", { icon = { "round", "#f0a040", "#5aa64c" }, noSeed = true })
produce("Peach", "Peach", "Fruit", 140, 0, "Fuzzy skin, dripping inside.", { icon = { "round", "#f49a80", "#5aa64c" }, noSeed = true })
produce("Orange", "Orange", "Fruit", 100, 0, "Bright, zesty and full of juice.", { icon = { "round", "#f08a20", "#5aa64c" }, noSeed = true })
produce("Fig", "Fig", "Fruit", 120, 0, "Jammy and honey-sweet inside its purple skin.", { icon = { "round", "#6a3a6a", "#5aa64c" }, noSeed = true })
produce("Apple", "Apple", "Fruit", 100, 0, "Crisp, juicy and good for you.", { icon = { "round", "#d83a2a", "#5aa64c" }, noSeed = true })
produce("Pomegranate", "Pomegranate", "Fruit", 140, 0, "Full of ruby seeds that pop when you bite them.", { icon = { "round", "#b0203a", "#5aa64c" }, noSeed = true })
produce("Plum", "Plum", "Fruit", 90, 0, "Dusky purple, tart near the skin and sweet within.", { icon = { "round", "#6a3a9a", "#5aa64c" }, noSeed = true })

produce("Eldervine", "Eldervine Fruit", "Fruit", 550, 0, "A fruit from a plant thought long extinct.", { icon = { "berry", "#3ab0a0", "#2a6a5a" }, seedName = "Ancient Seed", seedIcon = { "packet", "#8a7a5a", "#3ab0a0" } })

return entries

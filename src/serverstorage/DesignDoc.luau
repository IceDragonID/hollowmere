--!strict
-- HOLLOWMERE full design document (source of truth for all build phases).
-- require(game.ServerStorage.DesignDoc) returns the text. Edit here, not in chat history.
return [==========[
You are connected to my Roblox Studio place. We are building a large, ORIGINAL 2D pixel-art farming & life-sim game for Roblox, in the same genre and with the same depth as the biggest farming-sim games. Everything (names, characters, map, story, dialogue, festivals, items, art, music) must be original. Do not copy names, characters, places, sprites, music or text from any existing game.

This is a multi-phase project. This message is the full design document. I will tell you which PHASE to build. Only build that phase, but design the code so later phases plug in cleanly. After each phase: playtest in Studio, fix every error in Output, then summarize what was built, what's placeholder, and how to test it.

Before writing code for Phase 1, save this whole design document into a ModuleScript or a StringValue at ServerStorage/DesignDoc so future sessions can read it.

######################################################################
# 1. GAME OVERVIEW
######################################################################
Title: HOLLOWMERE
Tagline: "Grow a life on the Fernwick Coast."
Story: Hollowmere was once a thriving seaside farming town, but storms washed out the bridge and rail line, and the young people left. The player answers a notice from Mayor Wendell Ashby: the town's old Founder's Farm will be given free to anyone willing to work it. The player arrives by the last running ferry with a bag of turnip seeds and rusty tools. Over the years they restore the farm, rebuild the town's six landmarks, befriend and maybe marry a townsperson, explore the mines and ruins, and bring Hollowmere back to life.
Core loop: plan the day -> farm/forage/fish/mine/socialize -> sell -> upgrade -> sleep -> new day.
Tone: cozy, warm, funny, a little melancholy. No pressure, no fail state.

######################################################################
# 2. ENGINE & VISUAL STYLE (2D PIXEL ART)
######################################################################
- Entire game is 2D top-down, drawn in a ScreenGui (IgnoreGuiInset = true). The real Roblox character is hidden/anchored; the player controls a 2D sprite.
- 16x16 pixel tiles, whole-number scale (3x default, 4x on big screens). All ImageLabels use ResampleMode = Pixelated. Positions snap to whole pixels.
- Layers: ground, ground decoration, objects (crops, machines, furniture), characters, "above" layer (tree tops, roofs), weather, lighting tint, UI.
- Y-sorting by ZIndex so characters walk behind trees/buildings.
- Only render on-screen tiles, pooled ImageLabels. Target 60 FPS on mobile.
- Camera scrolls to follow the player, clamped to map edges. Small screen shake for hits/explosions.
- Lighting: full-screen tint overlay with day/sunset/night colors. At night, lamps, windows and torches draw soft glow sprites.
- Placeholder art: until I upload real sprites, draw everything as colored rectangles with a 1px darker outline plus a 1–2 letter label (e.g. "Tu" for Turnip). All asset IDs live in ReplicatedStorage/Sprites, supporting sprite sheets (ImageRectOffset/ImageRectSize) and animation frame lists.
- Pixel UI: wooden/parchment panels with 2px chunky borders, pixel-like font, item tooltips with name, description, sell price, energy/health restored.
- Audio: ReplicatedStorage/Sounds module with IDs for every SFX and a music track per season, location, night, rain, mines and festivals (crossfade on change). Placeholder IDs are fine.

######################################################################
# 3. CONTROLS
######################################################################
PC: WASD/arrows move, Left click / C = use tool/item, Right click / X = interact/talk/open/place/eat, E or Esc = menu, 1–0 and - = hotbar, mouse wheel = cycle hotbar, Shift = walk slowly, F = journal, M = map, Tab = swap toolbar row.
Mobile: thumbstick, Use button, Interact button, tap hotbar, menu button, tap-to-move on tiles.
Gamepad: full support with left stick, A/B/X/Y, bumpers cycle hotbar.
The player faces a direction and acts on the tile in front, or on a clicked tile within 1 tile. Show a target highlight square.

######################################################################
# 4. TIME, CALENDAR, ENERGY, HEALTH
######################################################################
- Clock 6:00 AM -> 2:00 AM. 10 game minutes = 7 real seconds, displayed in 10-minute steps. Time pauses in menus/dialogue in single player; never pauses in multiplayer except during cutscenes.
- 4 seasons (Spring, Summer, Fall, Winter) x 28 days. Years continue forever.
- Energy (starts 270, +energy from items/skills). Each tool use costs energy, reduced by skill level. Below 0 the player is "exhausted": slow walking and must sleep.
- Health (starts 100) for mines/combat. At 0 health the player faints, is carried to the clinic, and loses some money and a few random items from that mine run.
- Sleep in bed ends the day. In multiplayer the day ends when all players are in bed (show who's still awake).
- Staying up past 2 AM: pass out, wake at home with reduced energy, lose 10% of money (max $1,000).
- Overnight: crops grow, machines progress, animals produce, shipping is paid, weather is rolled, mail is delivered, level-up screens are shown, autosave.
- Weather: Sunny, Rainy (waters crops, different fish), Stormy (lightning can hit and destroy crops unless lightning rods exist; rods produce Battery Cells), Windy (falling leaves, Spring/Fall), Snowy (Winter). The TV in the farmhouse gives tomorrow's forecast.
- Daily luck (shown on TV "Fortune Hour" channel) slightly changes mining/fishing/drop odds.

######################################################################
# 5. WORLD MAP & LOCATIONS
######################################################################
Maps are tile arrays in ReplicatedStorage/Maps with layers, collision, warps, spawn points, interactables and NPC paths. Locations:

1. FOUNDER'S FARM (per player/host, ~80x65 tiles): farmhouse, shipping bin, pond, old greenhouse ruin (repaired later), trees, weeds, stones, stumps, boulders, logs. Farm layout choice at new game:
   - Meadow (big open field), Riverside (lots of water, better fishing), Woodland (stumps & forage spawn), Cliffside (ore nodes spawn), Orchard (fruit trees pre-planted, less space).
2. FARMHOUSE: upgradable (see Buildings). Bed, TV, fridge after kitchen upgrade, furniture placement.
3. HOLLOWMERE TOWN: square with fountain and notice board, Hazel's Seed Shop, Bram's Forge, The Lantern Inn, Clinic, Mayor's Hall, Library & Museum, Community Garden, houses for every NPC, playground, cemetery, bus stop to Amberdune (repaired later).
4. WHISPERWOOD FOREST: Pell's Carpentry, Rowan's Ranch (animals), river, secret clearing with large stumps, hidden grove with a rare ghost-orchid.
5. TIDEWATER DOCKS & SALTMARSH BEACH: Juniper's Bait & Tackle, tide pools, broken pier (repaired later), shell forage, ocean fishing.
6. CINDERFALL MOUNTAIN: lake, Ezra's hut, mine entrance, quarry (after bridge repair), adventurers' lodge (Captain Vale).
7. GLOAMSTONE MINES: 120 floors (see Mining).
8. DEEPROOT CAVERN (late game, through Amberdune): 200+ procedural floors with harder enemies, rare gems, and Starfall Ore.
9. AMBERDUNE OUTPOST (unlocked by repairing the bus/railway): desert market, cactus forage, sandstorm days, Zahra's Oddities shop with rotating rare seeds.
10. SKYREACH RUINS (end game, unlocked by the Lighthouse): floating island ruins reached by airship. Tropical crops, rare fish, a puzzle-temple, and the legendary Moonpetal seed.
11. THE HOLLOW (secret): hidden cave behind the waterfall. A shy forest spirit sells rare items at night if you are friends with it.

######################################################################
# 6. FARMING
######################################################################
- Tools: Hoe, Watering Can, Axe, Pickaxe, Scythe, Fishing Rod, Pan (gold flecks in rivers), Milk Pail, Shears. Hoe, Watering Can, Axe, Pickaxe and Pan upgrade at Bram's Forge (Scythe, Fishing Rod, Milk Pail and Shears do not): Basic -> Copper -> Iron -> Gold -> Starfall. Upgrades take 2 days, cost bars + money, and give a charged area (hold to charge: 3x1, 5x1, 3x3, 5x5).
- Watering can capacity: 40/55/70/85/100. Refill at any water.
- Soil: tilled, watered, fertilized. Untilled empty soil can revert to grass overnight (10%) in Spring/Summer/Fall.
- Fertilizers: Basic/Quality/Premium Fertilizer (raise crop quality), Speed-Gro/Rapid-Gro (faster growth), Moisture Mulch (chance soil stays watered).
- Crop quality: Normal, Silver (+25% price), Gold (+50%), Iridescent (+100%), based on farming level + fertilizer.
- Giant crops: 3x3 of the same Melon, Pumpkin or Cauliflower fully grown has a 1% chance to merge into a giant crop (axe for 15–21 items).
- Crops wither when the season changes unless in the greenhouse or on Skyreach.
- Trellis crops (Green Bean, Hops, Grape) block walking.
- Scarecrows (radius 8) stop crows; each unprotected farm has a chance of crows eating 1–3 crops per day.
- Sprinklers: Basic (4 tiles), Quality (8), Deluxe (24), Starfall (48, with an attachment slot for fertilizer).
- Fruit trees (28 days to mature, need a clear 3x3, produce one fruit a day in season, quality improves each year): Apple, Cherry, Apricot, Peach, Orange, Pomegranate, Fig, Plum, Lemon (Skyreach), Mango (Skyreach), Starfruit-Pear hybrid "Glowpear" (Skyreach).
- Wild trees from seeds: Oak (acorn), Maple (seed), Pine (cone), Mahogany (rare), Palm (beach). Tappers give Syrup, Resin, Pine Tar.
- Greenhouse (after restoring it): 12x10 soil, grows any crop all year, fruit trees can be planted inside its edges.

CROPS (days to grow / regrow / seed $ / base sell $). Sell price scales with quality.
SPRING: Turnip 4/–/20/38, Radish 6/–/40/90, Strawberry 8/3/100/60, Cauliflower 12/–/80/175, Potato 6/–/50/80 (chance of extra), Green Bean 10/3/60/40 (trellis), Kale 6/–/70/110, Spring Onion forage only, Garlic 4/–/40/60, Tulip 6/–/20/30, Blue Iris 7/–/30/50, Rhubarb 13/–/100/220 (Amberdune only), Sweetleaf Tea 10/1/~/50 (bush).
SUMMER: Tomato 10/4/50/40, Melon 12/–/80/260, Corn 13/4/120/50 (also Fall), Blueberry 13/4/80/50 (3 per harvest), Hot Pepper 5/3/40/40, Wheat 4/–/10/25 (also Fall), Radicchio 6/–/40/80, Sunflower 8/–/150/80 (also Fall, drops seeds), Hops 11/1/60/25 (trellis), Summer Poppy 7/–/50/140, Starfruit-Melon "Sunburst" 13/–/400/750 (Amberdune only), Cranberry Vine (no—see Fall).
FALL: Pumpkin 13/–/100/320, Sunroot 7/–/60/130, Eggplant 5/5/20/60, Cranberry 7/5/240/75 (2 per harvest), Bok Choy 4/–/50/80, Yam 10/–/60/160, Beet 6/–/20/100 (Amberdune), Grape 10/3/60/80 (trellis), Artichoke 8/–/30/160, Fairy Bloom 12/–/200/290, Amaranth 7/–/70/150.
WINTER: Frostberry 9/3/90/55, Snow Yam forage, Winter Root forage, Ice Lettuce 7/–/70/120 (only in cold frames), Crocus forage.
SPECIAL: Moonpetal (Skyreach legendary, 28 days, regrows 7, sells $1,200), Coffee Bean (regrows 2, grows Spring+Summer), Mixed Seeds (random seasonal crop), Wild Seeds (seasonal forage), Ancient Seed from artifacts -> "Eldervine" (regrows 7, $550, all seasons except Winter).

######################################################################
# 7. FORAGING
######################################################################
Seasonal forage spawns daily on all outdoor maps (more after rain). Examples:
Spring: Wild Leek, Dandelion, Morel, Salmonberry (bushes, days 15–18), Spring Onion.
Summer: Fiddlehead Fern, Sweet Pea, Spice Berry, Wild Plum, Grape Cluster.
Fall: Hazelnut, Chanterelle, Blackberry (bushes, days 8–11), Wild Plum, Common Mushroom.
Winter: Snow Yam, Winter Root (dug from artifact spots), Holly, Crystal Fruit, Crocus.
Beach: Clam, Cockle, Mussel, Oyster, Coral, Sea Urchin, Rainbow Shell, Nautilus Shell (Winter).
Desert: Cactus Fruit, Coconut, Desert Rose.
Artifact spots (wiggling worms) dug with the Hoe give artifacts, clay, and seasonal roots.
Foraging skill raises chance of double/gold-quality forage. Trees drop seeds, sap and Hardwood (large stumps/logs).

######################################################################
# 8. FISHING
######################################################################
- Cast with hold-to-charge (distance). Bite after random wait, "!" alert, then the minigame: a vertical bar, a moving fish icon, and a green catch bar the player raises by holding the button (gravity drops it). Keep the fish inside to fill the progress meter.
- Fish behaviors: smooth, darting, sinking, floater, mixed. Difficulty 1–110.
- Treasure chests sometimes appear in the minigame.
- Rods: Bamboo Rod, Fiberglass Rod (bait), Starfall Rod (bait + tackle). Bait types and tackle (Spinner, Trap Bobber, Cork Bobber, Lead Bobber, Barbed Hook, Curiosity Lure).
- Crab Pots (no minigame): catch crabs, shrimp, lobster, snails, periwinkle, trash.
- Fish quality from perfect catches + skill.
- 50+ original-named fish split by location (ocean, river, lake, pond, mine pools, swamp, Skyreach) with seasons, weather, and time windows. Examples:
  Ocean: Silver Sardine, Tidal Herring, Red Snapper, Saltflat Flounder, Moon Eel (rain, night), Sea Bream, Tuna, Octopus (summer), Squid (winter night), Halibut.
  River: Brook Trout, Sunfish, Pike, Smallmouth Bass, River Shad, Catfish (rain), Glassfin (summer), Walleye (fall rain).
  Lake: Carp, Perch, Lake Bass, Sturgeon (summer/winter), Midnight Ghoulfish? -> name it "Duskwhisker".
  Mines: Cave Gudgeon (floor 20), Ice Pip (floor 60), Lava Salamander-fish "Emberfin" (floor 100).
  Legendary (one each, very hard, one per save): Leviathan Koi (lake, spring rain), Sunscale Marlin (ocean, summer), Ancient Pike "Old Grizzle" (river, fall), Frostmaw Sturgeon (mountain lake, winter), Gilded Cavefish (mines floor 100).
- Fish ponds (building): raise fish, they produce roe and occasionally special items, request items to grow capacity.
- Aquarium in the museum with a collection log.

######################################################################
# 9. MINING & COMBAT
######################################################################
GLOAMSTONE MINES (120 floors, elevator checkpoint every 5 floors):
- Floors 1–39 earth (Copper Ore, Quartz, Amethyst, Topaz), 40–79 ice (Iron Ore, Frozen Tears, Aquamarine, Jade), 80–119 lava (Gold Ore, Ruby, Emerald, Fire Quartz), 120 treasure room with a unique reward.
- Each floor: random rock layout, ladder hidden under a random rock (or appears after killing all enemies on some floors), ore nodes, gem nodes, geodes, containers (barrels/crates), mushroom floors, infested "monster" floors, dark floors.
- Geodes (Geode, Frozen Geode, Magma Geode, Omni Geode) cracked at Bram's for minerals/artifacts.
- Deeproot Cavern: procedural 200+ floors, harder variants, Starfall Ore, Prismatic Shard (very rare).

COMBAT:
- Weapons: swords (swing), daggers (fast stab), clubs (slow, area slam). Each has damage, speed, crit chance/power, defense, knockback. 40+ weapons found in chests, sold by Captain Vale, or forged.
- Special attacks per weapon type with cooldowns (sword block, dagger flurry, club ground slam).
- Rings (2 slots, combinable later): Glow Ring, Magnet Ring, Slime Charmer, Vampire Ring, Burglar's Ring, Iridium Band, etc.
- Boots and hats with defense/immunity.
- Enemies (original sprites): Green Slime, Rock Crab, Cave Bug, Bat, Dust Wisp, Frost Slime, Skeleton, Ghost Lantern, Lava Imp, Shadow Stalker, Cave Serpent, Bomb Beetle, Iron Golem, Void Jelly (Deeproot). Each has HP, damage, defense, speed, movement AI, and loot table.
- Adventurers' Lodge: monster eradication goals (kill X slimes -> reward items), Captain Vale's shop.
- Dynamite (lit fuse, short delay, breaks rocks and hurts monsters and the player): Dynamite Stick (small blast), Dynamite Bundle (medium), Blasting Charge (large; a crate with a plunger).
- Food buffs and healing items usable mid-fight from the hotbar.

######################################################################
# 10. SKILLS
######################################################################
Skills: Farming, Foraging, Fishing, Mining, Combat. Levels 1–10 with XP from the matching activities. Each level reduces tool energy cost and unlocks crafting recipes.
At level 5 choose 1 of 2 specializations; at level 10 choose 1 of 2 within that branch (examples, write original effects):
- Farming: Rancher (animal products +20%) -> Breeder / Shepherd; Tiller (crops +10%) -> Artisan (artisan goods +40%) / Agronomist (fertilizer 2x effect).
- Fishing: Angler -> Trophy Hunter / Lure Master; Trapper -> Tide Keeper / Net Weaver.
- Foraging: Woodsman -> Lumberjack / Sap Farmer; Gatherer -> Botanist / Treasure Finder.
- Mining: Miner -> Smelter / Prospector; Geologist -> Gemcutter / Excavator.
- Combat: Fighter -> Brute / Guardian; Scout -> Assassin / Acrobat.
Show a level-up screen overnight with new recipes and the choice.

######################################################################
# 11. ANIMALS & RANCH
######################################################################
- Buildings: Coop -> Big Coop -> Deluxe Coop; Barn -> Big Barn -> Deluxe Barn.
- Coop animals: Chicken (white/brown egg), Duck (egg, feather), Rabbit (wool, lucky foot), Quail (small egg), Ember Hen (Skyreach, fire egg).
- Barn animals: Cow (milk, large milk), Goat (goat milk), Sheep (wool, shearing), Pig (digs truffles outdoors), Highland Ox (rare, strong milk).
- Animals need feeding (hay from Silo or grazing grass outside), petting daily, being let out on sunny days. Friendship 0–1000 and mood decide product quality and size.
- Auto-feeders, heaters (Winter), auto-grabbers, incubator, hutch.
- Animals can be named, sold, and have babies (pregnancy event at night).
- Pets: pick a cat or dog at the start (several breeds). Pet daily; with a full water bowl it occasionally brings you forage.
- Horse: Stable building lets you ride (faster movement), name your horse, give it a hat.
- Rowan's Ranch sells animals, hay, heaters, milk pails, shears, and animal care items.

######################################################################
# 12. ARTISAN GOODS & MACHINES
######################################################################
Machines process items over time (show a progress bubble). Examples:
- Preserves Crock: fruit -> Jam, vegetable -> Pickles.
- Keg: fruit -> Fruit Wine, vegetable -> Juice, Hops -> Ale, Wheat -> Beer, Coffee Bean -> Coffee, honey -> Mead, tea leaves -> Green Tea.
- Cask (farmhouse cellar only): ages wine/cheese/ale through Silver/Gold/Iridescent quality.
- Cheese Press: milk -> Cheese. Loom: wool -> Cloth. Mayonnaise Machine: egg -> Mayonnaise. Oil Press: sunflowers/truffle -> Oil.
- Bee House: makes Honey every 4 days; flavored by the nearest flower.
- Charcoal Kiln, Furnace (ore + coal -> bars), Recycling Machine (trash -> resources), Seed Maker (crop -> seeds), Crystalarium (copies minerals), Lightning Rod, Worm Bin, Fish Smoker, Dehydrator (dried fruit/mushrooms), Mushroom Log, Slime Egg-Press, Bone Mill (fertilizer), Tapper.
- Artisan goods sell for much more than raw crops.

######################################################################
# 13. CRAFTING & COOKING
######################################################################
- Crafting menu (60+ recipes): sprinklers, chests (stack up to 36 slots, colorable), signs, fences (wood, stone, iron, hardwood), gates, paths (wood, gravel, cobblestone, stepping stones, brick), torches, lamps, scarecrows (and rare ones), machines above, dynamite, bait/tackle, fertilizers, totems (Warp Totems to Farm/Beach/Mountain/Desert), Staircase (skip a mine floor), Garden Pots, Wood Floors, Rain Totem.
- Recipes unlock from skills, friendship mail, shops and quests.
- Cooking: requires kitchen (house upgrade). 60+ original recipes from crops/fish/animal products, each restoring energy/health and many giving buffs (Farming+, Fishing+, Mining+, Luck+, Speed+, Max Energy+, Defense+, Attack+), with duration. Recipes learned from TV "Hollowmere Kitchen" show on Sundays, from NPC friendship mail, and from the Inn.
- Collections page tracks every item shipped, fish caught, recipe cooked, artifact/mineral donated.

######################################################################
# 14. BUILDINGS & HOUSE
######################################################################
Pell's Carpentry builds (cost in money + wood/stone/hardwood, takes 2–3 days, place with a ghost preview, can move/demolish later):
Coop/Big/Deluxe, Barn/Big/Deluxe, Silo, Well, Stable, Shed (big indoor space), Big Shed, Slime Hutch, Fish Pond, Mill (wheat -> flour, beet -> sugar, rice), Cabin (for co-op players), Shipping Bin extra, Obelisks (late game warps), Golden Clock (stops debris and fence decay; very expensive).
Farmhouse upgrades:
1. Kitchen + fridge, bigger room.
2. Nursery + bedroom (needed for children).
3. Cellar with casks.
Then renovations: extra rooms, dining room, attic, etc.
Decorating: buy furniture, wallpaper, flooring, rugs, windows, lamps, paintings, plants, beds, fireplaces from Pell's catalogue (rotating stock) and Zahra. Furniture placement with rotate and pick-up.

######################################################################
# 15. TOWNSPEOPLE (all original)
######################################################################
Each NPC has: name, age group, job, personality, home, daily schedule per season/weekday/weather, birthday, loved/liked/neutral/disliked/hated gifts, 2 gifts per week, unique dialogue lines per season/weather/heart level, and heart events (cutscenes) at 2, 4, 6, 8, 10 hearts. Friendship 0–10 hearts (250 points each); decays slightly if not talked to. Birthday gifts count 8x.

Marriage candidates (any player can date any of them; bouquet at 8 hearts, then Seashell Pendant proposal at 10 hearts; max 14 hearts after marriage):
1. Ivy Calder – sharp-witted journalist running the town newsletter. Loves: Coffee, Truffle Oil, Rainbow Shell.
2. Tobias Wren – shy woodworker apprentice at Pell's. Loves: Hardwood, Maple Syrup, Blackberry Cobbler.
3. Nadia Okafor – clinic nurse studying to be a doctor. Loves: Fruit Salad, Fairy Bloom, Ginger Tea.
4. Felix Marlowe – musician who plays at the Lantern Inn. Loves: Fruit Wine, Duskwhisker, Sunflower.
5. Rosalind "Roz" Harte – blacksmith's daughter, wants to be an adventurer. Loves: Ruby, Spicy Eel, Starfall Bar.
6. Kai Nakoa – surfer and lifeguard at Saltmarsh Beach. Loves: Coconut, Sashimi, Sunburst.
7. Elodie Fenn – librarian's niece, quiet astronomer. Loves: Frozen Tear, Moonpetal, Pumpkin Soup.
8. Silas Thorne – grumpy fisherman's son who restores old boats. Loves: Tuna, Pale Ale, Battery Cell.
9. June Ashby – the mayor's granddaughter, a baker. Loves: Strawberry, Cheese, Chocolate Cake.
10. Ronan Vale – Captain Vale's nephew, a monster researcher. Loves: Void Essence, Prismatic Shard, Pizza.

Other townspeople:
Mayor Wendell Ashby (kind, forgetful), Hazel Brightwater (seed shop), Bram Ironsides (blacksmith), Pell Graves (carpenter), Rowan Mills (rancher), Juniper Reed (fisher), Mira Oakhart (librarian & museum curator), Dr. Sana Iqbal (doctor), Odell & Bea Turner (innkeepers), Ezra Sol (hermit painter on the mountain), Captain Marta Vale (adventurers' lodge), Zahra Amin (Amberdune trader), Old Moss (traveling cart, Fridays & Sundays), kids Pip & Tillie Turner, Grandma Edith (knits, tells town history), Gus the mailman.
Special: Lumen, the shy forest spirit in The Hollow.

Marriage & family:
- Spouse moves into the farmhouse, gets a personal room, helps on the farm some mornings (waters crops, feeds animals, fixes fences), and has unique dialogue.
- After the nursery upgrade, up to 2 children (baby -> crawler -> toddler).
- Divorce option at the Mayor's Hall (with consequences).
- Platonic "Best Friend" path with a friendship ceremony as an alternative.

######################################################################
# 16. TOWN REVIVAL (MAIN PROGRESSION)
######################################################################
The Mayor gives the player the Revival Ledger. Six town landmarks are restored by delivering sets of items ("Donation Crates") plus money. Each crate has 4–8 slots that accept specific items; finishing crates gives rewards. Finishing a landmark plays a town cutscene and unlocks content:
1. River Bridge – seasonal forage crates -> unlocks the quarry and mountain shortcuts.
2. Founder's Greenhouse – crop crates per season -> unlocks the greenhouse.
3. Old Mill – artisan goods & animal product crates -> unlocks the Mill building and Rowan's advanced shop.
4. Tidewater Pier – fish crates (river, ocean, lake, night, crab pot) -> unlocks the pier, boat fishing, and Juniper's advanced tackle.
5. Railway Station – minerals, bars, and $25,000 -> train to Amberdune and Deeproot Cavern.
6. Lighthouse – rare items from every system -> airship to Skyreach Ruins.
Completing all six triggers the "Hollowmere Reborn" festival, new townspeople move in, and the town gets new decorations.

Also:
- Museum: donate artifacts (40+) and minerals (50+). Milestone rewards.
- Notice board: daily help-wanted requests (deliver item, kill monsters, catch fish) with money + friendship rewards. Special Orders board (weekly, multi-day quests with bigger rewards) after year 1 Fall.
- Quest log with main story, NPC quests, and secret quests (secret notes found while foraging lead to hidden treasures).
- Year 3 Spring: "Founder's Review" – Mayor scores the farm on earnings, skills, friendships, revival, collections, and marriage. Score 1–4 lanterns, with a reward statue per tier. Can retry each year.
- Perfection tracker: percentage completion of every collection, all friends at max, all landmarks, all buildings, etc. 100% unlocks the Founder's Statue on the farm.

######################################################################
# 17. FESTIVALS (2 per season, original)
######################################################################
Festivals take over the day (shops closed). The player walks in at the festival's start time; the festival is a special map with NPCs and minigames.
Spring 13: Kite Day – fly kites, kite-height contest minigame, festival shop with decorations.
Spring 24: Seedling Fair – flower crown contest, dance with your partner (ask at 4+ hearts).
Summer 11: Firefly Night – catch fireflies in jars on the beach, light lanterns.
Summer 28: Tidewater Regatta – boat race minigame, fishing-boat parade.
Fall 16: Harvest Lantern Parade – lantern parade, grange display judging (fill a 9-slot display with your best items for points).
Fall 27: Giant Gourd Weigh-In – bring your heaviest pumpkin/giant crop, corn maze with hidden prizes.
Winter 8: Ice Carving Contest – carving minigame, ice fishing competition.
Winter 25: Long Night Bonfire – the whole town gathers, the Mayor reads the year in review, NPCs give the player gifts based on friendship.

######################################################################
# 18. SHOPS & ECONOMY
######################################################################
- Hazel's Seed Shop (9 AM–5 PM, closed Wednesday): seasonal seeds, fertilizer, saplings, backpack upgrades (24 -> 36 slots), wallpaper.
- Bram's Forge (9 AM–4 PM): ore, coal, tool upgrades, geode cracking.
- Pell's Carpentry (9 AM–5 PM, closed Tuesday): wood, stone, buildings, house upgrades, furniture catalogue.
- Rowan's Ranch (9 AM–4 PM): animals, hay, supplies.
- Juniper's Bait & Tackle (9 AM–5 PM): rods, bait, tackle, crab pots.
- The Lantern Inn (noon–midnight): cooked food, drinks, a few recipes, a rotating "Special of the Day", jukebox, arcade minigame cabinet.
- Clinic: medicine, energy tonic.
- Captain Vale's Lodge: weapons, boots, rings.
- Zahra's Oddities (Amberdune): rare seeds, Skyreach crops, rotating exotic items.
- Old Moss's Cart (Fri & Sun, Whisperwood): 10 random rare items at random prices.
- Prices scale with quality; selling to shops gives 50% unless the shop buys that category.
- Shipping bin pays the next morning with a sales summary screen grouped by category.

######################################################################
# 19. UI & MENUS
######################################################################
- HUD: top-right date/season/weekday/weather/clock panel with a sun/moon dial, money counter, energy and health bars, buff icons, quest-complete popups, item pickup feed, mini-map in mines showing floor number.
- Menu tabs: Inventory (36 slots + equipment slots: hat, shirt, pants, boots, 2 rings, trash can), Skills, Social (all NPC hearts, birthdays, gifts given this week), Map (shows player and NPC locations), Crafting, Cooking, Collections, Quests, Options, Exit.
- Character creator: name, farm name, favorite thing, skin tone, hair (many styles/colors), eyes, shirt, pants, accessories, pet choice, farm layout.
- Wardrobe and dressers to change outfits; tailoring later with cloth + dye.
- Dialogue box with portrait, name, typewriter text, choices; portraits change with emotion.
- Calendar page on the shop board showing birthdays and festivals.
- TV channels: Weather, Fortune Hour, Hollowmere Kitchen (recipes), Farm Tips.
- Mailbox: letters from NPCs (often with items/recipes), shop notices, festival reminders.
- Options: music/SFX volume, UI scale, zoom, hotbar style, controls remap, pixel scale.

######################################################################
# 20. MULTIPLAYER
######################################################################
- Up to 4 players share the host's farm (co-op) in one server. Extra players build cabins.
- Shared or separate money (host setting at farm creation).
- Each player has their own inventory, skills, relationships, energy, health; players can marry each other.
- Time passes for everyone; day ends when all sleep.
- Remote events are validated: ownership, range, cooldowns, item counts.
- Chat emotes and an emote wheel.

######################################################################
# 21. SAVING
######################################################################
- One save per farm, stored with DataStoreService (the host's save holds the farm; each player has their own personal profile data too).
- Chunk the save if it grows big (farm tiles, buildings, NPC friendship, collections, quests, mail, inventory, chests). Compress tile data (run-length or a per-map dictionary). Stay well below 4 MB per key.
- Save every night, on leave, and on BindToClose. Keep the last 3 backups (versioned keys) and add a save version number with migration functions for future updates.
- If loading fails, never overwrite the save; tell the player.
- Several farm save slots per player from the title screen.

######################################################################
# 22. CODE ARCHITECTURE
######################################################################
- ReplicatedStorage: Config (all numbers), Items database (every item: id, name, category, price, sprite, edible values, buffs), Crops, Fish, Monsters, Recipes, NPCs (data + schedules + dialogue tables), Festivals, Maps, Sprites, Sounds, shared utilities, Remotes.
- ServerScriptService: GameClock, WorldState, FarmService, InventoryService, ShopService, NPCService (schedules, pathfinding on tile grid), FriendshipService, QuestService, MiningService (procedural floors), CombatService, FishingService, AnimalService, MachineService, BuildingService, FestivalService, MailService, SaveService, MultiplayerService.
- StarterPlayerScripts: Renderer, Camera, Input (PC/mobile/gamepad), Player movement + animation, UI controllers per menu, Dialogue, Minigames (fishing, kites, boat race, ice carving), Audio.
- The server is the authority for money, items, time, crops, combat damage, and loot. The client only predicts movement and animation.
- Data-driven content: adding a crop/fish/NPC/recipe means adding a table entry, not new code.
- Modules under ~400 lines, clear comments, no deprecated APIs, type annotations where useful.
- A developer debug panel (only for me, by UserId): set time/date/season, give items, give money, warp to maps, max friendship, skip floors.

######################################################################
# 23. BUILD PHASES (build ONE phase per request)
######################################################################
PHASE 1  – Engine: 2D renderer, maps, layers, camera, movement, animation, collision, warps, placeholder art, input for PC/mobile/gamepad, debug panel.
PHASE 2  – Time, calendar, weather, energy, sleep, day transition, HUD.
PHASE 3  – Items database, inventory, hotbar, menus, tooltips, chests, trash.
PHASE 4  – Farming: tools, soil, watering, all crops, quality, fertilizer, scarecrows, sprinklers, crows, withering.
PHASE 5  – Economy: shipping bin, sales summary, shops with hours, money.
PHASE 6  – Saving & save slots, title screen, character creator, farm layouts, pet choice.
PHASE 7  – Foraging, trees, tappers, artifact spots.
PHASE 8  – Fishing minigame, all fish, rods, bait/tackle, crab pots.
PHASE 9  – Mines (120 floors), ores, geodes, combat, weapons, monsters, health, fainting, elevator.
PHASE 10 – Skills, XP, level-ups, specializations.
PHASE 11 – Crafting & machines & artisan goods.
PHASE 12 – Cooking, kitchen, buffs, TV channels.
PHASE 13 – Buildings, farmhouse upgrades, decorating, furniture catalogue.
PHASE 14 – Animals, coops, barns, pets, horse.
PHASE 15 – NPCs: schedules, dialogue, gifts, friendship, mail, social menu.
PHASE 16 – Heart events, dating, marriage, children, best friend path.
PHASE 17 – Town Revival Ledger, museum, notice board, quests, special orders.
PHASE 18 – Festivals and their minigames.
PHASE 19 – Amberdune, Deeproot Cavern, Skyreach Ruins, The Hollow, late-game content, Founder's Review, perfection tracker.
PHASE 20 – Multiplayer co-op polish, cabins, shared/separate money, emotes.
PHASE 21 – Balance pass, performance pass on mobile, bug fixing, final polish.

Start with PHASE 1 now. Ask me before making any big design change.
]==========]

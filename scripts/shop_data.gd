extends RefCounted
# The station's shops, prices, geodes, drinks, cooking and wearables (Zachary, 23 Nov 2026).
# Reviewed in the Sheet "Echo Landing price sheet (draft, 23 Nov)": https://claude.ai/artifact/UB9Gc7Q2wRcLzdWekgpzU2
#
# Selling: every item has one VALUE (credits). The shop that buys its kind (BUYS) pays all of it, and so does the
# shipping crate (Zachary: "shipping bin pays most"). Bram's counter takes anything on the list, at BRAM_RATE.
# Buying: shops charge more than anything is worth, so buying something back is never a profit. Stock has no
# limit (Zachary, 23 Nov: "everything can be inf buying if you got the money").
# Shops open by talking to the keeper while they are at work (main.gd _shop_offer); the screen is the datapad's
# Shop page (datapad/datapad.gd _shop), fed by scripts/shops.gd.

const BRAM_RATE := 0.8

# What each item is worth. Relics are not on the list: they are for Tar'Besh's museum.
const VALUE := {
	# ore and rock (Tikka)
	"stone": 1, "iron_ore": 5, "copper_ore": 7, "aluminium_ore": 10, "gold_ore": 40, "titanium_ore": 25, "carbon": 6,
	"silica_sand": 4, "lithium_salts": 30, "sulphur": 15, "basalt_core": 60,
	# bars and parts (Tikka)
	"iron_bar": 12, "copper_bar": 18, "aluminium_bar": 35, "steel_bar": 32, "gold_bar": 90, "titanium_bar": 60,
	"hull_plate": 42, "coil_wire": 42, "glass_pane": 12, "refined_silicon": 30, "brick": 5, "magnet": 50, "motor": 140,
	"precision_lens": 160, "high_density_core": 600,
	# salvage (Tikka)
	"scrap": 2, "circuit_board": 45, "lithium_cell": 35, "rare_earths": 25, "helium_3": 80, "cobalt_60": 70,
	# creature drops (Sesska)
	"chitin": 6, "hide": 10,
	# crops and cooking (Jasper)
	"crater_potato": 18, "moon_wheat": 10, "star_tomato": 30, "flour": 10, "milk_powder": 3,
	"moon_wheat_bread": 32, "crater_potato_mash": 46, "star_tomato_soup": 68, "mess_hall_stew": 80, "station_breakfast": 70,
	# the hotel kitchen (29 Nov): the new vegetables, synth protein from the protein synthesizer, and the French dishes
	"void_onion": 20, "moon_leek": 26, "dust_carrot": 14, "sky_bean": 22, "star_aubergine": 34, "ion_pepper": 30,
	"synth_protein": 70, "croissant": 35, "french_onion_soup": 85, "quiche_aux_poireaux": 80, "ratatouille": 130,
	"creme_brulee": 70, "cassoulet": 170, "bouillabaisse": 190, "space_bourguignon": 260,
	# Moro's fish (until there's fishing) and Rusk's cooking wine
	"cave_trout": 30, "thermal_crayfish": 40, "cooking_wine": 12,
	# the seasonal fish and Moro's fish dishes (30 Nov), and the fish tank
	"lily_sunfish": 25, "frostfin_dace": 40, "glow_tetra": 45, "rime_sculpin": 80, "amber_darter": 40,
	"dusk_salmon": 140, "sunscale_pike": 130, "rimefin_cisco": 75,
	"smoked_trout": 110, "perch_chowder": 120, "carp_cakes": 90, "plank_salmon": 260, "pike_pie": 240, "fish_tank": 260, "oath_crest": 500, "shed_scale": 20, "derby_trophy": 400,
	# ice (Rusk); Ilsa's vine, from Rusk's 8 (23 Nov): grapes (Jasper buys them), and the wine Rusk's cask makes from
	# them (nobody buys it at full value but the shipping crate: Bram's cousins on the trade lanes)
	"ice": 6, "nebula_grape": 45, "nebula_wine": 350,
	# gems, minerals and geodes (Job)
	"quartz": 12, "thermal_quartz": 45, "moon_opal": 60, "crater_garnet": 90, "void_sapphire": 140,
	"lunar_agate": 20, "anorthosite": 18, "moon_olivine": 25, "regolith_jasper": 22, "ilmenite": 45, "selenite_rose": 50,
	"armalcolite": 120, "orange_glass": 40, "spinel": 45, "basalt_glass": 35, "fire_opal": 85, "tranquillityite": 110,
	"geode": 5, "cavern_geode": 10,
	# Tobbin's planks (after his 4); nobody buys them back but Bram and the crate
	"real_wood": 40,
	# Everlight Falls (29 Nov): its wood, forage and Nightfall's drops (Okko and Corvin)
	"hardwood": 12, "resin": 15, "duskwood_sapling": 25, "glow_moss": 10, "sun_lily": 20, "ember_aster": 15,
	"bio_plankton": 18, "shade_silk": 20,
	# Corvin's goods (30 Nov): what they fetch if you sell them on
	"dusk_table": 120, "dusk_chair": 50, "dusk_bed": 180, "dusk_wardrobe": 160, "dusk_bench": 80, "lantern_post": 70,
	"moss_lamp": 90, "crystal_lamp": 140, "ward_lamp": 150, "flower_frame": 70, "silk_curtains": 160,
	"everlight_painting": 180, "firefly_jar": 50, "wind_chime": 90, "nightwood_carving": 480, "glowmoth_case": 360,
	"singing_crystal": 560, "gloam_pearl": 600, "sun_lily_seeds": 12, "ember_aster_seeds": 16,
	# the gloak (4 Dec): rarer than duskwood, only past Nightfall's root gate
	"gloak_wood": 30, "gloak_table": 180, "gloak_chair": 80, "gloak_bed": 260, "gloak_bookcase": 200,
	"gloak_nightstand": 90, "gloak_lamp": 110, "gloak_planter": 120,
	# the Glare (9 Dec): the day side's crystal and creature parts, and Precursor ore (the deep caverns too, 10 Dec)
	"precursor_ore": 120, "precursor_alloy": 750, "sun_crystal": 40, "precursor_shard": 900,
	"sunstone": 120, "sun_garnet": 180, "dawn_opal": 260, "glass_carapace": 25, "cinder_hide": 35, "ember_dust": 20, "sentinel_core": 120,
	"kindler_spark": 0, "sun_lamp": 260,
	"gloak_panelling": 110, "moonquilt_paper": 80, "gloak_leaf_paper": 80, "nightfall_stripe": 85,
	"gloak_boards": 6, "gloak_herringbone": 9, "nightstone_pavers": 5, "gloak_chip_path": 3,
	# fish (Moro, 29 Nov); the rod and bait are worth little second-hand
	"fishing_rod": 100, "bait": 1, "duskwood_rod": 500, "crystal_rod": 1500, "glow_bait": 5,
	"moon_carp": 40, "ghost_koi": 160, "blind_cavefish": 45, "lantern_eel": 190,
	"abyssal_king_crab": 320, "ancient_coelacanth": 800, "dusk_trout": 40, "twilight_perch": 45, "moonscale_char": 95,
	"duskfin": 450,
	# the crafted rings (10 Dec): a quarter more than what goes into them
	"agate_ring": 70, "olivine_ring": 85, "jasper_ring": 80, "anorthosite_ring": 60, "ilmenite_ring": 130,
	"bead_ring": 170, "basalt_ring": 130, "selenite_ring": 175, "moon_opal_ring": 190, "spinel_ring": 225,
	"garnet_ring": 225, "fire_opal_ring": 220, "tranquil_ring": 250, "void_sapphire_ring": 250, "armalcolite_ring": 225,
	"pearl_ring": 860, "sunstone_ring": 1090, "sun_garnet_ring": 1160, "dawn_ring": 1360,
}

# Who pays full value for what. Bram is the general dealer: he buys anything in VALUE, at BRAM_RATE.
const BUYS := {
	"Tikka": ["stone", "iron_ore", "copper_ore", "aluminium_ore", "gold_ore", "titanium_ore", "carbon", "silica_sand",
		"lithium_salts", "sulphur", "basalt_core", "iron_bar", "copper_bar", "aluminium_bar", "steel_bar", "gold_bar",
		"titanium_bar", "hull_plate", "coil_wire", "glass_pane", "refined_silicon", "brick", "magnet", "motor",
		"precision_lens", "high_density_core", "scrap", "circuit_board", "lithium_cell", "rare_earths", "helium_3", "cobalt_60",
		"precursor_ore", "precursor_alloy"],
	"Jasper": ["crater_potato", "moon_wheat", "star_tomato", "nebula_grape", "flour", "moon_wheat_bread", "crater_potato_mash",
		"star_tomato_soup", "mess_hall_stew", "station_breakfast", "void_onion", "moon_leek", "dust_carrot", "sky_bean",
		"star_aubergine", "ion_pepper", "synth_protein", "croissant", "french_onion_soup", "quiche_aux_poireaux", "ratatouille",
		"creme_brulee", "cassoulet", "bouillabaisse", "space_bourguignon"],
	"Sesska": ["chitin", "hide", "glass_carapace", "cinder_hide", "sentinel_core"],
	"Rusk": ["ice"],
	"Okko": ["hardwood", "resin", "duskwood_sapling"],
	"Corvin": ["sun_lily", "ember_aster", "bio_plankton", "glow_moss", "shade_silk", "sun_crystal", "glass_carapace",
		"cinder_hide", "ember_dust"],
	"Moro": ["cave_trout", "thermal_crayfish", "moon_carp", "ghost_koi", "blind_cavefish", "lantern_eel",
		"abyssal_king_crab", "ancient_coelacanth", "dusk_trout", "twilight_perch", "moonscale_char", "duskfin",
		"lily_sunfish", "frostfin_dace", "glow_tetra", "rime_sculpin", "amber_darter", "dusk_salmon", "sunscale_pike",
		"rimefin_cisco"],
	"Job": ["quartz", "thermal_quartz", "moon_opal", "crater_garnet", "void_sapphire", "lunar_agate", "anorthosite",
		"moon_olivine", "regolith_jasper", "ilmenite", "selenite_rose", "armalcolite", "orange_glass", "spinel",
		"basalt_glass", "fire_opal", "tranquillityite", "geode", "cavern_geode", "sun_crystal", "sunstone", "sun_garnet", "dawn_opal",
		"precursor_shard"],
}

# What each shop sells: [item, price, unlock]. Unlocks are checked by shops.gd unlocked(): "" is always;
# "later" is for things whose system isn't built yet (they stay hidden).
# Recipes are "recipe:<dish>": buying one teaches it (shops.gd known_recipes) instead of giving an item.
const STOCK := {
	"Bram": [["crater_potato_seeds", 8, ""], ["moon_wheat_seeds", 4, ""], ["star_tomato_seeds", 70, ""],
		# the hotel kitchen's vegetables (29 Nov)
		["dust_carrot_seeds", 7, ""], ["void_onion_seeds", 10, ""], ["moon_leek_seeds", 14, ""],
		["sky_bean_seeds", 50, ""], ["ion_pepper_seeds", 65, ""], ["star_aubergine_seeds", 80, ""],
		["ration", 15, ""], ["hydro_bed", 350, ""], ["fishing_rod", 400, "fishing"], ["bait", 6, "fishing"],
		# decorations (10 Dec): salvage and station bits, and each festival's piece once you've been to it
		["crate_stack", 60, ""], ["barrel", 45, ""], ["recycling_bin", 50, ""], ["notice_board", 90, ""], ["poster", 40, ""],
		["hazard_barrier", 25, ""], ["hazard_beacon", 80, ""], ["moogli_paper_lantern", 70, ""],
		["landing_day_moon_banner", 150, "fest_landing_day"], ["refugee_night_lantern", 150, "seen:refugee_night"]],
	"Tikka": [["iron_bar", 30, ""], ["copper_bar", 45, ""], ["carbon", 15, ""], ["steel_bar", 80, ""],
		["hull_plate", 105, ""], ["coil_wire", 105, ""], ["circuit_board", 115, "flown"], ["lithium_cell", 90, "flown"],
		["blaster_pack", 60, "blaster"], ["tool_rack", 120, ""]],
	"Rusk": [["house_tea", 15, ""], ["iced_moon_tea", 20, ""], ["ginger_brew", 28, ""], ["spacer_fizz", 35, ""],
		["night_watch", 40, ""], ["anchor_tonic", 45, ""], ["captains_reserve", 80, ""], ["cooking_wine", 30, ""],
		["garden_cordial", 50, "later"], ["comet_float", 60, "later"], ["jukebox", 1500, ""]],
	"Jasper": [["ration", 12, ""], ["moon_wheat_bread", 48, ""], ["crater_potato_mash", 69, ""],
		["star_tomato_soup", 100, ""], ["station_breakfast", 105, ""], ["mess_hall_stew", 120, ""],
		["flour", 25, ""], ["milk_powder", 8, ""],
		["recipe:moon_wheat_bread", 100, ""], ["recipe:crater_potato_mash", 120, ""], ["recipe:station_breakfast", 140, ""],
		["recipe:mess_hall_stew", 150, ""], ["recipe:star_tomato_soup", 180, ""],
		# the hotel's bigger kitchen: French cooking (Zachary: "beuf borgingion best dish in the game")
		["recipe:croissant", 200, "hotel_kitchen"], ["recipe:french_onion_soup", 220, "hotel_kitchen"],
		["recipe:quiche_aux_poireaux", 240, "hotel_kitchen"], ["recipe:ratatouille", 260, "hotel_kitchen"],
		["recipe:creme_brulee", 300, "hotel_kitchen"], ["recipe:cassoulet", 320, "hotel_kitchen"],
		["recipe:bouillabaisse", 380, "hotel_kitchen"], ["recipe:space_bourguignon", 600, "hotel_kitchen_8_hearts"]],
	"Sesska": [["knit_cap", 45, ""], ["woven_scarf", 45, ""], ["work_shirt", 65, ""], ["woven_shawl", 110, ""],
		["station_coat", 140, ""], ["silk_coat", 280, "sesska_silk"],
		["floor_cushion", 60, ""], ["banner", 120, ""], ["rug", 220, ""]],
	"Ix'ali": [["shed_scale", 250, "partner"], ["hard_hat", 70, ""], ["padded_vest", 110, ""], ["work_boots", 90, ""],
		["spear_rack", 180, ""], ["armour_stand", 240, ""]],
	"Maren": [["medpack", 40, ""]],
	# Tobbin's furniture (Zachary, 24 Nov: "he will sell a bunch of furniture in his shop"): the hotel's furniture
	# ready-made, at about two and a half times what it costs to craft; real-wood planks after his 4
	"Tobbin": [["guest_bed", 120, ""], ["fine_guest_bed", 300, ""], ["guest_armchair", 90, ""], ["guest_dresser", 160, ""],
		["guest_wardrobe", 230, ""], ["guest_desk", 160, ""], ["bedside_lamp", 75, ""], ["guest_bookshelf", 180, ""],
		["potted_plant", 50, ""], ["small_fern", 35, ""], ["berry_rug", 110, ""], ["real_wood", 60, "tobbin_wood"],
		# his wood furniture line (30 Nov): once Okko's duskwood reaches the station (the Warden's Kindling bundle),
		# Tobbin makes Everlight's duskwood pieces too, and sells the wood itself
		["dusk_table", 260, "timber"], ["dusk_chair", 110, "timber"], ["dusk_bench", 180, "timber"],
		["dusk_bed", 400, "timber"], ["dusk_wardrobe", 360, "timber"], ["hardwood", 45, "timber"],
		# decorations (10 Dec): his outdoor and café furniture, and a couple of lamps
		["patio_chair", 60, ""], ["patio_table", 90, ""], ["bistro_chair", 70, ""], ["bistro_table", 110, ""],
		["park_bench", 140, ""], ["picnic_bench", 120, ""], ["picnic_table", 160, ""], ["coffee_table", 150, ""],
		["floor_lamp", 130, ""], ["desk_lamp", 90, ""], ["duskwood_bench", 180, "timber"]],
	# Everlight Falls (29 Nov, docs: echo-landing-everlight-cast). Okko: axes and wood at the saw shed. Corvin: only
	# things made or grown on Everlight (his duskwood furniture recipes come when crafting them is built). Moro:
	# tea at the stream bar, the rod and bait, and he buys every fish (29 Nov). He still sells the cave trout and
	# thermal crayfish the bouillabaisse needs, for anyone who'd rather not fish.
	"Okko": [["axe", 250, ""], ["steel_axe", 900, ""], ["hardwood", 30, ""], ["duskwood_sapling", 60, ""],
		["duskwood_tree", 1200, ""]],
	# Corvin (30 Nov, Zachary: "sounds right"): plans that teach Everlight furniture, lights and decor; a few pieces
	# ready-made; Everlight's flower seeds; and one rare piece from Nightfall, a different one each week
	"Corvin": [["duskwood_sapling", 80, ""], ["resin", 35, ""], ["glow_moss", 25, ""], ["sun_lily", 45, ""],
		["sun_lily_seeds", 30, ""], ["ember_aster_seeds", 40, ""],
		["plan:plan_dusk_dining", 250, ""], ["plan:plan_dusk_storage", 300, ""], ["plan:plan_dusk_bed", 350, ""],
		["plan:plan_lantern_post", 150, ""], ["plan:plan_moss_lamp", 200, ""], ["plan:plan_crystal_lamp", 400, ""],
		["plan:plan_flower_frame", 150, ""], ["plan:plan_ward_lamp", 500, "ward"], ["plan:plan_silk_curtains", 300, "hunt"],
		# the gloak set (4 Dec), once you've felled a gloak in Nightfall's deep sectors
		["plan:plan_gloak_dining", 400, "gloak"], ["plan:plan_gloak_bedroom", 500, "gloak"], ["plan:plan_gloak_study", 450, "gloak"],
		["plan:plan_gloak_papers", 400, "gloak"], ["plan:plan_gloak_floors", 300, "gloak"],
		["firefly_jar", 120, ""], ["wind_chime", 220, ""], ["everlight_painting", 450, ""],
		["everlight_firefly_jar", 90, ""], ["lumen_fungus", 800, "hunt"],
		["nightwood_carving", 1200, "week:0"], ["glowmoth_case", 900, "week:1"], ["gloam_pearl", 1500, "week:2"],
		["singing_crystal", 1400, "week:3"]],
	# rods and bait (30 Nov, Zachary: "morro sells better poles and bait"); the crystal rod after the ward lamps
	"Moro": [["fishing_rod", 300, ""], ["duskwood_rod", 1500, ""], ["crystal_rod", 4500, "ward"], ["bait", 4, ""],
		["glow_bait", 15, ""], ["house_tea", 15, ""], ["iced_moon_tea", 20, ""],
		["cave_trout", 75, ""], ["thermal_crayfish", 100, ""],
		# his fish recipes and a fish tank for the hotel (30 Nov)
		["recipe:smoked_trout", 150, ""], ["recipe:carp_cakes", 150, ""], ["recipe:perch_chowder", 200, ""],
		["recipe:pike_pie", 300, ""], ["recipe:plank_salmon", 350, ""], ["fish_tank", 650, ""]],
}

# The shops' names on the screen, and a line from the keeper when it opens.
const TITLES := {
	"Bram": "Bram's Sundries", "Tikka": "Engineering stores", "Rusk": "Rusk's bar", "Jasper": "The mess hall",
	"Sesska": "Sesska's weaving", "Ix'ali": "The armoury", "Maren": "The medbay", "Job": "Job's geode bench",
	"Tobbin": "Tobbin's furniture",
	"Okko": "Okko's saw shed", "Corvin": "Corvin's stall", "Moro": "Moro's stream bar",
}

# ---------------------------------------------------------------- tool upgrades (Tikka, Engineering)
# Zachary, 24 Nov: "an upgrade section to Tikka in engineering where if you have the materials and scrip upgrade
# your tools to the next level". basic -> steel -> titanium -> Precursor. [tool you have, what it becomes, scrip,
# materials]. Tikka takes the old tool and hands back the new one straight away, in the same hotbar slot.
const UPGRADES := [
	["laser", "steel_laser", 500, {"steel_bar": 5}],
	["steel_laser", "titanium_laser", 1500, {"titanium_bar": 5, "circuit_board": 1}],
	# Precursor grade (10 Dec, Zachary): Precursor alloy, poured from Precursor ore (the deep caverns, and more in the Glare)
	["titanium_laser", "precursor_laser", 5000, {"precursor_alloy": 5}],
	["hoe", "steel_hoe", 500, {"steel_bar": 5}],
	["steel_hoe", "titanium_hoe", 1500, {"titanium_bar": 5}],
	["titanium_hoe", "precursor_hoe", 5000, {"precursor_alloy": 5}],
	["watering_can", "steel_can", 500, {"steel_bar": 5}],
	["steel_can", "titanium_can", 1500, {"titanium_bar": 5}],
	["titanium_can", "precursor_can", 5000, {"precursor_alloy": 5}],
	# the blaster from floor 40's cache (2 Dec; Zachary: "upgrades later at tikk'as for increase dmg and ammo"): each
	# step raises its damage and the shots in a pack together (ItemData "damage", "shots")
	["blaster", "titanium_blaster", 1500, {"titanium_bar": 5, "circuit_board": 1}],
	["titanium_blaster", "precursor_blaster", 5000, {"precursor_alloy": 5, "circuit_board": 1}],
]

# ---------------------------------------------------------------- geodes (Job cracks them)
# A geode turns up as you cut rock or ore in the mine and the north tunnels (GEODE_CHANCE a cut); the caverns'
# geode veins give cavern geodes. Job opens them for a fee. Each roll: [chance, items, low, high].
const GEODE_CHANCE := 0.04
const CRACK_FEE := {"geode": 15, "cavern_geode": 30}
const GEODE_ROLLS := {
	"geode": [[0.15, ["stone"], 3, 5], [0.12, ["iron_ore"], 2, 4], [0.10, ["copper_ore"], 2, 4], [0.08, ["quartz"], 1, 2],
		[0.40, ["lunar_agate", "anorthosite", "moon_olivine", "regolith_jasper"], 1, 1],
		[0.12, ["moon_opal", "ilmenite", "selenite_rose"], 1, 1], [0.03, ["armalcolite"], 1, 1]],
	"cavern_geode": [[0.15, ["iron_ore"], 2, 4], [0.12, ["gold_ore"], 1, 2], [0.10, ["titanium_ore"], 2, 2],
		[0.08, ["lithium_salts"], 1, 1], [0.40, ["orange_glass", "spinel", "basalt_glass"], 1, 1],
		[0.12, ["crater_garnet", "fire_opal", "tranquillityite"], 1, 1], [0.03, ["void_sapphire"], 1, 1]],
}

# ---------------------------------------------------------------- drinks
# One drink effect at a time; a new drink replaces it. [seconds, speed x, tool energy x, damage x]
const DRINK_EFFECTS := {
	"spacer_fizz": [120.0, 1.1, 1.0, 1.0],
	"night_watch": [120.0, 1.0, 0.5, 1.0],
	"anchor_tonic": [120.0, 0.9, 1.0, 0.85],
}

# ---------------------------------------------------------------- cooking
# Cooked at the kitchenette in your apartment, once you know the recipe. The hotel kitchen cooks the same recipes
# for the guests' lunch, from its pantry (scripts/hotel.gd).
const COOKING := [
	# Zachary, 29 Nov: "most recipes should just use one of every ingredient, dont make them too hard to craft"
	{"makes": "moon_wheat_bread", "needs": {"moon_wheat": 1}},
	{"makes": "crater_potato_mash", "needs": {"crater_potato": 1, "milk_powder": 1}},
	{"makes": "star_tomato_soup", "needs": {"star_tomato": 1, "milk_powder": 1}},
	{"makes": "mess_hall_stew", "needs": {"crater_potato": 1, "star_tomato": 1, "moon_wheat": 1}},
	{"makes": "station_breakfast", "needs": {"moon_wheat_bread": 1, "crater_potato": 1, "milk_powder": 1}},
	# The hotel's French dishes (29 Nov; Jasper sells the recipes once the hotel is open), no garlic. The meat is synth
	# protein from the protein synthesizer; the fish are Moro's; the wine is Rusk's.
	{"makes": "croissant", "needs": {"flour": 1, "milk_powder": 1}},
	{"makes": "french_onion_soup", "needs": {"void_onion": 1, "moon_wheat_bread": 1}},
	{"makes": "quiche_aux_poireaux", "needs": {"moon_leek": 1, "flour": 1, "milk_powder": 1}},
	{"makes": "ratatouille", "needs": {"star_aubergine": 1, "ion_pepper": 1, "star_tomato": 1}},
	{"makes": "creme_brulee", "needs": {"milk_powder": 1, "sun_fig": 1}},
	{"makes": "cassoulet", "needs": {"sky_bean": 1, "synth_protein": 1, "void_onion": 1}},
	{"makes": "bouillabaisse", "needs": {"cave_trout": 1, "thermal_crayfish": 1, "star_tomato": 1}},
	{"makes": "space_bourguignon", "needs": {"synth_protein": 1, "dust_carrot": 1, "cooking_wine": 1}},
	# Moro's fish dishes (30 Nov; he sells the recipes at the stream bar)
	{"makes": "smoked_trout", "needs": {"dusk_trout": 1, "hardwood": 1}},
	{"makes": "carp_cakes", "needs": {"moon_carp": 1, "flour": 1}},
	{"makes": "perch_chowder", "needs": {"twilight_perch": 1, "crater_potato": 1, "milk_powder": 1}},
	{"makes": "pike_pie", "needs": {"sunscale_pike": 1, "flour": 1, "milk_powder": 1}},
	{"makes": "plank_salmon", "needs": {"dusk_salmon": 1, "hardwood": 1}},
]
# The French dishes' names, for the recipe rows before you know them.
const RECIPE_NAMES := {
	"croissant": "Croissants", "french_onion_soup": "French onion soup", "quiche_aux_poireaux": "Quiche aux poireaux",
	"ratatouille": "Ratatouille", "creme_brulee": "Crème brûlée", "cassoulet": "Cassoulet",
	"bouillabaisse": "Bouillabaisse", "space_bourguignon": "Boeuf bourguignon",
	"smoked_trout": "Smoked dusk trout", "carp_cakes": "Carp cakes", "perch_chowder": "Perch chowder",
	"pike_pie": "Pike pie", "plank_salmon": "Plank-roast salmon",
}

# ---------------------------------------------------------------- wearables
# Armour goes in the gear page's Head, Armour and Boots slots; clothes in the Hat and Outfit slots, which show over
# the armour. "defence" points each give a 10% chance to shrug off a point of damage (up to 60%).
const WEAR := {
	"hard_hat": ["head", 1], "padded_vest": ["armor", 2], "work_boots": ["boots", 1],
	"survey_boots": ["boots", 1], "survey_armour": ["armor", 3], "leech_ring": ["ring", 0],     # the mine's caches
	"glare_visor": ["head", 2], "sunstride_boots": ["boots", 2], "sunfire_ring": ["ring", 0], "precursor_plate": ["armor", 5],  # the Glare's
	# the crafted rings (10 Dec): defence where they give it, their other effects in RING_EFFECTS
	"agate_ring": ["ring", 1], "olivine_ring": ["ring", 0], "jasper_ring": ["ring", 0], "anorthosite_ring": ["ring", 0],
	"ilmenite_ring": ["ring", 0], "bead_ring": ["ring", 0], "basalt_ring": ["ring", 2], "selenite_ring": ["ring", 0],
	"moon_opal_ring": ["ring", 0], "spinel_ring": ["ring", 0], "garnet_ring": ["ring", 0],
	"fire_opal_ring": ["ring", 0], "tranquil_ring": ["ring", 0], "void_sapphire_ring": ["ring", 0],
	"armalcolite_ring": ["ring", 0], "pearl_ring": ["ring", 0], "sunstone_ring": ["ring", 0],
	"sun_garnet_ring": ["ring", 0], "dawn_ring": ["ring", 1],
	"knit_cap": ["hat", 0], "woven_scarf": ["hat", 0],
	"work_shirt": ["outfit", 0], "woven_shawl": ["outfit", 0], "station_coat": ["outfit", 0], "silk_coat": ["outfit", 0],
}


# What a crafted ring does besides defence (10 Dec), read through main.gd ring_bonus(key). Keys: farm, forage,
# mine_extra (added to the skills' extra-piece chances), mine_energy (share of cutting energy saved), geode and
# treasure (more often by that share), xp (skill XP), fish (dial zones wider), speed (walking), hp (hearts), blade
# (damage), energy (bar length), gem_ship (gems and minerals ship for more), gift (friendship from gifts). Two rings
# with the same effect add up; two of the same ring count twice.
const RING_EFFECTS := {
	"olivine_ring": {"farm": 0.1},
	"jasper_ring": {"forage": 0.1},
	"anorthosite_ring": {"mine_energy": 0.1},
	"ilmenite_ring": {"geode": 0.5},
	"bead_ring": {"treasure": 1.0},
	"selenite_ring": {"xp": 0.1},
	"moon_opal_ring": {"fish": 0.1},
	"spinel_ring": {"speed": 0.08},
	"garnet_ring": {"hp": 1},
	"fire_opal_ring": {"blade": 1},
	"tranquil_ring": {"energy": 30},
	"void_sapphire_ring": {"mine_extra": 0.15},
	"armalcolite_ring": {"gem_ship": 0.2},
	"pearl_ring": {"gift": 0.2},
	"sunstone_ring": {"mine_energy": 0.25},
	"sun_garnet_ring": {"hp": 2},
	"dawn_ring": {"hp": 1, "speed": 0.08, "xp": 0.1},
}

static func value(item: String) -> int:
	return int(VALUE.get(item, 0))


# What a shop pays for one: full value where it buys that kind, Bram's rate at his counter, else 0.
static func pays(shop: String, item: String) -> int:
	if not VALUE.has(item):
		return 0
	if BUYS.get(shop, []).has(item):
		return value(item)
	if shop == "Bram":
		return maxi(1, int(floor(value(item) * BRAM_RATE)))
	return 0


static func cooking_for(dish: String) -> Dictionary:
	for r in COOKING:
		if str(r["makes"]) == dish:
			return r
	return {}

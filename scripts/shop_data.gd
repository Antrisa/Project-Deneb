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
const FishItems = preload("res://scripts/item_data.gd")     # for "any fish" (fish_order)

# What each item is worth. Relics are not on the list: they are for Tar'Besh's museum.
const VALUE := {
	# ore and rock (Tikka). Economy pass, 10 Dec: ore is cheap and a bar is worth about twice its ore (smelting pays)
	"stone": 1, "iron_ore": 2, "copper_ore": 3, "aluminium_ore": 6, "gold_ore": 12, "titanium_ore": 8, "carbon": 6,
	"silica_sand": 4, "lithium_salts": 8, "sulphur": 15, "basalt_core": 60,
	# bars and parts (Tikka)
	"iron_bar": 16, "copper_bar": 24, "aluminium_bar": 45, "steel_bar": 55, "gold_bar": 120, "titanium_bar": 80,
	"hull_plate": 60, "coil_wire": 60, "glass_pane": 18, "refined_silicon": 30, "brick": 8, "magnet": 50, "motor": 290,
	"precision_lens": 160, "high_density_core": 600,
	# salvage (Tikka)
	"scrap": 2, "circuit_board": 130, "lithium_cell": 48, "rare_earths": 25, "helium_3": 80, "cobalt_60": 70,
	# creature drops (Sesska)
	"chitin": 6, "hide": 10,
	# crops and cooking (Jasper)
	"crater_potato": 24, "moon_wheat": 15, "star_tomato": 35, "flour": 20, "milk_powder": 3,
	# the orchard's fruit (10 Dec economy pass: it had no worth, so it shipped for nothing; a tree fruits every 4 days)
	"moon_peach": 55, "star_apple": 60, "sun_fig": 75,
	# the fermenting barrel and the preserve jars (10 Dec): Rusk buys the drinks, Jasper the jellies and pickles
	"moon_peach_wine": 165, "moon_peach_jelly": 125, "star_apple_cider": 180, "star_apple_jelly": 135, "sun_fig_wine": 225, "sun_fig_jelly": 165, "crater_potato_juice": 54, "pickled_crater_potato": 63, "dust_carrot_juice": 50, "pickled_dust_carrot": 59, "void_onion_juice": 68, "pickled_void_onion": 75, "moon_leek_juice": 90, "pickled_moon_leek": 95, "sky_bean_juice": 63, "pickled_sky_bean": 71, "star_aubergine_juice": 124, "pickled_star_aubergine": 125, "ion_pepper_juice": 86, "pickled_ion_pepper": 91, "star_tomato_juice": 79, "pickled_star_tomato": 85, "moon_ale": 60,
	# the dehydrator (11 Dec): five in, one out, worth 7.5x one + 25 as in Stardew
	"dried_moon_peach": 437, "dried_star_apple": 475, "dried_sun_fig": 587, "dried_ion_pepper": 310,
	"moon_wheat_bread": 32, "crater_potato_mash": 46, "star_tomato_soup": 68, "mess_hall_stew": 105, "station_breakfast": 90,
	# the hotel kitchen (29 Nov): the new vegetables, synth protein from the protein synthesizer, and the French dishes
	"void_onion": 30, "moon_leek": 40, "dust_carrot": 22, "sky_bean": 28, "star_aubergine": 55, "ion_pepper": 38,   # spread out, 10 Dec: dearer seeds and longer growth pay more
	"synth_protein": 82, "croissant": 35, "french_onion_soup": 85, "quiche_aux_poireaux": 80, "ratatouille": 175,
	"creme_brulee": 105, "cassoulet": 170, "bouillabaisse": 190, "space_bourguignon": 260,
	# Moro's fish (until there's fishing) and Rusk's cooking wine
	"cave_trout": 30, "thermal_crayfish": 40, "cooking_wine": 12,
	# the seasonal fish and Moro's fish dishes (30 Nov), and the fish tank
	"lily_sunfish": 25, "frostfin_dace": 40, "glow_tetra": 45, "rime_sculpin": 80, "amber_darter": 40,
	"dusk_salmon": 140, "sunscale_pike": 130, "rimefin_cisco": 75,
	"smoked_trout": 85, "perch_chowder": 115, "carp_cakes": 85, "plank_salmon": 150, "pike_pie": 155,
	"grilled_fish": 60, "fish_meuniere": 150, "crayfish_boil": 260, "lantern_eel_sushi": 380, "king_crab_feast": 620, "fish_tank": 260, "oath_crest": 500, "shed_scale": 20, "derby_trophy": 400,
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
	"hardwood": 12, "resin": 15, "duskwood_sapling": 25, "glow_moss": 10, "sun_lily": 38, "ember_aster": 22,
	"bio_plankton": 18, "shade_silk": 20,
	# Corvin's goods (30 Nov): what they fetch if you sell them on
	"dusk_table": 120, "dusk_chair": 50, "dusk_bed": 180, "dusk_wardrobe": 160, "dusk_bench": 80, "lantern_post": 70,
	"moss_lamp": 90, "crystal_lamp": 140, "ward_lamp": 150, "flower_frame": 96, "silk_curtains": 160,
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
	# the perks' things (10 Dec): Quill's salve, Ix'ali's Aegis, Jasper's bistro dishes
	"xeno_salve": 90, "aegis_helm": 300, "aegis_plate": 600, "aegis_greaves": 300,
	"honey": 45, "honey_lavender_brioche": 95, "starlight_souffle": 240, "bee_hive": 120,
	"baguette": 38, "pain_au_chocolat": 55, "madeleines": 50, "salade_nicoise": 105, "vichyssoise": 115, "tarte_tatin": 150,
}

# Who pays full value for what. Bram is the general dealer: he buys anything in VALUE, at BRAM_RATE.
const BUYS := {
	"Tikka": ["stone", "iron_ore", "copper_ore", "aluminium_ore", "gold_ore", "titanium_ore", "carbon", "silica_sand",
		"lithium_salts", "sulphur", "basalt_core", "iron_bar", "copper_bar", "aluminium_bar", "steel_bar", "gold_bar",
		"titanium_bar", "hull_plate", "coil_wire", "glass_pane", "refined_silicon", "brick", "magnet", "motor",
		"precision_lens", "high_density_core", "scrap", "circuit_board", "lithium_cell", "rare_earths", "helium_3", "cobalt_60",
		"precursor_ore", "precursor_alloy"],
	"Jasper": ["crater_potato", "moon_wheat", "star_tomato", "nebula_grape", "moon_peach", "star_apple", "sun_fig", "flour", "moon_peach_jelly", "star_apple_jelly", "sun_fig_jelly", "pickled_crater_potato", "pickled_dust_carrot", "pickled_void_onion", "pickled_moon_leek", "pickled_sky_bean", "pickled_star_aubergine", "pickled_ion_pepper", "pickled_star_tomato", "dried_moon_peach", "dried_star_apple", "dried_sun_fig", "dried_ion_pepper", "moon_wheat_bread", "crater_potato_mash",
		"star_tomato_soup", "mess_hall_stew", "station_breakfast", "void_onion", "moon_leek", "dust_carrot", "sky_bean",
		"star_aubergine", "ion_pepper", "synth_protein", "croissant", "french_onion_soup", "quiche_aux_poireaux", "ratatouille",
		"creme_brulee", "cassoulet", "bouillabaisse", "space_bourguignon", "fish_meuniere",
		"baguette", "pain_au_chocolat", "madeleines", "salade_nicoise", "vichyssoise", "tarte_tatin", "honey",
		"honey_lavender_brioche", "starlight_souffle"],
	"Sesska": ["chitin", "hide", "glass_carapace", "cinder_hide", "sentinel_core"],
	"Rusk": ["ice", "moon_ale", "moon_peach_wine", "star_apple_cider", "sun_fig_wine", "crater_potato_juice", "dust_carrot_juice", "void_onion_juice", "moon_leek_juice", "sky_bean_juice", "star_aubergine_juice", "ion_pepper_juice", "star_tomato_juice"],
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
	"Bram": [["crater_potato_seeds", 8, ""], ["moon_wheat_seeds", 4, ""], ["star_tomato_seeds", 55, ""],
		# the hotel kitchen's vegetables (29 Nov)
		["dust_carrot_seeds", 7, ""], ["void_onion_seeds", 10, ""], ["moon_leek_seeds", 14, ""],
		["sky_bean_seeds", 42, ""], ["ion_pepper_seeds", 60, ""], ["star_aubergine_seeds", 72, ""],
		["ration", 15, ""], ["hydro_bed", 280, ""], ["fishing_rod", 400, "fishing"], ["bait", 6, "fishing"]],
	"Tikka": [["iron_ore", 9, ""], ["copper_ore", 10, ""], ["gold_ore", 46, "flown"],   # ore for sale, like a blacksmith (Zachary, 10 Dec)
		["iron_bar", 39, ""], ["copper_bar", 48, ""], ["carbon", 15, ""], ["steel_bar", 98, ""],
		["silica_sand", 12, ""],
		["hull_plate", 125, ""], ["coil_wire", 110, ""], ["circuit_board", 160, "flown"], ["lithium_cell", 90, "flown"],
		["blaster_pack", 60, "blaster"]],
	"Rusk": [["house_tea", 15, ""], ["iced_moon_tea", 20, ""], ["ginger_brew", 28, ""], ["spacer_fizz", 35, ""],
		["night_watch", 40, ""], ["anchor_tonic", 45, ""], ["captains_reserve", 80, ""], ["cooking_wine", 30, ""], ["ice", 16, ""],
		# (11 Dec: they waited on "later" for good) the cordial once the garden dome's herbs grow again, the float once
		# the hotel kitchen's freezer makes ice cream
		["garden_cordial", 50, "garden_dome"], ["comet_float", 60, "hotel_kitchen"]],
	"Jasper": [["ration", 12, ""], ["moon_wheat_bread", 48, ""], ["crater_potato_mash", 69, ""],
		["star_tomato_soup", 100, ""], ["station_breakfast", 135, ""], ["mess_hall_stew", 155, ""],
		["flour", 35, ""], ["milk_powder", 8, ""],
		["recipe:moon_wheat_bread", 70, ""], ["recipe:crater_potato_mash", 120, ""], ["recipe:station_breakfast", 140, ""],
		["recipe:mess_hall_stew", 125, ""], ["recipe:star_tomato_soup", 180, ""],
		# the hotel's bigger kitchen: French cooking (Zachary: "beuf borgingion best dish in the game")
		["recipe:croissant", 200, "hotel_kitchen"], ["recipe:french_onion_soup", 220, "hotel_kitchen"],
		["recipe:quiche_aux_poireaux", 240, "hotel_kitchen"], ["recipe:ratatouille", 260, "hotel_kitchen"],
		["recipe:creme_brulee", 300, "hotel_kitchen"], ["recipe:cassoulet", 320, "hotel_kitchen"],
		["recipe:bouillabaisse", 380, "hotel_kitchen"], ["recipe:fish_meuniere", 340, "hotel_kitchen"], ["recipe:space_bourguignon", 600, "hotel_kitchen_8_hearts"],
		# Jasper's 6, the Parisian Bistro Menu (10 Dec): his bistro dishes, ready to eat
		["baguette", 60, "perk:parisian_bistro_menu"], ["pain_au_chocolat", 85, "perk:parisian_bistro_menu"],
		["madeleines", 80, "perk:parisian_bistro_menu"], ["salade_nicoise", 160, "perk:parisian_bistro_menu"],
		["vichyssoise", 170, "perk:parisian_bistro_menu"], ["tarte_tatin", 225, "perk:parisian_bistro_menu"]],
	"Sesska": [["knit_cap", 45, ""], ["woven_scarf", 45, ""], ["work_shirt", 65, ""], ["woven_shawl", 110, ""],
		["station_coat", 140, ""], ["silk_coat", 280, "sesska_silk"], ["straw_hat", 45, "straw_hat"]],
	"Ix'ali": [["shed_scale", 250, "partner"], ["hard_hat", 70, ""], ["padded_vest", 110, ""], ["work_boots", 90, ""],
		# Ix'ali's 6 (10 Dec): she forges the Star-Knight Aegis for you
		["aegis_helm", 900, "perk:star_knight_aegis"], ["aegis_plate", 1800, "perk:star_knight_aegis"],
		["aegis_greaves", 900, "perk:star_knight_aegis"]],
	"Maren": [["medpack", 40, ""]],
	# Tobbin's furniture (Zachary, 24 Nov: "he will sell a bunch of furniture in his shop"): the hotel's furniture
	# ready-made, at about two and a half times what it costs to craft; real-wood planks after his 4
	"Tobbin": [["guest_bed", 120, ""], ["fine_guest_bed", 300, ""], ["guest_armchair", 90, ""], ["guest_dresser", 160, ""],
		["guest_wardrobe", 230, ""], ["guest_desk", 160, ""], ["bedside_lamp", 75, ""], ["guest_bookshelf", 180, ""],
		["potted_plant", 50, ""], ["small_fern", 35, ""], ["berry_rug", 110, ""], ["real_wood", 70, "tobbin_wood"],
		# his wood furniture line (30 Nov): once Okko's duskwood reaches the station (the Warden's Kindling bundle),
		# Tobbin makes Everlight's duskwood pieces too, and sells the wood itself
		["dusk_table", 260, "timber"], ["dusk_chair", 110, "timber"], ["dusk_bench", 180, "timber"],
		["dusk_bed", 400, "timber"], ["dusk_wardrobe", 360, "timber"], ["hardwood", 45, "timber"]],
	# Everlight Falls (29 Nov, docs: echo-landing-everlight-cast). Okko: axes and wood at the saw shed. Corvin: only
	# things made or grown on Everlight (his duskwood furniture recipes come when crafting them is built). Moro:
	# tea at the stream bar, the rod and bait, and he buys every fish (29 Nov). He still sells the cave trout and
	# thermal crayfish the bouillabaisse needs, for anyone who'd rather not fish.
	"Okko": [["axe", 250, ""], ["steel_axe", 900, ""], ["hardwood", 30, ""], ["duskwood_sapling", 60, ""]],
	# Corvin (30 Nov, Zachary: "sounds right"): plans that teach Everlight furniture, lights and decor; a few pieces
	# ready-made; Everlight's flower seeds; and one rare piece from Nightfall, a different one each week
	"Corvin": [["duskwood_sapling", 80, ""], ["resin", 35, ""], ["glow_moss", 25, ""], ["sun_lily", 60, ""],
		["sun_lily_seeds", 18, ""], ["ember_aster_seeds", 34, ""],
		["plan:plan_dusk_dining", 250, ""], ["plan:plan_dusk_storage", 300, ""], ["plan:plan_dusk_bed", 350, ""],
		["plan:plan_lantern_post", 150, ""], ["plan:plan_moss_lamp", 200, ""], ["plan:plan_crystal_lamp", 400, ""],
		["plan:plan_flower_frame", 150, ""], ["plan:plan_ward_lamp", 500, "ward"], ["plan:plan_silk_curtains", 300, "hunt"],
		# the gloak set (4 Dec), once you've felled a gloak in Nightfall's deep sectors
		["plan:plan_gloak_dining", 400, "gloak"], ["plan:plan_gloak_bedroom", 500, "gloak"], ["plan:plan_gloak_study", 450, "gloak"],
		["plan:plan_gloak_papers", 400, "gloak"], ["plan:plan_gloak_floors", 300, "gloak"],
		["firefly_jar", 120, ""], ["wind_chime", 220, ""], ["everlight_painting", 450, ""],
		["nightwood_carving", 1200, "week:0"], ["glowmoth_case", 900, "week:1"], ["gloam_pearl", 1500, "week:2"],
		["singing_crystal", 1400, "week:3"]],
	# rods and bait (30 Nov, Zachary: "morro sells better poles and bait"); the crystal rod after the ward lamps
	"Moro": [["fishing_rod", 300, ""], ["duskwood_rod", 1500, ""], ["crystal_rod", 4500, "ward"], ["bait", 4, ""],
		["glow_bait", 15, ""], ["house_tea", 15, ""], ["iced_moon_tea", 20, ""],
		["cave_trout", 96, ""], ["thermal_crayfish", 120, ""],
		# his fish recipes and a fish tank for the hotel (30 Nov)
		["recipe:grilled_fish", 100, ""], ["recipe:smoked_trout", 150, ""], ["recipe:carp_cakes", 150, ""],
		["recipe:perch_chowder", 200, ""], ["recipe:crayfish_boil", 250, ""], ["recipe:pike_pie", 300, ""],
		["recipe:plank_salmon", 350, ""], ["recipe:lantern_eel_sushi", 600, ""], ["recipe:king_crab_feast", 900, ""],
		["fish_tank", 650, ""]],
}

# The Spaceport kiosks (11 Dec). The Chancellor of Hearths' Hearth & Lighting bundle promised them "lit and stocked
# again", and until now that did nothing. Nobody keeps them: you pay at the till. Travel snacks every day, and a
# crate of goods from further off that changes each morning (KIOSK_DAILY of KIOSK_CRATE, picked by the day): museum
# stones at about three times their worth, seeds for when Bram is shut, and once you've been to Everlight, the
# village's goods at Corvin's and Okko's prices, so you needn't take the shuttle for a jar of resin.
const KIOSK_TRAVEL := [["ration", 18, ""], ["house_tea", 18, ""], ["spacer_fizz", 40, ""], ["bait", 8, "fishing"],
	["medpack", 55, ""]]
const KIOSK_CRATE := [
	["lunar_agate", 60, ""], ["anorthosite", 55, ""], ["moon_olivine", 75, ""], ["regolith_jasper", 65, ""],
	["ilmenite", 135, ""], ["spinel", 135, ""], ["moon_opal", 180, ""], ["crater_garnet", 270, ""], ["fire_opal", 255, ""],
	["geode", 30, ""],
	["star_tomato_seeds", 80, ""], ["sky_bean_seeds", 55, ""], ["ion_pepper_seeds", 75, ""], ["star_aubergine_seeds", 90, ""],
	["hardwood", 30, "everlight"], ["resin", 35, "everlight"], ["glow_moss", 25, "everlight"],
	["sun_lily_seeds", 18, "everlight"], ["ember_aster_seeds", 34, "everlight"], ["duskwood_sapling", 80, "everlight"],
	["glow_bait", 15, "everlight"], ["firefly_jar", 120, "everlight"],
]
const KIOSK_DAILY := 5

# Decorations at Tobbin's (Zachary, 10 Dec: "work on decor sources should be simple to sell most at tobbins"). Every
# piece of the decoration set (scripts/decor_data.gd) except the one-of-a-kind ones: the six Custodian statues come
# by letter when a Custodian's bundles are all done (mail_data.gd "statue_<id>"), the Leviathan trophy plinth is
# crafted from its scale (item_data.gd RECIPES), and the Landing Day banner comes with Saffi's photo letter.
# Duskwood pieces wait for Okko's timber like the rest of Tobbin's duskwood line. Floors and fences are priced
# per tile (Buy 5 and the quantity picker make laying a path quick).
# Shop name -> [[tab, [[item, price, unlock], ...]], ...], shown after the shop's Buy tab (shops.gd open).
const EXTRA_TABS := {
	"Tobbin": [
		["Floors", [["deck_plating", 6, ""], ["grated_deck", 6, ""], ["regolith_pavers", 5, ""], ["crater_cobbles", 6, ""],
			["brick_path", 8, ""], ["basketweave_brick", 10, ""], ["checker_tile", 10, ""], ["diamond_tile", 12, ""],
			["parquet", 12, ""], ["moss_tiles", 10, ""], ["gravel_bed", 4, ""], ["marble", 20, ""],
			["glow_strip_path", 25, ""], ["duskwood_boards", 14, "timber"],
			["guard_rail", 20, ""], ["steel_fence", 22, ""], ["glass_panel", 30, ""], ["hazard_barrier", 18, ""],
			["low_planter_wall", 28, ""], ["hedge", 25, ""], ["steel_gate", 90, ""],
			["duskwood_fence", 24, "timber"], ["duskwood_gate", 100, "timber"]]],
		["Lights", [["desk_lamp", 80, ""], ["floor_lamp", 120, ""], ["wall_lamp", 90, ""], ["string_lights", 110, ""],
			["glow_lantern", 140, ""], ["moogli_paper_lantern", 120, ""], ["refugee_night_lantern", 150, ""],
			["lumen_post", 180, ""], ["glow_moss_sconce", 160, ""], ["hazard_beacon", 130, ""], ["neon_sign", 260, ""],
			["quartz_crystal_lamp", 320, ""], ["everlight_firefly_jar", 200, "timber"]]],
		["Seats", [["stool", 45, ""], ["crate_seat", 40, ""], ["floor_cushion", 60, ""], ["patio_chair", 80, ""],
			["bistro_chair", 90, ""], ["park_bench", 160, ""], ["picnic_bench", 150, ""], ["deck_lounger", 220, ""],
			["duskwood_bench", 190, "timber"],
			["patio_table", 120, ""], ["bistro_table", 130, ""], ["coffee_table", 140, ""], ["picnic_table", 200, ""],
			["work_table", 170, ""],
			["crate_stack", 50, ""], ["barrel", 45, ""], ["recycling_bin", 60, ""], ["tool_rack", 110, ""],
			["notice_board", 120, ""], ["rug", 150, ""], ["banner", 90, ""], ["poster", 40, ""]]],
		["Pieces", [["potted_fern", 50, ""], ["potted_sunflower", 60, ""], ["moon_cactus_pot", 55, ""],
			["glow_moss_pot", 90, ""], ["hanging_basket", 80, ""], ["flower_box", 70, ""], ["herb_trough", 110, ""],
			["sun_lily_planter", 130, ""], ["ember_aster_planter", 130, ""], ["vine_trellis", 120, ""],
			["hydro_tower", 260, ""], ["tree_in_tub", 240, ""], ["dwarf_star_apple_tub", 300, ""],
			["duskwood_bonsai", 280, "timber"],
			["meteorite_chunk", 350, ""], ["geode_cluster", 450, ""], ["crystal_spire", 600, ""], ["lumen_fungus", 500, ""],
			["kelp_column", 650, ""], ["duskwood_tree", 800, "timber"],
			["ship_model", 400, ""], ["relic_case", 350, ""], ["spear_rack", 250, ""], ["armour_stand", 300, ""],
			["chime_mobile", 250, ""], ["glow_moss_terrarium", 500, ""], ["holo_projector", 900, ""],
			["floor_aquarium", 1000, ""], ["fountain_kit", 1200, ""], ["jukebox", 1200, ""], ["water_wall", 1500, ""],
			["arcade_cabinet", 2000, ""]]],
	],
}


# The shops' names on the screen, and a line from the keeper when it opens.
const TITLES := {
	"Bram": "Bram's Sundries", "Tikka": "Engineering stores", "Rusk": "Rusk's bar", "Jasper": "The mess hall",
	"Sesska": "Sesska's weaving", "Ix'ali": "The armoury", "Maren": "The medbay", "Job": "Job's geode bench",
	"Tobbin": "Tobbin's furniture",
	"Okko": "Okko's saw shed", "Corvin": "Corvin's stall", "Moro": "Moro's stream bar",
	"Kiosk": "Spaceport kiosks",
}

# ---------------------------------------------------------------- tool upgrades (Tikka, Engineering)
# Zachary, 24 Nov: "an upgrade section to Tikka in engineering where if you have the materials and scrip upgrade
# your tools to the next level". basic -> steel -> titanium -> Precursor. [tool you have, what it becomes, scrip,
# materials]. Tikka takes the old tool and hands back the new one straight away, in the same hotbar slot.
const UPGRADES := [
	["laser", "steel_laser", 450, {"steel_bar": 4}],
	["steel_laser", "titanium_laser", 1500, {"titanium_bar": 4, "circuit_board": 1}],
	# Precursor grade (10 Dec, Zachary): Precursor alloy, poured from Precursor ore (the deep caverns, and more in the Glare)
	["titanium_laser", "precursor_laser", 5000, {"precursor_alloy": 5}],
	["hoe", "steel_hoe", 300, {"steel_bar": 2}],
	["steel_hoe", "titanium_hoe", 1200, {"titanium_bar": 3}],
	["titanium_hoe", "precursor_hoe", 3500, {"precursor_alloy": 3}],
	["watering_can", "steel_can", 380, {"steel_bar": 3}],
	["steel_can", "titanium_can", 1450, {"titanium_bar": 4}],
	["titanium_can", "precursor_can", 4200, {"precursor_alloy": 4}],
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
	{"makes": "croissant", "needs": {"flour": 1, "milk_powder": 2}},
	{"makes": "french_onion_soup", "needs": {"void_onion": 1, "moon_wheat_bread": 1}},
	{"makes": "quiche_aux_poireaux", "needs": {"moon_leek": 1, "flour": 1, "milk_powder": 1}},
	{"makes": "ratatouille", "needs": {"star_aubergine": 1, "ion_pepper": 1, "star_tomato": 1}},
	{"makes": "creme_brulee", "needs": {"milk_powder": 1, "sun_fig": 1}},
	{"makes": "cassoulet", "needs": {"sky_bean": 1, "synth_protein": 1, "void_onion": 1}},
	{"makes": "bouillabaisse", "needs": {"any_fish": 3, "star_tomato": 1}},
	{"makes": "space_bourguignon", "needs": {"synth_protein": 1, "dust_carrot": 1, "cooking_wine": 1}},
	# Moro's fish dishes (30 Nov; he sells the recipes at the stream bar)
	{"makes": "smoked_trout", "needs": {"any_fish": 1, "hardwood": 1}},
	{"makes": "carp_cakes", "needs": {"any_fish": 1, "flour": 1}},
	{"makes": "perch_chowder", "needs": {"any_fish": 1, "crater_potato": 1, "milk_powder": 1}},
	{"makes": "pike_pie", "needs": {"any_fish": 2, "flour": 1, "milk_powder": 1}},
	{"makes": "plank_salmon", "needs": {"any_fish": 2, "hardwood": 1}},
	# 10 Dec: more fish for the hotel. Grilled fish and the meuniere take any fish; the sushi, the crab feast and the
	# crayfish boil want their own catch, which gives the rarer fish a use beyond selling.
	{"makes": "grilled_fish", "needs": {"any_fish": 1}},
	{"makes": "fish_meuniere", "needs": {"any_fish": 1, "moon_leek": 1, "flour": 1, "milk_powder": 1}},
	{"makes": "crayfish_boil", "needs": {"thermal_crayfish": 2, "crater_potato": 1, "dust_carrot": 1}},
	{"makes": "lantern_eel_sushi", "needs": {"lantern_eel": 1, "moon_wheat": 1}},
	{"makes": "king_crab_feast", "needs": {"abyssal_king_crab": 1, "void_onion": 1, "milk_powder": 1}},
	# the siblings' honey (10 Dec): Evarra's 6 teaches the brioche, Jasper & Evarra's 10 the soufflé (main.gd
	# _perk_unlocks). The soufflé is the one lunch worth more than the bourguignon (hotel.gd lunch_score).
	{"makes": "honey_lavender_brioche", "needs": {"honey": 1, "flour": 1, "milk_powder": 1}},
	{"makes": "starlight_souffle", "needs": {"honey": 1, "milk_powder": 1, "flour": 1, "glow_moss": 1}},
]
# The French dishes' names, for the recipe rows before you know them.
const RECIPE_NAMES := {
	"croissant": "Croissants", "french_onion_soup": "French onion soup", "quiche_aux_poireaux": "Quiche aux poireaux",
	"ratatouille": "Ratatouille", "creme_brulee": "Crème brûlée", "cassoulet": "Cassoulet",
	"bouillabaisse": "Bouillabaisse", "space_bourguignon": "Boeuf bourguignon",
	"smoked_trout": "Smoked fish", "carp_cakes": "Fish cakes", "perch_chowder": "Fish chowder",
	"pike_pie": "Fish pie", "plank_salmon": "Plank-roast fish", "grilled_fish": "Grilled fish",
	"fish_meuniere": "Fish meuniere", "crayfish_boil": "Crayfish boil", "lantern_eel_sushi": "Lantern-eel sushi",
	"king_crab_feast": "King crab feast",
	"honey_lavender_brioche": "Honey-lavender brioche", "starlight_souffle": "Starlight souffle",
}

# ---------------------------------------------------------------- wearables
# Armour goes in the gear page's Head, Armour and Boots slots; clothes in the Hat and Outfit slots, which show over
# the armour. "defence" points each give a 10% chance to shrug off a point of damage (up to 60%).
const WEAR := {
	"hard_hat": ["head", 1], "padded_vest": ["armor", 2], "work_boots": ["boots", 1],
	"survey_boots": ["boots", 1], "survey_armour": ["armor", 3], "leech_ring": ["ring", 0],     # the mine's caches
	"aegis_helm": ["head", 2], "aegis_plate": ["armor", 4], "aegis_greaves": ["boots", 2],     # Ix'ali's Aegis (her 6)
	"glare_visor": ["head", 2], "sunstride_boots": ["boots", 2], "sunfire_ring": ["ring", 0], "precursor_plate": ["armor", 5],  # the Glare's
	# the crafted rings (10 Dec): defence where they give it, their other effects in RING_EFFECTS
	"agate_ring": ["ring", 1], "olivine_ring": ["ring", 0], "jasper_ring": ["ring", 0], "anorthosite_ring": ["ring", 0],
	"ilmenite_ring": ["ring", 0], "bead_ring": ["ring", 0], "basalt_ring": ["ring", 2], "selenite_ring": ["ring", 0],
	"moon_opal_ring": ["ring", 0], "spinel_ring": ["ring", 0], "garnet_ring": ["ring", 0],
	"fire_opal_ring": ["ring", 0], "tranquil_ring": ["ring", 0], "void_sapphire_ring": ["ring", 0],
	"armalcolite_ring": ["ring", 0], "pearl_ring": ["ring", 0], "sunstone_ring": ["ring", 0],
	"sun_garnet_ring": ["ring", 0], "dawn_ring": ["ring", 1],
	"straw_hat": ["hat", 0], "knit_cap": ["hat", 0], "woven_scarf": ["hat", 0],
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
	"garnet_ring": {"hp": 10},
	"fire_opal_ring": {"blade": 1},
	"tranquil_ring": {"energy": 30},
	"void_sapphire_ring": {"mine_extra": 0.15},
	"armalcolite_ring": {"gem_ship": 0.2},
	"pearl_ring": {"gift": 0.2},
	"sunstone_ring": {"mine_energy": 0.25},
	"sun_garnet_ring": {"hp": 20},
	"dawn_ring": {"hp": 10, "speed": 0.08, "xp": 0.1},
	# Sesska's clothes (11 Dec): they did nothing. Each now gives a small bonus through the same keys (main.gd
	# ring_bonus reads every worn slot), and the Outfit slot's piece shows on you (OUTFIT_LOOK).
	"knit_cap": {"energy": 15},
	"woven_scarf": {"gift": 0.1},
	"work_shirt": {"farm": 0.05, "forage": 0.05},
	"woven_shawl": {"xp": 0.05},
	"station_coat": {"energy": 25},
	"silk_coat": {"speed": 0.05, "energy": 15},
}

# What the Outfit slot's piece looks like on you (11 Dec): a top from the character screen's art (player_maker.gd
# NAMES "tops") and its colour, drawn instead of the top you chose while you wear it. [top index, colour]
const OUTFIT_LOOK := {
	"work_shirt": [8, "#578d99"],       # Workshirt, teal
	"woven_shawl": [4, "#7a3f8f"],      # Striped sweater, Sesska's violet
	"station_coat": [6, "#3f6fb3"],     # Expedition coat, station blue
	"silk_coat": [6, "#d9d9df"],        # Expedition coat, pale glow-silk
}

# The outfit and hat slots take visual precedence over matching armour.
const ARMOUR_LOOK := {
	"padded_vest": [1, "#c48150"],
	"survey_armour": [7, "#827991"],
	"aegis_plate": [7, "#ebcda5"],
	"precursor_plate": [9, "#69439d"],
}


static func value(item: String) -> int:
	var q: int = FishItems.quality(item)         # silver and gold food (10 Dec) are worth more than the plain one
	if q > 0:
		return int(round(int(VALUE.get(FishItems.base_of(item), 0)) * float(FishItems.QUALITY_VALUE[q])))
	return int(VALUE.get(item, 0))


# Whether anyone pays for it at all (the shipping crate takes it).
static func sells(item: String) -> bool:
	return VALUE.has(FishItems.base_of(item))


# What a shop pays for one: full value where it buys that kind, Bram's rate at his counter, else 0.
static func pays(shop: String, item: String) -> int:
	if not sells(item):
		return 0
	if BUYS.get(shop, []).has(FishItems.base_of(item)):
		return value(item)
	if shop == "Bram":
		return maxi(1, int(floor(value(item) * BRAM_RATE)))
	return 0


# "Any fish" in a recipe (10 Dec, Zachary: "change a lot of the fish centric recipes so you can use generic fish so it
# would be easy to just stuff a bunch of different fish into the hotel and use them as hotel dishes"). Any item with a
# "fish" grade in ItemData counts, crayfish and crab included. Cooking takes the plainest fish first (lowest grade,
# then lowest worth), so a rare catch is only used when nothing else is left. pool_count and pool_take work on any
# item -> count Dictionary: the pack (main.gd _count, _give) or the hotel pantry (hotel.gd).
const ANY_FISH := "any_fish"


static func fish_order() -> Array:
	var out: Array = []
	for id in FishItems.ITEMS:
		if FishItems.ITEMS[id].has("fish"):
			out.append(id)
	out.sort_custom(func(a, b):
		var ga: int = int(FishItems.ITEMS[a]["fish"])
		var gb: int = int(FishItems.ITEMS[b]["fish"])
		if ga != gb:
			return ga < gb
		var qa: int = FishItems.quality(str(a))      # plain fish before silver before gold
		var qb: int = FishItems.quality(str(b))
		return qa < qb if qa != qb else value(str(a)) < value(str(b)))
	return out


# What counts for the item, plainest first: any fish for "any fish"; the plain, silver and gold item for a plain one
# that comes in qualities (10 Dec); else just the item.
static func pool_ids(item: String) -> Array:
	if item == ANY_FISH:
		return fish_order()
	if FishItems.quality(item) == 0 and FishItems.has_qualities(item):
		return [item, item + "_silver", item + "_gold"]
	return [item]


static func pool_count(pool: Dictionary, item: String) -> int:
	var n := 0
	for id in pool_ids(item):
		n += int(pool.get(id, 0))
	return n


# Takes n of the item from the pool, the plainest first. Returns how many it took; what it took (id -> n) is added
# to taken, if given (cooking makes a dish of the ingredients' average quality).
static func pool_take(pool: Dictionary, item: String, n: int, taken: Dictionary = {}) -> int:
	if n <= 0:
		return 0
	var left := n
	for id in pool_ids(item):
		if left <= 0:
			break
		var t: int = mini(left, int(pool.get(id, 0)))
		if t > 0:
			pool[id] = int(pool[id]) - t
			taken[id] = int(taken.get(id, 0)) + t
			left -= t
	return n - left


static func cooking_for(dish: String) -> Dictionary:
	for r in COOKING:
		if str(r["makes"]) == dish:
			return r
	return {}

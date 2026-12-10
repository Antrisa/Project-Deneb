extends RefCounted
# Gifts (30 Nov 2026, Zachary: "come up with likes and dislikes for them"). Every resident's tastes, Stardew-style:
# loved, liked, disliked and hated gifts; anything else is neutral. All Claude's placeholders, built from the NPC
# master doc's gift tables and the Everlight cast doc, using items that exist in scripts/item_data.gd.
#
# How a gift lands (main.gd _try_gift): hold the item and interact with someone. One gift a day each, two a week (a
# birthday gift doesn't count toward the two). A resident's own list wins over the universal one; within a list, the
# order is love, hate, like, dislike. An entry is an item id, or "@group" (GROUPS below).
#
# Friendship points: love +80, like +45, neutral +20, dislike -20, hate -40; on their birthday, eight times as much.

const POINTS := {"love": 80, "like": 45, "neutral": 20, "dislike": -20, "hate": -40}
const BIRTHDAY_TIMES := 8
const PER_WEEK := 2

const GROUPS := {
	"@fruit": ["moon_peach", "star_apple", "sun_fig", "nebula_grape"],
	"@veg": ["crater_potato", "star_tomato", "void_onion", "moon_leek", "dust_carrot", "sky_bean", "star_aubergine",
		"ion_pepper", "moon_wheat"],
	"@flower": ["sun_lily", "ember_aster"],
	"@dish": ["moon_wheat_bread", "crater_potato_mash", "star_tomato_soup", "mess_hall_stew", "station_breakfast",
		"croissant", "french_onion_soup", "quiche_aux_poireaux", "ratatouille", "creme_brulee", "cassoulet",
		"bouillabaisse", "space_bourguignon", "smoked_trout", "carp_cakes", "perch_chowder", "pike_pie", "plank_salmon"],
	"@drink": ["house_tea", "iced_moon_tea", "ginger_brew", "spacer_fizz", "night_watch", "anchor_tonic",
		"captains_reserve", "garden_cordial", "comet_float", "nebula_wine"],
	"@gem": ["moon_opal", "crater_garnet", "void_sapphire", "fire_opal", "spinel", "gloam_pearl",
		"sunstone", "sun_garnet", "dawn_opal"],          # (the Glare's caches, 10 Dec)
	"@bar": ["iron_bar", "copper_bar", "steel_bar", "gold_bar", "titanium_bar", "aluminium_bar"],
	"@ore": ["iron_ore", "copper_ore", "gold_ore", "titanium_ore", "aluminium_ore", "stone", "carbon", "silica_sand",
		"sulphur", "basalt_core"],
	"@part": ["circuit_board", "coil_wire", "magnet", "motor", "precision_lens", "high_density_core", "lithium_cell",
		"refined_silicon", "glass_pane", "hull_plate"],
	"@monster": ["chitin", "hide", "leviathan_scale", "shade_silk"],
	"@everlight": ["hardwood", "resin", "glow_moss", "shade_silk", "sun_lily", "ember_aster", "bio_plankton",
		"gloam_pearl"],
	"@seed": ["crater_potato_seeds", "moon_wheat_seeds", "star_tomato_seeds", "nebula_grape_seeds",
		"void_onion_seeds", "moon_leek_seeds", "dust_carrot_seeds", "sky_bean_seeds", "star_aubergine_seeds",
		"ion_pepper_seeds", "sun_lily_seeds", "ember_aster_seeds", "moon_peach_sapling", "star_apple_sapling",
		"sun_fig_sapling", "duskwood_sapling"],
	# "@fish": anything with a "fish" fight (item_data.gd); "@mineral": a "mineral"; "@relic": a "relic"
}

# Everyone, unless their own list says otherwise
const UNIVERSAL := {
	"love": ["space_bourguignon", "creme_brulee", "gloam_pearl"],
	"like": ["@fruit", "@dish"],
	"dislike": ["@ore", "ice", "@seed", "ration", "bait"],
	"hate": ["scrap", "sulphur", "cobalt_60"],
}

const TASTES := {
	# ---------------------------------------------------------------- the station
	"Sara": {"love": ["sun_lily", "ember_aster", "relic_station_crest"], "like": ["croissant", "house_tea", "@relic"],
		"dislike": ["@monster"], "hate": ["cobalt_60", "leviathan_scale"]},
	"Freya": {"love": ["lithium_cell", "titanium_bar", "high_density_core"], "like": ["copper_bar", "moon_peach", "@part"],
		"dislike": ["glow_moss", "house_tea"], "hate": ["silica_sand"]},
	"Artie": {"love": ["star_apple", "geode", "hardwood"], "like": ["@fruit", "real_wood", "@everlight"],
		"dislike": ["night_watch"], "hate": ["synth_protein"]},
	"Stu": {"love": ["croissant", "comet_float", "creme_brulee"], "like": ["@fruit", "@dish", "spacer_fizz"],
		"dislike": ["@ore", "@monster"], "hate": ["ration"]},
	"Eshu": {"love": ["lithium_cell", "helium_3", "void_sapphire"], "like": ["shade_silk", "@gem", "night_watch"],
		"dislike": ["@veg"], "hate": ["ice"]},
	"Ana": {"love": ["moon_peach", "lithium_cell", "captains_reserve"], "like": ["synth_protein", "@part", "night_watch"],
		"dislike": ["@flower"], "hate": ["scrap", "relic_rabble_flag"]},
	"Tikka": {"love": ["circuit_board", "thermal_quartz", "precision_lens"], "like": ["refined_silicon", "motor", "magnet",
		"coil_wire"], "dislike": ["@flower"], "hate": ["synth_protein"]},
	"Sesska": {"love": ["shade_silk", "glow_moss", "woven_shawl"], "like": ["sun_lily", "ember_aster", "house_tea", "moon_peach"],
		"dislike": ["@ore"], "hate": ["chitin"]},
	"Jasper": {"love": ["space_bourguignon", "bouillabaisse", "cassoulet"], "like": ["@veg", "cooking_wine", "croissant"],
		"dislike": ["synth_protein"], "hate": ["ration"]},
	"Evarra": {"love": ["sun_lily", "ember_aster", "croissant"], "like": ["star_apple", "moon_wheat", "moon_wheat_bread", "@seed"],
		"dislike": ["@bar"], "hate": ["cobalt_60"]},
	"Job": {"love": ["geode", "cavern_geode", "fire_opal"], "like": ["iron_bar", "crater_potato", "crater_potato_mash", "@mineral"],
		"dislike": ["@flower"], "hate": ["spacer_fizz"]},
	"Zaas": {"love": ["lantern_eel", "abyssal_king_crab", "ancient_coelacanth"], "like": ["@fish", "ice", "house_tea"],
		"dislike": ["hardwood"], "hate": ["silica_sand"]},
	"Tar'Besh": {"love": ["@relic", "void_sapphire", "gloam_pearl"], "like": ["thermal_quartz", "house_tea", "@mineral"],
		"dislike": ["synth_protein"], "hate": ["circuit_board", "refined_silicon"]},
	"Vzz'ket": {"love": ["chitin", "leviathan_scale", "vzzket_first_spear"], "like": ["synth_protein", "hide", "@monster"],
		"dislike": ["@flower"], "hate": ["sun_lily"]},
	"Bram": {"love": ["titanium_bar", "gold_bar", "relic_captain_signet"], "like": ["@bar", "@part", "scrap"],
		"dislike": ["@flower"], "hate": ["relic_rabble_flag"]},
	"Maren": {"love": ["house_tea", "glow_moss", "medpack"], "like": ["moon_peach", "@flower", "star_tomato_soup"],
		"dislike": ["night_watch"], "hate": ["cobalt_60"]},
	"Owen": {"love": ["relic_captain_log", "relic_station_crest", "house_tea"], "like": ["croissant", "@relic", "@mineral"],
		"dislike": ["@monster"], "hate": ["scrap"]},
	"Pip": {"love": ["geode", "cavern_geode", "comet_float"], "like": ["star_apple", "chitin", "@mineral"],
		"dislike": ["moon_leek", "house_tea"], "hate": ["void_onion"]},
	"Quill": {"love": ["glow_moss", "bio_plankton", "medpack"], "like": ["house_tea", "@flower", "iced_moon_tea"],
		"dislike": ["hide"], "hate": ["synth_protein"]},
	"Rusk": {"love": ["nebula_wine", "sun_fig", "captains_reserve"], "like": ["@drink", "ion_pepper", "@fruit"],
		"dislike": ["milk_powder"], "hate": ["ice"]},
	"Tobbin": {"love": ["real_wood", "hardwood", "resin"], "like": ["moon_peach", "brick", "glass_pane", "duskwood_sapling"],
		"dislike": ["@ore"], "hate": ["refined_silicon"]},
	"Merrow": {"love": ["moon_wheat", "star_tomato", "bio_plankton"], "like": ["@veg", "@seed", "ice"],
		"dislike": ["@ore"], "hate": ["scrap"]},
	"Nub": {"love": ["real_wood", "star_apple", "sun_lily"], "like": ["chitin", "@fruit", "hardwood"],
		"dislike": ["house_tea"], "hate": ["void_onion"]},
	"Garrick": {"love": ["titanium_bar", "steel_bar", "mess_hall_stew"], "like": ["synth_protein", "iron_bar", "@dish"],
		"dislike": ["@flower"], "hate": ["comet_float"]},
	"Saffi": {"love": ["dust_carrot", "croissant", "ginger_brew"], "like": ["@veg", "@dish", "house_tea"],
		"dislike": ["@monster"], "hate": ["scrap"]},
	"Kit": {"love": ["chitin", "geode", "cavern_geode"], "like": ["star_apple", "hide", "@mineral"],
		"dislike": ["house_tea"], "hate": ["moon_wheat"]},
	"Ix'ali": {"love": ["titanium_bar", "steel_bar", "relic_duellist_bell"], "like": ["iron_bar", "chitin", "leviathan_scale"],
		"dislike": ["@flower"], "hate": ["sun_lily"]},
	"Ooma": {"love": ["ancient_coelacanth", "gloam_pearl", "relic_bone_dice"], "like": ["@fish", "@relic", "@gem", "@seed"],
		"dislike": ["@ore"], "hate": ["ration"]},
	# ---------------------------------------------------------------- Everlight Falls
	"Wren": {"love": ["sun_lily", "ember_aster", "moon_peach"], "like": ["@flower", "@fruit", "house_tea", "hardwood"],
		"dislike": ["@ore"], "hate": ["ration"]},
	"Tav'rin": {"love": ["chitin", "shade_silk", "leviathan_scale"], "like": ["synth_protein", "hide", "@monster"],
		"dislike": ["glow_moss"], "hate": ["sun_lily"]},
	"Okko": {"love": ["hardwood", "real_wood", "mess_hall_stew"], "like": ["resin", "@dish", "duskwood_sapling"],
		"dislike": ["glass_pane"], "hate": ["refined_silicon"]},
	"Moro": {"love": ["lantern_eel", "abyssal_king_crab", "duskfin"], "like": ["@fish", "house_tea", "ice"],
		"dislike": ["@bar"], "hate": ["silica_sand"]},
	"Garo": {"love": ["shade_silk", "@relic", "void_sapphire"], "like": ["quartz", "glow_moss", "house_tea", "@mineral"],
		"dislike": ["comet_float"], "hate": ["spacer_fizz"]},
	"Ilvessa": {"love": ["house_tea", "relic_station_crest", "moon_wheat_bread"], "like": ["sun_lily", "ember_aster", "@dish",
		"@relic"], "dislike": ["@monster"], "hate": ["scrap"]},
	"Corvin": {"love": ["shade_silk", "gloam_pearl", "nebula_wine", "dawn_opal"], "like": ["@gem", "sun_fig", "@everlight"],
		"dislike": ["@ore"], "hate": ["ration"]},
}

# What they say (a line is picked at random; [mood] tags as in dialogue)
const LINES := {
	"love": ["[happy] Oh! For me? I love these. How did you know?", "[happy] This is wonderful. Thank you, truly.",
		"[happy] You remembered! This is my favourite."],
	"like": ["[happy] Oh, that's lovely. Thank you.", "[happy] Thanks! I can use this.", "This is nice. Thank you."],
	"neutral": ["Oh. Thanks.", "A gift? That's kind of you.", "Thank you."],
	"dislike": ["[sad] ...Thanks, I suppose.", "[sad] Oh. Not really my thing, but thank you.", "Hm. Well. It's the thought."],
	"hate": ["[angry] What is this? Ugh.", "[angry] Please don't give me this again.", "[sad] I really can't stand these."],
	"birthday": ["[happy] For my birthday? You remembered!"],
}


static func _in(item: String, entries: Array, items: Dictionary) -> bool:
	for e in entries:
		var entry := str(e)
		if entry == item:
			return true
		if entry.begins_with("@"):
			if GROUPS.has(entry) and (GROUPS[entry] as Array).has(item):
				return true
			var info: Dictionary = items.get(item, {})
			if entry == "@fish" and info.has("fish"):
				return true
			if entry == "@mineral" and info.has("mineral"):
				return true
			if entry == "@relic" and info.has("relic"):
				return true
	return false


# "love", "like", "neutral", "dislike" or "hate"
static func taste(who: String, item: String, items: Dictionary) -> String:
	item = str(items.get(item, {}).get("base", item))     # a silver or gold one tastes like the plain one
	var own: Dictionary = TASTES.get(who, {})
	for tier in ["love", "hate", "like", "dislike"]:
		if _in(item, own.get(tier, []), items):
			return tier
	for tier in ["love", "hate", "like", "dislike"]:
		if _in(item, UNIVERSAL.get(tier, []), items):
			return tier
	return "neutral"


# Things you can't give: tools, weapons, furniture and machines, clothes you'd wear.
static func giftable(item: String, items: Dictionary) -> bool:
	var info: Dictionary = items.get(item, {})
	if info.is_empty():
		return false
	if str(info.get("use", "")) in ["mine", "hoe", "water", "weapon", "chop", "fish", "build", "place"]:
		return false
	return not info.has("wear") or item == "woven_shawl"

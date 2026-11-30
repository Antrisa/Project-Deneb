extends RefCounted
# Skills (30 Nov 2026, Zachary: "yes we need skills"). Stardew's five, ten levels each, on the datapad's Skills tab.
# Doing the thing earns experience (main.gd skill_xp, add_skill_xp); each level makes it a little better. All the
# numbers are Claude's placeholders.
#
#   Farming   harvesting a crop                       each level: 4% chance of an extra crop
#   Mining    every hit that breaks off ore or stone  each level: 4% chance of an extra piece
#   Foraging  picking forage, felling a tree          each level: 4% chance of an extra piece of forage or wood
#   Fishing   landing anything                        each level: the dial's green and yellow 3% wider
#   Combat    beating a creature                      every second level: one more heart of health
#
# "icon" is the item whose shape stands for it; "pad_icon" the datapad's own icon, when it has one.
# Experience for each level, as Stardew's: level 1 at 100, level 10 at 15000.

const ORDER := ["farming", "mining", "foraging", "fishing", "combat"]
const LEVELS := [100, 380, 770, 1300, 2150, 3300, 4800, 6900, 10000, 15000]
const MAX_LEVEL := 10
const CHANCE_PER_LEVEL := 0.04          # farming, mining and foraging: extra-yield chance a level
const FISH_WIDTH_PER_LEVEL := 0.03      # fishing: dial zones wider a level
const SKILLS := {
	"farming": {"name": "Farming", "icon": "crater_potato", "pad_icon": "i_farming",
		"desc": "Harvesting crops. Each level gives a 4% chance of an extra crop at harvest."},
	"mining": {"name": "Mining", "icon": "laser", "pad_icon": "i_mining",
		"desc": "Cutting rock and ore. Each level gives a 4% chance of an extra piece from each cut."},
	"foraging": {"name": "Foraging", "icon": "hardwood",
		"desc": "Picking wild forage and felling trees. Each level gives a 4% chance of an extra piece."},
	"fishing": {"name": "Fishing", "icon": "moon_carp", "pad_icon": "i_fishing",
		"desc": "Landing a catch. Each level makes the dial's green and yellow zones 3% wider."},
	"combat": {"name": "Combat", "icon": "spear", "pad_icon": "i_melee",
		"desc": "Beating creatures. Every second level adds a heart of health."},
}
# Experience for each thing you do
const XP := {"harvest": 12, "mine": 5, "forage": 8, "tree": 12, "junk": 3, "treasure": 20, "kill": 8, "boss": 200}


static func level(xp: int) -> int:
	var n := 0
	for need in LEVELS:
		if xp >= int(need):
			n += 1
	return n


static func fish_xp(fight: int) -> int:
	return 6 + fight * 6


# ---------------------------------------------------------------- perks at levels 5 and 10 (30 Nov)
# Zachary: "like stardew 10 levels, you get a choice on perks at 5 and 10 for each skill". At level 5 you pick one of
# two; at level 10 one of the two that follow from your level-5 pick. Chosen ones are main.gd skill_perks
# (skill -> [level-5 id, level-10 id]). All Claude's placeholders, tunable.
#   PERKS[skill][5]: [id, id]; PERKS[skill][10]: {level-5 id: [id, id]}; PERK[id]: [name, what it does]
const PERKS := {
	"farming": {5: ["grower", "gardener"], 10: {"grower": ["artisan", "merchant"], "gardener": ["green_thumb", "seed_saver"]}},
	"mining": {5: ["prospector", "geologist"], 10: {"prospector": ["steady_hands", "smith"], "geologist": ["gemologist", "excavator"]}},
	"foraging": {5: ["gatherer", "forester"], 10: {"gatherer": ["botanist", "abundance"], "forester": ["lumberjack", "woodworker"]}},
	"fishing": {5: ["fisher", "steady_rod"], 10: {"fisher": ["angler", "treasure_hunter"], "steady_rod": ["patient", "netter"]}},
	"combat": {5: ["fighter", "tough"], 10: {"fighter": ["brute", "defender"], "tough": ["survivor", "medic"]}},
}
const PERK := {
	"grower": ["Grower", "Crops ship for 10% more."],
	"gardener": ["Gardener", "A further 10% chance of an extra crop at harvest."],
	"artisan": ["Artisan", "Wine, flour and cooked dishes ship for 40% more."],
	"merchant": ["Market gardener", "Crops ship for another 15% (25% in all)."],
	"green_thumb": ["Green thumb", "Another 15% chance of an extra crop at harvest."],
	"seed_saver": ["Seed saver", "A quarter of harvests give a seed back."],
	"prospector": ["Prospector", "A further 10% chance of an extra piece from each cut."],
	"geologist": ["Geologist", "Geodes turn up twice as often in the mine."],
	"steady_hands": ["Steady hands", "Cutting rock costs a quarter less energy."],
	"smith": ["Smith", "Metal bars ship for 50% more."],
	"gemologist": ["Gemologist", "Gems and minerals ship for 30% more."],
	"excavator": ["Excavator", "Geodes turn up twice as often again."],
	"gatherer": ["Gatherer", "A further 10% chance of extra forage."],
	"forester": ["Forester", "Felled trees give a quarter more wood."],
	"botanist": ["Botanist", "Forage ships for 40% more."],
	"abundance": ["Abundance", "Another 25% chance of extra forage."],
	"lumberjack": ["Lumberjack", "Swinging the axe costs no energy."],
	"woodworker": ["Woodworker", "Wood and resin ship for 50% more."],
	"fisher": ["Fisher", "Fish ship for 25% more."],
	"steady_rod": ["Steady rod", "The dial's green and yellow are 10% wider."],
	"angler": ["Angler", "Fish ship for another 25% (50% in all)."],
	"treasure_hunter": ["Treasure hunter", "Treasure chests bite three times as often."],
	"patient": ["Patient", "The dial's zones are another 10% wider."],
	"netter": ["Netter", "A quarter of fish come up in twos."],
	"fighter": ["Fighter", "Your weapon does a quarter more damage."],
	"tough": ["Tough", "Two more hearts of health."],
	"brute": ["Brute", "Another quarter more damage (half again in all)."],
	"defender": ["Defender", "Take a fifth less damage."],
	"survivor": ["Survivor", "Three more hearts of health."],
	"medic": ["Medic", "Food and medpacks heal half again as much."],
}


# The two to choose between at this level (5 or 10), given the perks already chosen; [] if none.
static func perk_options(skill: String, tier: int, chosen: Array) -> Array:
	if not PERKS.has(skill):
		return []
	if tier == 5:
		return PERKS[skill][5]
	if chosen.is_empty():
		return []
	return PERKS[skill][10].get(str(chosen[0]), [])

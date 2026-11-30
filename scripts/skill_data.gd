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

extends RefCounted
# Ships, weapons and fights for the FTL-style space battles (scripts/ship_battle.gd). 21 Nov 2026.
# Design: claude/echo-landing-ship-combat.md in the Project. Every number here is a first guess to tune in play.
#
# Ships are built on a grid of 24-px cells, FTL-style (Zachary, 21 Nov). A room is a rectangle of cells
# ("cells": Rect2i(column, row, width, height)); build() works out its picture rectangle ("rect"). Older ships
# still give "rect" in picture pixels. "sys" is the system the room holds: shields, engines, weapons, life
# (oxygen), pilot (cockpit), drones. A hit on a room damages its system.
#
# Doors (Zachary, 21 Nov: "doors to go to each room you can close and upgrade to lock"): each door joins two
# neighbouring cells of different rooms, [Vector2i, Vector2i]. Crew and the drone open them as they pass. You can
# click your own doors shut; "door_level" 2 or more locks shut doors (for boarders and fire, when those come).
# "max" is how many bars a system can hold; "power" is how many it starts with. pilot and drones are subsystems:
# they never take reactor power, they only work or not.

const SHIELD_RECHARGE := 2.5       # seconds to bring back one shield layer
const DRONE_REPAIR_TIME := 3.0     # seconds for the repair drone to fix one bar
const DRONE_SPEED := 70.0          # ship-picture pixels a second through the ducts
const ENEMY_REPAIR_TIME := 7.0     # seconds for an enemy crew to fix one bar
const SHOT_TIME := 0.7             # seconds a shot takes to cross the gap
const CELL := 24.0                 # one room cell, in ship-picture pixels (one station tile)

# The repair drone is your first crew member (Zachary, 21 Nov): you select it and send it bay to bay, the way you
# will order crew around on bigger ships. It repairs the bay it is in. In a working bay it boosts that system.
const DRONE_BOOST := {"shields": "shields recharge 25% faster", "weapons": "weapons charge 15% faster", "engines": "+5% evasion"}

# Effects (Zachary, 2 Dec: "like FTL i want each weapon to have a percentage chance for diferent effects like fire and
# hull breach, so we can have special varients"): "fire_chance" and "breach_chance", in a hundred, rolled for each
# room a hit damages (a beam rolls for every room it cuts). A breach is a hole in the room: its air rushes out until
# crew (or your drone) patch it. Missing keys fall back to the type's odds in EFFECT_ODDS; "fire": true means 100.
# Variants ("variant_of": the weapon it's a version of) use that weapon's art unless they have their own ("art").
# "event": not sold in stores; given by space events and quests.
const EFFECT_ODDS := {"laser": [10, 0], "missile": [20, 20], "beam": [0, 0], "flak": [5, 5], "special": [20, 20]}

const WEAPONS := {
	"burst_laser": {"name": "Burst laser", "type": "laser", "shots": 2, "damage": 1, "charge": 9.0, "power": 2, "color": Color("ff6a5a"),
		"price": 70, "about": "Two quick shots. The first strips a shield layer; the second gets through."},
	"rabble_laser": {"name": "Chernobog laser", "type": "laser", "shots": 1, "damage": 1, "charge": 11.0, "power": 1, "color": Color("7dff8a"),
		"price": 35, "about": "Cheap, light, and everywhere the Chernobog go. Better in pairs."},
	"heavy_laser": {"name": "Heavy laser", "fire_chance": 30, "breach_chance": 10, "type": "laser", "shots": 1, "damage": 2, "charge": 14.0, "power": 1, "color": Color("b6ff5a"),
		"price": 90, "about": "One slow, hard-hitting shot. Best once their shields are down."},
	# Missiles (Zachary, 21 Nov: lasers, missiles and beams): straight through shields, but each shot uses one of
	# your missiles (enemies have their own). Beams: a slow line cut across rooms; every room on the line takes the
	# damage, less one for each shield layer, and beams don't knock shields down. "length": the cut, in cell px.
	"missile_launcher": {"name": "Missile launcher", "fire_chance": 20, "breach_chance": 20, "type": "missile", "shots": 1, "damage": 2, "charge": 12.0, "power": 1,
		"color": Color("ffb04a"), "ammo": 1, "price": 65, "about": "Goes straight through shields. Uses one missile a shot."},
	"cutting_beam": {"name": "Cutting beam", "type": "beam", "shots": 1, "damage": 1, "charge": 12.0, "power": 1, "length": 60.0,
		"color": Color("ff5a5a"), "price": 50, "about": "Cuts a line across their rooms. Any shield stops it, so knock them down first."},
	"heavy_beam": {"name": "Heavy beam", "fire_chance": 10, "breach_chance": 0, "type": "beam", "shots": 1, "damage": 2, "charge": 16.0, "power": 3, "length": 84.0,
		"color": Color("ffd34a"), "price": 110, "about": "A long, hot cut across rooms. Each shield layer takes 1 off its damage."},
	# Rare weapons with special effects (Zachary, 21 Nov: "a couple more weapons with rare effects"). "rare": sold
	# by special merchants (Ooma, when she comes) and found in events; the Moogli trader carries them for now.
	# Twin missile: loads two missiles one after the other ("stages"); aim once one is loaded to fire it, or aim
	# before and it waits for both. Ion: no hull damage; knocks off a shield layer and stops shields coming back for
	# a moment, or with shields down shuts the room's system off for "ion" seconds. Toxin dart: fills the room with
	# gas that hurts the crew for "gas" seconds (your suit keeps it off you). Fire beam: sets every room it cuts
	# across on fire (fire damages the system and hurts the crew until it burns out or is put out). Flak: shards
	# that scatter over the rooms round the target. Chain laser: each volley in a row charges "chain" faster (two
	# steps at most; it resets when unpowered).
	"twin_missile": {"name": "Twin missile", "fire_chance": 20, "breach_chance": 30, "type": "missile", "shots": 1, "damage": 2, "charge": 9.0, "stages": 2, "power": 2,
		"color": Color("ffb04a"), "ammo": 1, "rare": true, "price": 130,
		"about": "Loads two missiles. Fire one as soon as it's in, or wait and fire both."},
	"ion_blast": {"name": "Ion blast", "type": "ion", "shots": 1, "damage": 0, "ion": 6.0, "charge": 8.0, "power": 1,
		"color": Color("5ac8ff"), "rare": true, "price": 75,
		"about": "No hull damage. Strips a shield layer and jams it, or shuts a system off for a few seconds."},
	"toxin_dart": {"name": "Toxin dart", "type": "poison", "shots": 1, "damage": 0, "gas": 6.0, "charge": 11.0, "power": 1,
		"color": Color("9cff5a"), "rare": true, "price": 80,
		"about": "Fills a room with gas that hurts the crew inside. Shields stop it."},
	"fire_beam": {"name": "Fire beam", "type": "beam", "shots": 1, "damage": 0, "fire": true, "charge": 14.0, "power": 2, "length": 72.0,
		"color": Color("ff8a2a"), "rare": true, "price": 95,
		"about": "Sets every room it cuts across on fire. Any shield stops it."},
	"flak_cannon": {"name": "Flak cannon", "fire_chance": 10, "breach_chance": 5, "type": "flak", "shots": 3, "damage": 1, "charge": 13.0, "power": 2,
		"color": Color("e0c8a0"), "rare": true, "price": 85,
		"about": "Three shards that scatter over nearby rooms. Great for stripping shields."},
	"chain_laser": {"name": "Chain laser", "type": "laser", "shots": 2, "damage": 1, "charge": 12.0, "chain": 0.25, "power": 2,
		"color": Color("45e1d5"), "rare": true, "price": 95,
		"about": "Two shots. Charges faster with every volley in a row."},
	# Variants (2 Dec): stronger or stranger versions of the guns above, for events, quests and rare stores. They
	# borrow the art of the weapon they're a version of.
	"burst_laser_2": {"name": "Burst laser II", "variant_of": "burst_laser", "type": "laser", "shots": 3, "damage": 1, "charge": 12.0,
		"power": 3, "fire_chance": 10, "breach_chance": 0, "color": Color("ff7a6a"), "rare": true, "price": 140,
		"about": "Three quick shots. Strips two shield layers and still gets one through."},
	"breach_laser": {"name": "Breaching laser", "variant_of": "heavy_laser", "type": "laser", "shots": 1, "damage": 1, "charge": 12.0,
		"power": 2, "fire_chance": 0, "breach_chance": 90, "color": Color("8ad8ff"), "rare": true, "event": true, "price": 120,
		"about": "A Terran boarding-yard cutter. Light, but almost every hit holes the room and lets the air out."},
	"incendiary_laser": {"name": "Incendiary laser", "variant_of": "rabble_laser", "type": "laser", "shots": 1, "damage": 1, "charge": 11.0,
		"power": 1, "fire_chance": 60, "breach_chance": 0, "color": Color("ffa04a"), "rare": true, "price": 85,
		"about": "A Chernobog favourite, loaded with burning slugs. Most hits start a fire."},
	"hull_missile": {"name": "Hull-buster missile", "variant_of": "missile_launcher", "type": "missile", "shots": 1, "damage": 3,
		"charge": 16.0, "power": 2, "fire_chance": 10, "breach_chance": 60, "ammo": 1, "color": Color("ff8a4a"), "rare": true, "event": true,
		"price": 150, "about": "Straight through shields and through the hull behind them. Uses one missile."},
	"pike_beam": {"name": "Pike beam", "variant_of": "heavy_beam", "type": "beam", "shots": 1, "damage": 1, "charge": 13.0, "power": 2,
		"length": 120.0, "fire_chance": 0, "breach_chance": 15, "color": Color("c8a0ff"), "rare": true, "event": true, "price": 130,
		"about": "A very long, thin cut. Weak, but it can reach right across a ship, and now and then it holes a room."},
	# Exotic weapons (2 Dec, Zachary: "a final mystery ship unlock is a refitted custodian ship with some exotic alien
	# tech weapons"): Precursor guns, on the Seedship Hymn and its guardian. "pierce": shield layers a beam ignores.
	# A missile with no "ammo" uses none of yours.
	"prism_lance": {"name": "Prism lance", "variant_of": "heavy_beam", "type": "beam", "shots": 1, "damage": 2, "charge": 15.0, "power": 3,
		"length": 132.0, "pierce": 1, "fire_chance": 0, "breach_chance": 20, "color": Color("bff4ff"), "rare": true, "event": true,
		"exotic": true, "price": 260, "about": "Precursor glass that folds light into a long cut. Ignores one shield layer."},
	"choir_ion": {"name": "Choir emitter", "variant_of": "ion_blast", "type": "ion", "shots": 2, "damage": 0, "ion": 8.0, "charge": 10.0,
		"power": 2, "color": Color("e3c8ff"), "rare": true, "event": true, "exotic": true, "price": 220,
		"about": "Sings two notes that jam shields or silence a system. No hull damage."},
	"seed_shard": {"name": "Seed shard", "variant_of": "missile_launcher", "type": "missile", "shots": 1, "damage": 2, "charge": 11.0,
		"power": 2, "fire_chance": 25, "breach_chance": 25, "color": Color("9dffcf"), "rare": true, "event": true, "exotic": true,
		"price": 240, "about": "Grown in the keel, not built. Straight through shields, and it uses none of your missiles."},
	# Ivan's overcharged gun (phase 2). Needs no power; a hit on his weapons room drains its charge.
	"ivan_cannon": {"name": "Overcharged cannon", "fire_chance": 30, "breach_chance": 30, "type": "special", "shots": 1, "damage": 3, "charge": 16.0, "power": 0, "color": Color("ffd34a"),
		"price": 0, "about": "Ivan's. Not for sale."},
}

# A weapon's odds, in a hundred, of starting a fire and of breaching the hull where it hits.
static func fire_chance(wd: Dictionary) -> int:
	if wd.has("fire_chance"):
		return int(wd["fire_chance"])
	if bool(wd.get("fire", false)):
		return 100
	return int((EFFECT_ODDS.get(str(wd.get("type", "laser")), [0, 0]) as Array)[0])


static func breach_chance(wd: Dictionary) -> int:
	if wd.has("breach_chance"):
		return int(wd["breach_chance"])
	return int((EFFECT_ODDS.get(str(wd.get("type", "laser")), [0, 0]) as Array)[1])


# The picture a weapon uses: its own, or the one of the weapon it's a version of.
static func weapon_art(wid: String) -> String:
	var wd: Dictionary = WEAPONS.get(wid, {})
	return str(wd.get("art", wd.get("variant_of", wid)))


# One line about a weapon's effects, for stores and the battle screen ("" when it has none).
static func effect_words(wd: Dictionary) -> String:
	var bits: Array = []
	if fire_chance(wd) > 0:
		bits.append("FIRE %d%%" % fire_chance(wd))
	if breach_chance(wd) > 0:
		bits.append("BREACH %d%%" % breach_chance(wd))
	return "   ".join(bits)


# Stores (Zachary, 21 Nov: a trading window like FTL's). Prices are first guesses: fuel, missiles and drone
# parts each, hull repair per point. Weapons sell back for half.
# By zone (23 Nov): each zone's store has its own weapons, prices and trade goods.
#   "markup"  - weapon prices times this
#   "goods"   - trade goods it sells (TRADE_VALUE x "sells_at")
#   "buys"    - trade goods it buys: item -> times TRADE_VALUE ("*" = anything in TRADE_VALUE)
#   "drones"  - drones it sells (DRONES; 7 Dec)
# The pirate fence pays best for salvage, no questions asked; the Collective pays well for rare resources.
# Ooma's ship is the special merchant (claude/echo-landing-ship-combat.md): met on runs on the days she isn't on
# the station (not Wednesdays or Saturdays), selling the rare weapons.
const STORES := {
	"terran_depot": {"name": "Terran supply depot", "weapons": ["burst_laser", "heavy_laser", "missile_launcher", "cutting_beam"],
		"markup": 1.0, "fuel": 5, "missiles": 10, "drone_parts": 9, "repair": 6, "sells_at": 2.0,
		"goods": ["hull_plate", "coil_wire", "lithium_cell", "circuit_board"],
		"augments": ["shield_cap", "stealth"], "drones": ["repair_drone", "laser_drone"], "buys": {"*": 0.9}},
	"moogli_trader": {"name": "Moogli trader", "weapons": ["heavy_laser", "rabble_laser", "cutting_beam", "toxin_dart", "twin_missile"],
		"markup": 1.0, "fuel": 6, "missiles": 12, "drone_parts": 10, "repair": 8, "sells_at": 1.8,
		"goods": ["coil_wire", "lithium_cell", "rare_earths", "hull_plate"],
		"augments": ["salvage_arm", "fuel_recycler"], "drones": ["repair_drone", "boarding_drone"], "buys": {"*": 1.0}},
	"collective_market": {"name": "Collective market", "weapons": ["heavy_beam", "ion_blast", "missile_launcher", "burst_laser", "burst_laser_2"],
		"markup": 1.1, "fuel": 7, "missiles": 11, "drone_parts": 8, "repair": 9, "sells_at": 2.0,
		"goods": ["helium_3", "rare_earths", "circuit_board", "lithium_cell"],
		"augments": ["coil_tune", "nano_patch"], "drones": ["laser_drone", "ion_drone"], "buys": {"*": 1.0, "rare_earths": 1.3, "helium_3": 1.3, "cobalt_60": 1.3, "void_sapphire": 1.2}},
	"pirate_fence": {"name": "Pirate fence", "weapons": ["rabble_laser", "flak_cannon", "missile_launcher", "heavy_laser", "incendiary_laser"],
		"markup": 1.2, "fuel": 8, "missiles": 9, "drone_parts": 12, "repair": 10, "sells_at": 2.5,
		"goods": ["cobalt_60", "void_sapphire", "circuit_board"],
		"augments": ["salvage_arm", "stealth"], "drones": ["boarding_drone", "laser_drone"], "buys": {"*": 1.5}},
	"ooma": {"name": "Ooma's ship", "weapons": ["twin_missile", "ion_blast", "toxin_dart", "fire_beam", "flak_cannon", "chain_laser"],
		"markup": 1.1, "fuel": 6, "missiles": 10, "drone_parts": 8, "repair": 8, "sells_at": 2.2,
		"goods": ["void_sapphire", "helium_3", "cobalt_60", "circuit_board"],
		"augments": ["coil_tune", "shield_cap", "nano_patch"], "drones": ["ion_drone", "boarding_drone", "repair_drone"], "buys": {"*": 1.2}},
}
const ZONE_STORE := {"Terran": "terran_depot", "Zaa'sh": "moogli_trader", "Collective": "collective_market", "Reach": "pirate_fence"}

# What trade goods are worth (Bram's price in main.gd SELL, where he buys them). Stores buy and sell around this.
const TRADE_VALUE := {"scrap": 2, "hull_plate": 25, "coil_wire": 15, "circuit_board": 45, "lithium_cell": 35,
	"rare_earths": 25, "helium_3": 80, "cobalt_60": 70, "void_sapphire": 100}


# The starter fighter, redrawn after the intro movie and approved by Zachary (21 Nov): plane wings, engine pods out
# behind, a 2 x 2 cockpit under a long canopy. 7 x 4 cells (168 x 96). Art by tools/dev/ship_art/starter.py:
# art/ships/starter/hull.png outside, interior.png the cut-away; art/lunar/player_ship.png is its four repair stages
# for the Shuttle Bay. A single-seat fighter: behind the cockpit are sealed bays only the repair drone gets into,
# through small hatches (the "doors" below). Other ships are walkable all through.
# Two guns from the start (Zachary, 30 Nov: the first story fights were too hard with one laser): the Burst laser
# and a Heavy laser, with a third bar of weapons power and a seventh reactor bar so both can be powered at once.
# (A laser, not the missile launcher: missiles run out, and there's nowhere to buy more before the second flight.)
const STARTER := {
	# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
	"airlocks": [[Vector2i(3, 2), Vector2i(3, 3)]],
	"name": "Your fighter",
	"art": "res://art/ships/starter/hull.png", "frames": 1, "frame": 0, "size": Vector2(168, 96),
	"interior": "res://art/ships/starter/interior.png", "art_scale": 2,    # double resolution: story2x.py
	"hull": 12, "reactor": 7, "drones": 1, "door_level": 1,
	"weapons": ["burst_laser", "heavy_laser"],   # one per slot ("" is an empty slot; bigger ships have more slots)
	"mounts_under_hull": true,
	"mounts": [Vector2(98, 21.5), Vector2(98, 74)],   # upper and lower hull lips, ahead of the wing roots
	"systems": {"shields": [2, 2], "engines": [2, 1], "weapons": [3, 3], "life": [1, 1], "pilot": [1, 1], "drones": [1, 1]},
	"rooms": [
		{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
		{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(2, 1, 1, 1)},
		{"id": "drones", "label": "Drone bay", "sys": "drones", "cells": Rect2i(2, 2, 1, 1)},
		{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 1, 1, 1)},
		{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(3, 2, 1, 1)},
		{"id": "cockpit", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 1, 1, 1), "crew": true},
		{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(4, 1, 1, 2), "crew": true},
		{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(5, 2, 1, 1), "crew": true},
	],
	"doors": [
		[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(2, 2)],
		[Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(3, 2)],
		[Vector2i(3, 1), Vector2i(4, 1)],
		[Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(4, 2), Vector2i(5, 2)],
	],
	"hub": Vector2(60, 60),                 # the drone's home: the middle of the drone bay
}

# Your first bigger ship, after Freya's quest (the tarp-covered fighter in the bay), at double resolution: walkable
# all through, for a crew. Art and rooms: tools/dev/ship_art/story2x.py. Not wired in yet: the battle still
# assumes the starter (one pilot and the repair drone); crew of your own come with this ship. Stats are first guesses.
const COVERED_FIGHTER := {
	# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
	"airlocks": [[Vector2i(2, 2), Vector2i(2, 1)], [Vector2i(2, 2), Vector2i(2, 3)]],
	"name": "Covered fighter",
	"art": "res://art/ships/covered_fighter/hull.png", "frames": 1, "frame": 0, "size": Vector2(216, 120),
	"interior": "res://art/ships/covered_fighter/interior.png", "art_scale": 2,
	"hull": 16, "reactor": 8, "drones": 0, "door_level": 1,
	"weapons": ["burst_laser", "", ""],
	"mounts_under_hull": true,
	"mounts": [Vector2(148.5, 32), Vector2(149, 87.5), Vector2(111, 10), Vector2(111.5, 109.5)],
	# boarding pods and a medbay (Zachary, 22 Nov; claude/echo-landing-boarding.md); not used in battle until boarding
	"systems": {"shields": [2, 2], "engines": [2, 1], "weapons": [3, 2], "life": [1, 1], "pilot": [1, 1],
		"pods": [2, 1], "medbay": [1, 1]},
	"rooms": [
		{"id": "pods", "label": "Boarding pods", "sys": "pods", "cells": Rect2i(3, 2, 1, 1), "crew": true},
		{"id": "crew", "label": "Crew deck", "sys": "", "cells": Rect2i(4, 2, 1, 1), "crew": true},
		{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 2, 1, 1), "crew": true},
		{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 2, 1, 1), "crew": true},
		{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 1, 2, 1), "crew": true},
		{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 3, 2, 1), "crew": true},
		{"id": "medbay", "label": "Medbay", "sys": "medbay", "cells": Rect2i(5, 2, 1, 1), "crew": true},
		{"id": "cockpit", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(7, 2, 1, 1), "crew": true},
		{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(6, 2, 1, 1), "crew": true},
	],
	"doors": [
		[Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 2), Vector2i(3, 1)],
		[Vector2i(3, 2), Vector2i(3, 3)], [Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(4, 2), Vector2i(5, 2)],
		[Vector2i(5, 2), Vector2i(6, 2)],
		[Vector2i(6, 2), Vector2i(7, 2)],
	],
}

# Enemy ships. "shape" is the outline drawn until real art exists (art/ships/<id>.png, facing left).
const ENEMIES := {
	# Drawn at double resolution (Zachary, 21 Nov: "lets double the pixels"): 48 art px per cell, so "art_scale" 2.
	# "size" and every room stay in 24-px cells; the battle fits the picture on its own pixels. Art and its rooms:
	# tools/dev/ship_art/rabble_cutter_2x.py (ROOMS and DOORS there must match these). Art faces right; the battle
	# mirrors ships with art so they face you.
	"rabble_cutter": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)]],
		"name": "Chernobog Cutter", "size": Vector2(144, 96), "hull": 8, "crew": 3,
		"art": "res://art/ships/rabble_cutter/hull.png", "interior": "res://art/ships/rabble_cutter/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser", "rabble_laser"],
		# Where guns attach to the hull's sides near the front, FTL-style (Zachary, 21 Nov): just outside the hull edge,
		# in the order guns fill them: top front, bottom front, top back, bottom back. Whatever guns the ship spawns
		# with go on the first ones; the game draws them there.
		"mounts_under_hull": true,
		"mounts": [Vector2(95.5, 9), Vector2(94.5, 86.5), Vector2(45.5, 7), Vector2(30.5, 89)],
		"systems": {"shields": [2, 2], "engines": [1, 1], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(4, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(4, 2, 1, 1)},
		],
		"doors": [
			[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(2, 2)],
			[Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(3, 2)],
			[Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(3, 2), Vector2i(4, 2)],
			[Vector2i(4, 1), Vector2i(4, 2)],
		],
	},
	# Ivan's flagship at double resolution (art_scale 2), 9 x 6 cells. Art and rooms: tools/dev/ship_art/story2x.py
	# (INSIDES there must match these rooms and doors). Mounts on the hull's sides near the front, in the order guns
	# fill them: top front, bottom front, then the nose for the overcharged cannon he adds at half hull, then the
	# back pair.
	"ivan_flagship": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(2, 4), Vector2i(2, 5)]],
		"name": "Ivan's flagship", "size": Vector2(216, 144), "hull": 14, "crew": 5,
		"art": "res://art/ships/ivan_flagship/hull.png", "interior": "res://art/ships/ivan_flagship/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser", "heavy_laser"],
		"bow_overhang": 17,   # picture pixels reserved for the deployed cannon
		"mounts_under_hull": true,
		"mounts": [Vector2(158.5, 20.5), Vector2(158.5, 123.5), Vector2(193, 72), Vector2(72, 8), Vector2(50, 136)],
		# "cannon": the room for his special weapon (Zachary, 21 Nov, like FTL's special weapon rooms). Crewed, the
		# cannon charges faster; damaged, it can't charge, and a hit there drains it.
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1], "cannon": [1, 1]},
		"overcharge_at": 0.5,              # at half hull he brings out the cannon
		"rooms": [
			{"id": "crew", "label": "Crew deck", "sys": "", "cells": Rect2i(5, 2, 2, 2)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(1, 1, 2, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 2, 2, 2)},
			{"id": "brig", "label": "Brig", "sys": "", "cells": Rect2i(1, 4, 2, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 1, 2, 2)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 3, 2, 2)},
			{"id": "cannon", "label": "Cannon", "sys": "cannon", "cells": Rect2i(5, 1, 2, 1)},
			{"id": "hold_bottom", "label": "Hold", "sys": "", "cells": Rect2i(5, 4, 2, 1)},
			{"id": "pilot", "label": "Bridge", "sys": "pilot", "cells": Rect2i(7, 2, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(7, 3, 1, 1)},
		],
		"doors": [
			[Vector2i(1, 1), Vector2i(1, 2)], [Vector2i(1, 3), Vector2i(1, 4)], [Vector2i(2, 2), Vector2i(3, 2)],
			[Vector2i(2, 3), Vector2i(3, 3)], [Vector2i(4, 2), Vector2i(5, 2)], [Vector2i(4, 3), Vector2i(5, 3)],
			[Vector2i(6, 1), Vector2i(6, 2)], [Vector2i(6, 3), Vector2i(6, 4)], [Vector2i(6, 2), Vector2i(7, 2)],
			[Vector2i(7, 2), Vector2i(7, 3)],
		],
	},
	# Pirate bases at double resolution (art and rooms: tools/dev/ship_art/bases2x.py INSIDES, which these must match).
	# Asteroids don't dodge: no engines, so no evasion. Their guns sit on the turret rings. Stats are first guesses.
	"pirate_stronghold": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(4, 2), Vector2i(4, 1)]],
		"name": "Pirate stronghold", "size": Vector2(192, 144), "hull": 16, "crew": 4,
		"art": "res://art/ships/pirate_stronghold/hull.png", "interior": "res://art/ships/pirate_stronghold/interior.png", "art_scale": 2,
		"weapons": ["heavy_laser", "rabble_laser"],
		"mount_cover": "res://art/ships/pirate_stronghold/mount_cover.png",
		"mounts_under_hull": true,
		"mounts": [Vector2(145, 42), Vector2(145, 103.5), Vector2(56, 40.5), Vector2(57, 104.5)],
		"systems": {"shields": [4, 4], "weapons": [3, 3], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Barracks", "sys": "", "cells": Rect2i(4, 2, 1, 2)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(3, 3, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(5, 2, 1, 1)},
			{"id": "pilot", "label": "Command", "sys": "pilot", "cells": Rect2i(5, 3, 1, 1)},
		],
		"doors": [[Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 2), Vector2i(5, 2)], [Vector2i(4, 3), Vector2i(5, 3)]],
	},
	"rabble_nest": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(4, 2), Vector2i(4, 1)], [Vector2i(3, 3), Vector2i(3, 4)]],
		"name": "The Nest", "size": Vector2(240, 144), "hull": 24, "crew": 6,
		"art": "res://art/ships/rabble_nest/hull.png", "interior": "res://art/ships/rabble_nest/interior.png", "art_scale": 2,
		"weapons": ["heavy_laser", "heavy_laser", "rabble_laser"],
		"mount_cover": "res://art/ships/rabble_nest/mount_cover.png",
		"mounts_under_hull": true,
		"mounts": [Vector2(155, 34), Vector2(157, 112.5), Vector2(69.5, 33.5), Vector2(69.5, 113), Vector2(30, 60.5)],
		"systems": {"shields": [4, 4], "weapons": [4, 4], "life": [2, 2], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Barracks", "sys": "", "cells": Rect2i(4, 2, 1, 2)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(3, 3, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(5, 2, 1, 1)},
			{"id": "pilot", "label": "Command", "sys": "pilot", "cells": Rect2i(5, 3, 1, 1)},
			{"id": "dock", "label": "Dock", "sys": "", "cells": Rect2i(6, 2, 1, 2)},
			{"id": "hangar", "label": "Hangar", "sys": "", "cells": Rect2i(7, 2, 2, 2)},
		],
		"doors": [[Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 2), Vector2i(5, 2)], [Vector2i(4, 3), Vector2i(5, 3)], [Vector2i(5, 2), Vector2i(6, 2)], [Vector2i(6, 2), Vector2i(7, 2)]],
	},
}

# Ana's fight (second flight, Zachary 21 Nov). At half hull ("break_at") the battle stops: her own crew, Ivan's
# loyalists, turn on her, and main.gd starts the fight against their gunship.
const ANA_SHIPS := {
	# Both at double resolution (art_scale 2). Art and rooms: tools/dev/ship_art/story2x.py (INSIDES there must
	# match these rooms and doors). Guns attach at "mounts" on the hull's sides, front pair first.
	"ana_corsair": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(2, 3), Vector2i(2, 4)]],
		"name": "Ana's corsair", "size": Vector2(168, 120), "hull": 12, "crew": 4,
		"art": "res://art/ships/ana_corsair/hull.png", "interior": "res://art/ships/ana_corsair/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser", "heavy_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(109, 41), Vector2(104, 78), Vector2(49, 7.5), Vector2(48.5, 111)],
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"break_at": 0.5,
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(1, 2, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 2, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(1, 3, 2, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "chart", "label": "Charts", "sys": "", "cells": Rect2i(4, 2, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 2, 1, 1)},
		],
		"doors": [
			[Vector2i(1, 1), Vector2i(1, 2)], [Vector2i(1, 2), Vector2i(1, 3)], [Vector2i(1, 2), Vector2i(2, 2)],
			[Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(4, 2), Vector2i(5, 2)],
		],
	},
	"loyalist_gunship": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(3, 1), Vector2i(3, 0)]],
		"name": "Loyalist gunship", "size": Vector2(120, 96), "hull": 8, "crew": 3,
		"art": "res://art/ships/loyalist_gunship/hull.png", "interior": "res://art/ships/loyalist_gunship/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser", "rabble_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(80, 7), Vector2(71, 89), Vector2(18, 7), Vector2(18.5, 89)],
		"systems": {"shields": [2, 2], "engines": [1, 1], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(4, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(4, 2, 1, 1)},
		],
		"doors": [
			[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)],
			[Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(4, 1)],
			[Vector2i(4, 1), Vector2i(4, 2)],
		],
	},
}


# The culture ships (Claude, 21 Nov; art approved by Zachary), at double resolution (art_scale 2). Generated from
# tools/dev/ship_art/fleet2x.py INSIDES (rooms, doors, mounts), so art and game agree; stats are first guesses to
# tune. Each also comes Chernobog-repainted: enemy("<id>_rabble") flies it as a pirate (hull_rabble.png art).
const CULTURE_SHIPS := {
	"terran_patrol": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(3, 1), Vector2i(3, 0)]],
		"name": "Terran patrol", "size": Vector2(168, 96), "hull": 10, "crew": 4,
		"art": "res://art/ships/terran_patrol/hull.png", "interior": "res://art/ships/terran_patrol/interior.png", "art_scale": 2,
		"weapons": ["burst_laser", "missile_launcher"],
		"mounts_under_hull": true,
		"mounts": [Vector2(110, 16.5), Vector2(109.5, 80.5), Vector2(50.5, 4), Vector2(50.5, 92)],
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [3, 3], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(3, 1, 2, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 2, 2, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(5, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(3, 2)], [Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(5, 1), Vector2i(5, 2)]],
	},
	"zaash_skiff": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 2), Vector2i(2, 3)]],
		"name": "Zaa'sh skiff", "size": Vector2(144, 96), "hull": 9, "crew": 3,
		"art": "res://art/ships/zaash_skiff/hull.png", "interior": "res://art/ships/zaash_skiff/interior.png", "art_scale": 2,
		"weapons": ["heavy_laser", "cutting_beam"],
		"mounts_under_hull": true,
		"mounts": [Vector2(104, 5.5), Vector2(103.5, 90), Vector2(20, 11), Vector2(18, 85)],
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(4, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(4, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(4, 1), Vector2i(4, 2)]],
	},
	"vuultam_garden": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)]],
		"name": "Vuultam garden ship", "size": Vector2(168, 96), "hull": 10, "crew": 3,
		"art": "res://art/ships/vuultam_garden/hull.png", "interior": "res://art/ships/vuultam_garden/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(106.5, 13), Vector2(104, 84.5), Vector2(70, 5), Vector2(65.5, 91)],
		"systems": {"shields": [4, 4], "engines": [1, 1], "weapons": [1, 1], "life": [2, 2], "pilot": [1, 1]},
		"rooms": [
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 1, 2, 2)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(4, 1, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(4, 2, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(5, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(5, 1), Vector2i(5, 2)]],
	},
	"moogli_trader": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(1, 2), Vector2i(1, 3)]],
		"name": "Moogli trader", "size": Vector2(144, 96), "hull": 8, "crew": 3,
		"art": "res://art/ships/moogli_trader/hull.png", "interior": "res://art/ships/moogli_trader/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(104, 4), Vector2(103.5, 93.5)],
		"systems": {"shields": [2, 2], "engines": [1, 1], "weapons": [1, 1], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "hold", "label": "Hold", "sys": "", "cells": Rect2i(3, 1, 1, 2)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(4, 1, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(4, 2, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(5, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(5, 1), Vector2i(5, 2)]],
	},
	"ervani_courier": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)]],
		"name": "Ervani courier", "size": Vector2(144, 96), "hull": 7, "crew": 3,
		"art": "res://art/ships/ervani_courier/hull.png", "interior": "res://art/ships/ervani_courier/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser", "rabble_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(37.5, 9), Vector2(38, 85.5), Vector2(99, 12), Vector2(99, 83)],
		"systems": {"shields": [2, 2], "engines": [3, 3], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(4, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(4, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(4, 1), Vector2i(4, 2)]],
	},
	"scyldar_lantern": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(1, 2), Vector2i(1, 3)]],
		"name": "Scyldar lantern ship", "size": Vector2(168, 96), "hull": 10, "crew": 3,
		"art": "res://art/ships/scyldar_lantern/hull.png", "interior": "res://art/ships/scyldar_lantern/interior.png", "art_scale": 2,
		"weapons": ["heavy_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(105.5, 15.5), Vector2(104.5, 80), Vector2(41.5, 1.5), Vector2(40, 94)],
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "hold", "label": "Hold", "sys": "", "cells": Rect2i(4, 1, 1, 2)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(5, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(5, 1), Vector2i(5, 2)]],
	},
	"arachnay_weaver": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(1, 2), Vector2i(1, 3)]],
		"name": "Arachnay weaver", "size": Vector2(144, 96), "hull": 9, "crew": 4,
		"art": "res://art/ships/arachnay_weaver/hull.png", "interior": "res://art/ships/arachnay_weaver/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser", "heavy_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(104, 14.5), Vector2(101, 81.5), Vector2(34, 7), Vector2(34, 90.5)],
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(2, 2, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 2)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(3, 2, 1, 1)},
			{"id": "hold", "label": "Hold", "sys": "", "cells": Rect2i(4, 1, 1, 2)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(5, 1, 1, 1)},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(5, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(5, 1), Vector2i(5, 2)]],
	},
	"collective_freighter": {
		# airlocks to space, for venting fires (tools/dev/ship_art/kit2x.py pick_airlocks)
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(1, 3), Vector2i(1, 4)]],
		"name": "Collective freighter", "size": Vector2(192, 120), "hull": 12, "crew": 4,
		"art": "res://art/ships/collective_freighter/hull.png", "interior": "res://art/ships/collective_freighter/interior.png", "art_scale": 2,
		"weapons": ["rabble_laser"],
		"mounts_under_hull": true,
		"mounts": [Vector2(142, 13), Vector2(141, 105), Vector2(42.5, 9), Vector2(80, 112)],
		"systems": {"shields": [2, 2], "engines": [1, 1], "weapons": [1, 1], "life": [1, 1], "pilot": [1, 1]},
		"rooms": [
			{"id": "crew", "label": "Crew", "sys": "", "cells": Rect2i(3, 3, 1, 1)},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(1, 1, 1, 3)},
			{"id": "corridor", "label": "Corridor", "sys": "", "cells": Rect2i(2, 2, 5, 1)},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(2, 1, 1, 1)},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 1, 1, 1)},
			{"id": "hold_top", "label": "Hold", "sys": "", "cells": Rect2i(4, 1, 2, 1)},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(2, 3, 1, 1)},
			{"id": "hold_bottom", "label": "Hold", "sys": "", "cells": Rect2i(4, 3, 2, 1)},
			{"id": "pilot", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(7, 2, 1, 1)},
		],
		"doors": [[Vector2i(1, 2), Vector2i(2, 2)], [Vector2i(2, 2), Vector2i(2, 1)], [Vector2i(3, 2), Vector2i(3, 1)], [Vector2i(4, 2), Vector2i(4, 1)], [Vector2i(2, 2), Vector2i(2, 3)], [Vector2i(3, 2), Vector2i(3, 3)], [Vector2i(4, 2), Vector2i(4, 3)], [Vector2i(6, 2), Vector2i(7, 2)]],
	},
}

# What a won fight pays: [credits, {item: count}].
const REWARDS := {
	"rabble_cutter": [40, {"hull_plate": 1, "scrap": 3}],
	"ivan_flagship": [150, {"hull_plate": 2, "coil_wire": 2, "scrap": 5, "circuit_board": 1}],
	"loyalist_gunship": [60, {"coil_wire": 1, "scrap": 3, "lithium_cell": 1}],
}


# Every enemy ship, whatever table it is in, built for battle.
static func enemy(id: String) -> Dictionary:
	if ENEMY_VARIANTS.has(id):
		var v: Dictionary = ENEMY_VARIANTS[id]
		var d: Dictionary = enemy(str(v["base"]))
		d["name"] = str(v["name"])
		d["hull"] = int(d["hull"]) + int(v.get("hull_add", 0))
		d["weapons"] = (v["weapons"] as Array).duplicate()
		if v.has("crew"):
			d["crew"] = int(v["crew"])
		var systems: Dictionary = d["systems"]
		for key in v.get("systems", {}):
			systems[key] = v["systems"][key]
		d["kind_of"] = str(d.get("kind_of", v["base"]))     # whose crew (ship_battle.gd CREW_KIND)
		return d
	if FRAME_ENEMIES.has(id):
		return build((FRAME_SHIPS[id] as Dictionary).merged(FRAME_ENEMIES[id], true))
	if ENEMIES.has(id):
		return build(ENEMIES[id])
	if CULTURE_SHIPS.has(id):
		return build(CULTURE_SHIPS[id])
	# Chernobog pirates fly other peoples' ships, haphazardly repainted (Zachary, 21 Nov): the same rooms, the repainted
	# art, and Chernobog guns.
	if id.ends_with("_rabble") and CULTURE_SHIPS.has(id.trim_suffix("_rabble")):
		var base: String = id.trim_suffix("_rabble")
		var def: Dictionary = CULTURE_SHIPS[base].duplicate(true)
		def["name"] = "Chernobog %s" % str(def["name"]).to_lower()
		def["art"] = "res://art/ships/%s/hull_rabble.png" % base
		def["interior"] = "res://art/ships/%s/interior_rabble.png" % base
		var guns: Array = []
		for i in range(maxi(2, (def["weapons"] as Array).size())):
			guns.append("rabble_laser")
		def["weapons"] = guns
		return build(def)
	return build(ANA_SHIPS.get(id, {}))


# A ship ready for battle: a copy of its table, with each room's picture rectangle ("rect") worked out from its
# cells, and its doors as "door_list": {"a", "b" (the rooms either side; "" is space, for an airlock), "at" (the
# door's middle, picture pixels), "across" (true for a door in a wall that runs up and down), "open", "locked",
# "pass" (seconds it stays open after someone walks through)}.
static func build(def: Dictionary) -> Dictionary:
	var ship: Dictionary = def.duplicate(true)
	var rooms: Array = ship.get("rooms", [])
	for room in rooms:
		if room.has("cells"):
			var c: Rect2i = room["cells"]
			room["rect"] = Rect2(Vector2(c.position) * CELL, Vector2(c.size) * CELL)
	var doors: Array = []
	for pair in ship.get("doors", []) + ship.get("airlocks", []):
		var a: Vector2i = pair[0]
		var b: Vector2i = pair[1]
		var across: bool = a.y == b.y
		var at := Vector2(maxi(a.x, b.x) * CELL, (a.y + 0.5) * CELL) if across else Vector2((a.x + 0.5) * CELL, maxi(a.y, b.y) * CELL)
		var ra: String = _room_at_cell(rooms, a)
		var rb: String = _room_at_cell(rooms, b)
		if ra == "":                 # an airlock: the room always on side a, space ("") on side b
			ra = rb
			rb = ""
		doors.append({"a": ra, "b": rb, "at": at, "across": across, "airlock": rb == "",
			"open": false, "locked": false, "pass": 0.0})
	ship["door_list"] = doors
	return ship


static func _room_at_cell(rooms: Array, cell: Vector2i) -> String:
	for room in rooms:
		if room.has("cells") and (room["cells"] as Rect2i).has_point(cell):
			return str(room["id"])
	return ""


# The way from one room to another through the doors, as steps {"door", "room" (the room you are in after it)}.
# Empty when they are the same room, when there's no way through, or when the ship has no doors.
static func route(ship: Dictionary, from_id: String, to_id: String) -> Array:
	if from_id == to_id or from_id == "":
		return []
	var came := {from_id: []}
	var queue: Array = [from_id]
	while queue.size() > 0:
		var here: String = queue.pop_front()
		if here == to_id:
			break
		for d in ship.get("door_list", []):
			var other := ""
			if str(d["a"]) == here:
				other = str(d["b"])
			elif str(d["b"]) == here:
				other = str(d["a"])
			if other == "" or came.has(other):
				continue
			came[other] = [here, d]
			queue.append(other)
	if not came.has(to_id):
		return []
	var steps: Array = []
	var at: String = to_id
	while at != from_id:
		var link: Array = came[at]
		steps.push_front({"door": link[1], "room": at})
		at = str(link[0])
	return steps

# ---------------------------------------------------------------- the jump map (scripts/ship_map.gd)
# A big circle round the Landing: five rings, split into four zones of control. All of it is the neutral zone.
# Angles in degrees: 0 points right (east), 90 points down (south).
const ZONES := [
	{"name": "Terran influence", "from": -135.0, "to": -45.0, "color": Color("222e5c"), "text": Color("6eaaff")},
	{"name": "Zaa'sh influence", "from": -45.0, "to": 45.0, "color": Color("4e361e"), "text": Color("f0aa5a")},
	{"name": "The Rabble's Reach", "from": 45.0, "to": 135.0, "color": Color("46161e"), "text": Color("f05050")},
	{"name": "Collective influence", "from": 135.0, "to": 225.0, "color": Color("1c4030"), "text": Color("6edc8c")},
]
const RING_STOPS := [0, 4, 8, 12, 16, 20]      # how many stops each ring has (ring 0 is the Landing)

# The jump map's shape (24 Nov; Zachary: zones "a little fluid ... not a straight line", rings "rough rings", "i
# dont like circles", "make the overall map a giant hexagon, so it still looks clean"). Map units: 30 a ring, the
# Landing at 0,0. MAP_EDGE is the big flat-topped hexagon; MAP_RINGS[ring] is a rough hexagon (its corners and the
# middle of each side pushed in or out); MAP_BORDERS are the bent lines between the zones (Terran/Zaa'sh first),
# from the Landing outward; MAP_ZONES are the zones' outlines in ZONES order. Fixed, so the map is the same every
# day. Made by the mock-up script (/home/claude/work/space_map_mock/mock_map_hex.py, jump_map_hex_1080p.png).
const MAP_EDGE := [Vector2(163.0, 0.0), Vector2(81.5, 141.2), Vector2(-81.5, 141.2), Vector2(-163.0, 0.0), Vector2(-81.5, -141.2), Vector2(81.5, -141.2)]
const MAP_RINGS := [
	[],
	[Vector2(27.6, 0.2), Vector2(25.6, 17.7), Vector2(15.7, 27.1), Vector2(1.1, 22.6), Vector2(-15.2, 27.7), Vector2(-26.6, 17.2), Vector2(-27.5, 1.2), Vector2(-26.3, -12.8), Vector2(-15.2, -25.6), Vector2(-0.8, -27.6), Vector2(13.6, -24.1), Vector2(20.3, -12.1)],
	[Vector2(60.9, -2.2), Vector2(48.7, 24.5), Vector2(29.0, 51.5), Vector2(-1.1, 52.7), Vector2(-27.6, 53.6), Vector2(-45.7, 25.1), Vector2(-61.8, -2.5), Vector2(-42.7, -23.4), Vector2(-33.3, -52.9), Vector2(1.8, -53.2), Vector2(29.7, -52.2), Vector2(44.0, -28.3)],
	[Vector2(89.5, 4.5), Vector2(68.3, 43.0), Vector2(45.5, 73.7), Vector2(-1.3, 73.4), Vector2(-45.6, 81.2), Vector2(-65.8, 32.5), Vector2(-87.7, 3.8), Vector2(-60.4, -39.6), Vector2(-45.6, -73.9), Vector2(-5.1, -78.1), Vector2(42.1, -78.8), Vector2(71.4, -37.4)],
	[Vector2(122.8, 5.9), Vector2(85.1, 53.8), Vector2(62.7, 104.3), Vector2(-5.2, 98.0), Vector2(-57.8, 108.7), Vector2(-87.9, 58.9), Vector2(-121.1, 2.2), Vector2(-87.3, -58.1), Vector2(-60.5, -102.0), Vector2(2.2, -105.4), Vector2(58.9, -104.3), Vector2(87.8, -50.0)],
	[Vector2(148.7, 5.9), Vector2(113.6, 73.5), Vector2(78.6, 130.2), Vector2(3.6, 125.8), Vector2(-73.9, 132.8), Vector2(-109.9, 72.8), Vector2(-147.3, 2.3), Vector2(-112.1, -62.9), Vector2(-77.1, -132.2), Vector2(9.3, -126.3), Vector2(82.0, -126.7), Vector2(120.8, -57.4)],
]
const MAP_BORDERS := [
	[Vector2(-0.0, -0.0), Vector2(-13.0, -12.5), Vector2(-24.2, -34.3), Vector2(-58.8, -37.9), Vector2(-75.8, -62.1), Vector2(-68.6, -105.7), Vector2(-124.0, -144.0)],
	[Vector2(0.0, -0.0), Vector2(12.0, -13.4), Vector2(25.9, -33.1), Vector2(41.5, -56.4), Vector2(81.0, -55.1), Vector2(92.2, -85.9), Vector2(145.4, -122.3)],
	[Vector2(0.0, 0.0), Vector2(11.9, 13.5), Vector2(35.4, 22.7), Vector2(54.3, 44.2), Vector2(77.4, 60.1), Vector2(79.0, 98.1), Vector2(123.2, 144.7)],
	[Vector2(-0.0, 0.0), Vector2(-9.8, 15.1), Vector2(-32.2, 26.9), Vector2(-40.9, 56.8), Vector2(-68.1, 70.5), Vector2(-95.8, 81.9), Vector2(-151.0, 115.4)],
]
const MAP_ZONES := [
	[Vector2(-0.0, -0.0), Vector2(-13.0, -12.5), Vector2(-24.2, -34.3), Vector2(-58.8, -37.9), Vector2(-75.8, -62.1), Vector2(-68.6, -105.7), Vector2(-92.5, -122.2), Vector2(-81.5, -141.2), Vector2(-81.5, -141.2), Vector2(81.5, -141.2), Vector2(81.5, -141.2), Vector2(107.4, -96.3), Vector2(92.2, -85.9), Vector2(81.0, -55.1), Vector2(41.5, -56.4), Vector2(25.9, -33.1), Vector2(12.0, -13.4), Vector2(0.0, -0.0)],
	[Vector2(0.0, -0.0), Vector2(12.0, -13.4), Vector2(25.9, -33.1), Vector2(41.5, -56.4), Vector2(81.0, -55.1), Vector2(92.2, -85.9), Vector2(107.4, -96.3), Vector2(163.0, 0.0), Vector2(163.0, 0.0), Vector2(163.0, 0.0), Vector2(96.0, 116.0), Vector2(79.0, 98.1), Vector2(77.4, 60.1), Vector2(54.3, 44.2), Vector2(35.4, 22.7), Vector2(11.9, 13.5), Vector2(0.0, 0.0)],
	[Vector2(0.0, 0.0), Vector2(11.9, 13.5), Vector2(35.4, 22.7), Vector2(54.3, 44.2), Vector2(77.4, 60.1), Vector2(79.0, 98.1), Vector2(96.0, 116.0), Vector2(81.5, 141.2), Vector2(81.5, 141.2), Vector2(-81.5, 141.2), Vector2(-81.5, 141.2), Vector2(-110.5, 90.9), Vector2(-95.8, 81.9), Vector2(-68.1, 70.5), Vector2(-40.9, 56.8), Vector2(-32.2, 26.9), Vector2(-9.8, 15.1), Vector2(-0.0, 0.0)],
	[Vector2(-0.0, 0.0), Vector2(-9.8, 15.1), Vector2(-32.2, 26.9), Vector2(-40.9, 56.8), Vector2(-68.1, 70.5), Vector2(-95.8, 81.9), Vector2(-110.5, 90.9), Vector2(-163.0, 0.0), Vector2(-163.0, 0.0), Vector2(-163.0, 0.0), Vector2(-163.0, 0.0), Vector2(-92.5, -122.2), Vector2(-68.6, -105.7), Vector2(-75.8, -62.1), Vector2(-58.8, -37.9), Vector2(-24.2, -34.3), Vector2(-13.0, -12.5), Vector2(-0.0, -0.0)],
]


# How far out a ray from the Landing at this angle (degrees) crosses a closed loop of points.
static func map_ray(loop: Array, angle: float) -> float:
	var far := Vector2.from_angle(deg_to_rad(angle)) * 1000.0
	var best := 0.0
	for i in loop.size():
		var p = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, loop[i], loop[(i + 1) % loop.size()])
		if p != null and (best == 0.0 or (p as Vector2).length() < best):
			best = (p as Vector2).length()
	return best


# Where a stop sits, in map units: on its rough ring at its angle, nudged in or out by its own off.
static func map_point(angle: float, ring: int, off: float = 0.0) -> Vector2:
	if ring <= 0:
		return Vector2.ZERO
	return Vector2.from_angle(deg_to_rad(angle)) * (map_ray(MAP_RINGS[ring], angle) + off)


# The ZONES index of the zone a map point lies in.
static func zone_index_at(p: Vector2) -> int:
	for k in MAP_ZONES.size():
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(MAP_ZONES[k])):
			return k
	return 0


static func stop_zone_index(stop: Dictionary) -> int:
	return zone_index_at(map_point(float(stop.get("angle", 0.0)), int(stop.get("ring", 1)), float(stop.get("off", 0.0))))
# The kinds of stop on the map (Zachary, 21 Nov), as in FTL:
#   beacon   - an ordinary stop: any random event or a fight. You don't know which until you jump.
#              What turns up leans toward the zone's owner (Terran patrols, Zaa'sh pilgrims, Collective convoys, pirates).
#   distress - a labelled distress signal: a special event whose outcome can be good or bad depending on your choice.
#   store    - a trader: repairs, fuel, and later parts and weapons.
#   special  - a special sector: the Rabble's Nest, a wandering merchant, story stops such as Ivan.
const STOP_KINDS := {
	"beacon": {"label": "Beacon", "color": Color("d2d6e4")},
	"distress": {"label": "Distress signal", "color": Color("fadc5a")},
	"store": {"label": "Store", "color": Color("c8a0ff")},
	"special": {"label": "Special", "color": Color("ff8c3c")},
	"nest": {"label": "The Nest", "color": Color("ff4a3a")},
	"ooma": {"label": "Ooma's ship", "color": Color("ff9ad2")},
	"wreck": {"label": "Wreck", "color": Color("9ab4c8")},
	"quiet": {"label": "Quiet sector", "color": Color("8ee0c8")},
	"contract": {"label": "Wanted ship", "color": Color("ffd84a")},
	"cache": {"label": "Smuggler's cache", "color": Color("ffb36b")},   # Kit's 4
	"storm": {"label": "The Great Storm", "color": Color("b085e6")},     # the Shepherd of Storms (24 Nov)
	"tidelight": {"label": "Tidelight", "color": Color("ffc070")},       # where the storm was
	"quest": {"label": "Quest", "color": Color("7ee0ff")},               # a space quest's next step (2 Dec)
}

# The first flight (Zachary, 21 Nov): the route is locked. It heads off the Chernobog and stops once at each kind
# of stop on the way, as a tutorial for exploring and fighting. S.A.R.A. has scanned ahead, so the beacons say
# what they hold. Ring and angle place each stop on the map; "event" is what main.gd runs there.
const FIRST_FLIGHT := [
	{"kind": "beacon", "event": "ice_field", "name": "Ice field", "ring": 1, "angle": 100.0,
		"about": "Wreckage frozen into a drift of ice. Something might still be worth cutting free."},
	{"kind": "distress", "event": "patient_wren", "name": "Drifting freighter", "ring": 2, "angle": 15.0,
		"about": "A distress call on a Collective band. Scorch marks on the hull."},
	{"kind": "beacon", "event": "picket", "name": "Chernobog picket", "ring": 3, "angle": 55.0, "enemy": "rabble_cutter",
		"about": "A Chernobog Cutter scouting ahead of the others."},
	{"kind": "store", "event": "moogli_trader", "name": "Moogli trader", "ring": 2, "angle": 125.0,
		"about": "A trader's skiff, keeping out of the way. Repairs and fuel, for a price."},
	{"kind": "special", "event": "ivan", "name": "Ivan's flagship", "ring": 3, "angle": 95.0, "enemy": "ivan_flagship",
		"about": "The Chernobog main force, on its way to the Landing. Ivan the Rabble leads it himself."},
]
const FIRST_FLIGHT_FUEL := 6          # you set off with at least this much


# ---------------------------------------------------------------- your ships (2 Dec)
# Zachary, 2 Dec: "contract captures unlock the ship to use, i also want some random quests chains to also unlock new
# ships, i think at least 8 ships to unlock and use as total, we can design art later just make the frame and we can
# design around that. Maybe a final mystery ship unlock is a refitted custodian ship with some exotic alien tech
# weapons". Besides the first fighter and the covered fighter (Freya's restoration):
# - "capture": capturing that hull under one of Eshu's capture contracts (any paint: a Chernobog-flown one counts)
#   unlocks it. These are the culture hulls, art and rooms as they are (CULTURE_SHIPS, ENEMIES).
# - "quest": the end of a space quest chain (scripts/space_quests.gd). These are frames (FRAME_SHIPS) until art.
# Each entry: "from" (the hull: FRAME_SHIPS, CULTURE_SHIPS or ENEMIES), its name, how it unlocks, hull, reactor,
# crew seats (besides you; the crew panel shows four people at most, so three), the guns it comes with (one per
# slot, "" empty), and any systems that differ from the hull's ([bars, powered at the start]). The cockpit room is
# always "cockpit" on your ships (an enemy hull's "pilot" room is renamed). Stats are first guesses.
const PLAYER_SHIPS := {
	"chernobog_cutter": {"from": "rabble_cutter", "name": "Chernobog cutter", "unlock": "capture", "hull": 12, "reactor": 8, "seats": 2,
		"weapons": ["rabble_laser", "rabble_laser", ""], "systems": {"engines": [2, 1], "weapons": [3, 2]},
		"about": "A pirate raider, patched and spiky. Cheap to run, quick to fix."},
	"terran_patrol": {"from": "terran_patrol", "name": "Terran patrol", "unlock": "capture", "hull": 14, "reactor": 9, "seats": 3,
		"weapons": ["burst_laser", "missile_launcher", ""], "about": "By the book: balanced, with room for a crew of three."},
	"zaash_skiff": {"from": "zaash_skiff", "name": "Zaa'sh skiff", "unlock": "capture", "hull": 12, "reactor": 8, "seats": 2,
		"weapons": ["heavy_laser", "cutting_beam", ""], "systems": {"engines": [3, 2]}, "about": "Light and quick to dodge."},
	"collective_freighter": {"from": "collective_freighter", "name": "Collective freighter", "unlock": "capture", "hull": 18,
		"reactor": 8, "seats": 3, "weapons": ["burst_laser", "", ""], "systems": {"engines": [2, 1], "weapons": [3, 2]},
		"about": "Slow and roomy, with a thick hull and a long corridor to fight boarders in."},
	"moogli_trader": {"from": "moogli_trader", "name": "Moogli trader", "unlock": "capture", "hull": 12, "reactor": 7, "seats": 2,
		"weapons": ["rabble_laser", ""], "systems": {"weapons": [2, 1]}, "about": "A trader's hauler. Two gun slots, a big hold."},
	"ervani_courier": {"from": "ervani_courier", "name": "Ervani courier", "unlock": "capture", "hull": 10, "reactor": 8, "seats": 2,
		"weapons": ["rabble_laser", "rabble_laser"], "about": "Fast mail runner: three bars of engines from the start."},
	"vuultam_garden": {"from": "vuultam_garden", "name": "Vuultam garden ship", "unlock": "capture", "hull": 13, "reactor": 8,
		"seats": 2, "weapons": ["rabble_laser", ""], "systems": {"weapons": [2, 1]},
		"about": "Half greenhouse: four bars of shields and plenty of air."},
	"scyldar_lantern": {"from": "scyldar_lantern", "name": "Scyldar lantern ship", "unlock": "capture", "hull": 13, "reactor": 8,
		"seats": 2, "weapons": ["heavy_laser", "", ""], "about": "Smooth, finned and sturdy, with three gun slots."},
	"arachnay_weaver": {"from": "arachnay_weaver", "name": "Arachnay weaver", "unlock": "capture", "hull": 12, "reactor": 8,
		"seats": 3, "weapons": ["rabble_laser", "heavy_laser", ""], "about": "A weaver's ship: room for three and two guns ready."},
	"duelist_fang": {"from": "duelist_fang", "name": "Duelist's Fang", "unlock": "quest", "quest": "fallen_duelist", "hull": 14,
		"reactor": 9, "seats": 2, "weapons": ["heavy_laser", "cutting_beam", ""],
		"systems": {"shields": [2, 2], "engines": [3, 3], "weapons": [3, 3], "life": [1, 1], "pilot": [1, 1]},
		"about": "Ruu'tha's duelling skiff. Three bars of engines and three of weapons from the start."},
	"hearthbarge": {"from": "hearthbarge", "name": "Hearthbarge", "unlock": "quest", "quest": "convoy_home", "hull": 22, "reactor": 10,
		"seats": 3, "weapons": ["burst_laser", "", ""],
		"systems": {"shields": [4, 2], "engines": [1, 1], "weapons": [3, 2], "life": [2, 2], "pilot": [1, 1], "medbay": [2, 1]},
		"about": "The refugees' ark. Slow, but the thickest hull you can fly, and a medbay."},
	"yard_breacher": {"from": "yard_breacher", "name": "Yard Breacher", "unlock": "quest", "quest": "boarding_yard", "hull": 16,
		"reactor": 10, "seats": 3, "door_level": 2, "weapons": ["breach_laser", "burst_laser", ""],
		"systems": {"shields": [2, 2], "engines": [2, 2], "weapons": [4, 3], "life": [1, 1], "pilot": [1, 1], "pods": [2, 1], "medbay": [1, 1]},
		"about": "A Terran boarding cutter: boarding pods, a medbay and locking doors."},
	"long_wren": {"from": "long_wren", "name": "Long Wren", "unlock": "quest", "quest": "missing_courier", "hull": 10, "reactor": 8,
		"seats": 1, "weapons": ["burst_laser", ""],
		"systems": {"shields": [2, 2], "engines": [4, 3], "weapons": [2, 2], "life": [1, 1], "pilot": [1, 1]},
		"about": "An Ervani scout: tiny, and the fastest thing you'll fly."},
	"seedship_hymn": {"from": "seedship_hymn", "name": "Seedship Hymn", "unlock": "quest", "quest": "silver_hum", "hull": 20,
		"reactor": 13, "seats": 3, "weapons": ["prism_lance", "choir_ion", "seed_shard", ""],
		"systems": {"shields": [6, 4], "engines": [3, 2], "weapons": [7, 5], "life": [2, 1], "pilot": [1, 1], "medbay": [2, 1]},
		"about": "A Custodian seed-keel, refitted by the Forgemaster. Precursor guns that no store sells."},
}


static func has_ship(id: String) -> bool:
	return id == "starter" or id == "covered_fighter" or PLAYER_SHIPS.has(id)


# Every ship you can own, in the order the hangar lists them.
static func ship_ids() -> Array:
	return ["starter", "covered_fighter"] + PLAYER_SHIPS.keys()


static func ship_name(id: String) -> String:
	if id == "starter":
		return "Your fighter"
	if id == "covered_fighter":
		return "Covered fighter"
	return str(PLAYER_SHIPS.get(id, {}).get("name", id))


static func crew_seats(id: String) -> int:
	if id == "covered_fighter":
		return 3
	return int(PLAYER_SHIPS.get(id, {}).get("seats", 0))


# A ship of yours as its table (before upgrades; main.gd _ship_def adds those).
static func ship_def(id: String) -> Dictionary:
	if id == "covered_fighter":
		return COVERED_FIGHTER
	if not PLAYER_SHIPS.has(id):
		return STARTER
	var p: Dictionary = PLAYER_SHIPS[id]
	var from: String = str(p["from"])
	var base: Dictionary = FRAME_SHIPS.get(from, CULTURE_SHIPS.get(from, ENEMIES.get(from, {})))
	var d: Dictionary = base.duplicate(true)
	for key in p:
		if not (key in ["from", "systems", "seats", "unlock", "quest", "about"]):
			d[key] = p[key]
	var systems: Dictionary = d.get("systems", {})
	for key in p.get("systems", {}):
		systems[key] = p["systems"][key]
	d["systems"] = systems
	d.erase("crew")                    # an enemy hull's crew count; your crew come from main.gd
	d["drones"] = 0
	d["door_level"] = int(d.get("door_level", 1))
	d["frames"] = 1
	d["frame"] = 0
	d["ship_id"] = id
	for room in d.get("rooms", []):
		room["crew"] = true
		if str(room["id"]) == "pilot":
			room["id"] = "cockpit"
	return d


# The hull an enemy flies: a variant's base, a Chernobog-flown culture hull's own ("terran_patrol_rabble" is a
# Terran patrol), or the id itself.
static func hull_of(enemy_id: String) -> String:
	if ENEMY_VARIANTS.has(enemy_id):
		return hull_of(str(ENEMY_VARIANTS[enemy_id]["base"]))
	return enemy_id.trim_suffix("_rabble")


# The ship a capture under contract unlocks ("" if that hull isn't one you can fly).
static func capture_ship(enemy_id: String) -> String:
	var hull: String = hull_of(enemy_id)
	for id in PLAYER_SHIPS:
		if str(PLAYER_SHIPS[id]["unlock"]) == "capture" and str(PLAYER_SHIPS[id]["from"]) == hull:
			return id
	return ""


# Frames for the ships with no art yet: rooms, doors, airlocks and gun mounts, from tools/dev/ship_art/frames.py
# (drawn there as little maps; its blueprints are in docs/ship_frames/). Zachary, 2 Dec: FTL-like layouts, not
# boxes, with empty rooms, "and we will design the ship around the hull". Until hull.png and interior.png exist the
# game draws a plain hull hugging the rooms ("frame_only"); nothing else changes when the art comes.
const FRAME_SHIPS := {
	"duelist_fang": {
		"name": "Duelist's Fang", "size": Vector2(360, 192), "frame_only": true,
		"art": "res://art/ships/duelist_fang/hull.png", "interior": "res://art/ships/duelist_fang/interior.png", "art_scale": 2,
		"mounts_under_hull": true,
		"mounts": [Vector2(224.5, 57.5), Vector2(224.5, 138.5), Vector2(90.5, 13), Vector2(92, 182.5), Vector2(296, 50)],
		"rooms": [
			{"id": "fin_top", "label": "Blade fin", "sys": "", "cells": Rect2i(2, 1, 2, 1), "crew": true},
			{"id": "shrine", "label": "Shrine", "sys": "", "cells": Rect2i(3, 2, 2, 1), "crew": true},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(2, 3, 2, 2), "crew": true},
			{"id": "hall", "label": "Hall", "sys": "", "cells": Rect2i(4, 3, 1, 2), "crew": true},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(5, 3, 2, 1), "crew": true},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(7, 3, 2, 2), "crew": true},
			{"id": "crew", "label": "Duelling deck", "sys": "", "cells": Rect2i(9, 3, 2, 2), "crew": true},
			{"id": "cockpit", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(12, 3, 1, 1), "crew": true},
			{"id": "wardroom", "label": "Wardroom", "sys": "", "cells": Rect2i(11, 3, 1, 2), "crew": true},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(12, 4, 1, 1), "crew": true},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(5, 4, 2, 1), "crew": true},
			{"id": "armoury", "label": "Armoury", "sys": "", "cells": Rect2i(3, 5, 2, 1), "crew": true},
			{"id": "fin_bottom", "label": "Blade fin", "sys": "", "cells": Rect2i(2, 6, 2, 1), "crew": true},
		],
		"doors": [[Vector2i(3, 1), Vector2i(3, 2)], [Vector2i(4, 2), Vector2i(4, 3)], [Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 3), Vector2i(5, 3)], [Vector2i(4, 4), Vector2i(5, 4)], [Vector2i(6, 3), Vector2i(7, 3)], [Vector2i(6, 4), Vector2i(7, 4)], [Vector2i(8, 3), Vector2i(9, 3)], [Vector2i(10, 3), Vector2i(11, 3)], [Vector2i(4, 4), Vector2i(4, 5)], [Vector2i(3, 5), Vector2i(3, 6)], [Vector2i(11, 3), Vector2i(12, 3)], [Vector2i(11, 4), Vector2i(12, 4)]],
		"airlocks": [[Vector2i(2, 1), Vector2i(2, 0)], [Vector2i(2, 6), Vector2i(2, 7)]],
	},
	"hearthbarge": {
		"name": "Hearthbarge", "size": Vector2(336, 192), "frame_only": true,
		"art": "res://art/ships/hearthbarge/hull.png", "interior": "res://art/ships/hearthbarge/interior.png", "art_scale": 2,
		"mounts_under_hull": true,
		"mounts": [Vector2(223.5, 36), Vector2(223.5, 160), Vector2(89, 36.5), Vector2(90, 160), Vector2(293, 96)],
		"rooms": [
			{"id": "hold_top", "label": "Cargo pod", "sys": "", "cells": Rect2i(6, 1, 2, 1), "crew": true},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(4, 2, 2, 1), "crew": true},
			{"id": "commons", "label": "Commons", "sys": "", "cells": Rect2i(6, 2, 2, 1), "crew": true},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(8, 2, 2, 1), "crew": true},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(2, 3, 2, 2), "crew": true},
			{"id": "hall_aft", "label": "Aft hall", "sys": "", "cells": Rect2i(4, 3, 1, 2), "crew": true},
			{"id": "hall_fore", "label": "Fore hall", "sys": "", "cells": Rect2i(9, 3, 1, 2), "crew": true},
			{"id": "cockpit", "label": "Bridge", "sys": "pilot", "cells": Rect2i(11, 3, 1, 1), "crew": true},
			{"id": "wardroom", "label": "Wardroom", "sys": "", "cells": Rect2i(10, 3, 1, 2), "crew": true},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(11, 4, 1, 1), "crew": true},
			{"id": "medbay", "label": "Medbay", "sys": "medbay", "cells": Rect2i(4, 5, 2, 1), "crew": true},
			{"id": "crew", "label": "Bunks", "sys": "", "cells": Rect2i(6, 5, 2, 1), "crew": true},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(8, 5, 2, 1), "crew": true},
			{"id": "hold_bottom", "label": "Cargo pod", "sys": "", "cells": Rect2i(6, 6, 2, 1), "crew": true},
		],
		"doors": [[Vector2i(6, 1), Vector2i(6, 2)], [Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 3), Vector2i(4, 2)], [Vector2i(5, 2), Vector2i(6, 2)], [Vector2i(7, 2), Vector2i(8, 2)], [Vector2i(9, 2), Vector2i(9, 3)], [Vector2i(9, 3), Vector2i(10, 3)], [Vector2i(4, 4), Vector2i(4, 5)], [Vector2i(5, 5), Vector2i(6, 5)], [Vector2i(7, 5), Vector2i(8, 5)], [Vector2i(9, 5), Vector2i(9, 4)], [Vector2i(6, 5), Vector2i(6, 6)], [Vector2i(10, 3), Vector2i(11, 3)], [Vector2i(10, 4), Vector2i(11, 4)]],
		"airlocks": [[Vector2i(6, 1), Vector2i(6, 0)], [Vector2i(6, 6), Vector2i(6, 7)]],
	},
	"yard_breacher": {
		"name": "Yard Breacher", "size": Vector2(336, 192), "frame_only": true,
		"art": "res://art/ships/yard_breacher/hull.png", "interior": "res://art/ships/yard_breacher/interior.png", "art_scale": 2,
		"mounts_under_hull": true,
		"mounts": [Vector2(223, 59.5), Vector2(222, 129.5), Vector2(79.5, 60), Vector2(79.5, 129), Vector2(285.5, 96)],
		"rooms": [
			{"id": "pods", "label": "Pod bay", "sys": "pods", "cells": Rect2i(6, 1, 1, 2), "crew": true},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(2, 3, 2, 2), "crew": true},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(4, 3, 1, 1), "crew": true},
			{"id": "hall", "label": "Hall", "sys": "", "cells": Rect2i(5, 3, 1, 2), "crew": true},
			{"id": "crew", "label": "Cross-deck", "sys": "", "cells": Rect2i(6, 3, 2, 2), "crew": true},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(8, 3, 2, 1), "crew": true},
			{"id": "cockpit", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(11, 3, 1, 1), "crew": true},
			{"id": "wardroom", "label": "Wardroom", "sys": "", "cells": Rect2i(10, 3, 1, 2), "crew": true},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(11, 4, 1, 1), "crew": true},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(4, 4, 1, 1), "crew": true},
			{"id": "medbay", "label": "Medbay", "sys": "medbay", "cells": Rect2i(8, 4, 2, 1), "crew": true},
			{"id": "brig", "label": "Brig", "sys": "", "cells": Rect2i(6, 5, 1, 2), "crew": true},
		],
		"doors": [[Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(3, 4), Vector2i(4, 4)], [Vector2i(4, 3), Vector2i(5, 3)], [Vector2i(4, 4), Vector2i(5, 4)], [Vector2i(5, 3), Vector2i(6, 3)], [Vector2i(6, 3), Vector2i(6, 2)], [Vector2i(6, 4), Vector2i(6, 5)], [Vector2i(7, 3), Vector2i(8, 3)], [Vector2i(7, 4), Vector2i(8, 4)], [Vector2i(9, 3), Vector2i(10, 3)], [Vector2i(9, 4), Vector2i(10, 4)], [Vector2i(10, 3), Vector2i(11, 3)], [Vector2i(10, 4), Vector2i(11, 4)]],
		"airlocks": [[Vector2i(6, 1), Vector2i(6, 0)], [Vector2i(6, 6), Vector2i(6, 7)]],
	},
	"long_wren": {
		"name": "Long Wren", "size": Vector2(264, 168), "frame_only": true,
		"art": "res://art/ships/long_wren/hull.png", "interior": "res://art/ships/long_wren/interior.png", "art_scale": 2,
		"mounts_under_hull": true,
		"bow_overhang": 25,
		"mounts": [Vector2(164, 53.5), Vector2(166.5, 113.5), Vector2(79, 17), Vector2(79.5, 152), Vector2(249, 84)],
		"rooms": [
			{"id": "fin_top", "label": "Sensor fin", "sys": "", "cells": Rect2i(2, 1, 2, 1), "crew": true},
			{"id": "engines", "label": "Engines", "sys": "engines", "cells": Rect2i(2, 2, 1, 3), "crew": true},
			{"id": "shields", "label": "Shields", "sys": "shields", "cells": Rect2i(3, 2, 2, 1), "crew": true},
			{"id": "weapons", "label": "Weapons", "sys": "weapons", "cells": Rect2i(5, 2, 1, 1), "crew": true},
			{"id": "spine", "label": "Spine", "sys": "", "cells": Rect2i(3, 3, 4, 1), "crew": true},
			{"id": "cockpit", "label": "Cockpit", "sys": "pilot", "cells": Rect2i(8, 3, 1, 1), "crew": true},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(7, 3, 1, 1), "crew": true},
			{"id": "life", "label": "Oxygen", "sys": "life", "cells": Rect2i(3, 4, 2, 1), "crew": true},
			{"id": "crew", "label": "Bunk", "sys": "", "cells": Rect2i(5, 4, 1, 1), "crew": true},
			{"id": "fin_bottom", "label": "Cargo fin", "sys": "", "cells": Rect2i(2, 5, 2, 1), "crew": true},
		],
		"doors": [[Vector2i(2, 3), Vector2i(3, 3)], [Vector2i(3, 3), Vector2i(3, 2)], [Vector2i(5, 3), Vector2i(5, 2)], [Vector2i(3, 3), Vector2i(3, 4)], [Vector2i(5, 3), Vector2i(5, 4)], [Vector2i(6, 3), Vector2i(7, 3)], [Vector2i(3, 2), Vector2i(3, 1)], [Vector2i(3, 4), Vector2i(3, 5)], [Vector2i(7, 3), Vector2i(8, 3)]],
		"airlocks": [[Vector2i(5, 2), Vector2i(5, 1)], [Vector2i(5, 4), Vector2i(5, 5)]],
	},
	"seedship_hymn": {
		"name": "Seedship Hymn", "size": Vector2(360, 192), "frame_only": true,
		"art": "res://art/ships/seedship_hymn/hull.png", "interior": "res://art/ships/seedship_hymn/interior.png", "art_scale": 2,
		"mounts_under_hull": true,
		"bow_overhang": 10.5,
		"mounts": [Vector2(311.5, 7), Vector2(311.5, 185), Vector2(172, 18), Vector2(172, 178), Vector2(330.5, 96)],
		"rooms": [
			{"id": "vane_top", "label": "Vane", "sys": "", "cells": Rect2i(6, 1, 2, 1), "crew": true},
			{"id": "life", "label": "Breath", "sys": "life", "cells": Rect2i(4, 2, 2, 1), "crew": true},
			{"id": "weapons", "label": "Choir", "sys": "weapons", "cells": Rect2i(6, 2, 2, 1), "crew": true},
			{"id": "shields", "label": "Ward", "sys": "shields", "cells": Rect2i(8, 2, 2, 1), "crew": true},
			{"id": "engines", "label": "Wake-sail", "sys": "engines", "cells": Rect2i(2, 3, 2, 2), "crew": true},
			{"id": "root", "label": "Root", "sys": "", "cells": Rect2i(4, 3, 1, 2), "crew": true},
			{"id": "crew", "label": "Heart", "sys": "", "cells": Rect2i(5, 3, 4, 2), "crew": true},
			{"id": "stem", "label": "Stem", "sys": "", "cells": Rect2i(9, 3, 1, 2), "crew": true},
			{"id": "cockpit", "label": "Crown", "sys": "pilot", "cells": Rect2i(11, 4, 1, 1), "crew": true},
			{"id": "wardroom", "label": "Wardroom", "sys": "", "cells": Rect2i(10, 3, 1, 2), "crew": true},
			{"id": "charts", "label": "Charts", "sys": "", "cells": Rect2i(11, 3, 1, 1), "crew": true},
			{"id": "prism", "label": "Prism", "sys": "", "cells": Rect2i(12, 3, 1, 2), "crew": true},
			{"id": "medbay", "label": "Mending", "sys": "medbay", "cells": Rect2i(4, 5, 2, 1), "crew": true},
			{"id": "vault", "label": "Seed vault", "sys": "", "cells": Rect2i(6, 5, 2, 1), "crew": true},
			{"id": "lens", "label": "Lens", "sys": "", "cells": Rect2i(8, 5, 2, 1), "crew": true},
			{"id": "vane_bottom", "label": "Vane", "sys": "", "cells": Rect2i(6, 6, 2, 1), "crew": true},
		],
		"doors": [[Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(4, 3), Vector2i(4, 2)], [Vector2i(4, 4), Vector2i(4, 5)], [Vector2i(4, 3), Vector2i(5, 3)], [Vector2i(5, 2), Vector2i(6, 2)], [Vector2i(7, 2), Vector2i(8, 2)], [Vector2i(6, 3), Vector2i(6, 2)], [Vector2i(6, 4), Vector2i(6, 5)], [Vector2i(8, 3), Vector2i(9, 3)], [Vector2i(9, 3), Vector2i(9, 2)], [Vector2i(9, 4), Vector2i(9, 5)], [Vector2i(9, 3), Vector2i(10, 3)], [Vector2i(11, 3), Vector2i(12, 3)], [Vector2i(6, 2), Vector2i(6, 1)], [Vector2i(6, 5), Vector2i(6, 6)], [Vector2i(5, 5), Vector2i(6, 5)], [Vector2i(10, 4), Vector2i(11, 4)], [Vector2i(10, 3), Vector2i(11, 3)]],
		"airlocks": [[Vector2i(6, 1), Vector2i(6, 0)], [Vector2i(6, 6), Vector2i(6, 7)]],
	},
	"glass_warden": {
		"name": "Glass warden", "size": Vector2(240, 144), "frame_only": true,
		"art": "res://art/ships/glass_warden/hull.png", "interior": "res://art/ships/glass_warden/interior.png", "art_scale": 2,
		"mounts_under_hull": true,
		"bow_overhang": 16.5,
		"mounts": [Vector2(158.5, 7), Vector2(144.5, 138), Vector2(105.5, 3), Vector2(96.5, 141), Vector2(216.5, 72)],
		"rooms": [
			{"id": "shields", "label": "Ward", "sys": "shields", "cells": Rect2i(3, 1, 2, 1)},
			{"id": "weapons", "label": "Choir", "sys": "weapons", "cells": Rect2i(5, 1, 2, 1)},
			{"id": "engines", "label": "Drift", "sys": "engines", "cells": Rect2i(2, 2, 1, 2)},
			{"id": "rib_aft", "label": "Rib", "sys": "", "cells": Rect2i(3, 2, 1, 2)},
			{"id": "pilot", "label": "Core", "sys": "pilot", "cells": Rect2i(4, 2, 2, 2)},
			{"id": "rib_fore", "label": "Rib", "sys": "", "cells": Rect2i(6, 2, 1, 2)},
			{"id": "prism", "label": "Prism", "sys": "", "cells": Rect2i(7, 2, 1, 2)},
			{"id": "life", "label": "Breath", "sys": "life", "cells": Rect2i(3, 4, 2, 1)},
			{"id": "hum", "label": "Hum", "sys": "", "cells": Rect2i(5, 4, 2, 1)},
		],
		"doors": [[Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 2), Vector2i(3, 1)], [Vector2i(3, 3), Vector2i(3, 4)], [Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(5, 2), Vector2i(6, 2)], [Vector2i(6, 2), Vector2i(6, 1)], [Vector2i(6, 3), Vector2i(6, 4)], [Vector2i(6, 2), Vector2i(7, 2)], [Vector2i(4, 1), Vector2i(5, 1)], [Vector2i(4, 4), Vector2i(5, 4)]],
		"airlocks": [],
	},
}

# The frame enemies' fighting stats (their rooms are in FRAME_SHIPS).
const FRAME_ENEMIES := {
	"glass_warden": {"hull": 16, "crew": 2, "weapons": ["choir_ion", "prism_lance"],
		"systems": {"shields": [4, 4], "engines": [2, 2], "weapons": [5, 5], "life": [1, 1], "pilot": [1, 1]},
		"hull_color": Color("b8c6dc"), "trim": Color("8adcff")},
}

# Enemy variants (2 Dec, Zachary: "I want to add more ship variety to enemies"): a hull with other guns, systems and
# crew, using the hull's art. "zone" and "rings": where they turn up at random (ShipRuns.pick_enemy, further out
# only); "zone": "" for quest targets, which only come where a quest puts them. "hull_add": hull on top of the base.
const ENEMY_VARIANTS := {
	"terran_breacher": {"base": "terran_patrol", "name": "Terran breacher", "zone": "Terran", "rings": [3, 5], "hull_add": 2,
		"weapons": ["breach_laser", "burst_laser"]},
	"terran_lancer": {"base": "terran_patrol", "name": "Terran lancer", "zone": "Terran", "rings": [2, 5],
		"weapons": ["heavy_beam", "burst_laser"], "systems": {"weapons": [4, 4]}},
	"zaash_duelist": {"base": "zaash_skiff", "name": "Zaa'sh duellist", "zone": "Zaa'sh", "rings": [2, 5],
		"weapons": ["heavy_laser", "heavy_laser"], "systems": {"engines": [3, 3]}},
	"zaash_pikeman": {"base": "zaash_skiff", "name": "Zaa'sh pikeman", "zone": "Zaa'sh", "rings": [3, 5],
		"weapons": ["pike_beam", "burst_laser"], "systems": {"weapons": [3, 3]}},
	"collective_jammer": {"base": "collective_freighter", "name": "Collective jammer", "zone": "Collective", "rings": [2, 5],
		"weapons": ["ion_blast", "burst_laser"], "systems": {"weapons": [3, 3]}},
	"collective_escort": {"base": "collective_freighter", "name": "Collective escort", "zone": "Collective", "rings": [3, 5],
		"hull_add": 4, "weapons": ["burst_laser", "missile_launcher", "rabble_laser"], "systems": {"shields": [4, 4], "weapons": [4, 4]}},
	"rabble_firebrand": {"base": "rabble_cutter", "name": "Chernobog firebrand", "zone": "Reach", "rings": [2, 5],
		"weapons": ["incendiary_laser", "incendiary_laser"]},
	"rabble_buster": {"base": "rabble_cutter", "name": "Chernobog buster", "zone": "Reach", "rings": [3, 5],
		"weapons": ["hull_missile", "rabble_laser"], "systems": {"weapons": [3, 3]}},
	"rabble_shredder": {"base": "scyldar_lantern_rabble", "name": "Chernobog shredder", "zone": "Reach", "rings": [3, 5],
		"weapons": ["flak_cannon", "rabble_laser"], "systems": {"weapons": [3, 3]}},
	# quest targets (scripts/space_quests.gd)
	"vos_firebrand": {"base": "rabble_cutter", "name": "Gutter Vos's Firebrand", "zone": "", "hull_add": 4, "crew": 4,
		"weapons": ["incendiary_laser", "incendiary_laser"], "systems": {"shields": [4, 2], "weapons": [3, 3]}},
	"rabble_snatcher": {"base": "ervani_courier_rabble", "name": "Chernobog snatcher", "zone": "", "hull_add": 2,
		"weapons": ["rabble_laser", "ion_blast"]},
	"yard_salvager": {"base": "arachnay_weaver_rabble", "name": "Salvager rig", "zone": "", "hull_add": 3,
		"weapons": ["flak_cannon", "rabble_laser"], "systems": {"weapons": [3, 3]}},
	"zaash_champion": {"base": "zaash_skiff", "name": "Champion Vorr'ka", "zone": "", "hull_add": 6, "crew": 3,
		"weapons": ["heavy_laser", "heavy_laser", "cutting_beam"], "systems": {"engines": [3, 3], "weapons": [4, 4], "shields": [4, 2]}},
	"smuggler_gunship": {"base": "moogli_trader_rabble", "name": "Smugglers' gunship", "zone": "", "hull_add": 4,
		"weapons": ["missile_launcher", "burst_laser"], "systems": {"shields": [4, 4], "weapons": [3, 3]}},
	"pike_runner": {"base": "zaash_skiff_rabble", "name": "The Pike Runner", "zone": "", "hull_add": 3,
		"weapons": ["pike_beam", "burst_laser"], "systems": {"weapons": [3, 3], "engines": [3, 3]}},
}


# The variants that can turn up at random in a zone at this ring.
static func variants_for(zone: String, ring: int) -> Array:
	var out: Array = []
	for id in ENEMY_VARIANTS:
		var v: Dictionary = ENEMY_VARIANTS[id]
		var rings: Array = v.get("rings", [1, 5])
		if str(v["zone"]) == zone and ring >= int(rings[0]) and ring <= int(rings[1]):
			out.append(id)
	return out

# ---------------------------------------------------------------- upgrades (23 Nov; mock-up approved by Zachary)
# At Freya's workbench before you set out, or from the map in space (a field refit). Each ship keeps its own
# levels (main.gd ship_ups[ship id]). Costs are first guesses: Scrip plus salvage.
# system -> [highest level, Scrip for the first upgrade, Scrip added per level after]
const SYSTEM_UPGRADES := {
	"shields": [6, 60, 30], "engines": [6, 50, 30], "weapons": [6, 60, 30], "life": [3, 40, 30],
	"pilot": [3, 45, 30], "drones": [3, 45, 30], "pods": [3, 50, 30], "medbay": [3, 50, 30],
}
const SYSTEM_LABELS := {"shields": "Shields", "engines": "Engines", "weapons": "Weapons", "life": "Oxygen",
	"pilot": "Cockpit", "drones": "Drone bay", "pods": "Boarding pods", "medbay": "Medbay"}
const SYSTEM_EFFECTS := {"shields": "a shield layer for every two bars", "engines": "+1 bar of engines: more evasion",
	"weapons": "power for more or bigger guns", "life": "air refills faster", "pilot": "more evasion, a faster fold",
	"drones": "one more drone slot", "pods": "pods recharge faster", "medbay": "crew heal faster"}
const SYSTEM_ABOUT := {
	"shields": "Each layer stops one shot. A layer needs two bars of power.",
	"engines": "Engines give evasion and charge the fold drive. Every bar powered helps.",
	"weapons": "Each gun needs bars of weapons power to fire. More bars, more guns at once.",
	"life": "Oxygen refills the rooms' air. Matters when fires, breaches or airlocks thin it.",
	"pilot": "The cockpit gives evasion while crewed and charges the fold drive faster.",
	"drones": "The drone bay carries one drone a level: the repair drone, or drones that launch at their ship (laser, ion, boarding) for a part each.",
	"pods": "Boarding pods carry your crew across. Higher levels recharge them faster.",
	"medbay": "The medbay heals crew standing in it. Higher levels heal faster.",
}
const REACTOR_MAX_ADD := 6                   # reactor bars you can add
const HULL_STEP := 2                         # hull added per plating level
const HULL_LEVELS := 4
# The dry dock (30 Nov): the Forgemaster of Keels' FTL Drive Core bundle (story flag "shipyard") gives the Shuttle
# Bay a dry dock, where Freya refits past the old limits: these are added to the tops above.
const DOCK_SYSTEM_ADD := {"shields": 2, "engines": 2, "weapons": 2, "life": 1, "pilot": 1, "drones": 1, "pods": 1, "medbay": 1}
const DOCK_REACTOR_ADD := 4
const DOCK_HULL_ADD := 3
const TANK_LEVELS := 2                       # each opens one more ring on runs, and one more fuel at launch
const TANK_COSTS := [[250, {"helium_3": 2, "hull_plate": 2}], [400, {"helium_3": 3, "hull_plate": 3, "cobalt_60": 1}]]
const TETHER_COST := [180, {"coil_wire": 4, "circuit_board": 1}]


static func system_max(key: String, dock: bool) -> int:
	return int(SYSTEM_UPGRADES[key][0]) + (int(DOCK_SYSTEM_ADD.get(key, 0)) if dock else 0)


static func reactor_max_add(dock: bool) -> int:
	return REACTOR_MAX_ADD + (DOCK_REACTOR_ADD if dock else 0)


static func hull_levels(dock: bool) -> int:
	return HULL_LEVELS + (DOCK_HULL_ADD if dock else 0)


# What a system upgrade to `level` costs: [Scrip, {item: count}].
static func system_cost(key: String, level: int) -> Array:
	var row: Array = SYSTEM_UPGRADES[key]
	var base: int = int(STARTER["systems"].get(key, COVERED_FIGHTER["systems"].get(key, [1, 1]))[0])
	var step: int = maxi(0, level - base - 1)
	var scrip: int = int(row[1]) + int(row[2]) * step
	var items := {}
	match level:
		2: items = {"coil_wire": 1}
		3: items = {"circuit_board": 1}
		4: items = {"circuit_board": 1, "coil_wire": 2}
		5: items = {"circuit_board": 2, "rare_earths": 1}
		6: items = {"circuit_board": 2, "cobalt_60": 1}
		_: items = {"circuit_board": 2, "cobalt_60": 2, "titanium_bar": 2}     # dry-dock levels
	return [scrip, items]


static func reactor_cost(added: int) -> Array:      # the cost of the (added+1)th extra bar
	var items := {"coil_wire": 1, "lithium_cell": 1}
	if added >= 2:
		items["circuit_board"] = 1
	if added >= REACTOR_MAX_ADD:
		items["titanium_bar"] = 2              # dry-dock bars
	return [40 + 15 * added, items]


static func hull_cost(level: int) -> Array:         # level 0 -> 1 is the first plating upgrade
	if level >= HULL_LEVELS:
		return [50 + 20 * level, {"hull_plate": 2 + level / 2, "titanium_bar": 2}]     # dry-dock plating
	return [50 + 20 * level, {"hull_plate": 2 + level / 2}]


# ---------------------------------------------------------------- systems fitted into empty rooms (7 Dec)
# Zachary: "I think if the ships have empty space you should be able to install breachers ... like boarding if you
# dont have a drone bay but have space you should buy one."
# A ship with an empty room (a crew deck, a hold, a hall) can have a drone bay or boarding pods fitted into it, at
# level 1: at a store for Scrip, or at Freya's bench for less Scrip and some parts. main.gd keeps which room
# (ship_ups[ship id]["installed"]: system -> room id) and _ship_def puts the system there; from then on it upgrades
# like any other. Holds and halls go first, the crew deck last; bigger rooms before smaller.
# Boarding pods fit with no power in them: give them a bar in a fight, as with any system.
const INSTALLS := ["drones", "pods"]
const INSTALL_STORE := {"drones": 150, "pods": 170}                 # Scrip at a store
const INSTALL_BENCH := {"drones": [90, {"circuit_board": 1, "coil_wire": 2}], "pods": [100, {"hull_plate": 2, "coil_wire": 2}]}
const INSTALL_ABOUT := {
	"drones": "Fits a drone bay into the %s. Each level of the bay carries one drone: buy them at stores, then put them in the bay at Freya's bench (Equipment).",
	"pods": "Fits boarding pods into the %s. Stand crew on its hatches, give the pods a bar of power, and launch them at a room on their ship.",
}


# A ship's empty rooms, best first for a fitted system (its own table; taken: room ids already given one).
static func free_rooms(id: String, taken: Array = []) -> Array:
	var out: Array = []
	for room in ship_def(id).get("rooms", []):
		if str(room.get("sys", "")) == "" and room.has("cells") and not taken.has(str(room["id"])):
			out.append(room)
	out.sort_custom(func(a, b):
		var a_crew: bool = str(a["id"]) == "crew"
		var b_crew: bool = str(b["id"]) == "crew"
		if a_crew != b_crew:
			return b_crew
		return (a["cells"] as Rect2i).get_area() > (b["cells"] as Rect2i).get_area())
	return out


# Puts the fitted systems (installed: system -> room id) into a ship's table at level 1. The table must be a copy.
static func apply_installs(d: Dictionary, installed: Dictionary) -> void:
	var systems: Dictionary = d["systems"]
	for key in installed:
		if systems.has(key) or not INSTALLS.has(str(key)):
			continue
		for room in d.get("rooms", []):
			if str(room["id"]) != str(installed[key]) or str(room.get("sys", "")) != "":
				continue
			room["sys"] = str(key)
			room["label"] = str(SYSTEM_LABELS[key])
			systems[key] = [1, 1 if key == "drones" else 0]
			if key == "drones" and room.has("cells"):
				var c: Rect2i = room["cells"]
				d["hub"] = (Vector2(c.position) + Vector2(c.size) / 2.0) * CELL     # where the repair drone waits
			break


# ---------------------------------------------------------------- drones (7 Dec)
# Zachary: "lets star with 4 drones. repair drone, laser drone, ion drone, boarding drone" (simple for now).
# A drone bay carries one drone per level (main.gd ship_drones[ship id], a slot each; spares wait in the hold,
# drone_stock). The repair drone works inside your ship, as the first fighter's always has. The others launch from
# the bay in a fight, for DRONE_LAUNCH parts each: the laser and ion drones circle their ship and fire on their own
# at its rooms; the boarding drone flies into the room you click and fights there like a boarder, wrecking the
# system, and never comes back. A hit on the bay knocks out the drone launched last; an ionised bay holds their fire.
# A drone that's lost can launch again after DRONE_REARM seconds, for another part.
#   "kind"  - "repair" (inside), "attack" (circles and shoots), "board" (breaches and fights)
#   "shot"  - an attack drone's: "laser" ("damage") or "ion" ("ion": seconds); "every": seconds between shots
#   "art"   - art/ships/drones/<art>.png: 4 frames x 2 rows of 20 px (repair.png's layout); a drawn stand-in without
const DRONES := {
	"repair_drone": {"name": "Repair drone", "kind": "repair", "price": 45, "color": Color("f2c94c"), "art": "repair",
		"about": "Works inside your ship: click it, then a damaged room, and it mends it. Parked in a working shields, weapons or engines room, it boosts that system."},
	"laser_drone": {"name": "Laser drone", "kind": "attack", "shot": "laser", "damage": 1, "every": 6.0, "price": 60,
		"color": Color("ff6a5a"), "art": "laser",
		"about": "Circles their ship, firing at a room every 6 seconds. A shield layer stops a shot, but each one it stops is a layer down."},
	"ion_drone": {"name": "Ion drone", "kind": "attack", "shot": "ion", "ion": 4.0, "every": 8.0, "price": 70,
		"color": Color("5ac8ff"), "art": "ion",
		"about": "Circles their ship. Each ion bolt jams a shield layer, or shuts the room's system off for 4 seconds. No hull damage."},
	"boarding_drone": {"name": "Boarding drone", "kind": "board", "price": 75, "color": Color("e0904a"), "art": "boarding",
		"about": "Breaks into the room you click on their ship, fights their crew and wrecks the system there. It doesn't come back."},
}
const DRONE_LAUNCH := 1                      # drone parts a launch costs
const DRONE_REARM := 8.0                     # seconds before a lost drone can launch again
const DRONE_SELL := 0.5                      # stores buy drones back for half


# Hired crew (23 Nov): Eshu pins hirelings to the crew board in the Shuttle Bay. Each kind has a trait, as FTL's
# races do. [signing fee, trait text, fight_x, repair_x, heal_x]. Names are drawn for each board.
const HIRE_KINDS := {
	"human": [50, "Steady: no weak spots", 1.0, 1.0, 1.0],
	"zaash": [75, "Fierce: fights half again as hard", 1.5, 1.0, 1.0],
	"arachnay": [70, "Four hands: repairs faster", 1.0, 1.6, 1.0],
	"moogli": [60, "Hardy: heals faster in the medbay", 1.0, 1.0, 1.6],
	"vuultam": [65, "Patient: repairs and heals a little faster", 1.0, 1.25, 1.25],
	"ervani": [60, "Quick: fights and repairs a little better", 1.2, 1.2, 1.0],
	"scyldar": [70, "Tough: fights and heals better", 1.25, 1.0, 1.3],
}
const HIRE_NAMES := ["Dax", "Rook", "Mira", "Tesh", "Orrin", "Kell", "Sabe", "Juno", "Pell", "Vex", "Nim", "Harrow",
	"Lio", "Brask", "Ottie", "Quen", "Zarra", "Fen", "Wick", "Talla"]


# Augments (23 Nov): small fittings that stay on whichever ship flies, bought at stores (STORES "augments"), at
# most AUGMENT_SLOTS. Some carry residents' names. Effects: ship_battle.gd (coil_tune, shield_cap, stealth) and
# main.gd (salvage_arm, fuel_recycler, nano_patch).
const AUGMENT_SLOTS := 3
const AUGMENTS := {
	"salvage_arm": {"name": "Bram's salvage arm", "price": 90, "desc": "A quarter more Scrip and scrap from beaten ships."},
	"coil_tune": {"name": "Tikka's coil tune", "price": 110, "desc": "Your weapons charge 10% faster."},
	"shield_cap": {"name": "Shield capacitor", "price": 120, "desc": "Shield layers come back 20% faster."},
	"stealth": {"name": "Stealth plating", "price": 100, "desc": "+5 evasion while the cockpit works."},
	"fuel_recycler": {"name": "Fuel recycler", "price": 80, "desc": "One jump in five costs no fuel."},
	"nano_patch": {"name": "Nano-patch swarm", "price": 95, "desc": "Patches 2 hull after every fight you win."},
}

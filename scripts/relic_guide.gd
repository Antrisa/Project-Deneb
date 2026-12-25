extends RefCounted
## What the Archivist has actually learned. No silhouettes of undiscovered
## Custodians, and each co-op player can follow a different repair.
const Data = preload("res://scripts/custodian_data.gd")
const Ledger = preload("res://scripts/offerings.gd")
const Items = preload("res://scripts/item_data.gd")
const PIN := "field_pin/"
const SITES := {
	"sovereign": "Precursor Sanctum · head of the dais",
	"chancellor": "Precursor Sanctum · gold crystal on the left",
	"forgemaster": "Precursor Sanctum · blue crystal on the right",
	"harbinger": "Caverns · floor 25, near the ladder",
	"shepherd": "Collective space · Great Storm on the outer ring",
	"warden": "Nightfall Forest · the Warden's Hollow"
}
# Keep these short enough to read on the four-star panel. Each is an
# attainable route before the corresponding repair, including the sea gate.
const SOURCES := {
	"silica_sand": "Cavern floors 1–15, or buy sand from Tikka in Engineering.",
	"ice": "Rusk stocks ice at the bar. It also forms on cavern floors 31–44.",
	"copper_bar": "Smelt 4 copper ore in a furnace, or visit Tikka.",
	"carbon": "Mine on cavern floors 1–20, or buy from Tikka.",
	"chitin": "Cave bugs leave shells. Try the mine tunnels or the rocky caverns.",
	"moon_olivine": "Have Job crack ordinary geodes from the mine or north tunnels.",
	"moon_wheat": "Grow Bram's wheat in spring or autumn, or in a hydroponic bed.",
	"star_tomato": "Grow Bram's tomatoes in summer, or in a hydroponic bed any time.",
	"crater_potato": "Grow Bram's potatoes in spring, or in a hydroponic bed any time.",
	"iron_bar": "Smelt 4 iron ore in a furnace, or visit Tikka.",
	"brick": "Fire 5 stone in a furnace for each brick.",
	"glass_pane": "Fire 3 silica sand in a furnace for each pane.",
	"thermal_quartz": "Look for amber quartz in the steam caverns on floors 31–44.",
	"lithium_cell": "Smelt 3 lithium salts, or visit Tikka after your first flight.",
	"woven_scarf": "Sesska sells these on the Concourse. Take off any you want to give.",
	"guest_bed": "Manufacturing Hub · 2 iron bars and 2 hides for each bed.",
	"moon_wheat_bread": "Jasper sells bread and its recipe. Cook a loaf with 1 moon wheat.",
	"titanium_bar": "Smelt 5 titanium ore. A steel laser cuts it from cavern floor 16.",
	"scrap": "Salvage wreckage on flights from the Shuttle Bay.",
	"precision_lens": "Manufacturing Hub · 2 thermal quartz, 1 copper bar, 1 refined silicon.",
	"circuit_board": "Manufacturing Hub · 2 copper bars and 2 refined silicon.",
	"cobalt_60": "Cavern floors 41–44 with a titanium laser, or trade at a Pirate fence.",
	"high_density_core": "Furnace · 2 cobalt-60 and 2 basalt cores. Allow four hours.",
	"steel_bar": "Smelt 2 iron bars with 1 carbon, or buy steel from Tikka.",
	"sulphur": "Look for yellow crust in the steam caverns on floors 31–44.",
	"lithium_salts": "Pink mineral seams on cavern floors 31–44.",
	"fire_opal": "Try Job's mine survey or have him open cavern geodes.",
	"basalt_core": "Use a titanium laser on cavern floors 35–44.",
	"magnet": "Manufacturing Hub · 1 unit of rare earths and 1 iron bar.",
	"hull_plate": "Craft from 3 iron bars, or use 2 aluminium bars at a Manufacturing Hub.",
	"coil_wire": "Craft with 2 copper bars, or buy spools from Tikka.",
	"rare_earths": "Mine on cavern floors 21–44, or trade at a Collective market.",
	"void_sapphire": "Try the fourth recorder, Ooma, the Pirate fence or cavern geodes.",
	"hardwood": "Fell duskwood trees in Timber Reach, east of Everlight Falls.",
	"resin": "Look under felled duskwood trees in Timber Reach.",
	"ward_post": "Craft with 2 duskwood, 2 shade silk and 1 night moss.",
	"shade_crawler": "Search Nightfall Forest and the ravines. Report back at the crystal.",
	"hollow_stalker": "Search the ravines and crystal seams. Report back at the crystal.",
	"gloamhound": "One guards the Warden's Approach in the deepest part of Nightfall."
}


static func site(world, cid: String) -> String:
	if Ledger.returning(world, cid):
		return "Precursor Sanctum · violet crystal on the right"
	if world.custodian_complete(cid):
		return "Precursor Sanctum · behind the museum"
	return SITES[cid]


static func cards(world) -> Array:
	var out := []
	for cid in Data.ORDER:
		if not world.custodians_found.has(cid):
			continue
		var c: Dictionary = Data.CUSTODIANS[cid]
		var bundles := []
		for b in c.bundles:
			var key: String = world.bundle_key(cid, b.id)
			var items := []
			for item in b.items:
				var given := int(world.relic_given.get(key + "/" + item, 0))
				items.append(
					[
						Items.ITEMS[item].name,
						b.items[item],
						given,
						world._count(item),
						item,
						SOURCES.get(item, "")
					]
				)
			for kind in b.get("kills", {}):
				var name := str(world.MOB_NAMES[kind][1]).capitalize() + " beaten"
				var beaten := mini(int(world.hunt_kills.get(kind, 0)), int(b.kills[kind]))
				items.append([name, b.kills[kind], beaten, 0, "", SOURCES.get(kind, "")])
			var status: String = world.bundle_state(cid, b.id)
			var wait_for := ""
			if status == "open" and Ledger.FINALES.get(cid, "") == b.id:
				wait_for = Ledger.missing_bundles(world, cid)
				if Ledger.held(world, cid, b):
					status = "held"
			bundles.append(
				{
					"key": key,
					"name": b.name,
					"items": items,
					"reward": b.reward,
					"state": status,
					"requires": wait_for,
					"pinned": status in ["open", "held"] and world.story_flags.has(PIN + key)
				}
			)
		var hello: String = c.hello[0] if not c.hello.is_empty() else ""
		if Ledger.returning(world, cid):
			hello = "The sky is clear. Bring the rest to my cradle in the Sanctum."
		elif world.custodian_complete(cid) and not c.done.is_empty():
			hello = c.done[0]
		# The guide quotes a spoken line without the dialogue expression.
		if hello.begins_with("[") and hello.contains("]"):
			hello = hello.substr(hello.find("]") + 1).strip_edges()
		out.append(
			{
				"name": c.name,
				"wing": c.wing,
				"bundles": bundles,
				"complete": world.custodian_complete(cid),
				"id": cid,
				"voice": c.voice,
				"hello": hello,
				"site": site(world, cid)
			}
		)
	return out


static func pin(world, key: String) -> void:
	if (
		key.count("/") != 1
		or world._bundle(key).is_empty()
		or not world.custodians_found.has(key.get_slice("/", 0))
	):
		return
	var toggle_off: bool = world.story_flags.has(PIN + key)
	for flag in world.story_flags.keys():
		if str(flag).begins_with(PIN):
			world.story_flags.erase(flag)
	if not toggle_off and not world.bundles_done.has(key) and not world.bundles_due.has(key):
		world.story_flags[PIN + key] = true


static func pinned(world) -> Array:
	for flag in world.story_flags:
		if not str(flag).begins_with(PIN):
			continue
		var key := str(flag).trim_prefix(PIN)
		if world.bundles_done.has(key) or world.bundles_due.has(key) or key.count("/") != 1:
			continue
		var b: Dictionary = world._bundle(key)
		var cid := key.get_slice("/", 0)
		if b.is_empty() or not world.custodians_found.has(cid):
			continue
		var lines := [site(world, cid)]
		if Ledger.held(world, cid, b):
			lines.append("Set aside. Finish %s to use these supplies." % Ledger.missing_bundles(world, cid))
		else:
			for item in b.items:
				var left := int(b.items[item]) - int(world.relic_given.get(key + "/" + item, 0))
				if left > 0:
					lines.append(
						(
							"%s   ·   %d still needed, %d in bag"
							% [Items.ITEMS[item].name, left, world._count(item)]
						)
					)
			for kind in b.get("kills", {}):
				var need := int(b.kills[kind]) - int(world.hunt_kills.get(kind, 0))
				if need > 0:
					lines.append("%s   ·   %d left" % [str(world.MOB_NAMES[kind][1]).capitalize(), need])
			if lines.size() == 1:
				lines.append("Return to the crystal to report the Hunt.")
		var owner: String = Data.CUSTODIANS[cid].voice
		return [b.name, lines, false, {"giver": owner, "place": "Relics", "repair": key}]
	return []

extends RefCounted
## The three journeys end in a single act. Stage paid materials in relic_given
## until that Custodian's two other bundles have been handed in, in either order.
## The nine Sanctum repairs are independent and can still be done in any order.

const Data = preload("res://scripts/custodian_data.gd")
const Shops = preload("res://scripts/shop_data.gd")
const FINALES := {"harbinger": "core", "shepherd": "lullaby", "warden": "ward"}
const WAITING := {
	"harbinger":
	"The core is tucked away safely. Well, quite safely. I'll need the containment and the charge before we let that sea out.",
	"shepherd":
	"I know the song now. Until the frame and lattice can carry it through the storm, I'll sing it softly here.",
	"warden":
	"The posts are ready. I will light them when the fires have fuel and the paths are safe for the children."
}


static func needs_others(world, cid: String) -> bool:
	for b in Data.CUSTODIANS[cid].bundles:
		if b.id != FINALES[cid] and world.bundle_state(cid, b.id) == "open":
			return true
	return false


static func held(world, cid: String, b: Dictionary) -> bool:
	return (
		b.id == FINALES.get(cid, "")
		and world.bundle_state(cid, b.id) == "open"
		and world._bundle_filled(cid, b)
		and needs_others(world, cid)
	)


static func missing_bundles(world, cid: String) -> String:
	var names := PackedStringArray()
	for b in Data.CUSTODIANS[cid].bundles:
		if b.id != FINALES.get(cid, "") and world.bundle_state(cid, b.id) == "open":
			names.append(b.name)
	return " and ".join(names)


static func returning(world, cid: String) -> bool:
	# An old save can have removed the Great Storm before delivering the
	# frame or lattice. Leave the route open and welcome her at the cradle.
	return cid == "shepherd" and world._flag("storm_ends") and not world.custodian_complete(cid)


static func reconcile(world) -> void:
	for cid in FINALES:
		var key: String = world.bundle_key(cid, FINALES[cid])
		if world.bundles_due.has(key) and not world.bundles_done.has(key) and needs_others(world, cid):
			# If the scene has already played in a pre-update save, honour it.
			# It will use the same recovery route as a completed night.
			var scene: String = {"harbinger": "harbinger_blast", "shepherd": "storm_ends"}.get(cid, "")
			if not world.events_seen.has(scene):
				world.bundles_due.erase(key)
		if cid == "shepherd" and world.bundles_done.has(key):
			world.story_flags["storm_ends"] = true
		if cid == "shepherd" and world._flag("storm_ends") and not world.custodians_found.has(cid):
			world.custodians_found.append(cid)


# Dry run against a copy of this bag, in recipe order. Use the same pooling
# order as crafting. The preview, payment and any co-op receipt name exact grades.
static func plan(world, cid: String, only: String, bag: Dictionary) -> Dictionary:
	var work := bag.duplicate()
	var takes := {}
	var credit := {}
	var hunt := false
	for b in Data.CUSTODIANS[cid].bundles:
		if (not only.is_empty() and only != b.id) or world.bundle_state(cid, b.id) != "open":
			continue
		for item in b.items:
			var key := "%s/%s/%s" % [cid, b.id, item]
			var left := int(b.items[item]) - int(world.relic_given.get(key, 0))
			var count := Shops.pool_take(work, item, left, takes)
			if count > 0:
				credit[key] = count
		if b.has("kills") and world._bundle_filled(cid, b):
			hunt = true
	return {"takes": takes, "credit": credit, "hunt": hunt}


# Called locally in solo or by the host against the donor's bag. A stale
# preview can never draw more items than the ones that player just approved.
static func accept(world, cid: String, only: String, bag: Dictionary, approved: Dictionary) -> Dictionary:
	var result := {"takes": {}, "finished": [], "held": false}
	if not Data.CUSTODIANS.has(cid):
		return result
	var offer := plan(world, cid, only, bag)
	for item in offer.takes:
		if int(offer.takes[item]) > int(approved.get(item, 0)):
			result["changed"] = true
			return result
	var finale: String = FINALES.get(cid, "")
	for item in offer.takes:
		bag[item] -= offer.takes[item]
	result.takes = offer.takes
	for key in offer.credit:
		world.relic_given[key] = int(world.relic_given.get(key, 0)) + int(offer.credit[key])
	# Resolve ordinary repairs first. A completed Hunt has to be reported at
	# the Warden's crystal, just as materials have to be brought there.
	for b in Data.CUSTODIANS[cid].bundles:
		if b.id == finale or (not only.is_empty() and b.id != only):
			continue
		if world.bundle_state(cid, b.id) == "open" and world._bundle_filled(cid, b):
			world.bundles_due.append(world.bundle_key(cid, b.id))
			result.finished.append(b.id)
	if not finale.is_empty() and world.bundle_state(cid, finale) == "open":
		var last: String = world.bundle_key(cid, finale)
		if world._bundle_filled(cid, world._bundle(last)):
			if needs_others(world, cid):
				result.held = true
			else:
				world.bundles_due.append(last)
				result.finished.append(finale)
	return result


# The storm is a flight stop. Even a declined offer needs to put the map back.
static func leave(world, flying: bool) -> void:
	if flying:
		world._back_to_map()


static func visit(world, cid: String, flying := false) -> void:
	var c: Dictionary = Data.CUSTODIANS[cid]
	var lines: Array = c.hello
	var options := ["Offer what I have", "Choose one bundle"]
	if world.custodian_complete(cid):
		world._say(c.name, c.done, Callable(), "", Callable(), "Not now", c.voice)
		if flying:
			world._say_then(world._back_to_map)
		return
	if world._bundles_finished(cid) == c.bundles.size():
		world._say(
			c.name,
			["Sleep, Archivist. By morning, the work will be done."],
			Callable(),
			"",
			Callable(),
			"Not now",
			c.voice
		)
		if flying:
			world._say_then(world._back_to_map)
		return
	if returning(world, cid):
		lines = [
			"The sky is clear, Archivist. You found your way back to me.",
			"Help me keep a little of her song safe here. You can bring the rest to this cradle."
		]
	if not flying:
		options.append("Show me your list")
	options.append("Not now")
	world._say_choice(c.name, lines, options, choose.bind(world, cid, flying), c.voice, options.size() - 1)


static func choose(pick: int, world, cid: String, flying: bool) -> void:
	match pick:
		0:
			review(world, cid, "", flying)
		1:
			var c: Dictionary = Data.CUSTODIANS[cid]
			var choices := []
			var ids := []
			for b in c.bundles:
				if world.bundle_state(cid, b.id) == "open":
					var suffix := ""
					var offer := plan(world, cid, b.id, world.items)
					if held(world, cid, b):
						suffix = " (set aside)"
					elif offer.hunt or not offer.takes.is_empty():
						suffix = " (ready to give)"
					choices.append(str(b.name) + suffix)
					ids.append(b.id)
			choices.append("Not now")
			world._say_choice(
				c.name,
				["Which bundle?"],
				choices,
				pick_one.bind(world, cid, flying, ids),
				c.voice,
				choices.size() - 1
			)
		2:
			if not flying:
				world._open_relics(cid)
			else:
				leave(world, flying)
		_:
			leave(world, flying)


static func pick_one(pick: int, world, cid: String, flying: bool, ids: Array) -> void:
	if pick < ids.size():
		review(world, cid, ids[pick], flying)
	else:
		leave(world, flying)


static func review(world, cid: String, only: String, flying: bool) -> void:
	var c: Dictionary = Data.CUSTODIANS[cid]
	var offer := plan(world, cid, only, world.items)
	var lines := []
	var parts := PackedStringArray()
	for id in offer.takes:
		parts.append("%d %s" % [offer.takes[id], world._item_name(id)])
	if offer.hunt:
		parts.append("your report on the Hunt")
	if parts.is_empty():
		var text := "You have nothing else I need today."
		if not only.is_empty():
			var b: Dictionary = world._bundle(world.bundle_key(cid, only))
			if held(world, cid, b):
				text = WAITING[cid]
			else:
				for item in b.items:
					var key := "%s/%s/%s" % [cid, only, item]
					var n := int(b.items[item]) - int(world.relic_given.get(key, 0))
					if n > 0:
						parts.append("%d %s" % [n, world._item_name(item)])
				if not parts.is_empty():
					text = "Still needed for %s — %s." % [b.name, ", ".join(parts)]
				elif b.has("kills"):
					text = "You can check the Hunt on the Relics page. Return when you have news of all three creatures."
		if flying:
			world._say(c.name, [text], Callable(), "", Callable(), "Not now", c.voice)
			world._say_then(world._back_to_map)
		else:
			world._say(
				c.name,
				[text],
				world._open_relics.bind(cid),
				"Show me the list",
				Callable(),
				"Not now",
				c.voice
			)
		return
	var title: String = "Open bundles" if only.is_empty() else world._bundle(world.bundle_key(cid, only)).name
	lines.append("%s — %s." % [title, ", ".join(parts)])
	var finale: String = FINALES.get(cid, "")
	if not finale.is_empty() and only == finale and needs_others(world, cid):
		lines.append("I'll keep it safe. First I need %s." % missing_bundles(world, cid))
	world._say(
		c.name,
		lines,
		world._give_custodian.bind(cid, only, flying, offer.takes),
		"Give these",
		leave.bind(world, flying),
		"Keep them",
		c.voice
	)


static func receipt(world, cid: String, result: Dictionary, flying: bool) -> void:
	var c: Dictionary = Data.CUSTODIANS[cid]
	var finished: Array = result.finished
	if result.takes.is_empty() and finished.is_empty():
		world.sfx("deny")
		var note := "You carry nothing I need yet. My list is on your datapad, under Relics."
		if result.get("changed", false):
			note = "Something has changed. Check the list again. You've kept everything."
		elif result.held:
			note = WAITING[cid]
		if flying:
			world._say(c.name, [note], Callable(), "", Callable(), "Not now", c.voice)
			world._say_then(world._back_to_map)
		else:
			world._say(
				c.name, [note], world._open_relics.bind(cid), "Show me", Callable(), "Not now", c.voice
			)
		return
	world.sfx("relic_place")
	if not finished.is_empty():
		world.get_tree().create_timer(0.7).timeout.connect(world.sfx.bind("constellation_done"))
	if cid == "warden" and finished.has("ward"):
		world.get_tree().create_timer(0.5).timeout.connect(world.sfx.bind("ward_light"))
	var returning_home := returning(world, cid)
	var lines: Array = ["Thank you. I remember a little more."] if returning_home else c.thanks.duplicate()
	var blast := cid == "harbinger" and finished.has("core")
	for bid in finished:
		if (blast and bid == "core") or (cid == "shepherd" and bid == "lullaby"):
			continue
		var name: String = world._bundle(world.bundle_key(cid, bid)).name
		lines.append("[happy] %s is complete. I'll see to it tonight." % name)
	if result.held:
		lines.append(WAITING[cid])
	if blast:
		(
			lines
			. append(
				"[happy] That's everything. Oh, this is exciting. Stand back. Further. A little further than that."
			)
		)
	elif cid == "warden" and finished.has("ward"):
		(
			lines
			. append(
				"Look there. One fire to show them the way home, and another, and another. It's time I found my own way back."
			)
		)
	world._say(c.name, lines, Callable(), "", Callable(), "Not now", c.voice)
	if blast:
		world._say_then(world._harbinger_blast)
	elif flying:
		world._say_then(world._storm_lullaby if finished.has("lullaby") else world._back_to_map)

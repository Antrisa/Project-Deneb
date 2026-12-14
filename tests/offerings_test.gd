extends "res://tests/story_fixture.gd"
# A real game with a disposable save. Exercise each donation order across
# every combination of nights between bundles, then play the risky handoffs.
const Ledger = preload("res://scripts/offerings.gd")
const Data = preload("res://scripts/custodian_data.gd")
const Routes = preload("res://scripts/ship_runs.gd")
const ORDERS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]


func all_orders() -> void:
	for cid in Data.ORDER:
		var bundles: Array = Data.CUSTODIANS[cid].bundles
		var finale: String = Ledger.FINALES.get(cid, "")
		for order in ORDERS:
			for nights in 4:
				context = "%s %s nights=%d" % [cid, order, nights]
				g.bundles_due.clear()
				g.bundles_done.clear()
				g.relic_given.clear()
				g.hunt_kills.clear()
				var bag := {}
				for i in 3:
					var b: Dictionary = bundles[order[i]]
					g.hunt_kills.merge(b.get("kills", {}), true)
					for id in b.items:
						bag[id] = int(bag.get(id, 0)) + int(b.items[id])
					var before := bag.duplicate()
					var plan := Ledger.plan(g, cid, b.id, bag)
					check(bag == before and plan.takes == b.items, "dry run")
					var result := Ledger.accept(g, cid, b.id, bag, plan.takes)
					check(result.takes == b.items, "exact items")
					for id in before:
						check(bag[id] == 0, "overspent or underpaid " + id)
					if b.id == finale and i != 2:
						check(result.held and Ledger.held(g, cid, b), "no early ending")
					if not finale.is_empty():
						check(g.bundle_state(cid, finale) == ("due" if i == 2 else "open"), "journey order")
					var again := Ledger.accept(g, cid, b.id, bag, plan.takes)
					check(again.finished.is_empty() and again.takes.is_empty(), "no duplicate")
					check(not g.custodian_complete(cid), "unfinished until morning")
					if i == 2 or nights & (1 << i):
						Ledger.reconcile(g)
						g.bundles_done.append_array(g.bundles_due)
						g.bundles_due.clear()
				check(g.custodian_complete(cid) and g.bundles_done.size() == 3, "all three home")
	g.bundles_done.clear()
	g.relic_given.clear()
	g.hunt_kills.clear()
	print("All 144 combinations of order and nights tried")


func shared_ledger() -> void:
	context = "two donors"
	var first := {"carbon": 4, "chitin": 6}
	var second := {"carbon": 10, "moon_olivine": 2}
	# Both players see an empty bundle before either confirms it.
	var offer := Ledger.plan(g, "sovereign", "starter", first)
	var stale := Ledger.plan(g, "sovereign", "starter", second)
	var part := Ledger.accept(g, "sovereign", "starter", first, offer.takes)
	check(part.finished.is_empty() and g.relic_given["sovereign/starter/carbon"] == 4, "partial credit")
	var rest := Ledger.accept(g, "sovereign", "starter", second, stale.takes)
	check(rest.finished == ["starter"] and second == {"carbon": 4, "moon_olivine": 1}, "paid the balance")
	check(g.bundles_due == ["sovereign/starter"], "one shared completion")
	var retry := Ledger.accept(g, "sovereign", "starter", second, stale.takes)
	check(retry.takes.is_empty() and retry.finished.is_empty(), "no duplicate donation")
	g.bundles_due.clear()
	g.relic_given.clear()


func shared_counts() -> void:
	context = "two observers"
	var crawlers := []
	var tunnels := []
	for en in g.enemies:
		if en.kind == "shade_crawler":
			crawlers.append(en)
		if en.area == "tunnels":
			tunnels.append(en)
	check(crawlers.size() >= 3 and not tunnels.is_empty(), "static creatures present")
	if crawlers.size() < 3 or tunnels.is_empty():
		return
	var stage: int = g.job_quest
	var net = g.NetScript
	net.mode = "host"
	var first: String = g.enemy_id(crawlers[0])
	g.partner_hit_enemy(first, crawlers[0].hp, Vector2.ZERO)
	g.partner_hit_enemy(first, 1, Vector2.ZERO)
	check(g.hunt_kills.get("shade_crawler") == 1, "one shared creature counts once")
	g._count_shared_progress(crawlers[1])
	g.link._value("hunt_kills", {"shade_crawler": 1})
	check(g.hunt_kills.get("shade_crawler") == 2, "late snapshot cannot erase a contribution")
	g.job_quest = 4
	g.partner_hit_enemy(g.enemy_id(tunnels[0]), tunnels[0].hp, Vector2.ZERO)
	g.link._value("tunnel_kills", 0)
	check(g.tunnel_kills == 1, "Job counts the guest's contribution")
	net.mode = "guest"
	g._count_shared_progress(crawlers[2])
	check(g.hunt_kills.get("shade_crawler") == 2, "no second tally on guest")
	g.link._value("hunt_kills", {"shade_crawler": 3})
	check(g.hunt_kills.get("shade_crawler") == 3, "host updates the guest")
	net.mode = ""
	g.job_quest = stage
	g.hunt_kills.clear()
	g.tunnel_kills = 0
	g._reset_enemies()


func stock(key: String) -> void:
	var b: Dictionary = g._bundle(key)
	for item in b.items:
		g._give(item, b.items[item])
	g.hunt_kills.merge(b.get("kills", {}), true)


func route() -> String:
	var stops := [{"ring": 3, "kind": "jump", "zone": "Collective"}]
	Routes.place_storm(stops, RandomNumberGenerator.new(), g._flag("storm_ends"))
	return stops[0].kind


func visit(cid: String) -> void:
	var home: Array = g._custodian_home(cid)
	var spot: Vector2i = home[1]
	g._go_to("sanctum", spot + Vector2i(0, 3), false)
	check(g._custodian_here() == cid, "standing by " + cid)
	var target = g._nearest_thing()
	check(target != null and g._custodian_here(target) == cid, "targets the right pedestal")
	if target != null:
		g._interact(target)
		check(g.dialogue.active, "crystal spoke")


func crop_grades() -> void:
	context = "selective contribution"
	g.custodians_found.append_array(["sovereign", "chancellor", "forgemaster"])
	g._give("moon_wheat", 3)
	g._give("moon_wheat_silver", 4)
	g._give("moon_wheat_gold", 8)
	stock("sovereign/soil")
	visit("sovereign")
	await read([1, 2, 1])
	check(g._count("moon_wheat") == 15 and g.relic_given.is_empty(), "cancel kept every grade")
	visit("sovereign")
	await read([1, 2, 0])
	check(g._own("moon_wheat_gold") == 5 and g._count("moon_wheat") == 5, "grade order")
	check(g._count("silica_sand") == 15 and g.bundles_due.is_empty(), "only selected bundle")
	visit("forgemaster")
	await read([2])
	check(g.datapad.pad.page == "Relics" and g.datapad.pad.relic_index == 2, "opened right list")
	g.datapad.open_page("HUD")
	visit("sovereign")
	await read([0, 0])
	check(g.bundles_due == ["sovereign/soil"] and g._count("moon_wheat") == 5, "full and partial")
	g._custodian_rewards()


func storm() -> void:
	context = "outbound"
	g.story_flags["storm_plating"] = true
	g._storm_arrive()
	await read([0])
	check(g.custodians_found.has("shepherd") and g.ship_map.visible, "first meeting")
	g.ship_map.visible = false
	stock("shepherd/lullaby")
	stock("shepherd/salvage")
	g._storm_arrive()
	await read([1, 2, 0])
	check(g.ship_map.visible and g._count("scrap") == 20, "return from selected donation")
	check(g.bundles_due.is_empty() and not g.events_seen.has("storm_ends"), "song deferred")
	g._load_game()
	g._custodian_rewards()
	check(route() == "storm" and g._count("lithium_cell") == 0, "jump available after save")
	check(Ledger.held(g, "shepherd", g._bundle("shepherd/lullaby")), "song still paid")
	g.ship_map.visible = false
	g._storm_arrive()
	await read([0, 0])
	check(g.ship_map.visible and g.bundles_due == ["shepherd/salvage"], "one night pending")
	g._custodian_rewards()
	check(route() == "storm", "still reachable")
	g.ship_map.visible = false
	stock("shepherd/lattice")
	g._storm_arrive()
	await read([0, 0])
	check(g.events_seen.has("storm_ends") and g.ship_map.visible, "song and map")
	check(g.bundles_due == ["shepherd/lattice", "shepherd/lullaby"], "song released")
	g.ship_map.visible = false
	g._custodian_rewards()
	check(g.custodian_complete("shepherd") and route() == "tidelight", "Tidelight revealed")
	check(g._custodian_rewards().is_empty(), "single repair")


func legacy() -> void:
	context = "pre-update save"
	g.bundles_done.erase("shepherd/lattice")
	g.bundles_done.erase("shepherd/salvage")
	for key in g.relic_given.keys():
		if key.begins_with("shepherd/") and not key.begins_with("shepherd/lullaby/"):
			g.relic_given.erase(key)
	g._save_game()
	g._load_game()
	check(g._custodian_home("shepherd") == ["sanctum", Vector2i(33, 10)], "new contact")
	check(g.cradle_sprites[Vector2i(33, 10)].get_meta("filled", false), "crystal in cradle")
	check(not g._vision_due() and not g.custodian_complete("shepherd"), "no free completion")
	check(route() == "tidelight", "keep access")
	stock("shepherd/salvage")
	stock("shepherd/lattice")
	visit("shepherd")
	await read([0, 0])
	check(not g.ship_map.visible and not g.cutscene.running, "no flight from Sanctum")
	check(g._custodian_rewards().size() == 2 and g.custodian_complete("shepherd"), "rescued")


func two_journeys() -> void:
	context = "the other journeys"
	g._enter_cavern(25)
	await read()
	check(g.custodians_found.has("harbinger"), "first contact")
	stock("harbinger/core")
	g._custodian_crystal("harbinger")
	await read([0, 0])
	check(not g.events_seen.has("harbinger_blast") and g.bundles_due.is_empty(), "blast held")
	g.bundles_due.append("harbinger/core")  # earlier version, saved before the blast
	g._save_game()
	g._load_game()
	check(
		g.bundles_due.is_empty() and g._bundle_filled("harbinger", g._bundle("harbinger/core")),
		"old queue restored"
	)
	g._enter_cavern(25)
	await read()
	stock("harbinger/containment")
	stock("harbinger/charge")
	g._custodian_crystal("harbinger")
	await read([0, 0])
	check(g.events_seen.has("harbinger_blast"), "blast released")
	g._custodian_rewards()
	check(g._sea_open() and g._flag("east_dome"), "sea opens")
	g._go_to("warden", Vector2i(22, 15), false)
	if not g.cutscene.running and not g.custodians_found.has("warden"):
		g.cutscene.play("warden_found")
	await read()
	stock("warden/ward")
	g._custodian_crystal("warden")
	await read([0, 0])
	g._custodian_rewards()
	check(not g._flag("ward_lamps"), "ward held")
	stock("warden/kindling")
	stock("warden/hunt")
	g._custodian_crystal("warden")
	await read([1, 0, 0])
	g._custodian_rewards()
	check(not g._flag("ward_lamps") and g._flag("timber_trade"), "must report Hunt")
	g._custodian_crystal("warden")
	await read([0, 0])
	g._custodian_rewards()
	check(
		g._flag("ward_lamps") and g._flag("nightfall_quiet") and g.custodian_complete("warden"), "wards lit"
	)
	for cid in Ledger.FINALES:
		visit(cid)
		await read()
		check(g.crystal_nodes.has(cid), "filled " + cid)


func guide() -> void:
	context = "supply list"
	var pad = g.datapad.pad
	g.bundles_done.clear()
	g.custodians_found = Data.ORDER.duplicate()
	g.story_flags.erase("storm_ends")
	g.relic_given.clear()
	g._open_relics()
	check(pad.custodians.size() == 6, "all tabs")
	for i in 6:
		check(can_focus(pad, "relic/" + str(i)), "controller tab " + str(i))
		push_pad(pad, JOY_BUTTON_A)
		check(pad.relic_index == i, "changed crystal")
		for b in 3:
			var bundle: Dictionary = pad.custodians[i].bundles[b]
			var key: String = bundle.key
			check(can_focus(pad, "relicbundle/" + str(b)), "controller bundle " + key)
			push_pad(pad, JOY_BUTTON_A)
			check(pad.relic_detail == b, "opened card")
			var targets := ["book/relic", "pin_repair/" + key]
			for hit in pad.hits:
				if hit[0] in targets:
					var center := Vector2(hit[1] + hit[3] * 0.5, hit[2] + hit[4] * 0.5)
					check(pad._at(pad._layout * center) == hit[0], "click visible button " + hit[0])
					targets.erase(hit[0])
			check(targets.is_empty(), "book and pin available")
			for row in bundle.items:
				check(row.size() > 5 and not row[5].is_empty(), "source " + key)
				check(pad._width(row[5], "label") <= 457, "source clipped " + str(row[0]))
			check(can_focus(pad, "pin_repair/" + key), "controller pin " + key)
			push_pad(pad, JOY_BUTTON_A)
			check(
				g.RelicGuide.pinned(g)[0] == bundle.name and g.is_own_flag(g.RelicGuide.PIN + key), "own pin"
			)
			push_pad(pad, JOY_BUTTON_B)
			check(pad.relic_detail == -1 and pad.page == "Relics", "back to constellation")
	g._save_game()
	g._load_game()
	pad.show_page("Journal")
	var job: Array = pad.jobs[0]
	check(job[0] == "The Ward", "saved journal entry")
	check(can_focus(pad, "job_repair/warden/ward"), "controller journal jump")
	push_pad(pad, JOY_BUTTON_A)
	check(pad.page == "Relics" and pad.relic_index == 5 and pad.relic_detail == 2, "journal to ward")
	pad._activate("pin_repair/warden/ward")
	check(g.RelicGuide.pinned(g).is_empty(), "unpin")
	pad._back()
	pad._back()
	check(pad.page == "Journal", "return to journal")
	pad.show_page("HUD")


func run() -> void:
	Engine.time_scale = 5.0
	await start()
	all_orders()
	shared_ledger()
	shared_counts()
	await crop_grades()
	await storm()
	await legacy()
	await two_journeys()
	guide()
	print("OFFERINGS ", checks, " checks, ", failures, " failures")
	await finish()

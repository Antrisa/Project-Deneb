extends SceneTree
# A real game with a disposable save. Exercise each donation order across
# every combination of nights between bundles, then play the risky handoffs.
const Ledger = preload("res://scripts/offerings.gd")
const Data = preload("res://scripts/custodian_data.gd")
const Routes = preload("res://scripts/ship_runs.gd")
const ORDERS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
var g
var failures := 0
var checks := 0
var context := ""


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 8:
			push_error(context + " / " + label)
		failures += 1


func start() -> void:
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_offerings_%d.cfg" % Time.get_ticks_usec()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.player.set_process(false)
	for menu in [g.title, g.creator]:
		menu.open = false
		menu.visible = false
	g.welcomed = true
	g.creator.first_time = false
	g.events_seen.append_array(["prologue", "welcome", "station_history", "custodians_wake"])
	g.artie_found_day = 1
	g.ana_found_day = 1


func read(answers := []) -> void:
	var start_ms := Time.get_ticks_msec()
	var at := 0
	while g.dialogue.active or g.cutscene.running:
		if Time.get_ticks_msec() - start_ms > 18000:
			push_error(context + " stuck")
			quit(1)
			return
		if g.dialogue.active:
			if g.dialogue._choosing():
				var option: int = answers[at] if at < answers.size() else 0
				check(option < g.dialogue._options.size(), "missing option")
				g.dialogue._option_at = mini(option, g.dialogue._options.size() - 1)
				at += 1
			g.dialogue.advance()
		await process_frame
	check(at >= answers.size(), "choice never shown")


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


func push_pad(pad, button: int) -> void:
	var press := InputEventJoypadButton.new()
	press.button_index = button
	press.pressed = true
	pad._input(press)


func can_focus(pad, target: String) -> bool:
	pad._focus_id = ""
	var queue := [""]
	var seen := {}
	while not queue.is_empty():
		var base: String = queue.pop_front()
		for button in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]:
			pad._focus_id = base
			push_pad(pad, button)
			var now: String = pad._focus_id
			if now == target:
				return true
			if not seen.has(now):
				seen[now] = true
				queue.append(now)
	return false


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
	await crop_grades()
	await storm()
	await legacy()
	await two_journeys()
	guide()
	print("OFFERINGS ", checks, " checks, ", failures, " failures")
	if FileAccess.file_exists(g.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.queue_free()
	await create_timer(0.45, true, false, true).timeout
	quit(1 if failures else 0)

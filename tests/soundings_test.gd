extends "res://tests/story_fixture.gd"
# Walk the quiet floors with the actual lift, desk and datapad. Check the map
# variants separately, since the next floor is random in a normal playthrough.

const STEPS := [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]
var permutations := 0
var layouts := 0


func permute(panel, prefix: Array, left: Array) -> void:
	if left.is_empty():
		permutations += 1
		panel.strip = prefix.duplicate()
		var turns := 0
		while not panel.solved() and turns < prefix.size():
			var pair: Array = panel.hint()
			if pair.size() != 2:
				break
			var a: int = pair[0]
			var b: int = pair[1]
			var tmp: int = panel.strip[a]
			panel.strip[a] = panel.strip[b]
			panel.strip[b] = tmp
			turns += 1
		check(panel.solved() and turns < prefix.size(), "hint from " + str(prefix))
		return
	for plate in left:
		var rest := left.duplicate()
		rest.erase(plate)
		permute(panel, prefix + [plate], rest)


func object(kind: String) -> Dictionary:
	for t in g.things:
		if t.area == g.current_area and t.kind == kind and t.get("cav", false):
			return t
	return {}


func reachable(key: String, up: Vector2i) -> Dictionary:
	var walk: Dictionary = g._cavern_passages(key)
	for tile in g.blocked[key]:
		walk.erase(tile)
	var queue := [up]
	var seen := {up: true}
	var index := 0
	while index < queue.size():
		var at: Vector2i = queue[index]
		index += 1
		for step in STEPS:
			var toward: Vector2i = at + step
			if not seen.has(toward) and walk.has(toward):
				seen[toward] = true
				queue.append(toward)
	return seen


func layout(key: String, n: int) -> void:
	layouts += 1
	context = "%s / %d" % [key, n]
	g._clear_cavern()
	var info: Dictionary = g.MapData.CAVERNS.maps[key]
	var up := Vector2i(info.up[0], info.up[1])
	var rec: Dictionary = g.NO_FLOOR.duplicate(true)
	rec.n = n
	rec.key = key
	rec.who.append(g.actor.id)
	g.cav_floors[n] = rec
	g.cav_floor = n
	g._go_to(key, up, false)
	g._fill_treasure(key, info, n)
	var seen := reachable(key, up)
	for kind in ["shaft", "treasure", "recorder"]:
		var obj := object(kind)
		check(not obj.is_empty(), kind + " is placed")
		if obj.is_empty():
			continue
		var tile := Vector2i(obj.pos) / 16
		var sides := 0
		for step in STEPS:
			if seen.has(tile + step):
				sides += 1
		if kind == "shaft":
			check(seen.has(tile), "stand on the ladder")
		elif kind == "treasure":
			check(sides > 0, "chest accessible")
		else:
			check(sides == 4 and not seen.has(tile), "all four sides accessible")
			check(obj.picture.frame == 0, "asleep")
			check(g._thing_at(obj.pos + Vector2(0, -10)) == obj, "click the dial")
			g.player.position = obj.pos + Vector2(0, 20)
			check(g._nearest_thing() == obj, "use from below")


func charts() -> void:
	context = "drums"
	var panel = g.datapad.pad.sounder
	for n in panel.WAVES:
		panel.level = n
		permute(panel, [], panel.WAVES[n][1])
		for key in g.MapData.CAVERNS.bands[g._cav_band(n)]:
			layout(key, n)
			if layouts % 8 == 0:
				await process_frame
	g._clear_cavern()
	check(permutations == 6 + 24 + 120 + 720, "all scrambles covered")
	check(layouts > 0, "no cavern layouts")
	print("Surveyed ", layouts, " landings and ", permutations, " plate orders")


func desk(answers: Array = []) -> void:
	g._go_to("mine", Vector2i(9, 45), false)
	var t: Dictionary = g.soundings.desk
	check(g._nearest_thing() == t, "desk by keyboard")
	check(g._thing_at(g.soundings.receiver.position + Vector2(0, -40)) == t, "desk by dial")
	g._interact(t)
	await read(answers)


func pad_button(id: String) -> void:
	var p = g.datapad.pad
	var on_button := false
	for hit in p.hits:
		if hit[0] == id:
			var center := Vector2(hit[1] + hit[3] * 0.5, hit[2] + hit[4] * 0.5)
			on_button = p._at(p._layout * center) == id
	check(on_button, "click " + id)
	if can_focus(p, id):
		push_pad(p, JOY_BUTTON_A)
	else:
		check(false, "d-pad " + id)
		p._activate(id)


func dial(n: int, stop: int) -> void:
	context = "floor %d" % n
	g._cavern_gate()
	var options: Array = g.dialogue._options
	check(
		str(options[stop]).begins_with("Floor %d " % n) and str(options[stop]).contains("Tide recorder"),
		"available in lift " + str(options)
	)
	await read([stop])
	check(g.cav_floor == n, "landing")
	var t = object("recorder")
	if t.is_empty():
		check(false, "recorder available")
		return
	g.player.position = t.pos + Vector2(0, 20)
	check(t.picture.frame == 1, "active")
	g._interact(t)
	var pad = g.datapad.pad
	var panel = pad.sounder
	check(pad.page == "Soundings" and panel.level == n and not panel.solved(), "open")
	pad_button("plate/0")
	check(panel.selected == 0, "select")
	push_pad(pad, JOY_BUTTON_B)
	check(panel.selected < 0 and pad.page == "Soundings", "deselect")
	pad_button("plate/hint")
	check(panel.suggesting, "help")
	pad_button("plate/reset")
	check(not panel.suggesting, "reset")
	push_pad(pad, JOY_BUTTON_B)
	check(pad.page == "HUD" and not g.soundings.recorded(g, n), "left without saving")
	g._interact(t)
	pad._activate("plate/record")
	check(panel.elapsed < 0, "cannot save unsolved")
	for i in 6:
		if panel.solved():
			break
		var pair: Array = panel.hint()
		for index in pair:
			pad_button("plate/" + str(index))
	check(panel.solved(), "complete")
	pad_button("plate/record")
	var start_ms := Time.get_ticks_msec()
	while pad.page == "Soundings" and Time.get_ticks_msec() - start_ms < 4000:
		await process_frame
	check(g.dialogue.active and g.soundings.recorded(g, n), "play back and save")
	check(t.picture.frame == 2, "lit")
	await read()
	g._interact(t)
	check(pad.page == "HUD" and g.dialogue.active, "re-read")
	await read()
	g._leave_caverns()


func play(old: bool) -> void:
	context = "legacy" if old else "new game"
	g.job_quest = 5
	g.caverns_open = true
	var q = g.soundings
	if old:
		g.cav_lift = 40
		g.custodians_found = g.CustodianData.ORDER.duplicate()
		for who in g.custodians_found:
			for b in g.CustodianData.CUSTODIANS[who].bundles:
				g.bundles_done.append(who + "/" + b.id)
		g.story_flags["vision_seen"] = true
		for n in q.STRIPS:
			g.story_flags["treasure_%d" % n] = true
		g._save_game()
		g._load_game()
	else:
		await desk()
		check(q.journal(g).is_empty(), "no spoilers")
		g._enter_cavern(25)
		await read()
		check(g.custodians_found.has("harbinger") and g.cav_lift == 25, "meeting")
		g._leave_caverns()
		g._cavern_gate()
		check(
			g.dialogue._options.size() == 7 and g.dialogue._options[0].begins_with("Floor 25"),
			"all unlocked stops only"
		)
		g.dialogue.advance()
		g.dialogue.cancel()
		check(not g.dialogue.active and g.cav_floor == 0, "cancel lift")
		g._enter_cavern(40)
		g._leave_caverns()
	check(q.chapter(g) == q.FIRST, "invitation")
	# Job leaves a note while the Cook-off is being set up. It must not
	# spend the player's first choice or consume the scene on older saves.
	var saved_day: int = g.day
	var saved_minutes: float = g.minutes
	g.day = 80
	g.minutes = 815.0
	check(g._festival_setting_up(), "Cook-off setup")
	await desk()
	check(q.chapter(g) == q.FIRST and not g.events_seen.has(q.FIRST), "invitation held during setup")
	g.day = saved_day
	g.minutes = saved_minutes
	await desk([int(old)])
	check(q.chapter(g) == "survey", "accepted")
	g._cavern_gate()
	check(g.dialogue._options.size() == 10, "all eight lift stops and two exits")
	check(not str(g.dialogue._options[0]).contains("Tide recorder"), "deep recording locked")
	await read([9])
	check(g.cav_floor == 0, "stay here")
	await dial(20, 4)
	check(q.missing(g) == PackedStringArray(["10", "30"]), "any order")
	await desk()
	await dial(30, 2)
	g._save_game()
	g._load_game()
	check(q.missing(g) == PackedStringArray(["10"]), "saved progress")
	await dial(10, 6)
	check(q.chapter(g) == q.CHART and q.receiver.frame == 1, "three traces")
	check(g._count("fire_opal") == 0, "no early handout")
	await desk([int(old)])
	await desk()
	check(g._count("fire_opal") == 3, "exactly three opals")
	check(g._flag("field_bell" if old else "field_blue_line"), "high water mark")
	if not old:
		check(q.chapter(g) == "quiet" and q.journal(g)[2], "resting before Shepherd")
		g.custodians_found.append("shepherd")
	check(q.chapter(g) == "deep" and not q.journal(g)[2], "fourth open")
	await dial(40, 0)
	check(q.chapter(g) == q.REPLY, "fourth trace")
	await desk([int(old)])
	g._load_game()
	await desk()
	check(g._count("void_sapphire") == 2 and g._count("fire_opal") == 3, "one reward each after reload")
	check(g._flag("field_night_copy" if old else "field_pocket_copy"), "copy preserved")
	check(q.journal(g)[2] and q.chapter(g) == "complete", "journal complete")
	g._go_to("mine", Vector2i(36, 45), false)
	check(q.water_mark.is_visible_in_tree() and q.water_mark.frame == int(old), "local warning mounted")
	check(g._thing_at(q.water_mark.to_global(q.water_mark.get_rect().position + Vector2(115, 35))) == q.stair, "click post")
	g._interact(q.stair)
	check(g.dialogue.active and g.dialogue._lines.size() >= 2, "warning acknowledged")
	await read()
	g._go_to("eng", Vector2i(44, 71), false)
	check(q.chart.self_modulate.a == float(old) and not q.water_mark.visible, "crew received the right chart")
	if old:
		check(g._thing_at(q.chart.to_global(Vector2(0, -67))) == q.kitchen, "click paper")
		g._interact(q.kitchen)
		check(g.dialogue.active and g.dialogue._lines.size() >= 3, "crew reply")
		await read()


func run() -> void:
	Engine.time_scale = 6
	await start()
	await charts()
	await play(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.queue_free()
	await create_timer(0.3, true, false, true).timeout
	await start()
	await play(true)
	print("SOUNDINGS ", checks, " checks, ", failures, " failures")
	await finish()

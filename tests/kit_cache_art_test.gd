extends SceneTree

const CacheArt = preload("res://scripts/kit_cache_art.gd")
const Events = preload("res://scripts/heart_events.gd")
const Runs = preload("res://scripts/ship_runs.gd")
const Data = preload("res://scripts/ship_data.gd")
var game
var save_name: String
var failures: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)


func boot() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = save_name
	root.add_child(game)
	await process_frame
	game.creator.open = false
	game.creator.visible = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false
	game.said_run_hint = true


func shutdown() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for sound in game.find_children("*","AudioStreamPlayer",true,false): sound.stop()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


func prepare_cast(id: String, day: int, minute: int, hearts: int) -> void:
	var scene: Dictionary = Events.EVENTS[id]
	game.events_seen.erase(id)
	game.day = day
	game.minutes = minute
	game.persons.Kit.friendship = hearts * 100
	game._go_to(scene.area, Vector2i(scene.player[0], scene.player[1]), false)
	game._event_area = scene.area
	game._check_heart_events()
	check(game.cutscene.running and game.cutscene.event_id == id, "The ordinary heart-event trigger starts " + id)


func play_story(id: String) -> void:
	var found := false
	for i in 6400:
		if not game.cutscene.running: break
		if game.dialogue.active:
			var d = game.dialogue
			var line: String = d._lines[d._index]
			if id == "kit_4" and "19:40" in line: found = true
			if id == "kit_6" and "whole cargo pod" in line: found = true
			if d._choosing(): d._option_at = 0
			d.advance()
		await process_frame
	check(found and not game.cutscene.running and game.events_seen.has(id), "The story reaches Kit's clue or later acknowledgement in " + id)


func cache_index(stops: Array) -> int:
	return stops.find_custom(func(st): return st.kind == "cache")


func route_to_cache() -> Array:
	# Find a real day with a first-ring store or salvage stop linked to the cache.
	for day in range(3, 63):
		game.day = day
		game.run_rng.seed = 117 + day
		var stops: Array = game.make_run_stops()
		var index := cache_index(stops)
		if index < 0 or str(stops[index].zone) != "Reach": continue
		for link in stops[index].links:
			var s: Dictionary = stops[link]
			if int(s.ring) == 1 and s.kind in ["store","quiet","wreck"]:
				return [stops,int(link),index]
	return []


func tap(map, id: String, point: Vector2) -> void:
	map._click(id, point, MOUSE_BUTTON_LEFT)


func choose(stop: int) -> void:
	var m = game.ship_map
	m.screen.redraw()
	var at: Vector2 = m.stop_pos(stop)
	var id := "stop/%d" % stop
	check(m.linked().has(stop) and m.screen.hit_at(at) == id, "The actual marker hitbox selects stop " + str(stop))
	tap(m,id,at)
	check(m.target == stop and m.can_jump(), "Picking the linked marker enables Jump")


func take_jump(index: int) -> void:
	var m = game.ship_map
	var before: int = m.jumps
	tap(m,"jump",Vector2.ZERO)
	for i in 250:
		if m.moving == 0.0: break
		await process_frame
	check(m.jumps == before+1 and m.at == index and game.run_stop == index, "The map completes the jump to " + str(index))


func leave_intermediate() -> void:
	if game.ship_store.open:
		game.ship_store._leave()
	elif game.ship_event.showing_window:
		game.ship_event._click("continue",Vector2.ZERO,MOUSE_BUTTON_LEFT)
	check(game.ship_map.visible and not game.ship_event.open, "The intermediate stop returns to the map")


func commands(screen, texture: Texture2D) -> Array:
	return screen.cmds.filter(func(c): return c[0] == "tx" and c[1] == texture)


func painted(canvas, milliseconds: int) -> void:
	# Inspect the commands actually issued by the station datapad.
	if canvas == game.ship_map: canvas.pulse = milliseconds / 1000.0
	else: canvas.cache_seconds = milliseconds / 1000.0
	canvas.screen.cmds.clear()
	canvas.screen.hits.clear()
	canvas.screen.shift(Vector2.ZERO)
	canvas._paint()


func flashes() -> void:
	var lengths: Array[int] = []
	var duration := 0
	for ms in range(CacheArt.PERIOD_MS):
		check(CacheArt.lit_at(ms) == CacheArt.lit_at(ms + CacheArt.PERIOD_MS), "The lamp repeats exactly")
		if CacheArt.lit_at(ms): duration += 1
		elif duration > 0:
			lengths.append(duration)
			duration = 0
	check(lengths == [600,600,600,200,200] and not CacheArt.lit_at(4399), "Three long flashes, two short flashes and a separating rest")


func map_art(visited: bool, selected: bool) -> void:
	var m = game.ship_map
	for ms in [0,599,600,799,800,1399,1400,1600,2199,2200,2400,2599,2600,2800,2999,3000,4399,4400]:
		painted(m,ms)
		var icons := commands(m.screen,CacheArt.MARKER)
		check(icons.size() == (2 if selected else 1), "The cache marker appears on the map and in its selected details")
		for cmd in icons:
			var expected := 15.0 if CacheArt.lit_at(ms) and not visited else 0.0
			check(cmd[3].size == Vector2(15,15) and cmd[3].position.x == expected, "The map lamp follows the code and stops flashing after salvage")
			check(cmd[4] == (CacheArt.VISITED if visited else Color.WHITE), "Visited cache art dims")
		if selected:
			var pos: Vector2 = m.stop_pos(m.target)
			check(m.screen.hit_at(pos) == "stop/%d" % m.target, "The selected marker remains clickable in both frames")
			var title := false
			var details := false
			var caption := Rect2()
			var nearby_tags: Array[Rect2] = []
			var status := "SALVAGED" if visited else "CACHE"
			for cmd in m.screen.cmds:
				if cmd[0] != "t": continue
				var label: String = cmd[3]
				if label.to_lower() == "kit's beacon": title = true
				if label.begins_with("RING 2") and label.ends_with(status): details = true
				if cmd[4] == "micro":
					var text_box := Rect2(cmd[1], cmd[2], m.screen.width(label, "micro"), 9.0)
					if label.begins_with("KIT'S BEACON"): caption = text_box
					elif m.STOP_TAGS.values().has(label): nearby_tags.append(text_box)
			check(title, "The selected stop retains its map label")
			check(details, "The complete ring and salvage status fit the selected stop panel")
			check(caption.has_area(), "The selected cache has a caption inside the jump map")
			for other in nearby_tags:
				check(not caption.intersects(other), "A neighboring stop tag never overprints Kit's label")


func arrival_art() -> void:
	var arrival = game.ship_event
	var scope = arrival.screen
	var old_page: Vector2 = scope.page
	var old_px: float = scope._px
	for display in [[Vector2(768,432),1.0],[Vector2(768,432),2.5],[Vector2(768,432),10.0/3.0],[Vector2(1024,432),2.5],[Vector2(768,576),2.0]]:
		scope.page = display[0]
		scope._px = display[1]
		for ms in [0,600,800,1400,1600,2200,2400,2600,2800,3000]:
			painted(arrival,ms)
			var fields := commands(scope,CacheArt.FIELD)
			var pods := commands(scope,CacheArt.POD)
			check(fields.size() == 1 and pods.size() == 1, "The discovery view uses a dedicated sky and one tethered pod")
			if fields.is_empty() or pods.is_empty(): continue
			var field: Rect2 = fields[0][2]
			var prop: Rect2 = pods[0][2]
			check(field.encloses(prop) and prop.position.y >= field.position.y+18, "The tether and lamp fit below the scope heading and above the result text")
			var ships := commands(scope,arrival.ship_tex)
			check(ships.size() == 1 and not prop.intersects(ships[0][2]), "The player ship and cargo pod have separate silhouettes")
			check(pods[0][3].position.x == (208 if CacheArt.lit_at(ms) else 0), "The physical lamp emits the map signal")
	scope.page = old_page
	scope._px = old_px
	painted(arrival,0)


func unrelated_event() -> void:
	var a = game.ship_event
	a.show_backdrop({"kind":"beacon","ring":1,"name":"Ordinary beacon","event":"tumbling_cache"})
	painted(a,0)
	check(commands(a.screen,CacheArt.FIELD).is_empty() and commands(a.screen,CacheArt.POD).is_empty(), "An ordinary tumbling cache keeps its separate artwork")
	check(a.screen.cmds.any(func(c): return c[0] in ["tx","txx"] and c[1].resource_path == "res://art/ships/events/cache.png"), "The earlier tumbling-cargo sprite still draws")
	a.close()


func run() -> void:
	save_name = "user://kit_cache_art_%d.cfg" % Time.get_ticks_usec()
	await boot()
	flashes()
	check(cache_index(game.make_run_stops(3)) == -1, "The cache is absent before Kit's clue")
	game.events_seen.append_array(["station_history","kit_2"])
	prepare_cast("kit_4",2,1180,4)
	await play_story("kit_4")
	check(game._flag("kit_beacon"), "Kit unlocks the navigation stop")
	var inner: Array = game.make_run_stops(1)
	var inner_id := cache_index(inner)
	check(inner_id >= 0 and int(inner[inner_id].ring) == 1, "Kit's original first-ring fallback still works")
	var fixture := route_to_cache()
	check(not fixture.is_empty(), "There is a real second-ring Reach route to play")
	if fixture.is_empty():
		await shutdown()
		quit(1)
		return
	var stops: Array = fixture[0]
	var first: int = fixture[1]
	var target: int = fixture[2]
	check(stops[target].ring == 2 and not stops[target].has("hazard"), "Kit's rock has the original second-ring discovery conditions")
	game.open_run(stops, 81733)
	choose(first)
	await take_jump(first)
	leave_intermediate()
	choose(target)
	map_art(false,true)
	var credits_before: int = game.credits
	var plates_before: int = game._count("hull_plate")
	await take_jump(target)
	check(game.ship_event.showing_window and game.ship_event.event.title == "Kit's beacon" and game._flag("kit_cache_found"), "Arriving at the stop opens the salvage screen and records the discovery")
	check(game.credits > credits_before and game._count("hull_plate") > plates_before and not game.ship_event.outcome.gains.is_empty(), "The cache awards the existing stronghold haul")
	arrival_art()
	game.ship_event._click("continue",Vector2.ZERO,MOUSE_BUTTON_LEFT)
	map_art(true,false)
	choose(first)
	await take_jump(first)
	leave_intermediate()
	choose(target)
	map_art(true,true)
	var credits_after: int = game.credits
	var plates_after: int = game._count("hull_plate")
	await take_jump(target)
	check(game.credits == credits_after and game._count("hull_plate") == plates_after and not game.ship_event.open, "Returning to the recovered pod never awards a second haul")
	unrelated_event()
	game._fold_home()
	while game.dialogue.active: game.dialogue.advance()
	game._save_game()
	await shutdown()
	await boot()
	check(game._flag("kit_cache_found") and cache_index(game.make_run_stops(3)) == -1, "A reloaded game remembers salvage and omits the cache from new maps")
	prepare_cast("kit_6",3,930,6)
	await play_story("kit_6")
	await shutdown()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_name))
	print("KIT CACHE QA completed, including both heart events, the two-jump route, lamp timing, five layouts, revisit and reload. Failures: ",failures.size())
	quit(0 if failures.is_empty() else 1)

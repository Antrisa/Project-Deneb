extends SceneTree
# Exercise the runtime pictures and collision grid, including places where
# a tile address alone is ambiguous. Always use a private, disposable save.
const Maps = preload("res://scripts/map_data.gd")
var world
var failures: Array[String] = []
var path: String
var samples := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not failures.has(label):
		failures.append(label)
		push_error(label)


func start() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = path
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	for menu in [world.title, world.creator]:
		menu.open = false
		menu.visible = false
	world.welcomed = true
	world.creator.first_time = false


# Compare to the texture itself. Probe the top and bottom of each sampled
# column and the transparent margin, on every frame of a cycling machine.
func probe(target: Dictionary) -> void:
	check(target.has("picture"), target.name + " lacks a picture")
	if not target.has("picture"):
		return
	var pic: Sprite2D = target.picture
	var sheet := pic.texture.get_image()
	var rect := pic.get_rect()
	var original := pic.frame
	var size := Vector2i(rect.size)
	for frame in pic.hframes:
		pic.frame = frame
		for x in range(1, size.x, 6):
			for side in 2:
				for j in size.y:
					var y := j if side == 0 else size.y - 1 - j
					var solid := sheet.get_pixel(x + frame * size.x, y).a > 0.5
					if not solid and j > 0:
						continue
					var at := pic.to_global(rect.position + Vector2(x + .5, y + .5))
					var hit = world._thing_at(at)
					check(is_same(hit, target) == solid, "%s frame %d at %s" % [target.name, frame, at])
					samples += 1
					if solid:
						break
	pic.frame = original


func check_layers() -> void:
	# Leave the storage fixtures at the eastern door clear of the 3 x 2 rug.
	var tile := Vector2i(26, 30)
	world._go_to("agri", tile + Vector2i(0, 2), false)
	# Put the floor down last to exercise both rendering and picking order.
	var keys := []
	for item in ["storage_chest", "berry_rug", "gloak_boards"]:
		var reason: String = world.place_blocked(item, tile)
		check(reason == "", "Could not place %s at %s: %s" % [item, tile, reason])
		var key: String = world.place_piece(item, tile)
		check(not keys.has(key), "Same origin overwrote another piece")
		keys.append(key)
	check(keys.front() == "agri:26:30", "Existing chest addresses must stay valid")
	world.chests[keys.front()] = {"stone": 7}
	world._save_game()
	world.queue_free()
	await process_frame
	await start()
	world._go_to("agri", tile + Vector2i(0, 2), false)
	check(world.chest_items(keys.front()).get("stone") == 7, "Lost chest contents")
	world.chests.erase(keys.front())
	var at := Vector2(tile) * 16 + Vector2(8, 8)
	for key in keys:
		check(world._placed_at(tile) == key, "Wrong layer under the cursor")
		var hit = world._thing_at(at)
		check(hit != null and hit.get("key") == key, "Wrong drawn piece at " + key)
		check(world.solid_at(at) == (key == keys.front()), "Floor or rug blocked walking")
		world._pick_up(key)
	check(world._placed_at(tile) == "" and world._thing_at(at) == null, "Ghost piece after pickup")


# Staff should be visible and reachable from the customer side, through
# a complete work loop, including the morning the two cooks share the aisle.
func check_counters() -> void:
	world.day = 8
	world.minutes = 455
	world._snap_residents()
	for entry in [["Jasper", "mess", 23, 8], ["Evarra", "mess", 28, 8], ["Maren", "medbay", 13, 9]]:
		var r = world._resident_named(entry[0])
		var tile := Vector2i(entry[2], entry[3])
		world._go_to(entry[1], tile, false)
		check(r.visible and r._settled and r._act == "work", entry[0] + " missing from counter")
		check(not world.player._blocked(world.player.position), entry[0] + " customer side blocked")
		check(world._in_reach(r.thing), entry[0] + " out of reach")
		for frame in 4:
			r._idle(1.0 / 3.0)
			for height in [17, 21]:
				var hit = world._thing_at(r.position - Vector2(0, height))
				check(is_same(hit, r.thing), "%s hidden behind counter, frame %d" % [entry[0], frame])


# A costume or guest in the foreground can intercept a click even if the
# festival's spot coordinates are all distinct. Check after the crowd arrives.
func check_festival(today: int, entry: Vector2i) -> void:
	world.day = today
	world.minutes = 600
	world.fest_state = "on"
	var festival: Dictionary = world._fest()
	world._go_to(festival.area, entry, false)
	world._festival_dress(true)
	world._snap_residents()
	var targets := []
	for r in world.residents:
		if r.away or not festival.spots.has(r.who):
			continue
		check(r.visible and r.in_scene and r.area == festival.area, "Missing guest " + r.who)
		targets.append(r.thing)
	for prop in world._fest_nodes:
		if not prop[1].is_empty():
			targets.append(prop[1])
			probe(prop[1])
	check(targets.size() == festival.spots.size() + festival.use.size(), "Incomplete crowd in " + festival.area)
	var seen := {entry: true}
	var queue := [entry]
	var index := 0
	while index < queue.size():
		var tile: Vector2i = queue[index]
		index += 1
		for offset in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var neighbor: Vector2i = tile + offset
			if neighbor.distance_to(entry) > 24 or seen.has(neighbor):
				continue
			if not world.player._blocked(world._feet(neighbor)):
				queue.append(neighbor)
				seen[neighbor] = true
	for target in targets:
		check(is_same(world._thing_at(target.pos), target), "Obscured festival target " + target.name)
		var reachable := false
		for tile in queue:
			world.player.position = world._feet(tile)
			if world._in_reach(target):
				reachable = true
				break
		check(reachable, "Out of reach at festival: " + target.name)
	world._festival_end()
	world.fest_state = ""
	check(world._fest_nodes.is_empty(), "Festival scenery left behind")


func run() -> void:
	path = "user://art_picking_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	await start()
	await check_layers()
	for spec in [["manufacturing_hub",36,25,""], ["arc_smelter",40,25,""],
			["storage_chest",42,25,""], ["park_bench",37,28,"left"], ["steel_gate",42,29,""]]:
		var key: String = world.place_piece(spec[0], Vector2i(spec[1], spec[2]), {"f": spec[3]})
		var target: Dictionary = world.placed_nodes[key].thing
		probe(target)
		if spec[0] == "arc_smelter":
			world.machines[key] = {}
			world._furnace_look(key)
			probe(target)
			world.machines.erase(key)
			world._furnace_look(key)
	# Point above the hub's footprint from its left. A tile-only fallback
	# would remove the unrelated chest directly in front of the player.
	var hub: Dictionary = world.placed_nodes["agri:36:25"]
	var nearby: String = world.place_piece("storage_chest", Vector2i(35,26))
	world.player.position = world._feet(Vector2i(35,25))
	world.player.scene_face(0)
	var pic: Sprite2D = hub.sprite
	var aim := pic.to_global(pic.get_rect().position + Vector2(35.5, 9.5))
	var before := root.canvas_transform
	var shifted := before
	shifted.origin += before.basis_xform(world.get_global_mouse_position() - aim)
	root.canvas_transform = shifted
	check(is_same(world._thing_under_mouse(), hub.thing), "Missed a tall machine")
	world.slots[world.selected] = "laser"
	world._use_tool()
	root.canvas_transform = before
	check(not world.placed_nodes.has(hub.thing.key) and world.placed_nodes.has(nearby), "Moved the wrong object")
	world.events_seen.append_array(["prologue","station_history","tidelight_arrival","custodians_wake","warden_found"])
	world.custodians_found.append("warden")
	world.day = 8
	world.minutes = 820
	world._snap_residents()
	world._go_to("tidelight", Vector2i(52,49), false)
	var moro = world._resident_named("Moro")
	check(is_same(world._thing_at(moro.position - Vector2(0,19)), moro.thing), "Cannot talk across counter")
	var picked := false
	for t in world.things:
		if t.area != "tidelight":
			continue
		if t.kind == "shuttle":
			probe(t)
			check(not world._in_reach(t), "Shuttle reachable from stream bar")
			for x in [67,75]:
				world.player.position = world._feet(Vector2i(x,64))
				check(world._in_reach(t), "Cannot board at end of shuttle")
		if t.name == "Moro's stream bar":
			probe(t)
		if t.kind == "forage" and not picked:
			var icon: Sprite2D = t.picture
			var used := icon.texture.get_image().get_region(Rect2i(icon.region_rect))
			for x in used.get_width():
				var y := used.get_height() / 2
				if used.get_pixel(x, y).a < 0.8:
					continue
				var at := icon.to_global(icon.get_rect().position + Vector2(x + .5, y + .5))
				check(is_same(world._thing_at(at),t), "Cannot pick forage from its atlas region")
				world._forage(t)
				check(world._thing_at(at) == null, "Invisible forage still intercepts clicks")
				picked = true
				break
	check(picked, "No forage probed")
	check_counters()
	world.artie_found_day = 1
	world.ana_found_day = 1
	check_festival(20, Vector2i(115,106))
	check_festival(42, Vector2i(57,46))
	world._go_to("mine", Vector2i(28,15), false)
	for t in world.things:
		if t.area == "mine" and t.kind == "ore":
			probe(t)
			break
	world._go_to("museum", Vector2i(28,12), false)
	for i in Maps.MUSEUM_SLOTS.size():
		var slot: Array = Maps.MUSEUM_SLOTS[i]
		var tile := Vector2i(slot[0], slot[1])
		for x in 2:
			check(world.player._blocked(world._feet(tile + Vector2i(x,1))), "Walked into case %d" % i)
		var glass := Vector2(tile) * 16 + Vector2(16, 8)
		var hit = world._thing_at(glass)
		check(hit != null and world._case_at(hit.pos) == i, "Cannot inspect case %d through glass" % i)
	world.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Picking: %d frame probes, %d display cases, %d failures" % [samples, Maps.MUSEUM_SLOTS.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)

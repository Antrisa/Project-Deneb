extends SceneTree
## Check the actual approach for each facing, not just the target centre.
## Cover both sides of every sliding frame and the East Complex footpaths.

class Visitor extends "res://scripts/main.gd":
	func _start_fullscreen() -> void:
		pass

const STEP := {"N":Vector2i.UP, "S":Vector2i.DOWN, "E":Vector2i.RIGHT, "W":Vector2i.LEFT}
var game: Visitor
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func check_porch(t: Dictionary) -> void:
	var entry: Array = t.entry
	var at := Vector2i(entry[1],entry[2])
	var path: Vector2i = at + STEP[entry[6]]
	var label: String = t.area + " " + t.name
	var door = game.portals[t.key]
	game._go_to(t.area, path, false)
	check(door.porch != null and door.porch.get_size() == Vector2(480,228), label + " missing frame")
	check(game.player.position == game._feet(path), label + " return point")
	check(not game.player._blocked(game._feet(path)), label + " blocked on approach")
	check(game._in_reach(t), label + " reachable")
	game.player.face(game._feet(at))
	var nearest = game._nearest_thing()
	check(nearest != null and nearest.get("key","") == t.key, label + " keyboard at landing")
	check(door.get_parent() == game.ground_fx, label + " facade behind the walker on the sill")
	if door.facing == "S":
		check(t.marker == null, label + " has a front elevation")
	else:
		var mark: Sprite2D = t.marker
		check(mark != null and mark.visible and mark.get_parent() == game.ground_fx, label + " floor symbol")
		if mark != null:
			var expected := game._feet(path + STEP[entry[6]]) - Vector2(0, 4)
			check(mark.global_position.is_equal_approx(expected), label + " symbol on approach")
			check(not game.player._blocked(mark.global_position + Vector2(0, 4)), label + " clear floor below symbol")
			var locked: bool = game.door_locks[t.key]
			var caption: String = t.name + (" (locked)" if locked else "")
			check(game._zone_name() == caption, label + " destination at door")
			game.player.position = mark.global_position + Vector2(0, 4)
			check(game._zone_name() == caption, label + " destination on symbol")
			game.door_locks[t.key] = not locked
			check(game._zone_name() == t.name + ("" if locked else " (locked)"), label + " live lock change")
			game.door_locks[t.key] = locked
			nearest = game._nearest_thing()
			check(nearest != null and nearest.get("key","") == t.key, label + " keyboard on symbol")
			# Some forecourts already share the name of their destination.
			# The lock badge should still disappear one step off the inlay.
			game.door_locks[t.key] = true
			game.player.position = game._feet(at + STEP[entry[6]] * 3)
			check(not game._zone_name().ends_with(" (locked)"), label + " leaves symbol")
			game.door_locks[t.key] = locked
			game.player.position = game._feet(path)
			var hit = game._thing_at(mark.global_position)
			check(hit != null and hit.get("key","") == t.key, label + " floor symbol opens correct door")
	var zones := [Vector2(208,91), Vector2(216,99), Vector2(224,126)]
	if door.facing == "S":
		zones = [Vector2(199,130), Vector2(233,178), Vector2(216,100), Vector2(216,188)]
	elif door.facing == "N":
		zones = [Vector2(198,51), Vector2(216,54), Vector2(234,59)]
	else:
		var seam: Vector2 = door.to_global(door._porch_origin() + Vector2(216,108) * door.ART_K)
		check(is_equal_approx(seam.y, at.y * 16 + 8.0), label + " side shutter centred on path")
		var outside := 1 if door.facing == "E" else -1
		var sill: float = seam.x + 12 * outside
		var wall: bool = game.MapData.AREAS[t.area].floor[at.y-1][at.x] in "#WzZw"
		var edge: float = at.x * 16 + 8 + (8 if wall else -8) * outside
		check(is_equal_approx(sill, edge), label + " wall side of sill")
	# Posts along the lower wall and the backs of side hatches should
	# reject walking and placements even while the shutter is moving.
	var posts := []
	if door.facing == "N":
		for dx in [-2, -1, 1, 2]:
			posts.append(at + Vector2i(dx, 0))
	elif door.facing in ["E", "W"]:
		for dy in range(-2, 3):
			posts.append(at - STEP[door.facing] + Vector2i(0, dy))
	for tile in posts:
		check(game.solid_at(game._feet(tile)), label + " solid post " + str(tile))
		check(not game._npc_walkable(t.area, tile, {}), label + " routes around posts")
		check(not game.place_blocked("storage_chest", tile).is_empty(), label + " cannot hide a chest")
	for f in [0.0, 0.5, 1.0]:
		door.opening = f
		if f == 1.0:
			check(not game.player._blocked(game._feet(at) + door.sill_step()), label + " feet clear on sill")
		check(game.solid_at(game._feet(at)) == (f < 0.95), label + " shutter at " + str(f))
		for xy in zones:
			var point: Vector2 = door.to_global(door._porch_origin() + xy * door.ART_K)
			var picked = game._thing_at(point)
			check(picked != null and picked.get("key", "") == t.key, label + " mouse at " + str(xy))
	door.opening = 0.0
	var was_locked: bool = game.door_locks[t.key]
	game.set_door_locked(t.area,at,true)
	await game._enter_portal(t)
	check(door.locked and door.opening == 0.0 and game.current_area == t.area, label + " lock")
	game.set_door_locked(t.area,at,false)
	await game._enter_portal(t)
	check(game.current_area == entry[3] and door.opening == 0.0, label + " entry")
	check(not game.player._blocked(game.player.position), label + " landing")
	check(not game.player.scene_walking and not game.player.frozen, label + " releases movement")
	game.set_door_locked(t.area,at,was_locked)


func check_docks() -> void:
	for lane in [[Vector2i(158,22), Vector2i.RIGHT], [Vector2i(158,32), Vector2i.LEFT],
			[Vector2i(160,68), Vector2i.RIGHT], [Vector2i(127,57), Vector2i.DOWN]]:
		var tile: Vector2i = lane[0]
		var cast: Vector2i = tile + lane[1]
		game._go_to("east", tile, false)
		check(not game.player._blocked(game._feet(tile)), "Standing on jetty " + str(tile))
		check(game.player._blocked(game._feet(cast)), "Solid water past jetty " + str(tile))
		check(game.fishing._is_water(cast), "Fishable water off jetty " + str(tile))
		game.player.face(game._feet(cast))
		check(game.fishing._find_water() != null, "Cast from jetty " + str(tile))
	for y in range(44, 49):
		for x in range(150,154):
			var tile := Vector2i(x,y)
			check(not game.player._blocked(game._feet(tile)), "Bridge lane " + str(tile))
	for tile in [Vector2i(173,65), Vector2i(173,70), Vector2i(179,62)]:
		check(not game.player._blocked(game._feet(tile)), "Usable spring bank " + str(tile))
	for tile in [Vector2i(173,66), Vector2i(176,69), Vector2i(181,63)]:
		check(game.player._blocked(game._feet(tile)), "Solid spring water " + str(tile))


func check_garden() -> void:
	game._go_to("east", Vector2i(177,48), false)
	var points := []
	for target in [Vector2i(177,53), Vector2i(175,53), Vector2i(175,59), Vector2i(177,59),
			Vector2i(177,73), Vector2i(174,73)]:
		points.append(game._feet(target))
	var steps := 0
	while not points.is_empty():
		game.player.scene_step(points, 1.0/60.0)
		steps += 1
		if game.player._blocked(game.player.position):
			check(false, "East springs path blocked at " + str(game._player_tile()))
			break
	check(steps > 0 and game._player_tile() == Vector2i(174,73), "Reach the far bank")
	for t in game.things:
		if t.area == "east" and t.name == "Springs bench [N]":
			check(game._in_reach(t), "Seat reachable")
			game._interact(t)
			check(game.seated, "Bench works")
			game._stand_from_seat()
			check(not game.player._blocked(game.player.position), "Clear after standing up")
			print("Walked ", steps, " steps from the avenue, past the pools, to the bench.")
			return
	check(false, "Missing springs bench")


func check_shortcuts() -> void:
	# Sweep the same foot rectangle as a player. Use each whole lane,
	# including the lanes that touch both walls of the two-tile alleys.
	var sweeps := [
		[75,77,95,119], [88,89,124,144], [141,142,120,144], [154,156,66,85],
	]
	var steps := 0
	game._go_to("main",Vector2i(76,95),false)
	for lane in sweeps:
		for x in range(lane[0],lane[1]+1):
			var a := Vector2i(x,lane[2])
			var b := Vector2i(x,lane[3])
			var path := game.find_path("main", a, [b], 31)
			check(path.size() == b.y-a.y, "Resident detour between %s and %s" % [a,b])
			game.player.position = game._feet(a)
			var points := [game._feet(b)]
			while not points.is_empty():
				game.player.scene_step(points, 1.0/60.0)
				steps += 1
				if game.player._blocked(game.player.position):
					check(false, "Obstruction in station lane at %s" % game._player_tile())
					break
	# Confirm both the recessed shutter and the approach square line up.
	for t in game.things:
		if t.kind != "portal" or t.area != "main" or t.entry[6] not in ["E","W"]:
			continue
		var door = game.portals[t.key]
		var origin: Vector2 = door.to_global(door._porch_origin())
		var centre: Vector2 = origin + Vector2(216,108) * door.ART_K
		var side := -1 if door.facing == "W" else 1
		var edge: float = centre.x + 12 * side
		var wall: float = (int(t.entry[1]) + (1 if side == -1 else 0)) * 16.0
		check(absf(edge - wall) <= 1.0, t.name + " flush with the inside wall")
		check(door.points_at_entrance(t.pos),t.name + " exterior sill")
	print("Swept ten shortcut lanes across ", steps, " player steps.")


func check_observatory() -> void:
	var md = preload("res://scripts/map_data.gd")
	var deck: Array = md.AREAS.main.floor
	for x in range(26, 38):
		check(deck[67][x] == "~", "View obscured over pane column %d" % x)
		check(deck[72][x] == "W" and deck[73][x] == "u", "Glass not on the sill")
	for x in range(42, 46):
		check(deck[72][x] == "~" and deck[85][x] == "~", "Bay needs open sky on both sides of tube")
	game._go_to("main", Vector2i(68,80), false)
	for y in range(79, 82):
		var start := Vector2i(68, y)
		var end := Vector2i(32, y)
		check(game.find_path("main", start, [end], 42).size() == 36, "Bay lane detour at y=%d" % y)
		game.player.position = game._feet(start)
		var points := [game._feet(end)]
		for _step in range(1350):
			if points.is_empty() or game.player._blocked(game.player.position):
				break
			game.player.scene_step(points, 1.0/60.0)
		check(points.is_empty() and game._player_tile() == end, "Blocked passage at y=%d" % y)
	var visits := {"Quill": "read", "Zaas": "observe"}
	for who in visits:
		var found := false
		for job in md.SCHEDULES[who]:
			if job[1] == "main" and job[6] == visits[who]:
				var dest := Vector2i(job[2], job[3])
				found = dest.x < 39 and not game.find_path("main",Vector2i(68,80),[dest],60).is_empty()
		check(found, who + " cannot get to the bay")
	var spots := {
		"Panoramic lunar window": Vector2i(32,74), "Lunar telescope": Vector2i(29,78),
		"Book exchange": Vector2i(27,82), "Observation bench [N]": Vector2i(32,81),
	}
	for t in game.things:
		if t.area != "main" or not spots.has(t.name):
			continue
		game.player.position = game._feet(spots[t.name])
		check(not game.player._blocked(game.player.position) and game._in_reach(t), t.name + " approach")
		if t.kind == "seat":
			game._interact(t)
			check(game.seated, "Sit in the bay")
			game._stand_from_seat()
			check(not game.player._blocked(game.player.position), "Stand up in the bay")
		spots.erase(t.name)
	check(spots.is_empty(), "Missing observatory furnishing %s" % str(spots))


func check_fountain() -> void:
	var rear := Vector2i(115, 92)
	game._go_to("main", rear, false)
	var fountain = game.actors.get_node("LayeredFountain")
	for at in [rear, Vector2i(115, 98), Vector2i(111, 95), Vector2i(119, 95)]:
		game.player.position = game._feet(at)
		check(not game.player._blocked(game.player.position), "Clear fountain lane " + str(at))
		var amount: float = fountain._overlap(game.player)
		check(amount == (1.0 if at == rear else 0.0), "Only reveal behind the column " + str(at))
	for x in [112, 118]:
		for y in [93, 97]:
			check(game.player._blocked(game._feet(Vector2i(x, y))), "Solid fountain corner")


func run() -> void:
	game = Visitor.new()
	game.save_path = "user://station_porch_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.creator.first_time = false
	game.creator.open = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false
	game.day = 13
	game.minutes = 720
	game.events_seen.append_array(["station_history","tidelight_arrival","custodians_wake","prologue"])
	var total := 0
	Engine.time_scale = 12.0
	for t in game.things.duplicate():
		if t.kind == "portal" and (t.area == "main" or t.area in game.MapData.INSET_DECKS):
			await check_porch(t)
			total += 1
	Engine.time_scale = 1.0
	check(total == 48, "Covered doors counted " + str(total))
	check_shortcuts()
	check_observatory()
	check_docks()
	check_garden()
	check_fountain()
	game.queue_free()
	for frame in 8:
		await process_frame
	print(total, " station entrances. ", checks, " checks. Failures ", failures)
	quit(1 if failures else 0)

extends "res://tests/coop/session.gd"
## Each player rides every public portal once while the other watches.
## Use real entry tweens and network events, with the clock held at noon.

const STEP := {"N": Vector2i.UP, "S": Vector2i.DOWN, "E": Vector2i.RIGHT, "W": Vector2i.LEFT}


func check_ground(key: String) -> void:
	var node: Node2D = world.area_nodes[key]
	var surface = node.lunar.surface
	check(surface != null and surface.is_visible_in_tree(), key + " on the moon")
	if surface == null:
		return
	var grid: Array = world.MapData.AREAS[key].floor
	var bounds := Rect2(Vector2.ZERO, Vector2(grid[0].length(), grid.size()) * 16)
	var art := Rect2(surface.extent.position * surface.scale, surface.extent.size * surface.scale)
	check(surface.DUST and surface.BASINS and art.encloses(bounds), key + " full ground")
	check(surface.area_key == key and surface.rows == grid, key + " matching footprint")
	if key == "hotel":
		var spray := node.get_node_or_null("Fountain") as AnimatedSprite2D
		check(spray != null and spray.is_visible_in_tree() and spray.is_playing(), "hotel water flows")
		if spray:
			check(spray.position == Vector2(60, 21.5) * 16, "centred over the hotel pool")
			check(spray.sprite_frames.get_frame_count(&"default") == 8, "full fountain loop")


func visit(t: Dictionary, index: int):
	var e: Array = t.entry
	var at := Vector2i(e[1], e[2])
	var lane: Vector2i = at + STEP[e[6]]
	var label := "%s to %s at %s" % [t.area, e[3], at]
	var door = world.portals[t.key]
	var other = world.players[other_id]
	world._go_to(t.area, lane, false)
	world.player.face(world._feet(at))
	await until(func(): return other.area == t.area and other.pos == world.player.position, label)
	check_ground(t.area)
	check(door.visible and door.porch != null, label + " in view")
	check(world._in_reach(t) and not world.player._blocked(world.player.position), label + " approach")
	var nearest = world._nearest_thing()
	check(nearest != null and nearest.get("key", "") == t.key, label + " at threshold")
	if e[3] == "aptCoop":
		check(not world.door_locks[t.key] and not door.locked, "P2 home light changes on join")
	# One player changes the seal. The other has to see the light and
	# collide with the door. Waiting before the next change avoids racing.
	await barrier("Lane%d" % index)
	if host == (index % 2 == 0):
		world.set_door_locked(t.area, at, true)
	await until(func(): return world.door_locks[t.key] and door.locked, "red " + label)
	await world._enter_portal(t)
	check(world.current_area == t.area and not world.travelling, label + " sealed")
	check(door.opening == 0.0 and door.visitor_opening == 0.0, label + " no false passage")
	await barrier("Seal%d" % index)
	if host != (index % 2 == 0):
		world.set_door_locked(t.area, at, false)
	await until(func(): return not world.door_locks[t.key] and not door.locked, "green " + label)
	await barrier("Green%d" % index)
	for first in [true, false]:
		if host == first:
			await world._enter_portal(t)
			check(world.current_area == e[3], label + " arrived")
			check_ground(e[3])
			check(not world.player._blocked(world.player.position), label + " safe landing")
			check(not world.player.frozen and door.opening == 0.0, label + " can walk")
		else:
			await until(func(): return door.visitor_opening > 0.1, "visible passage " + label, 6.0)
			check(door.visible and door.opening == 0.0, label + " watched")
			check(world.solid_at(world._feet(at)), label + " watcher cannot walk into wall")
			await until(func(): return other.area == e[3], "partner through " + label)
			await until(func(): return door.visitor_opening == 0.0, "shut " + label)
			check(world.current_area == t.area and not world.travelling, label + " watcher stays")
		await barrier("Through%d%s" % [index, first])
		if first:
			if host:
				world._go_to(t.area, lane, false)
			await until(func(): return other.area == t.area and other.pos == world.player.position, label)
			await barrier("Return%d" % index)


func inner():
	var other = world.players[other_id]
	for door in world.inner_doors:
		if door.area != "agri" or door.room_owner != "repair:storage" or door.tiles.size() != 1:
			continue
		var near: Vector2i = door.tiles[0] + Vector2i.DOWN
		var far: Vector2i = near + 4 * Vector2i.DOWN
		for first in [true, false]:
			world._go_to("agri", near if host == first else far, false)
			var opposite = world._feet(far if host == first else near)
			await until(func(): return other.area == "agri" and other.pos == opposite, "storage lane")
			world.station_fixed.erase("storage")
			world._update_inner_doors(.4)
			check(door.locked and door.blocks(), "no one opens an unrepaired sliding door")
			world.station_fixed.append("storage")
			world._update_inner_doors(.4)
			check(not door.locked and not door.blocks(), "both see the repaired door slide open")
			await barrier("Storage%s" % first)
			world._go_to("agri", far, false)
			await until(func(): return other.pos == world._feet(far), "both stepped back")
			world._update_inner_doors(.4)
			check(door.blocks(), "door closes once both players leave")
			await barrier("Closed%s" % first)
		return
	check(false, "storage entrance missing")


func directories():
	var count := 0
	for p in world.MapData.CONCOURSE_PROPS:
		if not p[0].begins_with("directory_"):
			continue
		var tile := Vector2i(p[1], p[2] + p[4] - 1)
		var label: String = p[5]
		# Approach from the street. Bram's hatch is on the side wall.
		var from := Vector2i.LEFT if p[0] == "directory_bram" else Vector2i.DOWN
		world._go_to("main", tile + from, false)
		world.player.face(world._feet(tile))
		check(world.solid_at(world._feet(tile)), label + " directory has a base")
		check(not world.player._blocked(world.player.position), label + " reading spot")
		var nearest = world._nearest_thing()
		var matched: bool = nearest != null and nearest.kind == "sign" and nearest.name == label
		check(matched, label + " has its own Read prompt")
		if matched:
			world._interact(nearest)
			check(world.dialogue.active and world.dialogue._current == label, label + " readable")
			world.dialogue.advance()
			world.dialogue.advance()
			check(not world.dialogue.active, label + " close panel")
		count += 1
	check(count == 9, "one directory per shop with a Read prompt")


func aisles():
	# The two players cross the old partitions in opposite directions.
	# Check the whole player's footprint as well as the destination tile.
	var runs := [
		["top", 17, 37, 20, 37],
		["top", 18, 38, 20, 38],
		["top", 27, 36, 27, 39],
		["east", 85, 38, 85, 42],
		["east", 15, 41, 15, 43],
		["eng", 103, 24, 105, 24],
		["eng", 101, 27, 103, 27],
		["eng", 101, 32, 101, 35],
		["eng", 101, 34, 103, 34],
	]
	for r in runs:
		var a := Vector2i(r[1], r[2])
		var b := Vector2i(r[3], r[4])
		var start := a if host else b
		var end := b if host else a
		var label := "%s aisle %s to %s" % [r[0], start, end]
		world._go_to(r[0], start, false)
		check(not world.player._blocked(world.player.position), label + " clear start")
		var action := "move_right" if host else "move_left"
		if a.x == b.x:
			action = "move_down" if host else "move_up"
		world.player.frozen = false
		Input.action_press(action)
		for frame in 120:
			world.player._move_player(1.0 / 60.0)
			if world._player_tile() == end:
				break
		Input.action_release(action)
		world.player._move_player(1.0 / 60.0)
		check(world._player_tile() == end and not world.player._blocked(world.player.position), label)


func run():
	await connect_both()
	world.minutes = 720
	Engine.time_scale = 3.0
	var total := 0
	for t in world.things.duplicate():
		if t.kind == "portal" and (t.area == "main" or t.area in world.MapData.INSET_DECKS):
			await visit(t, total)
			total += 1
	check(total == 48, "all 48 public entrances in both directions")
	await inner()
	aisles()
	directories()
	for key in ["mine", "tunnels", "tidelight", "springfarm", "nightfall", "sunward"]:
		check(world.area_nodes[key].lunar.surface == null, "local terrain retained in " + key)
	Engine.time_scale = 1.0
	await finish()

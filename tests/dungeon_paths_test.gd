extends SceneTree
# Use the player's actual four-corner collision checks at the centre and
# edge of each tile, including sloping walls. Check every possible layout
# before adding random rocks, then try generated floors and shared mining.
const Maps = preload("res://scripts/map_data.gd")
var world
var errors: Array[String] = []
var candidates := 0
var targets := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not errors.has(message):
		errors.append(message)
		printerr(message)


func check_map(key: String, info: Dictionary) -> void:
	var start := Vector2i(info.up[0], info.up[1])
	world._go_to(key, start, false)
	check(not world.player._blocked(world._feet(start)), key + " blocked entrance")
	var seen := {start: true}
	var open := {}
	var todo := [start]
	var i := 0
	while i < todo.size():
		var at: Vector2i = todo[i]
		i += 1
		for dir in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next: Vector2i = at + dir
			if seen.has(next):
				continue
			if not open.has(next):
				open[next] = not world.player._blocked(world._feet(next))
			if not open[next] or world.player._blocked(world._feet(at) + Vector2(dir) * 8):
				continue
			todo.append(next)
			seen[next] = true
	for spot in world._open_spots(key, info):
		var tile := Vector2i(spot[0], spot[1])
		check(seen.has(tile), "%s inaccessible spawn or shaft at %s" % [key, tile])
		candidates += 1


func check_target(t: Dictionary) -> void:
	var name := "%s %s %s" % [t.area, t.name, t.pos]
	check(t.has("picture") and world._on_picture(t.picture, t.pos), "Invisible target " + name)
	check(is_same(world._thing_at(t.pos), t), "Cannot click " + name)
	targets += 1


func check_floor(n: int) -> void:
	seed(7331 + n)
	world._enter_cavern(n)
	var key: String = world.cav_key
	var rocks := []
	var treasure := false
	for t in world.things:
		if t.area != key or t.kind not in ["treasure", "shaft", "ore"]:
			continue
		check_target(t)
		if t.kind == "treasure":
			treasure = true
			t.sprite.frame = 1
			check_target(t)
		elif t.kind == "ore" and world.ore_nodes[t.node].item == "stone":
			rocks.append(t)
	if treasure:
		check(world.cav_shaft, "Missing exit at %s" % key)
		return
	check(rocks.size() > 1, "Not enough rocks to test " + key)
	if rocks.size() < 2:
		return
	var rock: Dictionary = rocks.front()
	var a: Vector2i = world.ore_nodes[rock.node].tile
	var b: Vector2i = world.ore_nodes[rocks.back().node].tile
	check(world.solid_at(world._feet(a)), "Walked through a rock in " + key)
	if n > world.SUN_BASE:
		check(not world.solid_at(Vector2(a) * 16 + Vector2(8, 8)), "Low rock blocks empty space")
	var partner := {"key": key, "broken": [b], "shaft_at": Vector2i(-1, -1), "dead": []}
	world.apply_partner_floor(n, partner)
	check(not world.ore_spot[key].has(b) and not world.solid_at(world._feet(b)), "Partner left collision")
	world.cav_rocks_left = 1  # exercise the guaranteed shaft on the final cut
	world._mine(rock)
	check(not world.ore_spot[key].has(a) and not world.solid_at(world._feet(a)), "Local cut left collision")
	var hole = world._thing_at(Vector2(a) * 16 + Vector2(8, 8))
	check(hole != null and hole.kind == "shaft", "Missing or unclickable way on in " + key)
	world._clear_cavern()
	check(not world.ore_spot.has(key), key + " retained footprints after departure")


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://dungeons_%d.cfg" % Time.get_ticks_usec()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	for maps in [Maps.CAVERNS.maps, Maps.SUNWARD.maps]:
		for key in maps:
			check_map(key, maps[key])
		await process_frame
	# A two-tile choke point on floor 6, seed 2872656987. The basic
	# mining tool can't remove the boulder that used to seal this room.
	var open: Dictionary = world._cavern_passages("cav_4_rock_m")
	check(not world._can_place_boulder(open, [Vector2i(32, 14), Vector2i(33, 14),
		Vector2i(32, 15), Vector2i(33, 15)]), "Boulder cut off the entrance")
	check(world._can_place_boulder(open, [Vector2i(24, 20), Vector2i(25, 20),
		Vector2i(24, 21), Vector2i(25, 21)]), "Open chamber should accept a boulder")
	for floor_no in [6, 10, 18, 32, 101, 105, 114, 122]:
		check_floor(floor_no)
		await process_frame
	world._clear_cavern()
	world.queue_free()
	await process_frame
	print("Dungeon checks: %d reachable candidates, %d targets, %d failures" % [candidates, targets, errors.size()])
	quit(0 if errors.is_empty() else 1)

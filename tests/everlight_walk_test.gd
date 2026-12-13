extends SceneTree
# Exercise the character's real corner collision, walk poses and the game's
# warp dispatch. A tile flood alone cannot catch a wall face or door trigger.
const Maps = preload("res://scripts/map_data.gd")
const DIRS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const MOVE := ["move_left", "move_right", "move_up", "move_down"]
var world
var actor
var poses := {}
var crossings := 0
var dock_lanes := 0
var distance := 0
var trips := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> bool:
	if not condition:
		printerr(label)
		failures += 1
	return condition


func move_one(tile: Vector2i) -> bool:
	var direction := DIRS.find(tile - world.player_tile())
	if direction < 0:
		return check(false, "Invalid step to %s" % tile)
	Input.action_press(MOVE[direction])
	# Walk a tile in four increments, so each corner crosses the
	# boundary independently. No warping the actor between waypoints.
	for tick in 4:
		actor._move_player(4.0 / actor.SPEED)
		poses[actor._sprite.frame_coords] = true
	Input.action_release(MOVE[direction])
	distance += 1
	return check(actor.position.distance_to(world._feet(tile)) < .01,
			"%s stopped at %s on the way to %s" % [world.current_area, actor.position, tile])


func walk_to(target: Vector2i) -> bool:
	var start: Vector2i = world.player_tile()
	var queue: Array[Vector2i] = [start]
	var parent := {start:start}
	var index := 0
	var pads: Dictionary = world.warps[world.current_area]
	while index < queue.size() and not parent.has(target):
		var pos := queue[index]
		index += 1
		for d: Vector2i in DIRS:
			var cell := pos + d
			if parent.has(cell) or (pads.has(cell) and cell != target):
				continue
			if not world.solid_at(world._feet(cell)):
				queue.append(cell)
				parent[cell] = pos
	if not check(parent.has(target), "No route in %s from %s to %s" % [world.current_area,start,target]):
		return false
	var path: Array[Vector2i] = []
	var next := target
	while next != start:
		path.append(next)
		next = parent[next]
	path.reverse()
	for tile in path:
		if not move_one(tile):
			return false
	return true


func use_exit(tile: Vector2i) -> bool:
	var area: String = world.current_area
	var dest: Array = world.warps[area][tile]
	if not walk_to(tile):
		return false
	world._process(.001)
	trips += 1
	return check(world.current_area == dest[0] and world.player_tile() == Vector2i(dest[1],dest[2])
			and not actor._blocked(actor.position),
			"%s %s exit to %s landed in %s %s" % [area,tile,dest[0],world.current_area,world.player_tile()])


func bridges(area: String) -> void:
	var floor_map: Array = Maps.AREAS[area].floor
	for y in floor_map.size():
		for x in floor_map[y].length():
			if floor_map[y][x] != "p" or floor_map[y][x-1] == "p" or floor_map[y-1][x] == "p":
				continue
			var w := 0
			var h := 0
			while floor_map[y][x+w] == "p":
				w += 1
			while floor_map[y+h][x] == "p":
				h += 1
			var advance := Vector2i.RIGHT if w >= h else Vector2i.DOWN
			var across := Vector2i.DOWN if w >= h else Vector2i.RIGHT
			for lane in mini(w,h):
				var start := Vector2i(x,y) + across * lane - advance
				if not walk_to(start):
					continue
				if area == "springfarm" and x == 44 and y == 19:
					check(w == 4 and h == 2, "Dock dimensions")
					for i in range(1,w+1):
						move_one(start + i*advance)
					check(world.solid_at(world._feet(start + (w+1)*advance)), "End of dock goes into water")
					for i in range(w-1,-1,-1):
						move_one(start + i*advance)
					dock_lanes += 1
					continue
				for i in range(1,maxi(w,h)+2):
					if not move_one(start + i*advance):
						break
				crossings += 1


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://everlight_walk_test.cfg"
	root.add_child(world)
	await process_frame
	actor = world.player
	world.set_process(false)
	actor.set_process(false)
	world.welcomed = true
	world.creator.first_time = false
	world.events_seen.append_array(["prologue","station_history","tidelight_arrival","custodians_wake","warden_found"])
	world.custodians_found.append("warden")
	world.day = 8
	world.minutes = 800
	for menu in [world.title,world.creator]:
		menu.visible = false
		menu.open = false
	actor.frozen = false
	world._snap_residents()
	for area in world.EVERLIGHT_OUTDOORS:
		var start := Vector2i(71,66)
		if area != "tidelight":
			var dest: String = Maps.AREAS[area].warps[0][2]
			for entry in Maps.AREAS[dest].warps:
				if entry[2] == area:
					start = Vector2i(entry[3],entry[4])
					break
		world._go_to(area,start,false)
		bridges(area)
		if area == "sunward":
			walk_to(Vector2i(89,19))
			walk_to(Vector2i(33,28))
			walk_to(Vector2i(9,28))
		elif area == "warden":
			walk_to(Vector2i(22,13))
		elif area == "tidelight":
			for t in [Vector2i(42,16),Vector2i(40,33),Vector2i(52,49),Vector2i(56,51),Vector2i(75,32),Vector2i(10,9)]:
				walk_to(t)
				if t == Vector2i(52,49):
					var host = world._resident_named("Moro")
					check(world._in_shop("Moro") and host.tile == Vector2i(52,47), "Moro missing behind bar")
					check(world._in_reach(host.thing), "Moro out of reach across counter")
			walk_to(Vector2i(9,5))
			check(world.solid_at(world._feet(Vector2i(8,4))), "Broken hinge must block both lanes")
			world._give("hardwood", 3)
			world._give("resin", 1)
			world.wellspring.repair(world)
			check(world._flag("spring_farm_open"), "Repair gate before crossing")
		elif area == "springfarm":
			for tile in [Vector2i(61,11), Vector2i(62,18), Vector2i(21,25), Vector2i(33,24)]:
				walk_to(tile)
		for tile: Vector2i in world.warps[area]:
			if world.current_area != area:
				world._go_to(area,start,false)
			if use_exit(tile) and world.current_area.begins_with("el_"):
				use_exit(world.warps[world.current_area].keys()[0])
		print(area, " checked through ", distance, " cumulative steps")
		await process_frame
	actor._move_player(.016)
	check(actor._sprite.frame_coords.y == 0, "feet did not settle on stopping")
	check(crossings == 39 and dock_lanes == 2, "expected 39 bridge lanes and both dock lanes")
	for dir in 4:
		for beat in range(1,5):
			check(poses.has(Vector2i(dir,beat)), "missing pose %d facing %d" % [beat,dir])
	world.queue_free()
	await process_frame
	print("Walked %d tiles, %d bridge lanes and %d door or zone crossings, %d failures" % [distance,crossings,trips,failures])
	quit(1 if failures else 0)

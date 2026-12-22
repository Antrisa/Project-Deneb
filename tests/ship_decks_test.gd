extends SceneTree
const Data = preload("res://scripts/ship_data.gd")
const Battle = preload("res://scripts/ship_battle.gd")
var battle
var failures := 0
var floors := 0
var checked := {}
var paths := 0
var visits := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)


# A weapon socket can be opaque even when its whole arm is floating.
# Flood through shared edges only. The empty perimeter prevents row wrap.
func check_hull_connections(image: Image, id: String):
	var stride := image.get_width() + 2
	var solid := PackedByteArray()
	solid.resize(stride * (image.get_height() + 2))
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				solid[(y + 1) * stride + x + 1] = 1
	var start := solid.find(1)
	check(start >= 0, id + " empty hull")
	if start < 0:
		return
	var offsets := [-stride, -1, 1, stride]
	var stack: Array[int] = [start]
	solid[start] = 0
	while not stack.is_empty():
		var current: int = stack.pop_back()
		for step in offsets:
			var neighbor: int = current + step
			if solid[neighbor]:
				stack.append(neighbor)
				solid[neighbor] = 0
	var loose := solid.find(1)
	if loose >= 0:
		var at := Vector2i(loose % stride - 1, floori(float(loose) / stride) - 1)
		check(false, id + " disconnected hull at " + str(at))


func check_deck(ship: Dictionary):
	var id = ship.art
	if checked.has(id):
		return
	checked[id] = true
	var outer: Image = load(id).get_image()
	var deck: Image = load(ship.interior).get_image()
	var frame: Image = load(ship.interior.replace("interior", "frame")).get_image()
	var size := Vector2i(ship.size * ship.art_scale)
	check(outer.get_size() == size and deck.get_size() == size and frame.get_size() == size, id + " canvas dimensions")
	check_hull_connections(outer, id)
	var cells := {}
	for room in ship.rooms:
		for tile in battle._room_cells(room):
			check(not cells.has(tile), id + " overlapping rooms")
			cells[tile] = true
			var at := Vector2i(battle._floor_spot(ship, tile) * ship.art_scale)
			check(outer.get_pixelv(at).a > .99 and deck.get_pixelv(at).a > .99 and frame.get_pixelv(at).a == 0, id + " floor outside hull " + str(tile))
			floors += 1
	for pair in ship.doors + ship.airlocks:
		var a = Data._room_at_cell(ship.rooms, pair[0])
		var b = Data._room_at_cell(ship.rooms, pair[1])
		check(a != "" and b != a and (b == "") == (pair in ship.airlocks) and pair[0].distance_squared_to(pair[1]) == 1, id + " invalid passage " + str(pair))
	for door in ship.door_list:
		var at := Vector2i(door.at * ship.art_scale)
		check(frame.get_pixelv(at).a == 0 and deck.get_pixelv(at).a > .99, id + " blocked door")
	for mount in ship.mounts:
		var at := Vector2i(mount * ship.art_scale)
		check(outer.get_pixelv(at).a > 0, id + " detached gun " + str(mount))
	for r in ship.rooms:
		var src = battle._room_cells(r)[0]
		for dest in ship.rooms:
			if dest == r:
				continue
			var goal = battle._room_cells(dest)[-1]
			var path = battle._cell_path(ship,src,goal)
			check(not path.is_empty() and path[-1] == goal and not Data.route(ship,r.id,dest.id).is_empty(), id + " no route " + r.id + " -> " + dest.id)
			paths += 1


func run():
	battle = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	for id in Data.ship_ids():
		var ship = Data.build(Data.ship_def(id))
		check_deck(ship)
		battle.me_ship = ship
		battle.crew_mode = true
		battle._make_my_crew()
		var pilot = battle.my_crew[0]
		for r in ship.rooms:
			pilot.target = r.id
			for step in 2400:
				battle._move_person(pilot, ship, "me", 1.0 / 60.0, true)
				if pilot.room == r.id and not pilot.walking:
					break
			check(pilot.room == r.id and r.rect.has_point(pilot.pos), id + " cannot walk to " + r.id)
			visits += 1
	for id in Data.ENEMIES.keys() + Data.ANA_SHIPS.keys() + Data.CULTURE_SHIPS.keys() + Data.FRAME_ENEMIES.keys() + Data.ENEMY_VARIANTS.keys():
		if Data.hull_of(id) not in ["pirate_stronghold", "rabble_nest"]:
			check_deck(Data.enemy(id))
	for id in Data.CULTURE_SHIPS:
		check_deck(Data.enemy(id + "_rabble"))
	check(checked.size() == 28, "Expected all 20 vessels and 8 pirate repaints")
	print("Fleet: ", checked.size(), " hulls, ", floors, " floor tiles, ", paths, " directed room routes, ", visits, " pilot destinations. Failures: ", failures)
	battle.queue_free()
	await process_frame
	quit(1 if failures else 0)

extends SceneTree
const Data = preload("res://scripts/ship_data.gd")
const Battle = preload("res://scripts/ship_battle.gd")
var battle
var failures := 0
var floors := 0
var checked := {}
var paths := 0
var visits := 0
var stations := 0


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
	check_operators(ship)


func walk_to(c: Dictionary, ship: Dictionary, dest: String, side: String):
	c.target = dest
	for step in 2400:
		battle._move_person(c, ship, side, 1.0 / 60.0, true)
		if c.room == dest and not c.walking:
			return
	check(false, ship.art + " could not reach " + dest)


func check_operators(ship: Dictionary):
	battle.crew_mode = true
	battle.me_ship = ship
	battle.foe = ship.duplicate(true)
	battle.fight = {"crew": [{"name": "Freya", "kind": "freya", "room": "engines"}]}
	battle._make_my_crew()
	var npc = battle.my_crew.pop_back()
	battle.my_crew.clear()
	battle.my_crew.append(npc)
	battle.e_crew_list.clear()
	var enemy = {"ship":"foe", "task":"station", "hp":100.0}
	battle.e_crew_list.append(enemy)
	for r in ship.rooms:
		if not r.has("console"):
			continue
		var info = r.console
		var label = ship.art + " " + r.id
		var origin = ship.rooms[0] if r != ship.rooms[0] else ship.rooms[-1]
		var wall = Vector2i(info.fixture.x >> 1, info.fixture.y >> 1)
		check(r.cells.has_point(wall) and r.rect.has_point(battle._station_spot(r, ship)), label + " bounds")
		if not info.compact:
			check(info.desk + info.side == info.fixture and ship.fixtures.has(info.fixture), label + " misaligned")
			for pair in ship.doors + ship.airlocks:
				check(pair != [wall, wall + info.side] and pair != [wall + info.side, wall], label + " blocks door")
		battle._place_in(npc, ship, "me", origin.id, true)
		for tile in battle._cell_path(ship, npc.cell, info.desk):
			check(not ship.fixtures.has(tile), label + " walks over desk")
		walk_to(npc, ship, r.id, "me")
		check(npc.cell == info.desk and npc.pos == battle._station_spot(r, ship), label + " NPC placement")
		var pose = battle._pose_of(npc, ship, {})
		var expected = battle._work_pose(info.side, 0.0)
		check(pose[0] == expected[0] and pose[2] == expected[2], label + " NPC facing")
		if r.sys != "":
			battle.sys[r.sys] = {"damage":0}
			check(battle._boosting(r.sys), label + " operator not recognised")
			battle.sys[r.sys].damage = 1
			check(not battle._boosting(r.sys), label + " damaged boost")
		enemy.home = r.id
		battle._place_in(enemy, battle.foe, "foe", origin.id, false)
		walk_to(enemy, battle.foe, r.id, "foe")
		pose = battle._crew_pose(enemy)
		check(enemy.cell == info.desk and pose[0] == expected[0] and pose[2] == expected[2], label + " enemy return")
		if r.sys != "":
			check(battle._manned(r.sys), label + " enemy post")
		var relief = npc.duplicate(true)
		battle.my_crew.append(relief)
		battle._place_in(relief, ship, "me", r.id, true)
		check(not battle._at_console(relief, r) and not ship.fixtures.has(relief.cell), label + " double staffing")
		walk_to(npc, ship, origin.id, "me")
		walk_to(relief, ship, r.id, "me")
		check(battle._at_console(relief, r), label + " handover")
		battle.my_crew.pop_back()
		stations += 1
	battle.fight = {}
	battle.e_crew_list.clear()


# Ship layouts and live state travel on separate channels. A layout can arrive
# after the first door update, or again when the other pilot replies.
func check_partner_doors():
	var partner = Battle.new()
	partner.open = true
	partner.coop = true
	partner.partner_in = true
	partner.fight = {"enemy": "terran_patrol_rabble", "seed": 306}
	var layout := [Data.ship_def("covered_fighter"), false, "terran_patrol_rabble", 306]
	var opened := [{"doors": [[true, 0.375]]}]
	partner.coop_got("me", opened)
	partner.coop_got("hello", layout)
	var door = partner.partner_ship.door_list[0]
	check(door.open and is_equal_approx(door["pass"], 0.375), "door update before ship layout")
	partner.coop_got("me", opened)
	partner.coop_got("hello", layout)
	door = partner.partner_ship.door_list[0]
	check(door.open and is_equal_approx(door["pass"], 0.375), "door survives repeated ship layout")
	partner.coop_got("me", [{"doors": [[false, 0.0]]}])
	check(not door.open and is_zero_approx(door["pass"]), "later update closes partner door")
	partner.free()


func run():
	check_partner_doors()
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
	for base in ["pirate_stronghold", "rabble_nest"]:
		check_operators(Data.enemy(base))
	check(checked.size() == 28, "Expected all 20 vessels and 8 pirate repaints")
	print("Fleet: ", checked.size(), " hulls, ", floors, " floor tiles, ", paths, " directed room routes, ", visits, " pilot destinations, ", stations, " operator checks. Failures: ", failures)
	battle.queue_free()
	await process_frame
	quit(1 if failures else 0)

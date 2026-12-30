extends "res://tests/coop/descents.gd"


func equip(item: String):
	world._give(item, 1)
	world.selected = world.slots.find(item)
	check(world.selected >= 0 and world._selected_use() == "build", "hotbar " + item)


func aim(tile: Vector2i):
	world.player.position = world._feet(tile + Vector2i.DOWN)
	world.player.scene_face(1)
	check(world.farm_target() == tile, "target " + str(tile))


func site(item: String) -> Vector2i:
	var rows: Array = world.MapData.AREAS[world.current_area].floor
	for y in range(2, rows.size() - 2):
		for x in range(2, rows[y].length() - 2):
			var at = Vector2i(x, y)
			if world._map_solid(at) or world.solid_at(world._feet(at + Vector2i.DOWN)):
				continue
			if not world.place_blocked(item, at).is_empty():
				continue
			if not world.wall_face_at(world._feet(at + Vector2i.DOWN)):
				return at
	check(false, "no site for " + item + " in " + world.current_area)
	return Vector2i(-1, -1)


func install(item: String, at: Vector2i):
	aim(at)
	equip(item)
	var n = world._own(item)
	world._update_decor_ghost()
	check(world._decor_ghost.visible and world._decor_ghost.modulate.g == 1., "green preview")
	world._use_tool()
	check(world._own(item) == n - 1, "piece debited")


func static_maps() -> bool:
	var areas = [
		"main",
		"aptPlayer",
		"aptCoop",
		"mine",
		"tunnels",
		"tidelight",
		"nightfall",
		"springfarm",
		"el_farmhouse",
		"el_farmshed",
		"crash_site",
		"sunward"
	]
	areas.append_array(world.MapData.INSET_DECKS)
	var kinds = [
		"storage_chest",
		"arc_smelter",
		"manufacturing_hub",
		"bee_hive",
		"plankton_vat",
		"dehydrator",
		"preserve_jars",
		"fermenting_barrel",
		"protein_synthesizer"
	]
	for i in areas.size():
		var area = areas[i]
		var item = kinds[i % kinds.size()]
		var builder = host == (i % 2 == 0)
		world._go_to(area, Vector2i(1, 1), false)
		await barrier(area + "0")
		for pad in world.warps[area]:
			check(world.place_blocked(item, pad) != "", "keep open " + area + str(pad))
		await barrier(area + "1")
		if builder:
			var tile = site(item)
			install(item, tile)
		# Start the five-second replication check after the builder has actually
		# used the tool. The other process can finish loading this map first.
		await barrier(area + "Built")
		await until(func(): return not world.placed.is_empty(), "placed " + area, 5.)
		# until() requests a deferred exit on timeout. Avoid reading a missing piece.
		if world.placed.is_empty():
			return false
		var e = world.placed[0]
		var k = world._placed_key(e)
		var t = Vector2i(e.x, e.y)
		check(
			world.placed.size() == 1 and e.item == item and e.area == area, "one piece in " + area
		)
		var node = world.placed_nodes[k]
		check(
			node.sprite.visible and node.tiles.size() == world.piece_size(item).x, "visible on both"
		)
		for cell in node.tiles:
			check(
				world.solid_at(world._feet(cell)) and world._placed_at(cell) == k,
				"complete footprint"
			)
		check(world.place_blocked("storage_chest", t) != "", "can't stack")
		if item in ["bee_hive", "plankton_vat"]:
			await until(func(): return world.machines.has(k), "automatic job", 5.)
		await barrier(area + "2")
		if not builder:
			aim(t)
			var old = world._own(item)
			world.selected = world.slots.find("laser")
			check(world._selected_use() == "mine", "ready to pack up")
			world.swing_cd = 0
			world._use_tool()
			await until(
				func(): return world._own(item) == old + 1,
				"partner packed " + area + " " + item,
				5.
			)
		await until(func(): return world.placed.is_empty(), "pickup at " + area, 5.)
		check(
			not world.solid_at(world._feet(t)) and not world.machines.has(k), "freed floor and job"
		)
		await barrier(area + "3")
	return true


func depths(n: int):
	var tag = "level" + str(n)
	if not host:
		world._enter_cavern(n)
		var tile = site("storage_chest")
		install("storage_chest", tile)
		await until(func(): return not world.placed.is_empty(), "chest installed")
		var address = world._placed_key(world.placed[0])
		world._give("stone", 57)
		world.chest_move(address, "stone", true, 57)
	else:
		await until(func(): return not world.placed.is_empty(), "record while away")
		var address = world._placed_key(world.placed[0])
		await until(
			func(): return world.chest_items(address).get("stone", 0) == 57,
			"stored on other floor",
			5.
		)
		check(not world.placed_nodes.has(address), "unloaded floor")
		world._enter_cavern(n)
	await compare_room(tag + "visit")
	var e = world.placed[0]
	var key = world._placed_key(e)
	var t = Vector2i(e.x, e.y)
	check(world._placed_at(t) == key and world.chest_items(key).stone == 57, "visit occupied level")
	world._leave_caverns()
	await until(func(): return world.link.partner_floor(n).is_empty(), "empty floor")
	check(not world.placed_nodes.has(key) and world.chests[key].stone == 57, "saved between visits")
	await barrier(tag + "vacant")
	world._enter_cavern(n)
	await compare_room(tag + "return")
	check(world._placed_at(t) == key and world.chest_items(key).stone == 57, "return to same site")
	check(not world.ore_spot.get(e.area, {}).has(t), "no rock spawned on chest")
	await barrier(tag + "take")
	if host:
		world.chest_move(key, "stone", false, 57)
		world._pick_up(key)
	await until(func(): return world.placed.is_empty(), "picked up after revisit", 5.)
	check(not world.chests.has(key), "no stale contents")
	world._leave_caverns()
	await barrier(tag + "out")


# The guest asks to put a second item on the far half of a smelter.
# Force both observations before either process can poll the network.
func simultaneous():
	world._go_to("main", Vector2i.ONE, false)
	var tile := Vector2i(100, 95)
	var item := "arc_smelter" if host else "storage_chest"
	if not host:
		tile += Vector2i.RIGHT
	var before = world._own(item)
	await barrier("collision")
	if host:
		install(item, tile)
	await barrier("occupied")
	if not host:
		# Reproduce the packet a guest would have emitted before seeing the smelter.
		world.link.request_build(world._new_piece(item, tile, {}))
		await until(func(): return world._own(item) == before + 1, "conflicting item returned", 5.)
	await barrier("returned")
	check(
		world.placed.size() == 1 and world.placed[0].item == "arc_smelter",
		"one winner on shared tiles"
	)
	var key = world._placed_key(world.placed[0])
	var old = world._own("arc_smelter")
	var old_stamp = int(world.placed[0].stamp)
	await barrier("stale")
	if host:
		world._pick_up(key)
	await barrier("picked")
	if not host:
		world.link.request_pickup(key, old_stamp)
	await until(func(): return world.placed.is_empty(), "picked up once")
	await barrier("resolved")
	await create_timer(.3).timeout
	check(world._own("arc_smelter") == old + int(host), "exactly one credit")


func run():
	await connect_both()
	if world._own("laser") < 1:
		world._give("laser", 1)
	if not await static_maps():
		return
	await depths(1)
	await depths(101)
	await simultaneous()
	await finish()

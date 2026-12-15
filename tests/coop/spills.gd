extends "res://tests/coop/worksites.gd"
const TILE := Vector2i(100, 95)
var step := 0
var id := ""


func bags(list: Dictionary) -> Dictionary:
	var counts := {}
	for item in list:
		counts[item] = world._own(item)
	return counts


func setup_piece(item: String, by_host: bool):
	step += 1
	world._go_to("main", TILE + Vector2i(0, 5 if host else 8), false)
	await barrier("stage" + str(step))
	if by_host == host:
		install(item, TILE)
	await until(func(): return world._placed_at(TILE) != "", "installed " + item, 6.)
	id = world._placed_at(TILE)
	await barrier("ready" + str(step))


func bump(expected: Dictionary, away := false):
	if away and host:
		world._go_to("aptPlayer", Vector2i(8, 7), false)
	await barrier("before" + str(step))
	# Both simulations walk. Only the host decides.
	var r = world.residents[0]
	r._unsettle()
	r.area = "main"
	r.tile = TILE + Vector2i(-2, 0)
	r.position = r._spot(r.tile)
	r._target_area = "main"
	r._target_tile = TILE + Vector2i(4, 0)
	r._plan()
	check(r._path.has(TILE) and r._path.size() == 6, "no detour")
	r._move(.02)
	if host:
		check(world.placed_nodes.has(id), "no early break")
	for i in 50:
		if r._path.is_empty():
			break
		r._move(.08)
	check(r.tile == r._target_tile, "walked through")
	await until(
		func(): return not world.placed_nodes.has(id) and not world.spills.goods.is_empty(),
		"both see knockdown",
		6.
	)
	check(not world.chests.has(id) and not world.machines.has(id), "no stale contents")
	check(
		not world.blocked.main.has(TILE) and not world.decor_solid.main.has(TILE),
		"cleared collision"
	)
	world.resident_bump("main", TILE)
	var got: Dictionary = {}
	for record in world.spills.goods.values():
		got[record.id] = int(got.get(record.id, 0)) + record.n
		check(record.area == "main" and record.day == world.day, "right district and day")
		check(
			(
				record.at.distance_to(world._feet(TILE)) <= 58
				and not world._solid_in("main", Vector2i((record.at / 16).floor()))
			),
			"nearby clear ground"
		)
	check(
		got == expected and got.size() == world.spills.visuals.size(), "actual stacks " + str(got)
	)
	if away and host:
		world._go_to("main", TILE + Vector2i.DOWN * 5, false)
	world.spills.tick(world, .27, false)
	for p in world.spills.visuals.values():
		check(p.visible and p.icon.texture != null, "drop art visible")
	await barrier("after" + str(step))


func collect(expected: Dictionary, who: String):
	var before = bags(expected)
	var local = who == "both" or (host and who == "host") or (not host and who == "guest")
	if local:
		world.player.position = world._feet(TILE)
	else:
		world.player.position = world._feet(TILE + Vector2i(0, 9))
	await barrier("pull" + str(step))
	for i in 130:
		world.spills.tick(world, .02, true)
		await process_frame
		if world.spills.goods.is_empty():
			break
	await until(
		func(): return world.spills.goods.is_empty() and world.link._outstanding == 0,
		"all claimed",
		6.
	)
	var diff = bags(expected)
	for item in expected:
		diff[item] -= before[item]
		if who != "both":
			check(diff[item] == (expected[item] if local else 0), "credit " + item)
	if who == "both":
		var a = fixtures.path_join(("h" if host else "g") + str(step) + ".txt")
		var b = fixtures.path_join(("g" if host else "h") + str(step) + ".txt")
		var f = FileAccess.open(a, FileAccess.WRITE)
		f.store_string(var_to_str(diff))
		f.close()
		await barrier("diff" + str(step))
		var theirs = str_to_var(FileAccess.get_file_as_string(b))
		for item in expected:
			check(diff[item] + theirs[item] == expected[item], "awarded once " + item)
	check(world.spills.visuals.is_empty(), "removed both copies")
	await barrier("more" + str(step))


func chest():
	await setup_piece("storage_chest", false)
	world._open_chest(id)
	if not host:
		world._give("stone", 500)
		world.chest_move(id, "stone", true, 500)
		world._give("storage_chest", 1)
		world.chest_move(id, "storage_chest", true, 1)
	else:
		world._give("ration", 3)
		world.chest_move(id, "ration", true, 3)
	await until(func(): return world.chest_items(id).size() == 3, "both deposits", 6.)
	if not host:
		world.chest_move(id, "ration", false, 1)
	await until(func(): return world.chest_items(id).get("ration") == 2, "one withdrawn", 6.)
	var contents = {"storage_chest": 2, "stone": 500, "ration": 2}
	await bump(contents)
	check(world.open_chest == "" and world.datapad.pad.page == "HUD", "closed stale chest UI")
	await collect(contents, "both")


func machine(finished: bool):
	await setup_piece("arc_smelter", true)
	if not host:
		world._give("carbon", 1)
		world._give("iron_bar", 2)
		world.selected = world.slots.find("iron_bar")
		world._use_placed(world.placed_nodes[id].thing)
	await until(func(): return world.machines.has(id), "guest loaded steel", 6.)
	check(world.machines[id].paid == {"iron_bar": 2, "carbon": 1}, "both ingredients")
	var expected = {"arc_smelter": 1}
	if finished:
		if host:
			world.minutes += 121
		await until(func(): return world.clock_now() >= world.machines[id].ready, "ready", 6.)
		expected.steel_bar = 1
	else:
		expected.iron_bar = 2
		expected.carbon = 1
	await bump(expected, not finished)
	if not finished:
		# Start too far away. The failed claim must leave the goods intact.
		if not host:
			world.player.position = world._feet(TILE + Vector2i.DOWN * 10)
			world.link._pose_t = 10.
			var ticket = world.spills.goods.keys()[0]
			world.spills.waiting[ticket] = true
			world.link.request_stack(ticket, world.day)
			await until(func(): return world.link._outstanding == 0, "claim resolved")
			check(not world.spills.waiting.has(ticket), "rejected pickup can be tried again")
		await barrier("distant")
		check(world.spills.goods.size() == 3, "no pickup outside reach")
		# The next pickup happens while ordinary movement packets are delayed.
		if host:
			world.players[other_id].area = "aptCoop"
		await barrier("delayed")
	await collect(expected, "host" if finished else "guest")
	if not host:
		world.link._pose_t = 0.


func crops():
	await setup_piece("dehydrator", false)
	if host:
		world._give("moon_peach_silver", 2)
		world._give("moon_peach_gold", 3)
		world.selected = world.slots.find("moon_peach_gold")
		world._use_placed(world.placed_nodes[id].thing)
	await until(func(): return world.machines.has(id), "mixed grades", 6.)
	var expected = {"moon_peach_gold": 3, "moon_peach_silver": 2, "dehydrator": 1}
	await bump(expected)
	await collect(expected, "both")


func tomorrow():
	await setup_piece("storage_chest", true)
	await bump({"storage_chest": 1})
	var today = world.day
	if host:
		check(world._save_game() == OK, "saved")
		var saved = ConfigFile.new()
		check(saved.load(world.save_path) == OK, "read back")
		var records = saved.get_value("home", "spills", {})
		world.spills.clear()
		world.spills.receive(world, records)
		check(
			world.spills.goods.size() == 1 and world.spills.visuals.size() == 1,
			"restore shared stack"
		)
	await barrier("sleep")
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day == today + 1, "next day")
	else:
		await scene_changed
		game()
	await until(func(): return world.link.together(), "both back")
	check(world.spills.goods.is_empty() and world.spills.visuals.is_empty(), "expired overnight")


func run():
	await connect_both()
	await chest()
	await machine(false)
	await machine(true)
	await crops()
	await tomorrow()
	await finish()

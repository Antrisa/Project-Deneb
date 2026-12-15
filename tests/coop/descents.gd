extends "res://tests/coop/session.gd"


func compare_room(tag: String):
	var rec: Dictionary = world._floor_rec()
	var rocks = []
	for index in rec.nodes:
		var node = world.ore_nodes[index]
		rocks.append([node.item, node.tile, node.hits])
	var occupants = []
	for en in rec.enemies:
		occupants.append([en.kind, en.home, en.alive])
	var result = var_to_str([rec.key, rec.seed, rocks, occupants, rec.shaft_at])
	# Exchange test observations only, after the game has generated the room.
	var local = ("host" if host else "guest") + tag + ".txt"
	var remote = ("guest" if host else "host") + tag + ".txt"
	var f = FileAccess.open(fixtures.path_join(local), FileAccess.WRITE)
	f.store_string(result)
	f.close()
	await barrier("room" + tag)
	var peer = FileAccess.get_file_as_string(fixtures.path_join(remote))
	check(result == peer, "identical layout, nodes and creatures " + tag)


func run():
	await connect_both()
	var other = world.players[other_id]
	world.story_flags.perk_monster_radar = true
	var previous = {}
	for round_id in 2:
		for n in [1, 2, 3, 6, 8, 10, 16, 24, 31, 38, 101, 104, 105, 114, 121, 122]:
			var tag = "%s_%s" % [round_id, n]
			await barrier("descend" + tag)
			# Deliberately start with different RNG streams and no prior pose packet.
			seed(339 + n if host else 9 + n)
			var predicted = world.cav_next
			world._enter_cavern(n)
			var generated = world._floor_rec().seed
			await until(
				func(): return other.remote_cav == n and not world.link.partner_floor(n).is_empty(),
				"on " + tag,
				6.0
			)
			check(generated == world._floor_rec().seed, "no load correction after arrival " + tag)
			if predicted.get("floor") == n:
				check(predicted.seed == generated, "radar prediction " + tag)
			if n in previous:
				check(
					previous[n][0] != world.cav_key and previous[n][1] != generated,
					"fresh on return " + tag
				)
			previous[n] = [world.cav_key, generated]
			await compare_room(tag)
		world._leave_caverns()
		await until(func(): return world.link.partner_floor(122).is_empty(), "empty floor")
		await barrier("out" + str(round_id))
	# Visiting an occupied room must preserve its roll and changes.
	if not host:
		world._enter_cavern(2)
		var rock = world.things.filter(func(t): return t.kind == "ore" and t.area == world.cav_key and world.ore_nodes[t.node].item == "stone")[0]
		world._mine(rock)
	else:
		await until(
			func(): return not world.link.partner_floor(2).get("broken", []).is_empty(),
			"guest cleared a rock",
			8.0
		)
		world._enter_cavern(2)
	await compare_room("already_open")
	check(world._floor_rec().broken.size() == 1, "already visited rock stays gone")
	world._leave_caverns()
	await finish()

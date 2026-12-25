extends "res://tests/coop/session.gd"
## A meteor night in co-op: both wake to the same scene and the same rocks, and a cut on one game shows on the other.


func meteors() -> Array:
	return world.things.filter(func(t): return t.name == "Meteorite" and t.area != "")


func run():
	await connect_both()
	var day = int(world.day)
	if host:
		world.job_quest = 2
		world.night_events.force = "meteors"
	await barrier("ready")
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day == day + 1, "both slept")
	else:
		await scene_changed
		game()
	await until(func(): return world.link.together() and world.datapad.pad.page == "Recap", "morning")
	check(world.night_events.last_night() == "meteors", "both know what happened")
	check(world.night_scene != null, "both saw the night")
	world.night_scene.close()
	world.datapad.pad.show_page("HUD")
	var fell = meteors()
	check(fell.size() >= 3, "meteorites here")
	var places = ""
	for t in fell:
		places += str([t.node, world.ore_nodes[t.node].tile, world.ore_nodes[t.node].give])
	var file = FileAccess.open(fixtures.path_join(("host" if host else "guest") + "_rocks"), FileAccess.WRITE)
	file.store_string(places)
	file.close()
	await barrier("rocks")
	check(FileAccess.get_file_as_string(fixtures.path_join(("guest" if host else "host") + "_rocks")) == places, "the same ones")
	world._give("laser", 1)
	var tile = world.ore_nodes[fell[0].node].tile
	world._go_to("agri", tile + Vector2i(0, 1), false)
	await barrier("field")
	if not host:
		for i in 3:
			world._mine(fell[0])
	await until(func(): return int(world.ore_nodes[fell[0].node].hits) == 0, "guest cut it")
	check(not world.blocked.agri.has(tile), "its ground is clear on both")
	check(int(world.night_events._rows()[0][4]) == 0, "and it is recorded as cut")
	check((world._count("cavern_geode") > 0) != host, "the geode goes to whoever cut it")
	await barrier("cut")
	if host:
		world._mine(fell[1])
	await until(func(): return int(world.ore_nodes[fell[1].node].hits) == 2, "host's cut seen")
	await finish()

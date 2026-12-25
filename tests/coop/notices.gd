extends "res://tests/coop/session.gd"
# The notice boards: one set of notes for both, a note one of you takes and the other finishes, and two of you
# adding to the same order and the same hunt at the same moment.


func run():
	await connect_both()
	var b = world.board
	check(b.ids("town").size() == 7, "a full board")
	var file := fixtures.path_join("host_notes")
	if host:
		FileAccess.open(file, FileAccess.WRITE).store_string(str(b.ids("town")))
	await barrier("Notes")
	check(FileAccess.get_file_as_string(file) == str(b.ids("town")), "the same notes on both games")
	if host:
		world.board_quests = {"week": b.week_of(world.day), "town": ["freya_bracket", "hunt_bats", "order_copper"],
			"village": ["el_trout"], "past": []}
	await until(func(): return b.ids("town").size() == 3, "the host's notes arrive", 6.)
	await barrier("Up")
	if host:
		for id in ["freya_bracket", "hunt_bats", "order_copper"]:
			b.take(id)
	await until(func(): return b.taken().size() == 3, "both see them taken", 6.)
	var paid := int(world.credits)
	await barrier("Taken")
	if not host:
		world._give("iron_bar", 1)
		check(b.talk("Freya"), "the guest finishes the host's note")
	await until(func(): return b.state("freya_bracket") == "done" and int(world.credits) == paid + b.pay("freya_bracket"),
		"done and paid once on both", 6.)
	await barrier("One")
	# both at once
	world.items["copper_bar"] = 3
	world.items["iron_bar"] = 1 if host else 2
	b.hand_over("order_copper")
	for i in 2:
		b.creature_beaten("echo_bat")
	await until(func(): return b.given("order_copper", "copper_bar") == 6 and b.given("order_copper", "iron_bar") == 3, "nobody's bars are lost", 6.)
	await until(func(): return b.beaten("hunt_bats") == 4, "both hunts count", 6.)
	await barrier("Both")
	if host:
		world._give("iron_bar", 2)
		b.hand_over("order_copper")
		check(world._count("iron_bar") == 1, "only the last bar is taken")
	await until(func(): return b.state("order_copper") == "done", "the order is finished on both", 6.)
	await finish()

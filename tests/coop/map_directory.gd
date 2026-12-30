extends "res://tests/coop/session.gd"


# First player checks the directory while the partner stays in the world.
func inspect_directory(reader: bool, turn: String):
	var pad = world.datapad.pad
	world._go_to("main", Vector2i(102 if host else 103, 70), false)
	world._event_area = world.current_area
	world.me.sleeping = false
	pad.show_page("Map" if reader else "HUD")
	world.datapad.sync(false)
	var wanted := ""
	if reader:
		check(not pad.sector_people.is_empty(), "People are visible on the concourse")
		if not pad.sector_people.is_empty():
			wanted = pad.sector_people[0][1]
			pad._activate("map_layer/1")
			pad._focus_id = "directory/0"
			pad._activate(pad._focus_id)
			check(pad.sector_panel.selected == "person/0", "Select a resident")
			pad._focus_step(Vector2.LEFT)
			check(pad._focus_id == "person/0", "Move to the resident's pin")
	world.me.busy = reader
	await barrier(turn + "Map")
	await until(func(): return bool(world.players[other_id].busy) != reader, "one reader")
	check(not world._all_busy(), "Time runs while a partner is free")
	var start := int(world.minutes)
	await barrier(turn + "Time")
	if host:
		world._process(world.SECONDS_PER_GAME_MINUTE * 1.1)
	await until(func(): return int(world.minutes) > start, "next minute")
	world.datapad.sync(false)
	if reader:
		check(not pad.sector_people.is_empty() and pad.sector_people[0][1] == wanted, "Same person in view")
		check(pad.sector_panel.layer == 1, "Keep People open as the clock advances")
		check(pad.sector_panel.selected == "person/0", "Keep the highlighted resident")
		pad._focus_step(Vector2.RIGHT)
		check(pad._focus_id == "directory/0" and pad.sector_panel.layer == 1, "Right returns to their row")
	else:
		check(pad.page == "HUD", "The other player's map leaves this HUD alone")
	pad.show_page("HUD")
	world.me.busy = false
	await barrier(turn + "Done")


func run():
	await connect_both()
	await inspect_directory(host, "First")
	await inspect_directory(not host, "Second")
	await finish()

extends "res://tests/coop/session.gd"


func click_button(id: String):
	var pad = world.datapad.pad
	for box in pad.hits:
		if box[0] != id:
			continue
		var pointer = InputEventMouseButton.new()
		pointer.button_index = MOUSE_BUTTON_LEFT
		pointer.pressed = true
		var p = Vector2(box[1] + box[3] / 2., box[2] + box[4] / 2.)
		pointer.position = pad.get_global_transform_with_canvas() * (pad._layout * p)
		check(pad._pointer(pointer), "click " + id)
		return
	check(false, "no button " + id)


func show_menu(page: String):
	world.datapad.pad.show_page(page)
	world.datapad.sync(false)


func menu_check():
	for page in ["Pause", "System"]:
		show_menu(page)
		var pad = world.datapad.pad
		for action in ["title", "quit"]:
			click_button(action)
			check(
				pad._overlay == action and pad._focus_id == "modal/cancel",
				"safe default " + page + action
			)
			# A stale action from the other confirmation cannot quit the game.
			pad._activate("modal/" + ("title" if action == "quit" else "quit"))
			check(not world.link.ending and pad._overlay == action, "wrong confirmation ignored")
			click_button("modal/cancel")
			check(pad._overlay == "" and not world.link.ending, "cancel " + action)


func at_title():
	await scene_changed
	world = current_scene
	await until(
		func():
			return (
				world.title != null
				and world.title._pack != null
				and world.title._pack.looping
				and world.title._menu.modulate.a > .99
			),
		"direct title",
		4.
	)
	check(world.title.open and world.title._splash == null, "no opening replay")
	check(
		(
			Net.mode == ""
			and Net.pending.is_empty()
			and world.link.multiplayer.multiplayer_peer is OfflineMultiplayerPeer
		),
		"clean disconnect"
	)
	check(world.save_path == world.SAVE_PATH, "local save")
	if not host:
		check(world.credits == 9123 and world._own("stone") == 0, "solo save isolated from host")


func run():
	await connect_both(true)
	if not host:
		var personal = ConfigFile.new()
		personal.set_value("game", "credits", 9123)
		check(personal.save(world.SAVE_PATH) == OK, "separate personal save")
	menu_check()
	var uid = world.players[other_id].uuid if host else Net.my_uuid()
	world.link._block_t = 9999
	world.link._sync_t = 9999
	await barrier("Menus")
	if host:
		await until(func(): return not world.link.together(), "host keeps playing", 18.)
		check(
			Net.mode == "host" and world.link.active() and world.players.size() == 1,
			"station remains open"
		)
		check(world.coop_saved[uid].items.get("stone", 0) == 17, "final guest inventory")
		check(world.shipping.get("moon_wheat", 0) == 4, "last change to shared crate")
	else:
		world._give("stone", 17)
		world.shipping.moon_wheat = 4
		show_menu("Pause")
		click_button("title")
		click_button("modal/title")
		await at_title()
	await barrier("First")
	if host:
		await until(func(): return world.link.together(), "guest rejoined")
	else:
		var socket = ENetMultiplayerPeer.new()
		check(socket.create_client("127.0.0.1", int(OS.get_cmdline_user_args()[1])) == OK, "rejoin")
		Net.mode = "guest"
		world.link.multiplayer.multiplayer_peer = socket
		await scene_changed
		game()
		check(world._own("stone") == 17, "gear intact on rejoin")
		check(world.shipping.get("moon_wheat", 0) == 4, "shared inventory intact")
		world.link._block_t = 9999
		world.link._sync_t = 9999
		world._give("stone", 6)
		world.shipping.moon_wheat = 8
	await barrier("Reunion")
	if host:
		world._give("wood", 14)
		show_menu("System")
		click_button("title")
		click_button("modal/title")
	await at_title()
	if host:
		check(
			world.coop_saved[uid].items.get("stone", 0) == 23, "host requested fresh guest backpack"
		)
		check(
			world._own("wood") == 14 and world.shipping.get("moon_wheat", 0) == 8,
			"both last writes saved"
		)
	await barrier("Title")
	# Exercise the real desktop exit in each isolated process, with a watchdog
	# in case a menu returns to play or reloads the title instead of quitting.
	world.title._play()
	game()
	world.datapad.pad.show_page("System" if host else "Pause")
	click_button("quit")
	click_button("modal/quit")
	check(world.link.ending and world.link._desktop, "desktop action")
	print("Total failures ", bad)
	create_timer(4.).timeout.connect(desktop_timeout)


func desktop_timeout():
	push_error("desktop exit did not close")
	quit(2)

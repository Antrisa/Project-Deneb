extends SceneTree
const Net = preload("res://scripts/net.gd")
var world
var host: bool
var other_id: int
var bad := 0
var fixtures: String


func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["host", "guest"]:
		push_error("Launch via tests/coop/run_pair.py.")
		quit(2)
		return
	fixtures = args[2]
	var home = fixtures.path_join(args[0]).simplify_path() + "/"
	if not OS.get_user_data_dir().simplify_path().to_lower().begins_with(home.to_lower()):
		push_error("Co-op test requires a disposable user directory. Launch via run_pair.py.")
		quit(2)
		return
	run.call_deferred()


func game():
	# Pause autonomous movement and the in-game clock. Leave both network peers running.
	world = current_scene
	world.set_process(false)
	world.night_events.enabled = false     # only the night_events case has them
	world.player.set_process(false)
	for a in [world.creator, world.title]:
		if is_instance_valid(a):
			a.visible = false
			a.open = false
	world.refresh_worn_look()
	world.welcomed = true
	world.creator.first_time = false
	if world.appearance.is_empty():
		world.appearance = world.maker.defaults()
	world.events_seen.append_array(
		["prologue", "station_history", "tidelight_arrival", "custodians_wake"]
	)
	world.me.events_seen = world.events_seen
	world.minutes = 815
	world._snap_residents()


func check(v: bool, what: String):
	if v:
		print("PASS ", what)
	else:
		push_error(what)
		bad += 1


func until(test: Callable, why: String, max_seconds := 45.0):
	var start = Time.get_ticks_msec()
	while not test.call():
		await process_frame
		if Time.get_ticks_msec() - start > max_seconds * 1000:
			push_error("Timed out at " + why)
			quit(2)
			return
	print("Reached ", why)


# Only coordinate test steps here. All game data goes through ENet.
func barrier(name: String):
	var role = "host" if host else "guest"
	var partner = "guest" if host else "host"
	var f = FileAccess.open(fixtures.path_join(role + name), FileAccess.WRITE)
	f.store_string("ready")
	f.close()
	await until(func(): return FileAccess.file_exists(fixtures.path_join(partner + name)), name)


func connect_both(click_intro := false):
	var args = OS.get_cmdline_user_args()
	host = args[0] == "host"
	var port = int(args[1])
	# Personal clean save directories are supplied by the test runner.
	check(change_scene_to_file("res://main.tscn") == OK, "start game")
	await scene_changed
	if click_intro:
		var title = current_scene.title
		await process_frame
		if not host:
			title._splash.finish()
			await process_frame
		for pressed in [true, false]:
			var mouse = InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = pressed
			mouse.position = title._menu.actions[0].get_global_rect().get_center()
			root.push_input(mouse, true)
		await process_frame
		check(title.open and title._splash == null and title._pack.looping, "one click skips intro")
		check(title._menu.visible and title._menu.modulate.a > .99, "menu visible")
		title._play()
	game()
	var sock = ENetMultiplayerPeer.new()
	if host:
		sock.set_bind_ip("127.0.0.1")
		check(sock.create_server(port, 1) == OK, "bind host")
		Net.mode = "host"
		world.link.multiplayer.multiplayer_peer = sock
		await barrier("Start")
	else:
		await barrier("Start")
		check(sock.create_client("127.0.0.1", port) == OK, "create guest")
		Net.mode = "guest"
		world.link.multiplayer.multiplayer_peer = sock
		await scene_changed
		game()
	await until(func(): return world.link.together(), "co-op")
	other_id = int(world.link._others()[0])
	await barrier("Joined")


func finish():
	await barrier("Finish")
	print("Total failures ", bad)
	if host:
		await until(func(): return world.link.ready_peers.is_empty(), "partner logged out")
	Net.mode = ""
	world.link._offline()
	await process_frame
	world.queue_free()
	await create_timer(.65, true, false, true).timeout
	quit(bad)


func run():
	quit(2)

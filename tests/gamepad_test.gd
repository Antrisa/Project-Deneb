extends SceneTree
# Exercise the controller (scripts/gamepad.gd), including handoff to keys and mouse.
# Set SHOTS to a folder, and run with a display, to save a picture of each screen.

var g
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print("ok   " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func button(b: int, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = down
	ev.pressure = 1.0 if down else 0.0
	Input.parse_input_event(ev)


func tap(b: int, times := 1) -> void:
	for i in times:
		button(b, true)
		await wait(0.06)
		button(b, false)
		await wait(0.08)


func axis(a: int, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = a
	ev.axis_value = v
	Input.parse_input_event(ev)


func stick(x: float, y: float, seconds := 0.0, right := false) -> void:
	axis(JOY_AXIS_RIGHT_X if right else JOY_AXIS_LEFT_X, x)
	axis(JOY_AXIS_RIGHT_Y if right else JOY_AXIS_LEFT_Y, y)
	await wait(maxf(seconds, 0.05))
	if seconds > 0.0:
		axis(JOY_AXIS_RIGHT_X if right else JOY_AXIS_LEFT_X, 0.0)
		axis(JOY_AXIS_RIGHT_Y if right else JOY_AXIS_LEFT_Y, 0.0)
		await wait(0.06)


func shot(label: String) -> void:
	var folder := OS.get_environment("SHOTS")
	if folder != "":
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
		RenderingServer.render_loop_enabled = g.community_game != null and g.community_game.open     # (skips the rest: quicker)


# Is the pointer on something the open screen would click?
func on_target() -> bool:
	return g.gamepad._targets(g.gamepad._pointer_screen()).any(func(r): return r.has_point(g.gamepad.pointer))


func settle_talk() -> void:
	for i in 40:
		if not g.dialogue.active and not g.cutscene.running and not g.datapad.blocking():
			return
		await tap(JOY_BUTTON_B if g.datapad.blocking() else JOY_BUTTON_A)


func run() -> void:
	root.size = Vector2i(1280, 800)          # (a Steam Deck's screen; headless starts with a tiny one)
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_pad_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(g)
	await wait(0.6)

	# --- title and character screen
	await tap(JOY_BUTTON_A)
	await wait(0.4)
	check(g.title != null and g.title.open, "the skip press doesn't start the game")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check(g.title._menu.actions[1].has_focus(), "D-pad moves down the title menu")
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	await wait(0.2)
	check(g.title._page != "", "A opens Settings")
	await tap(JOY_BUTTON_B)
	await wait(0.2)
	check(g.title._page == "", "B closes it")
	while not g.title._menu.actions[0].has_focus():
		await tap(JOY_BUTTON_DPAD_UP)
	await tap(JOY_BUTTON_A)
	await wait(0.4)
	check(g.creator.open and (g.title == null or not is_instance_valid(g.title)), "Play leads to the character screen")
	check(on_target(), "the pointer starts on something")
	await shot("creator")
	var hair: int = g.creator.look["hair"]
	for i in 30:
		if g.creator.screen.hover_id == "next/2":
			break
		await tap(JOY_BUTTON_DPAD_RIGHT if g.creator.screen.hover_id.ends_with("/2") else JOY_BUTTON_DPAD_DOWN)
	check(g.creator.screen.hover_id == "next/2", "D-pad reaches the hair arrow (%s)" % g.creator.screen.hover_id)
	await tap(JOY_BUTTON_A)
	check(g.creator.look["hair"] != hair, "A changes the hair")
	for i in 30:
		if g.creator.screen.hover_id == "skip":
			break
		await tap(JOY_BUTTON_DPAD_DOWN if g.creator.screen.mouse.y < 370 else (JOY_BUTTON_DPAD_LEFT if g.creator.screen.mouse.x > 640 else JOY_BUTTON_DPAD_RIGHT))
	await tap(JOY_BUTTON_A)
	check(g.creator.skip_intro, "Skip intro is within reach (%s)" % g.creator.screen.hover_id)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	await wait(1.0)
	check(not g.creator.open, "Start starts the game")
	await settle_talk()
	g.events_seen.append_array(["prologue", "welcome", "station_history", "custodians_wake"])

	# --- walking and tools
	g._go_to("main", Vector2i(115, 100))
	await wait(1.5)
	await settle_talk()
	var at: Vector2 = g.player.position
	await stick(1.0, 0.0, 0.5)
	var fast: float = g.player.position.x - at.x
	check(fast > 10.0, "the left stick walks (%.0f)" % fast)
	at = g.player.position
	await stick(-0.45, 0.0, 0.5)
	var slow: float = at.x - g.player.position.x
	check(slow > 3.0 and slow < fast * 0.85, "a light push walks slower (%.0f)" % slow)
	at = g.player.position
	await stick(0.95, 0.3, 0.4)
	check(g.player.position.x > at.x + 5.0 and absf(g.player.position.y - at.y) < 0.01, "a stick a little off straight still walks straight")
	await stick(-0.75, 0.6, 0.0)
	await wait(0.3)
	at = g.player.position
	await wait(0.2)
	var went: Vector2 = g.player.position - at
	check(went.x < -3.0 and absf(went.x + went.y) < 0.01, "between two ways it walks a true diagonal")
	await stick(0.0, 0.0, 0.01)
	# the stick springing back over three frames, a little past the middle
	g.gamepad.left = Vector2.RIGHT
	for i in 10:
		g.gamepad.walk(1.0 / 60.0)
	check(g.gamepad.walk(1.0 / 60.0) == Vector2.RIGHT, "a full tilt runs")
	var coasting := 0
	for k in [0.75, 0.5, 0.25, -0.12, 0.0]:
		g.gamepad.left = Vector2.RIGHT * k
		if g.gamepad.walk(1.0 / 60.0) != Vector2.ZERO:
			coasting += 1
	check(coasting == 0, "the feet stop as the stick springs back")
	# a stick that rests off centre must not bend the D-pad or the arrow keys
	axis(JOY_AXIS_LEFT_X, 0.2)
	axis(JOY_AXIS_LEFT_Y, 0.12)
	at = g.player.position
	button(JOY_BUTTON_DPAD_DOWN, true)
	await wait(0.4)
	button(JOY_BUTTON_DPAD_DOWN, false)
	await wait(0.1)
	check(g.player.position.y > at.y + 5.0 and g.player.position.x == at.x, "the D-pad walks dead straight over a resting stick")
	at = g.player.position
	g.gamepad._key(KEY_W, true)
	await wait(0.4)
	g.gamepad._key(KEY_W, false)
	await wait(0.1)
	check(g.player.position.y < at.y - 5.0 and g.player.position.x == at.x, "so does the W key")
	await stick(0.0, 0.0, 0.01)
	at = g.player.position
	button(JOY_BUTTON_DPAD_LEFT, true)
	await wait(0.4)
	button(JOY_BUTTON_DPAD_LEFT, false)
	await wait(0.1)
	check(g.player.position.x < at.x - 5.0, "the D-pad walks")
	at = g.player.position
	await wait(0.2)
	check(g.player.position == at, "and stops when let go")
	var was: int = g.selected
	await tap(JOY_BUTTON_RIGHT_SHOULDER, 2)
	check(g.selected == (was + 2) % 8, "RB moves along the hotbar")
	await tap(JOY_BUTTON_LEFT_SHOULDER, 2)
	check(g.selected == was, "LB moves back")
	g._give("blaster", 1)
	g._give("blaster_pack", 2)
	g.slots[g.selected] = "blaster"
	g.blaster_shots = 20
	await stick(0.0, -1.0, 0.0, true)
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait(0.9)
	await shot("blaster")
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await stick(0.0, 0.0, 0.01, true)
	check(g.blaster_shots <= 18, "RT held keeps firing (%d left)" % g.blaster_shots)
	check(g.player.facing() == Vector2.UP, "the right stick aims it")
	var shots: int = g.blaster_shots
	await wait(0.5)
	check(g.blaster_shots == shots, "letting go stops")
	await stick(1.0, 1.0, 0.0, true)
	check(g.farm_target() == g._player_tile() + Vector2i(1, 1), "the right stick picks the farm tile")
	await stick(0.0, 0.0, 0.01, true)
	check(g.farm_target() == g._player_tile() + Vector2i(g.player.facing()), "otherwise it's the one ahead")

	# --- the datapad
	await tap(JOY_BUTTON_BACK)
	check(g.datapad.pad.page == "Inventory", "Select opens the datapad")
	check(g.gamepad.active and g.datapad.pad.control_scheme == "Pad", "Virtual Tab keeps controller hints")
	for down in [true, false]:
		var arrow := InputEventKey.new()
		arrow.keycode = KEY_RIGHT
		arrow.physical_keycode = KEY_RIGHT
		arrow.pressed = down
		Input.parse_input_event(arrow)
		await wait(0.06)
	check(not g.gamepad.active and g.datapad.pad.control_scheme == "Keys", "Keyboard takes over in place")
	check(g.datapad.pad._focus_id == "filter/Tools", "Right moves to the adjacent filter")
	await tap(JOY_BUTTON_DPAD_LEFT)
	check(g.gamepad.active and g.datapad.pad.control_scheme == "Pad", "Controller takes over again")
	check(g.datapad.pad._focus_id == "filter/All", "D-pad returns to All")
	await tap(JOY_BUTTON_DPAD_DOWN, 2)
	check(g.datapad.pad._focus_id != "", "D-pad moves the focus")
	await shot("inventory")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.datapad.pad.page == "Crafting", "RB turns to the next tab")
	await tap(JOY_BUTTON_LEFT_SHOULDER, 2)
	check(g.datapad.pad.page == "System", "LB goes back round")
	g.datapad.pad.show_page("Controls")
	await wait(0.1)
	check(g.datapad.pad.control_scheme == "Pad", "Controls shows the controller's")
	await shot("controls")
	await stick(0.6, 0.3, 0.3, true)
	check(g.gamepad.pointer != g.gamepad.NOWHERE, "the right stick brings a pointer")
	g.datapad.pad.show_page("Inventory")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check(g.gamepad.pointer == g.gamepad.NOWHERE, "the D-pad puts it away")
	# move the blaster to the last slot of the row
	var from: int = g.slots.find("blaster")
	var to: int = g.slots.find("", from + 1)
	g.datapad.pad._focus_id = "bagslot/%d" % from
	await tap(JOY_BUTTON_A)
	g.datapad.pad._focus_id = "bagslot/%d" % to
	await tap(JOY_BUTTON_A)
	check(g.slots[to] == "blaster", "A picks an item up and puts it down")
	await tap(JOY_BUTTON_B)
	check(g.datapad.pad.page == "HUD", "B closes it")
	await tap(JOY_BUTTON_B)
	check(g.datapad.pad.page == "HUD", "B in the world opens nothing")
	await tap(JOY_BUTTON_START)
	check(g.datapad.pad.page == "Pause", "Start opens the station menu")
	await tap(JOY_BUTTON_START)
	check(g.datapad.pad.page == "HUD", "and closes it")
	await tap(JOY_BUTTON_Y)
	check(g.datapad.pad.page == "Emotes", "Y opens emotes")
	await tap(JOY_BUTTON_Y)

	# --- talking
	var got := [-1]
	g._say_choice("", ["Which?"], ["One", "Two", "Three"], func(i): got[0] = i)
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await stick(0.0, 1.0, 0.1)
	await shot("choice")
	await tap(JOY_BUTTON_A)
	check(got[0] == 2, "stick and D-pad pick an answer (%d)" % got[0])
	await settle_talk()
	g.fishing.main = g

	# --- the screens drawn for the mouse
	g.sfx("click")
	g._give("sapphire", 1)
	for one in [["repair", g.repair_view, func(): g.repair_view.open_at("ponds")],
			["mail", g.mail_view, func(): g.mail_view.start()],
			["board", g.board_view, func(): g.board_view.start("town")],
			["refit", g.ship_upgrades, func(): g.ship_upgrades.open_at("bay")],
			["store", g.ship_store, func(): g.ship_store.open_store(g.ShipData.STORES["ooma"], func(): g.ship_store.close())]]:
		one[2].call()
		await wait(0.3)
		if not one[1].open:
			print("     (%s has nothing to show in a new game)" % one[0])
			await settle_talk()
			continue
		check(on_target(), one[0] + ": the pointer starts on something")
		var spot: Vector2 = g.gamepad.pointer
		for d in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]:
			await tap(d)
			if g.gamepad.pointer != spot:
				break
		check(g.gamepad.pointer != spot or g.gamepad._targets(one[1]).size() == 1, one[0] + ": the D-pad moves it")
		await shot(one[0])
		await tap(JOY_BUTTON_B, 2)
		await wait(0.2)
		check(not one[1].open, one[0] + ": B leaves")
		if one[1].open:
			one[1].close()
		await settle_talk()

	# --- a fight
	g._debug_boarding()
	await wait(1.0)
	await settle_talk()
	check(on_target(), "fight: the pointer starts on something")
	var paused: bool = g.battle.paused
	await tap(JOY_BUTTON_Y)
	check(g.battle.paused != paused, "fight: Y pauses")
	if not g.battle.paused:
		await tap(JOY_BUTTON_Y)
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.battle.selected >= 0, "fight: RB picks a gun")
	await shot("fight")
	var gun: int = maxi(0, g.battle.selected)
	await tap(JOY_BUTTON_A)
	check(str(g.battle.weapons[gun].get("target", "")) != "", "fight: A aims it at their ship")
	await tap(JOY_BUTTON_START)
	check(g.datapad.pad.page == "Pause", "fight: Start opens the menu")
	await tap(JOY_BUTTON_B)
	g.battle.close()
	await wait(0.2)

	# --- the arcade (it finds its buttons as it draws them, so the frames are drawn here)
	RenderingServer.render_loop_enabled = true
	g.community_game.start("table")
	await wait(0.3)
	check(on_target(), "three in a row: the pointer starts on a square")
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	await wait(0.3)
	check(g.community_game.game.cells.any(func(c): return c != 0), "three in a row: A plays a square")
	await shot("table")
	await tap(JOY_BUTTON_B)
	await wait(0.2)
	if g.community_game.open:
		g.community_game.hide_game()
	g.community_game.start("rocks")
	await wait(0.4)
	var turn: float = g.community_game.game.ship_angle
	await stick(1.0, 0.0, 0.3)
	check(g.community_game.game.ship_angle > turn, "Belt Runner: the stick turns")
	button(JOY_BUTTON_A, true)
	await wait(0.2)
	check(not g.community_game.game.shots.is_empty(), "Belt Runner: A fires")
	button(JOY_BUTTON_A, false)
	g.community_game.hide_game()
	g.community_game.start("cards")
	await wait(1.0)
	await tap(JOY_BUTTON_A, 2)
	await wait(2.5)
	await shot("cards_start")
	await tap(JOY_BUTTON_A)
	await wait(1.5)
	check(on_target(), "Glimmerjack: the pointer is on something")
	await shot("cards")
	for d in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
		if g.community_game.hover == "deck_go":
			break
		await tap(d)
	check(g.community_game.hover == "deck_go", "Glimmerjack: the D-pad reaches New Game (%s)" % g.community_game.hover)
	await tap(JOY_BUTTON_A)
	await wait(3.0)
	check(g.community_game.game.phase != "decks", "Glimmerjack: A starts a run")
	await shot("cards_play")
	g.community_game.hide_game()
	await wait(0.2)

	# --- the hotel builder and the museum, where they stand
	g._go_to("hotel", g.MapData.AREAS["hotel"].get("spawn", Vector2i(20, 20)))
	await wait(0.5)
	await settle_talk()
	g.hotel_builder.start()
	await wait(0.5)
	if g.hotel_builder.open:
		var piece = g.hotel_builder.piece
		await tap(JOY_BUTTON_RIGHT_SHOULDER)
		check(g.hotel_builder.piece != piece, "hotel: RB picks the next piece")
		var cam: Vector2 = g.hotel_builder.cam.position
		await stick(-1.0, -1.0, 0.4)
		await stick(1.0, 1.0, 0.2)
		check(g.hotel_builder.cam.position != cam, "hotel: the left stick looks around")
		await shot("hotel")
		await stick(-0.2, 1.0, 0.6, true)
		var spot: Vector2 = g.hotel_builder.cam.get_viewport_transform().affine_inverse() * g.gamepad.pointer
		check(g.hotel_builder._hover == Vector2i((spot / 16.0).floor()), "hotel: the tile under the pointer is picked")
		await tap(JOY_BUTTON_B)
		check(not g.hotel_builder.open, "hotel: B leaves")
	else:
		print("     (the hotel can't be built yet)")
	g._go_to("museum", g.MapData.AREAS["museum"].get("spawn", Vector2i(12, 12)))
	await wait(0.5)
	await settle_talk()
	g.museum_view.start()
	await wait(0.6)
	if g.museum_view.open:
		check(on_target(), "museum: the pointer starts on something")
		await shot("museum")
		await tap(JOY_BUTTON_B)
		check(not g.museum_view.open, "museum: B leaves")

	# --- the window or the pad going away mid-press
	await settle_talk()
	button(JOY_BUTTON_X, true)
	await wait(0.1)
	check(Input.is_action_pressed("use"), "X is held")
	g.gamepad.let_go()
	await wait(0.1)
	check(not Input.is_action_pressed("use"), "losing the window lets it go")
	button(JOY_BUTTON_X, false)

	# --- back to the mouse
	var move := InputEventMouseMotion.new()
	move.position = Vector2(300, 200)
	move.relative = Vector2(9, 4)
	Input.parse_input_event(move)
	await wait(0.1)
	check(not g.gamepad.active and g.datapad.pad.control_scheme == "Keys", "moving the mouse takes over again")
	print("%d failures" % failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.queue_free()
	await wait(0.3)
	quit(1 if failures else 0)

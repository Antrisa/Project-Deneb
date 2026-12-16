extends "res://tests/coop/session.gd"

# Both players cross the same bridge. The other player stays on the dirt
# beyond the opposite end, hearing the boards on the correct stereo side.
func run():
	await connect_both()
	var index := AudioServer.get_bus_index("Footsteps")
	var recorder := AudioEffectCapture.new()
	recorder.buffer_length = 3.0
	AudioServer.add_bus_effect(index, recorder)
	var other = world.players[other_id]
	# Trade places on the bridge, across the tiled aisle in storage and
	# in Iron Bay where both people hear the room around the same step.
	var locations := [
		["springfarm", 28, [49, 55], [47, 57]],
		["agri", 28, [15, 20], [12, 24]],
		["mine", 13, [27, 33], [25, 35]],  # clear lane above the iron vein
	]
	for turn in locations.size() * 2:
		var leg: Array = locations[floori(turn / 2.0)]
		var area: String = leg[0]
		var row: int = leg[1]
		var starts: Array = leg[2]
		var listeners: Array = leg[3]
		var local := host == (turn % 2 == 0)
		var tag := str(turn)
		var side := 0 if host else 1
		var tile_x: int = starts[side] if local else listeners[side]
		var other_x: int = listeners[1 - side] if local else starts[1 - side]
		world._go_to(area, Vector2i(tile_x, row), false)
		world.player.frozen = false
		var expected: Vector2 = world._feet(Vector2i(other_x, row))
		await until(func(): return other.area == area and other.pos.distance_to(expected) < 1, "position " + tag)
		world._place_others(.2)
		await create_timer(.35).timeout
		world.last_take.clear()
		recorder.clear_buffer()
		var from: Vector2 = world.player.position if local else other.pos
		await barrier("start" + tag)
		var action := "move_right" if host else "move_left"
		if local:
			Input.action_press(action)
			for i in (48 if area == "agri" else 36):
				world.player._move_player(.02)
				await create_timer(.02).timeout
			Input.action_release(action)
			world.player._move_player(.02)
		else:
			for i in (104 if area == "agri" else 78):
				world._place_others(.016)
				await create_timer(.016).timeout
		await barrier("crossed" + tag)
		var reached: Vector2 = world.player.position if local else other.pos
		check(from.distance_to(reached) > 44., "walked at least 44 pixels " + tag)
		var heard := recorder.get_buffer(recorder.get_frames_available())
		var power := Vector2.ZERO
		for f in heard:
			power += f * f
		check(power.x > 0.001 and power.y > 0.001, "heard both channels " + tag)
		if local:
			check(absf(power.x - power.y) < power.x * .03, "local footsteps stay centered " + tag)
		else:
			check(power.x > power.y * 1.1 if not host else power.y > power.x * 1.1, "stereo follows the walker")
		var contact := "sole_grit" if area == "mine" else "sole_board"
		check(world.last_take.has(contact) and world.last_take.has("step_base"), "contact and brush " + tag)
		if area == "mine":
			var room := AudioServer.get_bus_index("Cave steps")
			check(room > index and AudioServer.get_bus_send(room) == &"Footsteps", "room follows step volume")
			check(room > 0 and AudioServer.get_bus_effect_count(room) == 1 and
					AudioServer.get_bus_effect(room, 0) is AudioEffectReverb, "one reflection for both walkers")
		elif area == "springfarm":
			check(not world.last_take.has("sole_earth"), "listener's dirt did not replace boards " + tag)
		else:
			check(world.last_take.has("sole_tile"), "crossed the tiled aisle " + tag)
		check(not world._sound_sent.has("step_base"), "no step packets " + tag)
		await barrier("measured" + tag)
	world.last_take.clear()
	world.partner_sound(other, "step_base", 1.0, 0.0)
	check(not world.last_take.has("step_base"), "the action channel cannot duplicate a contact")
	world.player.position = other.pos + Vector2(23 * world.TILE, 0)
	check(world._partner_gain(other) == -INF, "no long distance footsteps")
	AudioServer.remove_bus_effect(index, AudioServer.get_bus_effect_count(index) - 1)
	await barrier("floor")
	world._go_to("springfarm", Vector2i(57, 28), false)
	await until(func(): return other.area == "springfarm", "both back on the farm")
	var tile := Vector2i(60, 28)
	var feet: Vector2 = world._feet(tile)
	var floor_key := "springfarm:60:28:floor"
	var rug_key := "springfarm:60:28:rug"
	if host:
		world.place_piece("deck_plating", tile)
	await until(func(): return world.placed_nodes.has(floor_key), "flooring", 6)
	check(world.footsteps.underfoot(world, feet) == "deck", "new plating over the path")
	await barrier("mat")
	if not host:
		world.place_piece("rug", tile)
	await until(func(): return world.placed_nodes.has(rug_key), "rug", 6)
	check(world.footsteps.underfoot(world, feet) == "cloth", "rug over the plating")
	await barrier("roll")
	if not host:
		world._pick_up(rug_key)
	await until(func(): return not world.placed_nodes.has(rug_key), "rug removed", 6)
	check(world.footsteps.underfoot(world, feet) == "deck", "flooring exposed")
	await barrier("lift")
	if host:
		world._pick_up(floor_key)
	await until(func(): return not world.placed_nodes.has(floor_key), "floor removed", 6)
	check(world.footsteps.underfoot(world, feet) == "earth", "plain path exposed")
	await finish()

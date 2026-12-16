extends "res://tests/coop/worksites.gd"
## The two real clients hear different banks, scores and stereo positions.
## Listen only to the game's ambience bus. No operating-system recording.
const SMELTER := Vector2i(100, 95)
var capture := AudioEffectCapture.new()


func mix_for(seconds: float):
	for i in ceili(seconds * 60):
		world.music_director.update(1.0 / 60.0)


func listen() -> Vector2:
	await create_timer(.27).timeout
	capture.clear_buffer()
	await create_timer(.45).timeout
	var power := Vector2.ZERO
	var n := capture.get_frames_available()
	if n > 0:
		for frame in capture.get_buffer(n):
			power += frame * frame
	check(n > 4000 and power.x > .001 and power.y > .001, "two channels recorded")
	return power


func run():
	await connect_both()
	world.music_on = true
	var index := AudioServer.get_bus_index("Ambience")
	AudioServer.add_bus_effect(index, capture)
	var director = world.music_director
	var field = director.environment
	for turn in 2:
		var tag := str(turn)
		var farm := host == (turn == 1)
		var peer = world.players[other_id]
		if farm:
			world._go_to("springfarm", Vector2i(48, 28), false)
		else:
			world._go_to("main", Vector2i(109, 95), false)
		var there := "main" if farm else "springfarm"
		await until(func(): return peer.area == there, "separate areas " + tag)
		mix_for(2.3)
		var song := "wellspring" if farm else "station"
		check(director._place == song, "local score " + song)
		check(director._amb_name == ("ambience/evening" if farm else "ambience/habitat"), "local bed")
		check(field.voice_for("brook" if farm else "jets") != null, "near water")
		check(field.voice_for("jets" if farm else "brook") == null, "no partner water")
		var power := await listen()
		check(power.y > power.x * 1.15, "water on the right " + tag)
		world.player.position = world._feet(Vector2i(56, 28) if farm else Vector2i(121, 95))
		mix_for(1.4)
		power = await listen()
		check(power.x > power.y * 1.15, "water on the left " + tag)
		await barrier("crossed" + tag)
	# One player places, the other fires it up. They hear opposite sides
	# of the same lit machine, and both hear the crackle die out on completion.
	world._go_to("main", SMELTER + Vector2i.DOWN, false)
	await barrier("shop")
	if host:
		install("arc_smelter", SMELTER)
	await until(func(): return world._placed_at(SMELTER) != "", "smelter installed", 6.)
	var id = world._placed_at(SMELTER)
	mix_for(2.)
	check(field.voice_for("hearth") == null, "a cold smelter is quiet")
	await barrier("installed")
	if not host:
		world._give("carbon", 1)
		world._give("iron_bar", 2)
		world.selected = world.slots.find("iron_bar")
		world._use_placed(world.placed_nodes[id].thing)
	await until(func(): return world.machines.has(id), "guest starts smelting", 6.)
	world.player.position = world._feet(SMELTER + (Vector2i.LEFT if host else Vector2i.RIGHT) * 3)
	mix_for(1.7)
	var fire = field.voice_for("hearth")
	check(fire != null and fire.player.playing, "active smelter crackles")
	var heard := await listen()
	check(heard.y > heard.x * 1.15 if host else heard.x > heard.y * 1.15, "the same machine is on opposite sides")
	await barrier("heard")
	if host:
		world.minutes += 121
	await until(func(): return world.clock_now() >= world.machines[id].ready, "finished", 6.)
	mix_for(2.)
	check(field.voice_for("hearth") == null, "finished smelter stops")
	AudioServer.remove_bus_effect(index, AudioServer.get_bus_effect_count(index) - 1)
	await passages()
	await fishing()
	await finish()


func passages():
	var other = world.players[other_id]
	for first in [true, false]:
		var tag := str(first)
		world._go_to("main", Vector2i(142, 83), false)
		await until(func(): return other.area == "main" and world.player.position == other.pos, "meeting at Bram's")
		var entry = world.things.filter(func(t): return t.kind == "portal" and t.area == "main" and t.entry[3] == "bram")[0]
		world.last_take.clear()
		world._sound_sent.clear()
		await barrier("pressure" + tag)
		if host == first:
			await world._enter_portal(entry)
			check(world.current_area == "bram", "through the pressure door")
			check(world._sound_sent.has("pressure_door"), "a passage sent to the partner")
		else:
			await until(func(): return other.area == "bram", "watched the pressure door")
			check(not world._sound_sent.has("pressure_door"), "no rebroadcast")
		check(world.last_take.has("pressure_door"), "both heard the pressure door")
		check(not world.last_take.has("cottage_latch"), "no timber in the dome")
		await barrier("through" + tag)
	world._go_to("tidelight", Vector2i(9, 2), false)
	await barrier("trail")
	world.last_take.clear()
	world._sound_sent.clear()
	world._go_to("springfarm", Vector2i(39, 68))
	check(not world._sound_sent.has("door_slide") and not world.last_take.has("pressure_door"), "no hatch on an outdoor trail")
	check(not world.last_take.has("cottage_latch"), "no cottage on a trail")
	world._go_to("el_farmhouse", Vector2i(9, 11))
	check(world.last_take.has("cottage_latch"), "the farmhouse latch")
	var open = world.last_take.get("cottage_latch")
	world._go_to("springfarm", Vector2i(26, 23))
	check(world.last_take.get("cottage_latch") != open, "different latch on return")
	world.last_take.clear()
	world.arrive_sound = "ladder"
	world._go_to("mine", Vector2i(27, 10))
	check(world.last_take.has("ladder") and not world.last_take.has("pressure_door"), "explicit ladder")
	check(world.arrive_sound == "", "cue consumed")


func fishing():
	# The same dock, but only one fishing. Personal ambient events should
	# never mask that player's bite signal or suppress their partner's mix.
	var field = world.music_director.environment
	var spot := Vector2i(48, 20)
	world._go_to("springfarm", spot, false)
	world.player.face(world._feet(spot + Vector2i.RIGHT * 4))
	world.energy = 50
	mix_for(2.)
	world.waterside.update(world, .2)
	for turn in 2:
		var angler := host == (turn == 1)
		var tag := str(turn)
		field.cues.stop()
		field.cues._wait = .1
		await barrier("dock" + tag)
		if angler:
			world.fishing.cast()
			check(world.fishing.active(), "cast from the fishing dock")
		mix_for(.4)
		check(field.cues.playing != angler, "only the angler suppresses incidental sounds")
		check(field.voice_for("brook").player.playing, "the stream still flows")
		if not angler:
			field.cues._cue(world, "ripple", field._sources)
			check(world.waterside._items.any(func(v): return v.kind == "ring"), "synchronised ripple")
			check(not world._sound_sent.has("ripple"), "a splash is local")
		await barrier("cast" + tag)
		world.fishing.stop()
	world._go_to("el_farmhouse", Vector2i(9, 11), false)
	mix_for(1.6)
	world.waterside.update(world, .2)
	check(not field.cues.playing and field.voice_for("brook") == null and field.voice_for("cascade") == null,
			"stream and falls fade out indoors")
	check(world.waterside._items.all(func(v): return v.kind == "ember"), "no surface spray indoors")
	check(field.voice_for("hearth") == null, "no distant stove by the entrance")
	await barrier("farmhouse")
	world.player.position = world._feet(Vector2i(3 if host else 15, 5))
	mix_for(1.6)
	var heat = field.voice_for("hearth")
	check(heat != null and heat.player.playing, "cottage fire nearby")
	if heat != null:
		check(heat.panner.pan < 0. if host else heat.panner.pan > 0., "firebox or kettle on this player's side")

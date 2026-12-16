extends "res://tests/holiday_test.gd"
## Two festivals where the arrival score continues during free movement.
## Check the actual scene, entry, controls and exit alongside holiday_test.

func mix(seconds: float) -> void:
	for i in ceili(seconds * 30.):
		world.music_director.update(1. / 30.)


func play_day(number: int) -> void:
	world.day = number
	world.fest_state = ""
	var f: Dictionary = world._fest()
	current = f.name
	world.minutes = f.opens
	world._go_to("eng", Vector2i(70, 41), false)
	mix(2.)
	var arrival = world.cutscene.scene_def(f.arrive).player
	world._go_to(f.area, Vector2i(arrival[0], arrival[1]), false)
	world._snap_residents()
	world._festival_start()
	mix(1.)
	var director = world.music_director
	var track = world.music
	check(world.cutscene.running and director._song == f.music and track.playing, "arrival music")
	await read()
	mix(2.)
	check(world.fest_state == "on" and director._place == "fest:" + str(f.music), "festival active")
	check(track == world.music and director._song == f.music and track.playing, "continuous music after greeting")
	check(director._amb_name == "amb_festival" and director.amb.playing, "crowd joins")
	check(director.environment.cues._room == "", "no everyday chatter or wildlife competing")
	check(director.environment.voice_for("jets" if number == 20 else "brook") != null, "nearby water remains")
	if number == 20:
		world._festival_main()
		mix(.4)
		check(world.cutscene.running and world.music == track and track.playing, "bell without restarting song")
		await read()
	else:
		world._festival_leave_ask(Callable(world, "_snap_residents"))
		await read()
	mix(2.)
	check(world.fest_state == "over", "festival finished")
	check(director._amb_name == ("ambience/habitat" if number == 20 else "ambience/evening"), "local ambience returns")
	check(not director._place.begins_with("fest:") and director._song != f.music, "release festival theme")
	for voice in director._beds.channels:
		check(voice.key != "amb_festival", "crowd released")


func run() -> void:
	Engine.time_scale = 6
	await start()
	world.title._theme.stop()
	if world.title._pack:
		world.title._pack.music.stop()
	world.music_on = true
	world.music.stream_paused = false
	await play_day(20)
	await play_day(42)
	print("Holiday audio: ", checks, " checks, ", failures.size(), " failures")
	world.queue_free()
	await create_timer(.45, true, false, true).timeout
	quit(0 if failures.is_empty() else 1)

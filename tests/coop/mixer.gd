extends "res://tests/coop/session.gd"

# Exercise the real datapad and both mixers. The recording is the engine's
# own mix in a headless game with a dummy output, never the system output.
var capture := AudioEffectCapture.new()


func measure() -> float:
	capture.clear_buffer()
	await create_timer(.62).timeout
	var frames := capture.get_frames_available()
	var peak := 0.0
	if frames > 0:
		for sample in capture.get_buffer(frames):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	return peak


func run():
	await connect_both()
	if is_instance_valid(world.title):
		if world.title._splash != null:
			world.title._splash.finish()
		if world.title._pack != null:
			world.title._pack.music.stop()
			check(world.title._pack.music.bus == &"Music", "menu theme follows Music")
		world.title._theme.stop()
		world.title._volume_changed(.7)
		check(is_equal_approx(world.volumes.master, .7), "title slider is shared with Settings")
	world.music_on = false
	world._go_to("springfarm", Vector2i(48, 28), false)
	var pad = world.datapad.pad
	world.datapad.open_page("Settings")
	for key in ["master", "music", "sounds", "ambience", "steps"]:
		check(pad.volumes.has(key), "slider for " + key)
		pad._activate("vol/%s:10" % key)
		check(is_equal_approx(world.volumes[key], 1.0), "10 segments for " + key)
	pad._activate("vol/steps:down")
	check(is_equal_approx(world.volumes.steps, .9), "down")
	pad._activate("vol/steps:up")
	check(is_equal_approx(world.volumes.steps, 1.0), "up")
	pad.show_page("HUD")
	world.music_director.update(.01)
	world.music_director.update(4.0)
	await create_timer(.65).timeout
	AudioServer.add_bus_effect(0, capture)
	check(await measure() > .00025, "ambient sound reaches master")
	world.set_volume("ambience", 0.0, false)
	await create_timer(.35).timeout
	check(await measure() < .00001, "ambience can be muted")
	world.footfall(world.player.position)
	check(await measure() > .002, "steps still audible")
	world.set_volume("steps", 0.0, false)
	world.footfall(world.player.position)
	check(await measure() < .00001, "step mute")
	world._go_to("mine", Vector2i(27, 14), false)
	await create_timer(.38).timeout
	world.footfall(world.player.position)
	check(await measure() < .00001, "mute also covers cave reflections")
	world.set_volume("steps", .6, false)
	await create_timer(.25).timeout
	world.footfall(world.player.position)
	check(await measure() > .002, "gravel audible after unmute")
	world._go_to("springfarm", Vector2i(48, 28), false)
	await barrier("local mixes")
	world.set_volume("ambience", .8, false)
	world.set_volume("steps", .6, false)
	world.set_volume("sounds", 0.0 if host else 1.0, false)
	await barrier("different")
	await create_timer(.35).timeout
	world.footfall(world.player.position)
	var peak := await measure()
	check(peak < .00001 if host else peak > .002, "All SFX is personal and covers both submixes")
	world.set_volume("sounds", 0.0, false)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "slider respects the music toggle")
	world.music_on = true
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music bus restored")
	for i in 48:
		world.music_director.update(.1)
	await create_timer(.4).timeout
	check(await measure() > .001, "music separate from All SFX")
	world.set_volume("music", 0.0, false)
	await create_timer(.38).timeout
	check(await measure() < .00001, "mute reaches the entire mix")
	world.volumes.steps = 1.0
	world.volumes.ambience = 1.0
	var buses := AudioServer.bus_count
	world._setup_buses()
	check(is_equal_approx(world.volumes.steps, .6) and is_equal_approx(world.volumes.ambience, .8), "settings reload")
	check(buses == AudioServer.bus_count, "no duplicate buses on reload")
	check(world.dialogue._tick.bus == &"Sounds" and world.dialogue._blip.bus == &"Sounds", "dialogue follows All SFX")
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	await finish()

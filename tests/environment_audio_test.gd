extends SceneTree
const Field = preload("res://scripts/environment_audio.gd")
const Bus = preload("res://scripts/sound_bus.gd")

class Stage:
	var current_area := "main"
	var player := {"position": Vector2.ZERO}
	var community_game := {"open": false}
	var cutscene := {"running": false, "amb_mode": ""}
	var story_flags := {}
	var machines := {}
	var placed_nodes := {}
	var minutes := 800.
	var sounds := []

	func clock_now():
		return minutes

	func _play_sound(key, _pitch, _db, _bus):
		sounds.append(key)

var world := Stage.new()
var field := Field.new()
var failed := 0
var count := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	count += 1
	if not ok:
		push_error(message)
		failed += 1


func tick(time: float, fps := 60, place := "station", bed := ""):
	for i in roundi(time * fps):
		field.update(world, 1.0 / fps, place, bed, 0.0)


func visit(area: String, x: float, y: float, key: String):
	world.current_area = area
	world.player.position = Vector2(x, y) * 16
	tick(1.6)
	var v := field.voice_for(key)
	check(v != null and v.player.playing and v.level > .02, key + " in " + area)
	if v != null:
		check(v.player.stream.loop, key + " seamless")
		var index := AudioServer.get_bus_index(v.player.bus)
		check(AudioServer.get_bus_send(index) == &"Ambience", "ambient send " + area)


func quiet(message: String):
	var n := 0
	for v in field._voices:
		if v.player.playing:
			n += 1
	check(n == 0, message)


func run():
	Bus.ensure(&"Sounds")
	Bus.ensure(&"Ambience", &"Sounds")
	root.add_child(field)
	field._random.seed = 4931
	visit("main", 109, 95, "jets")
	var v := field.voice_for("jets")
	check(v.panner.pan > .25, "listen to the right")
	var distant := v.level
	visit("main", 115, 99, "jets")
	check(v.level > distant, "closer is louder")
	visit("main", 121, 95, "jets")
	check(v.panner.pan < -.25, "listen to the left")
	world.player.position = Vector2(88, 98) * 16
	tick(.4)
	check(v.player.playing and v.level < distant * .3, "walk beyond the square")
	tick(1.2)
	quiet("outside the fountain radius")
	visit("top", 24, 22, "scanner")
	visit("east", 89, 64, "blowers")
	visit("eng", 70, 42, "core")
	visit("hotel", 56, 22, "jets")
	visit("hotel", 94, 14, "hearth")
	visit("tidelight", 75, 31, "hearth")
	visit("tidelight", 32, 13, "cascade")
	visit("springfarm", 46, 20, "cascade")
	visit("timber", 53, 24, "cascade")
	visit("nightfall3", 43, 33, "cascade")
	visit("upperlake", 36, 61, "cascade")
	visit("upperlake", 13, 38, "shallows")
	visit("springfarm", 49, 46, "brook")
	visit("tidelight", 50, 60, "brook")
	visit("nightfall3", 40, 37, "brook")
	visit("timber", 40, 30, "brook")
	visit("east", 159, 62, "shallows")
	visit("agri", 76, 71, "shallows")
	visit("agri", 76, 60, "springs")
	visit("bathhouse", 39, 23, "springs")
	visit("lake", 16, 29, "shallows")
	visit("cav_45", 30, 24, "shallows")
	visit("cav_6_steam", 15, 20, "springs")
	world.current_area = "cav_6_lush"
	tick(2)
	quiet("a chasm in a lush cavern is dry")
	world.current_area = "main"
	world.machines = {
		"fire": {"area": "main", "pos": Vector2(15, 20)*16, "ready": 850},
		"pair": {"area": "main", "pos": Vector2(16, 20)*16, "ready": 850},
		"synth": {"area": "main", "pos": Vector2(15, 20)*16, "ready": 880, "kind": "synth"},
		"main:d7": {"area": "main", "pos": Vector2(15, 20)*16, "ready": 875},
	}
	visit("main", 15, 20, "hearth")
	var level := field.voice_for("hearth").level
	world.machines.erase("pair")
	tick(1.5)
	check(absf(level - field.voice_for("hearth").level) < .0001, "no stacking")
	world.minutes = 850.0
	tick(1.6)
	quiet("finished machines, hidden floor and synthesizer stay silent")
	world.placed_nodes["main:d7"] = true
	visit("main", 15, 20, "hearth")
	world.machines.clear()
	var onset := 0.
	for fps in [30, 60, 120]:
		world.current_area = "el_farmhouse"
		tick(1.6, fps)
		quiet("indoor cutoff")
		world.current_area = "main"
		world.player.position = Vector2(116, 99) * 16
		tick(.2, fps)
		var attack := field.voice_for("jets").level
		if onset != 0.:
			check(absf(onset - attack) < .00001, "same onset at " + str(fps))
		onset = attack
	for place in ["", "space", "battle", "creator"]:
		tick(1.4, 60, place)
		quiet("silent " + place)
		tick(.5)
	world.community_game.open = true
	tick(1.4)
	quiet("cabinet")
	world.community_game.open = false
	tick(.5)
	tick(1.6, 60, "station", "amb_reliquary")
	quiet("relics")
	world.cutscene.running = true
	world.cutscene.amb_mode = "none"
	tick(1.6)
	quiet("honour scene overrides")
	world.cutscene.running = false
	world.current_area = "nightfall"
	world.sounds.clear()
	tick(13)
	check(world.sounds.size() == 1, "an unlit forest call")
	world.story_flags.ward_lamps = true
	tick(40)
	check(world.sounds.size() == 1, "ward lamps silence calls")
	# A rapid chain of scene changes never allocates more buses than
	# there are voices. A new game in the same process reuses those buses.
	for i in 7:
		for key in field.SITES:
			world.current_area = key
			world.player.position = field.SITES[key][0][1] * 16
			tick(.1)
	check(field._voices.size() <= Field.VOICE_LIMIT, "bounded during a fast tour")
	var buses := AudioServer.bus_count
	field.queue_free()
	await process_frame
	field = Field.new()
	root.add_child(field)
	visit("main", 115, 99, "jets")
	check(AudioServer.bus_count == buses, "reuse buses on reload")
	field.queue_free()
	await create_timer(.5).timeout
	print("Environment audio: %d checks, %d failed" % [count, failed])
	quit(1 if failed else 0)

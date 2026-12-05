extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const People = preload("res://scripts/npc_data.gd")
const Datapad = preload("res://scripts/datapad_bridge.gd")
const Projector = preload("res://sara/sara_hologram.tscn")

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)

func run() -> void:
	check(People.PEOPLE.size() == 35 and Datapad.RESIDENTS.size() == 35, "35 names in the NPC directory and datapad")
	check(MapData.SCHEDULES.size() == 34, "34 walking schedules")
	for who in People.PEOPLE:
		check(Datapad.RESIDENTS.has(who), str(who) + " listed on the datapad")
		check(who == "Sara" or MapData.SCHEDULES.has(who), str(who) + " has the expected actor type")
	check(not MapData.SCHEDULES.has("Sara"), "Sara is handled by the projector")
	var pad_count := 0
	for entry in MapData.PEOPLE:
		if entry[0] == "Sara":
			pad_count += 1
	check(pad_count > 0, "station map places Sara at projection pads")
	var holo = Projector.instantiate()
	holo.automatic_idle = false
	root.add_child(holo)
	holo.set_process(false)
	check(holo.animation_names().size() == 33, "33 projector clips")
	check(holo.projector.texture != null, "the projector dais is loaded")
	var prop_count := 0
	for name in holo.animation_names():
		var spec: Dictionary = holo.clips[name]
		check(holo.play(name), str(name) + " can play")
		check(holo.body.texture != null and holo.objects.texture != null, str(name) + " loads both sheets")
		if holo.body.texture == null or holo.objects.texture == null:
			continue
		check(holo.body.texture.resource_path == "res://sara/" + spec["body"], str(name) + " uses the correct body")
		check(holo.objects.texture.resource_path == "res://sara/" + spec["objects"], str(name) + " uses the correct object")
		check(holo.body.texture.get_size() == Vector2(80*24, 96), str(name) + " body sheet dimensions")
		check(holo.objects.texture.get_size() == Vector2(128*24, 96), str(name) + " object sheet dimensions")
		var dt := 1.000001 / float(spec["fps"])
		var has_prop: bool = spec["prop"] != null
		if has_prop:
			prop_count += 1
		for key in 24:
			if key > 0:
				holo._process(dt)
			check(holo.body.frame == key and holo.objects.frame == key, str(name) + " body and object frame " + str(key))
			check(holo.object_active == (has_prop and key >= 4 and key < 20), str(name) + " projected object timing")
		holo._process(dt)
		if spec["loop"]:
			check(holo.current_clip == name and holo.body.frame == 0, str(name) + " loops")
		elif name == "dissolve":
			check(holo.current_clip.is_empty() and holo.body.frame == 23, "dissolve finishes hidden")
		else:
			check(holo.current_clip == "idle" and holo.body.frame == 0, str(name) + " returns to idle")
	check(prop_count == 8, "eight projected props")
	holo.free()
	for issue in failures:
		printerr(issue)
	print("%d roster and hologram checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

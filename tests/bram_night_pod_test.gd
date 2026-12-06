extends SceneTree

const PAD := Rect2(108.0 * 16.0, 49.0 * 16.0, 4.0 * 16.0, 3.0 * 16.0)
const OPEN := "res://art/lunar/bram_cargo_pod_open.png"
const HATCH := "res://art/lunar/bram_cargo_pod_hatch.png"
const CLOSED := "res://art/lunar/bram_cargo_pod_closed.png"

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)

func play_scene(s, id: String, choice: int) -> void:
	s.events_seen.erase(id)
	s._go_to("eng", Vector2i(104,46), false)
	s._event_area = "eng"
	s.cutscene.play(id)
	var opening := false
	var chose := false
	var departed := false
	var rose := false
	var fading_shadow := false
	var owen_waited := false
	var hatch_frames := {}
	var opening_feet_y := 0.0
	for i in 8000:
		if not s.cutscene.running: break
		var pod: Sprite2D = s.cutscene._world_sprites.get("night_pod")
		var shadow: Sprite2D = s.cutscene._world_sprites.get("pod_shadow")
		if pod != null:
			var path := pod.texture.resource_path
			if path == HATCH:
				hatch_frames[pod.frame] = true
			if path == CLOSED and pod.position.y < opening_feet_y - 8:
				rose = true
				check(not PAD.has_point(s.cutscene._actors.Bram.global_position), "Bram stands behind the line before liftoff.")
				if shadow != null:
					check(shadow.position.is_equal_approx(Vector2(109.25,50.375)*16), "The shadow stays on the deck as the pod lifts.")
					fading_shadow = fading_shadow or shadow.modulate.a < 0.85
			if id == "owen_4":
				check(path == OPEN, "Owen hears the log with the pod open throughout.")
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			if line.begins_with("The cargo bay, late.") and not opening:
				opening = true
				check(pod != null and shadow != null, "Both cargo-bay scenes open with the grounded pod.")
				if pod != null:
					opening_feet_y = pod.position.y
					var art := Rect2(1,18,46,28)
					check(pod.texture.resource_path == OPEN and PAD.encloses(pod.global_transform * art), "The open pod fits inside the marked pad.")
					var screen := pod.get_global_transform_with_canvas() * art
					check(s.get_viewport_rect().encloses(screen), "The pod fits inside the opening camera.")
					if s.dialogue._pad != null:
						var box: Rect2 = s.dialogue._pad.talk_canvas_rect(s.dialogue._top)
						check(not box.intersects(screen), "The opening dialogue leaves the cargo pod visible in " + id)
			if line.begins_with("With a cough and a roar"):
				departed = true
				check(pod == null and shadow == null, "The bay is clear by the departure line.")
			if line.begins_with("Bram thumps the hatch") and pod != null and s.dialogue._pad != null:
				var hull := pod.get_global_transform_with_canvas() * Rect2(1,18,46,28)
				check(not hull.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top)), "The closing hatch remains visible behind the dialogue.")
			if "I will wait to close the hatch" in line:
				owen_waited = true
				check(pod != null and pod.texture.resource_path == OPEN, "Bram keeps the hatch open for Owen.")
			if s.dialogue._choosing():
				s.dialogue._option_at = choice
				chose = true
			s.dialogue.advance()
		await process_frame
	check(opening and chose and not s.cutscene.running and s.events_seen.has(id), "Scene completed " + id + " choice " + str(choice))
	if id == "bram_2":
		check(hatch_frames.size() == 5, "All five hatch poses play during departure.")
		check(departed and rose and fading_shadow and s._flag("bram_night_pod"), "Bram's pod takes off and its story flag persists.")
	else:
		check(owen_waited and s._flag("owen_kestrel_log") and s.mail_due.has("owen_recorder"), "Owen's recorder story and letter are preserved.")
	check(s.cutscene._world_sprites.is_empty(), "The pod is removed after " + id)
	check(s.player._cam.offset == Vector2.ZERO, "The normal camera is restored after " + id)
	check(s.shipping == {"nebula_grape": 3}, "Story props never empty or credit the shipping crate.")

func run() -> void:
	var s = preload("res://main.tscn").instantiate()
	s.save_path = "user://test_bram_pod_%d.cfg" % Time.get_ticks_usec()
	root.add_child(s)
	await process_frame
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	s.events_seen.append("station_history")
	s.shipping = {"nebula_grape": 3}
	Engine.time_scale = 2.0
	var painted: Array = s.MapData.AREAS.eng.outlines
	check(painted.count([108,49,4,3]) == 1, "Engineering has one cargo pad outline.")
	check(s.area_nodes.eng.get_node_or_null("FloorMarkings") != null, "The base floor renders the yellow marking.")
	for y in range(49,52):
		for x in range(108,112):
			check(not s._solid_in("eng", Vector2i(x,y)), "The pad is open to walking.")
	for choice in 2:
		await play_scene(s, "bram_2", choice)
	for choice in 3:
		await play_scene(s, "owen_4", choice)
	s._save_game()
	var restored = preload("res://main.tscn").instantiate()
	restored.save_path = s.save_path
	s.queue_free()
	await process_frame
	root.add_child(restored)
	await process_frame
	check(restored._flag("bram_night_pod") and restored._flag("owen_kestrel_log"), "Both story flags survive a reload.")
	check(restored.shipping == {"nebula_grape": 3} and restored.cutscene._world_sprites.is_empty(), "Reloading preserves shipments and leaves the pad clear.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(restored.save_path))
	restored.queue_free()
	for i in 15: await process_frame
	print("BRAM NIGHT POD QA: ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)

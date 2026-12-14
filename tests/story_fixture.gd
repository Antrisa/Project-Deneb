extends SceneTree
# Shared fixtures for playing through story scenes with disposable save files.
var g
var failures := 0
var checks := 0
var context := ""


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 8:
			push_error(context + " / " + label)
		failures += 1


func start() -> void:
	g = load("res://main.tscn").instantiate()
	g.save_path = "user://test_story_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.player.set_process(false)
	for menu in [g.title, g.creator]:
		menu.open = false
		menu.visible = false
	g.welcomed = true
	g.creator.first_time = false
	g.events_seen.append_array(["prologue", "welcome", "station_history", "custodians_wake"])
	g.artie_found_day = 1
	g.ana_found_day = 1


func read(answers := []) -> void:
	var start_ms := Time.get_ticks_msec()
	var at := 0
	while g.dialogue.active or g.cutscene.running:
		if Time.get_ticks_msec() - start_ms > 18000:
			push_error(context + " stuck")
			quit(1)
			return
		if g.dialogue.active:
			if g.dialogue._choosing():
				var option: int = answers[at] if at < answers.size() else 0
				check(option < g.dialogue._options.size(), "missing option")
				g.dialogue._option_at = mini(option, g.dialogue._options.size() - 1)
				at += 1
			g.dialogue.advance()
		await process_frame
	check(at >= answers.size(), "choice never shown")


func push_pad(pad, button: int) -> void:
	var press := InputEventJoypadButton.new()
	press.button_index = button
	press.pressed = true
	pad._input(press)


func can_focus(pad, target: String) -> bool:
	pad._focus_id = ""
	var queue := [""]
	var seen := {}
	while not queue.is_empty():
		var base: String = queue.pop_front()
		for button in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]:
			pad._focus_id = base
			push_pad(pad, button)
			var now: String = pad._focus_id
			if now == target:
				return true
			if not seen.has(now):
				seen[now] = true
				queue.append(now)
	return false


func finish() -> void:
	if FileAccess.file_exists(g.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.queue_free()
	await create_timer(0.45, true, false, true).timeout
	quit(1 if failures else 0)

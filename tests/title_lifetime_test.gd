extends SceneTree
# Closing the game or starting a headless run can dispose of the title
# before the studio splash has finished. Exercise that path and a normal skip.
const Title := preload("res://scripts/title_screen.gd")


func _initialize() -> void:
	_run.call_deferred()


func _click(title) -> void:
	var play = title._menu.actions[0]
	for pressed in [true, false]:
		var mouse = InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = play.get_global_rect().get_center()
		mouse.pressed = pressed
		root.push_input(mouse, true)
	for frame in 4:
		await process_frame
	assert(is_instance_valid(title) and title.open and title.visible)
	assert(title._splash == null and title._pack.looping)
	assert(title._menu.modulate.a > 0.99 and title._menu.visible and title._pack_shown.visible)


func _run() -> void:
	var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var early := Title.new()
	root.add_child(early)
	await process_frame
	assert(early._splash != null)
	early.queue_free()
	await process_frame
	await process_frame
	assert(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= before)
	var logo := Title.new()
	root.add_child(logo)
	await process_frame
	assert(logo._splash != null)
	await _click(logo)
	logo._play()
	await process_frame
	var title := Title.new()
	root.add_child(title)
	await process_frame
	title._splash.finish()
	await process_frame
	assert(title._pack != null and title._pack.is_inside_tree())
	await _click(title)
	title._play()
	await process_frame
	var direct := Title.new()
	direct.start_at_menu = true
	root.add_child(direct)
	for frame in 4:
		await process_frame
	assert(direct._splash == null and direct._pack.looping and direct._menu.modulate.a > 0.99)
	direct._play()
	await process_frame
	# Let the dummy audio thread retire the opening theme after stop().
	await create_timer(0.35).timeout
	assert(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= before)
	print("Splash close, title skip and play left no orphan nodes.")
	quit()

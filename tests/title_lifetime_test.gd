extends SceneTree
# Closing the game or starting a headless run can dispose of the title
# before the studio splash has finished. Exercise that path and a normal skip.
const Title := preload("res://scripts/title_screen.gd")


func _initialize() -> void:
	_run.call_deferred()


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
	var title := Title.new()
	root.add_child(title)
	await process_frame
	title._splash.finish()
	await process_frame
	assert(title._pack != null and title._pack.is_inside_tree())
	title._skip()
	assert(title._pack.looping)
	title._play()
	await process_frame
	# Let the dummy audio thread retire the opening theme after stop().
	await create_timer(0.35).timeout
	assert(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= before)
	print("Splash close, title skip and play left no orphan nodes.")
	quit()

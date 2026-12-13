extends SceneTree
# The chair's back is drawn over its occupant. A perfectly valid
# animation can play almost completely behind the woodwork.
const Maps = preload("res://scripts/map_data.gd")
var world
var checked := {}


func _initialize() -> void:
	run.call_deferred()


func check_chair(r, entry: Array) -> void:
	var tile := Vector2i(entry[2], entry[3])
	var seat: Dictionary = world.seat_for(entry[1], tile)
	if seat.get("kind", "") != "chair_n":
		return
	var key := [r.who, entry[1], tile, entry[7]]
	if checked.has(key):
		return
	var hip: Vector2 = seat.hip
	var top: float = hip.y - world.SEATS.chair_n[1][0].y * world.ART
	r.schedule = [entry]
	r.snap(entry[0])
	assert(not r._sit_seat.is_empty() and r._sit_sprite.visible, "%s seated" % r.who)
	assert(not r._sit_frames.is_empty())
	for frame in r._sit_frames:
		var rect: Rect2i = frame.get_image().get_used_rect()
		var head: float = r.position.y + r._base_scale * (r._sit_sprite.position.y + rect.position.y)
		assert(rect.has_area() and top - head >= 15 * world.ART, "%s hidden at %s %s" % [r.who, entry[1], tile])
	r._unsettle()
	assert(world.seat_for(entry[1], tile).hip == hip, "The next sitter must inherit the original chair")
	checked[key] = true


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://seats_%d.cfg" % Time.get_ticks_usec()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	for r in world.residents:
		r._unsettle()
		r.away = false
		for entry in Maps.SCHEDULES[r.who]:
			check_chair(r, entry)
		for variant in Maps.SCHEDULE_DAYS.get(r.who, []):
			for entry in variant[1]:
				check_chair(r, entry)
	for who in ["Pip", "Nub", "Bram", "Kit", "Artie"]:
		assert(checked.keys().any(func(key): return key[0] == who), who + " exercised a high-backed chair")
	print("PASS: all frames at ", checked.size(), " north-facing chair stops clear the backrest.")
	world.queue_free()
	await process_frame
	quit()

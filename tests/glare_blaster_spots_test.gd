extends SceneTree

# 11 Dec, Z beta testing the Glare: the blaster pistol was held up over your head and drawn full size across your
# chest; rocks, ore and the shaft down were put on floor tiles hidden under a wall's top (main.gd _open_spots).
var world
var failures: Array[String] = []


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr(label)
		failures.append(label)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://glare_blaster_test_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(world)
	await process_frame
	world.set_process(false)
	if world.title != null:
		world.title.open = false
	if world.creator != null:
		world.creator.open = false
	# every Glare and cavern floor: no open spot sits under a wall
	for set in [world.MapData.SUNWARD, world.MapData.CAVERNS]:
		for key in set["maps"]:
			var rows: Array = world.MapData.AREAS[key]["floor"]
			var spots: Array = world._open_spots(key, set["maps"][key])
			check(spots.size() >= 60, "%s keeps enough spots (%d)" % [key, spots.size()])
			for sp in spots:
				var below: String = str(rows[int(sp[1]) + 1])[int(sp[0])]
				check(below != "#" and below != "W", "%s spot %s is under a wall" % [key, str(sp)])
	# walls collide where they are drawn. The Glare's ridges are painted in whole steps since 24 Dec (they were half
	# tiles before): the stepped tile is solid corner to corner, and the floor beside it is open right up to it.
	world._go_to("sun_2", Vector2i(4, 18), false)
	await process_frame
	check(world.MapData.AREAS["sun_2"]["floor"][3][9] == "W", "sun_2 (9, 3) is a ridge tile")
	check(world.solid_at(Vector2(147, 61)) and world.solid_at(Vector2(157, 51)), "A step of the ridge is solid where it is drawn")
	check(not world.solid_at(Vector2(142, 58)), "The floor beside the step is open up to it")
	check(world.solid_at(Vector2(4 * 16 + 8, -4)), "Off the map is still solid")
	# a rock blocks its footprint only
	world._add_node("stone", "sun_2", Vector2i(20, 20), 1, true)
	check(world.solid_at(Vector2(20 * 16 + 8, 20 * 16 + 12)), "A rock's middle is solid")
	check(not world.solid_at(Vector2(20 * 16 + 8, 20 * 16 + 3)), "You can step in behind a rock's top")
	check(not world.solid_at(Vector2(20 * 16 + 1, 20 * 16 + 12)), "and right up to its sides")
	# the blaster: never held overhead; in the hand, small, pointed the way it fired
	world._debug_glare()
	await process_frame
	world._give("blaster", 1)
	world.slots[world.selected] = "blaster"
	world._update_overhead()
	check(world.player.overhead_item == "", "The blaster isn't held up over your head")
	var icon: int = world._item_icon("blaster")
	for aim in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, -1)]:
		var muzzle: Vector2 = world.player.aim_blaster(aim, icon)
		var tool: Sprite2D = world.player._tool
		check(tool.visible and tool.scale.x < 0.5, "The pistol is shown at pistol size (%s)" % str(aim))
		check(absf(angle_difference(tool.rotation, aim.angle())) < 0.01, "It points where it fired (%s)" % str(aim))
		var off: Vector2 = muzzle - world.player.position
		check(off.length() < 26.0 and (off - tool.position).dot(aim.normalized()) > 4.0, "The bolt leaves from the barrel (%s: %s)" % [str(aim), str(off)])
		check(tool.position.y < -6.0 and tool.position.y > -24.0, "Held at hand height (%s)" % str(tool.position))
	world.player.show_tool(world._item_icon("precursor_sword"))
	check(is_equal_approx(world.player._tool.scale.x, 16.0 / world.player._tool.texture.get_height()) and world.player._tool.offset == Vector2.ZERO,
		"Other tools are shown as before")
	if failures.is_empty():
		print("glare_blaster_spots_test: all passed")
	else:
		printerr("glare_blaster_spots_test: %d failed" % failures.size())
	quit(1 if not failures.is_empty() else 0)

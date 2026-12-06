extends SceneTree

const Log = preload("res://scripts/fallen_log.gd")
const Map = preload("res://scripts/map_data.gd")
var world
var failures: Array[String] = []


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr(label)
		failures.append(label)


func _initialize() -> void:
	run.call_deferred()


func swing(item: String, mouse: bool) -> void:
	world.swing_cd = 0.0
	world.slots[world.selected] = item
	if mouse:
		world._mouse_button(MOUSE_BUTTON_LEFT)
	else:
		var event := InputEventAction.new()
		event.action = "use"
		event.pressed = true
		world._unhandled_input(event)


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://batch12_log_test_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	world.player.frozen = true
	if world.title != null:
		world.title.open = false
	if world.creator != null:
		world.creator.open = false
	var entries: Array = world.tree_list.filter(func(e): return e.kind == "fallen_log")
	check(entries.size() == 10, "Ten mapped obstacles")
	for i in entries.size():
		var e: Dictionary = entries[i]
		var s: Sprite2D = e.sprite
		var bounds: Rect2 = e.thing.bounds
		var vertical := bounds.size.y > bounds.size.x
		var side := Vector2(10, 0) if vertical else Vector2(0, 10)
		var near_end := bounds.position + Vector2(4, 4)
		var far_end := bounds.end - Vector2(4, 4)
		var item := "steel_axe" if i % 2 else "axe"
		var need := 2 if i % 2 else 3
		var key: String = world._tree_key(e)
		world._go_to(e.area, e.tile, false)
		for point: Vector2 in [near_end - side, far_end + side, bounds.get_center() + side]:
			world.player.position = point
			check(world._nearest_of_kind("tree") == e.thing and world._in_reach(e.thing), key + " accessible on both ends")
		var cells: Dictionary = world.log_tiles[e.area]
		var original := {}
		for cell: Vector2i in cells:
			if cells[cell] == key:
				original[cell] = Map.SOLID_FLOOR.contains(str(Map.AREAS[e.area].floor[cell.y])[cell.x])
				check(world.solid_at((Vector2(cell) + Vector2(0.5, 0.5)) * world.TILE), key + " blocks player")
				check(not world._npc_walkable(e.area, cell, {}), key + " blocks residents")
		var wood: int = world._count("hardwood")
		for n in need:
			swing(item, n % 2 == 0)
			world.player._process(0.237)
			check(e.hits == n and not world.trees_felled.has(key), key + " before axe impact")
			world.player._process(0.003)
			if n < need - 1:
				check(e.hits == n + 1 and s.frame == (2 if n + 1 == need - 1 else 1), key + " notch")
				world.trees_changed()
				check(s.frame > 0 and s.frame < 3, key + " snapshot preserves notch")
			else:
				check(world.trees_felled.has(key) and s.frame == 3, key + " split on impact")
			world.player._process(0.25)
		check(world._count("hardwood") == wood + 2, key + " single wood award")
		world.trees_changed()
		check(s.frame == 3 and not world._usable(e.thing), key + " snapshot preserves split and removes interaction")
		for cell: Vector2i in original:
			var at: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * world.TILE
			check(world.solid_at(at) == original[cell] and world._solid_in(e.area, cell) == original[cell], key + " restores underlying terrain")
			if not original[cell]:
				check(world._npc_walkable(e.area, cell, {}), key + " opens resident path")
		var index: int = e.thing.tree
		world.resolve_tree_hit(index, 2, Vector2.RIGHT, 1, world.day)
		world.apply_tree_hit(index, need, need, Vector2.RIGHT, 1, world.day)
		check(world._count("hardwood") == wood + 2, key + " duplicate final contact")
		for j in Log.SPLIT_SECONDS.size():
			s._process(Log.SPLIT_SECONDS[j] + 0.00001)
			check(s.frame == 4 + j, key + " successive split frames")
		check(not s.is_processing() and s.frame == Log.EMPTY, key + " finished")
	world._save_game()
	world.trees_felled.clear()
	world._show_trees()
	check(entries[0].sprite.frame == 0, "Clean world state")
	world._load_game()
	for e in entries:
		check(e.sprite.frame == Log.EMPTY and not world._usable(e.thing), "Real save and reload restore cleared obstacles")
	world.day += 6
	world._regrow_trees()
	var e: Dictionary = entries[0]
	world._go_to(e.area, e.tile, false)
	check(e.sprite.frame == Log.EMPTY and not world._log_blocks(e.area, e.tile), "Permanent clearance on return")
	var index: int = e.thing.tree
	world.trees_felled.erase(world._tree_key(e))
	world._show_trees()
	world.player.position = e.thing.pos + Vector2(0, 12)
	swing("axe", false)
	world._go_to("main", Vector2i(115, 100), false)
	world.player._process(0.5)
	check(e.hits == 0, "Leaving during windup cancels pending contact")
	world._go_to(e.area, e.tile, false)
	var wood: int = world._count("hardwood")
	world.trees_felled[world._tree_key(e)] = world.day
	world.trees_changed()
	check(e.sprite.frame == Log.EMPTY, "Late join loads cleared log")
	world.apply_tree_hit(index, 2, 2, Vector2.DOWN, 77, world.day)
	check(e.sprite.frame == 3 and world._count("hardwood") == wood, "Observer sees split without receiving hitter's wood")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))
	if failures.is_empty():
		print("PASS: ten locations, horizontal and vertical ends, Space and mouse, 3/2 swings, blade contact, notches, split frames, reward, pathing, water, save/load, snapshots and day changes.")
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

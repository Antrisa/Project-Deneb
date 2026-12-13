extends SceneTree

# The thorn thickets and boulder piles in Nightfall's deep sectors (10 Dec, scripts/roadblock.gd): each blocks the way
# until cleared (a thicket with an axe, a pile with a steel laser or better), gives its reward once, and stays cleared
# through a save, a reload and the days going by.
const Block = preload("res://scripts/roadblock.gd")
const Map = preload("res://scripts/map_data.gd")
var world
var failures: Array[String] = []


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr(label)
		failures.append(label)


func _initialize() -> void:
	run.call_deferred()


func use(item: String) -> void:
	world.swing_cd = 0.0
	world.slots[world.selected] = item
	var event := InputEventAction.new()
	event.action = "use"
	event.pressed = true
	world._unhandled_input(event)


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://roadblock_test_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	world.player.frozen = true
	if world.title != null:
		world.title.open = false
	if world.creator != null:
		world.creator.open = false
	var entries: Array = world.tree_list.filter(func(e): return e.kind in ["bramble", "boulders"])
	var total := 0
	for area in Block.ROADBLOCKS:
		total += Block.ROADBLOCKS[area].size()
	check(entries.size() == total and total == 17, "Seventeen thickets and piles (%d)" % entries.size())
	world.energy = 9999
	for i in entries.size():
		var e: Dictionary = entries[i]
		var s: Sprite2D = e.sprite
		var key: String = world._tree_key(e)
		check(key.begins_with("log:"), key + " is a lasting clearance")
		check(s.texture != null, key + " has its picture")
		var bounds: Rect2 = e.thing.bounds
		world._go_to(e.area, e.tile, false)
		# stand just below it, or above if below is solid
		var spot: Vector2 = Vector2(bounds.get_center().x, bounds.end.y + 6)
		if world.solid_at(spot):
			spot = Vector2(bounds.get_center().x, bounds.position.y - 6)
		if world.solid_at(spot):
			spot = Vector2(bounds.position.x - 6, bounds.get_center().y)
		if world.solid_at(spot):
			spot = Vector2(bounds.end.x + 6, bounds.get_center().y)
		world.player.position = spot
		var laser: bool = e.kind == "boulders"
		check(world._nearest_tree(laser) == e.thing, key + " in reach from beside it")
		check(world._nearest_tree(not laser) != e.thing, key + " not a target for the other tool")
		var cells: Dictionary = world.log_tiles[e.area]
		var under := {}
		for cell: Vector2i in cells:
			if cells[cell] == key:
				under[cell] = Map.SOLID_FLOOR.contains(str(Map.AREAS[e.area].floor[cell.y])[cell.x])
				check(world.solid_at((Vector2(cell) + Vector2(0.5, 0.5)) * world.TILE), key + " blocks you")
				check(not world._npc_walkable(e.area, cell, {}), key + " blocks residents")
		check(under.values().has(false), key + " has open ground under it")
		var tool: String
		var need: int
		if laser:
			# the basic laser can't
			use("laser")
			check(e.hits == 0 and not world.trees_felled.has(key), key + " too hard for the basic laser")
			tool = ["steel_laser", "titanium_laser", "precursor_laser"][i % 3]
			need = Block.hits_needed("boulders", int(world.ItemData.ITEMS[tool].tier))
		else:
			tool = "steel_axe" if i % 2 else "axe"
			need = Block.hits_needed("bramble", int(world.ItemData.ITEMS[tool].tier))
		check(need > 0, key + " can be cleared with " + tool)
		var stone: int = world._count("stone")
		var moss: int = world._count("glow_moss")
		for n in need:
			use(tool)
			if not laser:
				world.player._process(0.24)            # the blade lands
			check(e.hits == (n + 1) % need, key + " blow %d" % (n + 1))
			world.player._process(0.6)
		check(world.trees_felled.has(key), key + " cleared")
		if laser:
			check(world._count("stone") == stone + world.BOULDER_STONE + (1 if world._skill_extra("mining") else 0), key + " gives stone once")
		else:
			check(world._count("glow_moss") == moss + 2, key + " gives night moss once")
		var index: int = e.thing.tree
		world.apply_tree_hit(index, need, need, Vector2.RIGHT, 1, world.day)
		check(world._count("glow_moss") == moss + (0 if laser else 2), key + " no second reward")
		check(not world._usable(e.thing), key + " can't be used once cleared")
		for cell: Vector2i in under:
			check(world._solid_in(e.area, cell) == under[cell], key + " ground underneath as painted")
			if not under[cell]:
				check(world._npc_walkable(e.area, cell, {}), key + " opens the way for residents")
		s.restore(true, true)
		check(s.self_modulate.a == 0.0, key + " gone from view")
	# Each old key must point to a distinct harvestable tree in the same
	# sector. A destination cannot itself be the source of another move.
	var sites := {}
	for tree in world.tree_list:
		if not world._is_roadblock(tree):
			sites[world._tree_key(tree)] = true
	var moves: Dictionary = world.TreeHistory.MOVED
	check(moves.size() == 43, "All former tree sites are mapped")
	for old: String in moves:
		var site: String = moves[old]
		check(old.get_slice(":", 0) == site.get_slice(":", 0), old + " stays in its sector")
		check(not moves.has(site), site + " remains stable after a second load")
		check(sites.erase(site), site + " is an existing, unique destination")
	# Mix cleared obstacles with pre-redesign tree coordinates. Each sector
	# keeps the day of its cut, including the tree that stayed in place.
	var former := ["tidelight:121:69", "timber:48:37", "upperlake:55:55", "nightfall:57:36",
		"nightfall2:53:8", "nightfall3:26:23", "nightfall4:14:48", "timber:39:22"]
	var current := ["tidelight:120:70", "timber:47:36", "upperlake:54:48", "nightfall:62:33",
		"nightfall2:62:5", "nightfall3:30:32", "nightfall4:24:54", "timber:39:22"]
	for old in former:
		world.trees_felled[old] = world.day
	world.day += 1
	world.trees_felled[current[0]] = world.day   # a later cut on the new map wins
	world._save_game()
	world.trees_felled.clear()
	world._show_trees()
	check(entries[0].sprite.self_modulate.a == 1.0, "Clean world state")
	world._load_game()
	var stumps := {}
	for tree in world.tree_list:
		if not world._is_roadblock(tree) and tree.sprite.frame == 1:
			stumps[world._tree_key(tree)] = true
	check(stumps.size() == current.size(), "All eight cuts survived the map change")
	for key in current:
		check(stumps.has(key), key + " loads as a stump")
	var moved: Dictionary = world.trees_felled.duplicate()
	world._save_game()
	world._load_game()
	check(world.trees_felled == moved, "A second load does not move a stump again")
	world.day += world.TREE_REGROW - 1
	world._regrow_trees()
	for key in current:
		check(world.trees_felled.has(key) == (key == current[0]), key + " keeps its regrowth day")
	world.day += 30
	world._regrow_trees()
	for e in entries:
		check(e.sprite.self_modulate.a == 0.0 and not world._usable(e.thing) and not world._log_blocks(e.area, e.tile),
				"Save, reload and a month later: still cleared")
	# coming and going shows each area's sprites again: a cleared one stays see-through
	var first: Dictionary = entries[0]
	world._go_to("main", Vector2i(115, 100), false)
	world._go_to(first.area, first.tile, false)
	check(first.sprite.visible and first.sprite.self_modulate.a == 0.0, "Cleared stays cleared when you come back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))
	if failures.is_empty():
		print("PASS: 17 thickets and piles block, take the right tool and tier, reward once, open the ground and stay cleared.")
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

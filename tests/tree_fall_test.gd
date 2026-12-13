extends SceneTree

const Fall = preload("res://scripts/falling_tree.gd")
const OFFSETS := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
	Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-0.37, 0.93)]
var failures: Array[String] = []
var world


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		printerr(description)


func swing(item: String) -> void:
	world.slots[world.selected] = item
	world.swing_cd = 0.0
	world._use_tool()


func approach(e: Dictionary, side: Vector2) -> void:
	world._go_to(e.area, e.tile, false)
	world.player.position = e.sprite.position + side.normalized() * 17.0


func reset(e: Dictionary) -> void:
	world.trees_felled.erase(world._tree_key(e))
	world._show_trees()


func test_tree(index: int, side: Vector2, item: String) -> void:
	var e: Dictionary = world.tree_list[index]
	reset(e)
	approach(e, side)
	var root_at: Vector2 = e.sprite.position
	var expected := -side.normalized()
	var label := "%s %s %s" % [e.kind, side, item]
	var need := 6 if item == "axe" else 4
	for n in need - 1:
		swing(item)
		world.player._process(0.46)
		check(e.hits == n + 1 and e.sprite.frame == 0, label + " nonfinal hit")
	check(e.sprite.get_node_or_null("Fall") == null, label + " early fall")
	var wood: String = world.TREE_WOOD[e.kind]
	var before: int = world._count(wood)
	swing(item)
	world.player._process(0.237)
	check(e.sprite.frame == 0, label + " before contact")
	world.player.scene_face(3)  # looking elsewhere must not steer the fall
	world.player._process(0.003)
	var fall = e.sprite.get_node_or_null("Fall")
	check(fall != null and e.sprite.frame == 1, label + " final contact")
	if fall == null:
		return
	check(fall.direction.is_equal_approx(expected), label + " away from hitter")
	world.player.position = root_at + expected * 17.0
	fall.elapsed = Fall.LAND
	fall._pose()
	var center: Vector2 = fall.crown.transform * Vector2(fall.half_width, fall.crown_y)
	var ground_root := Vector2(0.0, fall.foot_y)
	check((center - ground_root).normalized().dot(expected) > 0.9999, label + " actual crown landing")
	var trunk_width: Vector2 = fall.trunk.transform.x
	var trunk_length: Vector2 = fall.trunk.transform.y
	check(absf(trunk_width.normalized().cross(trunk_length.normalized())) > 0.95, label + " visible transverse trunk width")
	check(fall.direction.is_equal_approx(expected) and e.sprite.position == root_at, label + " fixed bearing and stump")
	var drops = world.harvest_drops
	var wanted: int = drops.saved_pack(world.items).get(wood, 0) - before
	check(wanted >= 2 and drops.pieces.size() >= wanted, label + " one drop per log")
	drops.tick(world, Fall.LAND, true)
	check(world._count(wood) == before and not drops.pieces[0].visible, label + " no log before impact")
	drops.tick(world, 0.35, true)
	check(drops.pieces[0].visible and drops.pieces[0].icon.position.y < -7.0, label + " airborne at breakup")
	for n in 120:
		drops.tick(world, 1.0 / 60.0, true)
	check(world._count(wood) == before + wanted, label + " collected all nearby logs")
	drops.collect_remaining(world)
	var after: int = world._count(wood)
	check(after > before, label + " wood awarded")
	world.resolve_tree_hit(index, 2, -expected, 1, world.day)
	world.apply_tree_hit(index, need, need, -expected, 1, world.day)
	check(world._count(wood) == after and drops.pieces.is_empty() and e.sprite.get_node("Fall") == fall, label + " duplicate contact")
	world.player._process(0.35)


func run() -> void:
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	world.player.frozen = true
	var kinds := {}
	for i in world.tree_list.size():
		var kind: String = world.tree_list[i].kind
		if not kinds.has(kind):
			kinds[kind] = i
	for kind in ["duskwood", "nightwood", "gloak"]:
		for i in OFFSETS.size():
			test_tree(kinds[kind], OFFSETS[i], "axe" if i % 2 else "steel_axe")
	var index: int = kinds["duskwood"]
	var e: Dictionary = world.tree_list[index]
	reset(e)
	approach(e, Vector2.UP)
	# Move during the windup. The feet at contact win over the side the swing began on.
	e.hits = 3
	swing("steel_axe")
	world.player.position = e.sprite.position + Vector2.RIGHT * 17.0
	world.player._process(0.25)
	var final_fall = e.sprite.get_node_or_null("Fall")
	check(final_fall != null and final_fall.direction == Vector2.LEFT, "Contact-time position")
	if final_fall != null:
		final_fall._process(Fall.END + 0.01)
		await process_frame
		check(e.sprite.get_node_or_null("Fall") == null and e.sprite.frame == 1, "Finished animation leaves stump")
	var day_cut: int = world.day
	world.day += 4
	world._regrow_trees()
	check(e.sprite.frame == 1, "Saved stump stays through day four")
	world.day += 1
	world._regrow_trees()
	check(e.sprite.frame == 0, "Regrowth on day five")
	# A shared-state update may arrive first. Play the transmitted direction once on the observing peer.
	world.trees_felled[world._tree_key(e)] = world.day
	world.trees_changed()
	check(e.sprite.frame == 1 and e.sprite.get_node_or_null("Fall") == null, "Snapshot displays an existing stump")
	var wood_before: int = world._count("hardwood")
	world.apply_tree_hit(index, 4, 4, Vector2.DOWN, 77, world.day)
	var remote_fall = e.sprite.get_node_or_null("Fall")
	check(remote_fall != null and remote_fall.direction == Vector2.DOWN, "Observer uses final hitter's direction")
	check(world._count("hardwood") == wood_before, "Observer does not receive the hitter's wood")
	reset(e)
	world.apply_tree_hit(index, 4, 4, Vector2.LEFT, 77, day_cut)
	check(e.sprite.frame == 0, "Delayed previous-day packet cannot fell a regrown tree")
	approach(e, Vector2.RIGHT)
	e.hits = 3
	swing("steel_axe")
	world._go_to("main", Vector2i(115, 100), false)
	world.player._process(0.5)
	check(e.sprite.frame == 0, "Changing sector cancels the pending hit")
	approach(e, Vector2.LEFT)
	swing("axe")
	world._show_trees()
	world.player._process(0.5)
	check(e.hits == 0, "Reload cancels the pending hit")
	check(Fall.away_from(Vector2.ONE, Vector2.ONE, Vector2.UP) == Vector2.UP, "Coincident feet use facing")
	if failures.is_empty():
		print("PASS: actual axe action, 27 approaches, all woodland species, contact-time direction, fixed stump, rewards, co-op results and regrowth.")
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

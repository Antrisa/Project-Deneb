extends SceneTree
# Check the world-size pivot and all four beats of the small and large cave creatures.
const Enemy := preload("res://scripts/enemy.gd")
const Walk := preload("res://scripts/walk_cycle.gd")
const KINDS := [
	"bug", "spore_crawler", "lizard", "vent_crab", "echo_bat", "glass_beetle",
	"gloamhound", "hollow_stalker", "shade_crawler", "mirage", "cinder_hound",
	"shard_mite", "sun_skimmer", "lens_drone", "ember_swarm", "sentinel", "slag_spitter",
]


class Cave extends Node2D:
	var current_area := "cave"
	var player := Node2D.new()
	var wall := false

	func solid_at(point: Vector2) -> bool:
		return wall and point.x > 4.0

	func wall_at(point: Vector2) -> bool:
		return solid_at(point)

	func outside_map(_point: Vector2) -> bool:
		return false

	func sfx(_sound: String, _pitch: float, _volume: float = 0.0) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _art(texture: Texture2D) -> Image:
	# Godot bleeds neighbouring colours into fully transparent texels at import.
	var image := texture.get_image()
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a == 0.0:
				image.set_pixel(x, y, Color.TRANSPARENT)
	return image


func _run() -> void:
	var world := Cave.new()
	root.add_child(world)
	world.add_child(world.player)
	world.player.position = Vector2(300, 300)
	var creature := Enemy.new()
	world.add_child(creature)
	for kind in KINDS:
		creature.setup(world, kind, "cave", Vector2.ZERO)
		var atlas := _art(creature.texture)
		var size := atlas.get_width() / 4
		assert(size == 24 or size == 48)
		assert(atlas.get_height() == size * 5)
		assert(creature.offset == Vector2(-size * 0.5, 2 - size))
		assert(is_equal_approx(creature.scale.x * size, float(Enemy.KINDS[kind].w)))
		for facing in 4:
			var frames: Array[Image] = []
			for row in 5:
				var frame := atlas.get_region(Rect2i(facing * size, row * size, size, size))
				var bounds := frame.get_used_rect()
				assert(bounds.has_area() and absf(bounds.get_center().x - size * 0.5) <= 2)
				if not creature._fly:
					assert(bounds.end.y >= size - 4)
				if row > 0:
					for previous in frames:
						assert(previous.get_data() != frame.get_data(), "%s repeats a moving pose" % kind)
					frames.append(frame)
				if facing == 2:
					var right := atlas.get_region(Rect2i(3 * size, row * size, size, size))
					right.flip_x()
					assert(frame.get_data() == right.get_data())
		if kind in ["bug", "spore_crawler"]:
			var path := "res://art/story/" + ("bug" if kind == "bug" else "crawler") + "_march.png"
			var march := _art(load(path))
			assert(march.get_size() == Vector2i(96, 24))
			for i in 4:
				var expected := atlas.get_region(Rect2i(72, Walk.POSES[i] * 24, 24, 24))
				assert(march.get_region(Rect2i(i * 24, 0, 24, 24)).get_data() == expected.get_data())

	creature.setup(world, "bug", "cave", Vector2.ZERO)
	world.wall = true
	world.player.position = Vector2(48, 0)
	creature.tick(0.25)
	assert(creature.position == Vector2.ZERO and creature._walked == 0.0)
	assert(creature.frame_coords.y == 0)
	world.player.position = Vector2(44, 24)
	creature.tick(0.25)
	assert(creature.position.x == 0.0 and creature.position.y > 0)
	assert(is_equal_approx(creature._walked, creature.position.y) and creature.frame_coords == Vector2i(0, 1))
	world.wall = false
	creature.reset()
	assert(creature._walked == 0.0 and creature.frame_coords.y == 0)
	creature._host_time = 0.2
	creature._host_at = Vector2(-320, 0)
	creature.tick(0.1)
	assert(creature._walked == 0.0 and creature.frame_coords.y == 0)
	creature.setup(world, "echo_bat", "cave", Vector2.ZERO)
	var played := {}
	for i in 8:
		creature.tick(0.05)
		played[creature.frame_coords.y] = true
	assert(played.size() == 4 and not played.has(0))
	print("17 sheets, four directions, two story marches, a blocked step, wall slide, reset, network snap and flight passed.")
	quit()

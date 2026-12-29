extends SceneTree
## Floor details should follow the same rooms, offsets and animation state as
## the sprites above them. This also runs with the headless renderer.

class Visitor extends "res://scripts/main.gd":
	func _start_fullscreen() -> void:
		pass

const Map := preload("res://scripts/map_data.gd")
const Fx := preload("res://scripts/prop_fx.gd")
const Cover := preload("res://scripts/groundcover.gd")
const Trim := preload("res://scripts/deck_trim.gd")
var game: Visitor
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func check_maps() -> void:
	for key in Map.AREAS:
		var area = game.area_nodes[key]
		check(area.lunar.key == key, key + " uses a different map's art")
		check(area.floor_light != null and area.floor_light.get_parent() == area, key + " missing ground light")
		if key != "bay":
			check(not area.floor_light.is_processing(), key + " redraws static light every frame")
	for sprig in Cover.SPRIGS:
		for row in sprig:
			check(row.length() == sprig[0].length(), "Inconsistent plant width")
			for pixel in row:
				check(pixel == " " or Cover.INK.has(pixel), "Unknown plant colour " + pixel)
	for style in [Trim.ROSE, Trim.TEAL, Trim.RIM]:
		for mask in [1, 2, 8, 3, 12, 15, 16, 128, 240]:
			var piece := Trim._edge(style, mask)
			check(piece.get_size() == Vector2(24, 24), "Trim uses a different pixel grid")
			check(piece == Trim._edge(style, mask), "Uncached trim")


func check_lamp() -> void:
	var fixture := Sprite2D.new()
	fixture.centered = false
	fixture.offset = Vector2(-9, -36)
	fixture.texture = preload("res://art/lunar/lamp_post.png")
	var w := fixture.texture.get_width()
	var h := fixture.texture.get_height()
	var glow := Fx.decorate(fixture, "lamp_post", w, h)
	var contact := fixture.offset + Vector2(w * 0.5, h)
	check(fixture.get_child(0).position.is_equal_approx(contact - Vector2(0, 2)), "Detached contact shadow")
	check(glow != null and is_equal_approx(glow.position.x, contact.x), "Detached glow")
	# Isolate the two test chunks from the fixtures already in the room.
	var layer := preload("res://scripts/floor_light.gd").new()
	game.area_nodes.main.add_child(layer)
	game.actors.add_child(fixture)
	layer.track(fixture, "lamp_post")
	var start = layer._last_patch[Vector2i.ZERO]
	check(start.fixtures.has(fixture), "Missing lamp")
	# Keep nearby props together. A far prop in the same chunk needs
	# separate draw bounds without changing how the next chunk blends.
	var neighbour := fixture.duplicate(0) as Sprite2D
	var next_chunk := fixture.duplicate(0) as Sprite2D
	var far := fixture.duplicate(0) as Sprite2D
	neighbour.position.x = 16
	next_chunk.position.x = 256
	far.position.x = 192
	for prop in [neighbour, next_chunk, far]:
		game.actors.add_child(prop)
		layer.track(prop, "lamp_post")
	var other = layer._last_patch[Vector2i.RIGHT]
	var last = layer._last_patch[Vector2i.ZERO]
	check(start.fixtures.has(neighbour), "Neighbouring lamps should share a patch")
	check(last != start and last.fixtures.has(far), "Far lamp has oversized draw bounds")
	check(start.get_index() + 1 == last.get_index() and other.get_index() > last.get_index(), "Light order at chunk edge")
	for prop in [fixture, neighbour, next_chunk, far]:
		game.actors.remove_child(prop)
		prop.free()
	check(start.fixtures.is_empty() and other.fixtures.is_empty() and last.fixtures.is_empty(), "Orphaned lamp")
	layer.free()


func check_ship() -> void:
	game._go_to("bay", Vector2i(27, 18), false)
	var ship: Sprite2D = game.wreck_sprite
	var layer = game.area_nodes.bay.floor_light
	var hull: Sprite2D = layer._hull
	var pad := ship.position
	for stage in ship.hframes:
		ship.frame = stage
		await process_frame
		await process_frame
		check(hull.visible and hull.frame == stage and hull.modulate.a > 0.4, "Hull repair stage " + str(stage))
	await game.cutscene._ship("lift", 0.08)
	await process_frame
	await process_frame
	check(hull.modulate.a < 0.01, "Shadow on empty launch pad")
	await game.cutscene._ship("land", 0.08)
	await process_frame
	await process_frame
	check(ship.position.is_equal_approx(pad) and hull.modulate.a > 0.4, "Shadow missing on touchdown")
	game._go_to("main", Vector2i(115, 98), false)
	check(not hull.visible and not layer.is_processing(), "Ship still updating away from the bay")
	game._go_to("bay", Vector2i(27, 18), false)
	check(hull.visible and layer.is_processing(), "Ship missing on return")


func run() -> void:
	game = Visitor.new()
	game.save_path = "user://map_light_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.creator.first_time = false
	game.creator.open = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false
	game.day = 10
	game.minutes = 720
	game.events_seen.append_array(["station_history", "tidelight_arrival", "custodians_wake", "prologue"])
	check_maps()
	check_lamp()
	await check_ship()
	game.queue_free()
	for frame in 8:
		await process_frame
	print(Map.AREAS.size(), " map layers. ", checks, " checks. Failures ", failures)
	quit(1 if failures else 0)

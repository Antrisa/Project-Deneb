extends Node2D
## A continuous layer of moon dust below the pressure shells. Scatter the
## impact basins once per map, in world coordinates, using a private seed.
const Map := preload("res://scripts/map_data.gd")
const DUST := preload("res://art/lunar/surfaces/basalt.png")
const BASINS := preload("res://art/lunar/surfaces/impacts.png")
const PX := 24
const MARGIN := 64 * PX
const CELL := Vector2i(240, 192)
const CLEARANCE := [Vector2i(84, 65), Vector2i(55, 40), Vector2i(36, 28), Vector2i(23, 18)]
var area_key: String
var rows: Array
var rim: Texture2D
var extent: Rect2


static func exposed(key: String) -> bool:
	return (
		key == "main" or key in Map.INSET_DECKS
		or key in ["furn", "fab", "bram", "bar", "medbay", "library", "weaver", "armoury"]
		or key.begins_with("apt") or key.begins_with("flat") or key.begins_with("home")
	)


func setup(key: String, floor_rows: Array) -> void:
	name = "LunarSurface"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	scale = Vector2.ONE * (16.0 / PX)
	area_key = key
	rows = floor_rows
	var size := Vector2(rows[0].length(), rows.size()) * PX
	extent = Rect2(Vector2.ZERO, size).grow(MARGIN)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = area_key.hash()
	var offset := Vector2(rng.randi_range(0, DUST.get_width()), rng.randi_range(0, DUST.get_height()))
	draw_texture_rect(DUST, Rect2(extent.position - offset, extent.size + offset), true)
	_impacts(rng)
	_cast()


func _impacts(rng: RandomNumberGenerator) -> void:
	# Keep the raised rims clear of one another and of the base. Debris
	# rays can run underneath the wall shadows. No alignment to a lattice.
	var used := {}
	var variants := {}
	for i in int(extent.get_area() / (PX * PX * 47)):
		var x := rng.randi_range(int(extent.position.x), int(extent.end.x))
		var y := rng.randi_range(int(extent.position.y), int(extent.end.y))
		var line := mini(3, rng.randi_range(0, 4))
		var column := rng.randi_range(0, 4)
		var radius: Vector2i = CLEARANCE[line]
		var first := Vector2i(floori(float(x - radius.x) / PX), floori(float(y - radius.y) / PX))
		var last := Vector2i(floori(float(x + radius.x) / PX), floori(float(y + radius.y) / PX))
		var free_space := true
		for v in range(first.y, last.y + 1):
			for u in range(first.x, last.x + 1):
				if used.has(Vector2i(u, v)) or (v >= 0 and v < rows.size()
						and u >= 0 and u < rows[v].length() and rows[v][u] != "~"):
					free_space = false
					break
			if not free_space:
				break
		if not free_space:
			continue
		for v in range(first.y, last.y + 1):
			for u in range(first.x, last.x + 1):
				used[Vector2i(u, v)] = true
		# Rotate through the five drawings of a size before repeating one
		# nearby, so two distinctive rock clusters don't sit side by side.
		var patch := Vector3i(floori(x / 540.0), floori(y / 400.0), line)
		column = variants.get(patch, column)
		variants[patch] = (column + 3) % 5
		var src := Rect2i(Vector2i(column, line) * CELL, CELL)
		var dst := Rect2i(Vector2i(x, y) - CELL / 2, CELL)
		draw_texture_rect_region(BASINS, dst, src)


# Use the painted profile, including the raised lip, window bays and
# transfer rails which project beyond the solid part of the deck.
func _cast() -> void:
	var path := "res://art/lunar/walls_%s.png" % area_key
	if not ResourceLoader.exists(path):
		return
	# Keep the draw command's resource alive, sharing the deck texture with the chunks.
	rim = load(path)
	for offset in [Vector2(15, 24), Vector2(10, 17), Vector2(4, 7)]:
		draw_texture_rect(rim, Rect2(offset, extent.size - Vector2.ONE * (MARGIN * 2)),
				false, Color(0.13, 0.11, 0.28, 0.38))

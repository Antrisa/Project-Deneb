extends RefCounted
## Narrow bindings inside the existing woven and metal floor materials.
## Corners meet the neighbouring tile even across a 16-tile render chunk.
const Maps := preload("res://scripts/map_data.gd")
const Steps := preload("res://scripts/footsteps.gd")
const SIDE := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const T := 24
const THREAD := [Color("301d3f"), Color("a56565"), Color("de9e67"), Color("ffdb97"), Color("709782")]
const SILK := [Color("151736"), Color("386077"), Color("79a89d"), Color("ebc680"), Color("b17c71")]
const RAIL := [Color("17243e"), Color("395074"), Color("658598"), Color("e9b168"), Color("a26f50")]
enum { ROSE, TEAL, RIM }
static var _edges := {}

static func paint(n: Node2D, key: String, rows: Array, part: Rect2i) -> void:
	var cloth := ""
	var style := ROSE
	var surface: Array = rows
	match key:
		"main":
			surface = Maps.FLOOR_CONTACTS[key]
			cloth = "d"
			style = RIM
		"hotel", "mess", "common", "lounge", "west", "museum", "top", "eng", "bathhouse":
			surface = Maps.FLOOR_CONTACTS[key]
			cloth = "c"
			if key in ["lounge", "west", "museum", "top", "bathhouse"]:
				style = TEAL
			elif key == "eng":
				style = RIM
		_:
			if not (key.begins_with("home") or key.begins_with("apt") or key.begins_with("flat") or key in ["bar", "weaver", "library"]):
				return
			for code in "hajs":
				if Steps.surface(key, code) == "cloth":
					cloth += code
			if key in ["library", "home2", "home4", "home6", "aptA", "aptSec", "aptMoog", "flatQuill", "flatTarBesh"]:
				style = TEAL
	for y in range(part.position.y, mini(part.end.y, rows.size())):
		for x in range(part.position.x, mini(part.end.x, rows[0].length())):
			if surface[y][x] not in cloth:
				continue
			var tile := Vector2i(x, y)
			var mask := 0
			for i in 4:
				var v: Vector2i = SIDE[i]
				if not _same(surface, tile + v, cloth):
					mask |= 1 << i
				if not _same(surface, tile + v + SIDE[(i + 1) % 4], cloth):
					mask |= 16 << i
			if mask != 0:
				# A missing diagonal matters only if both edges meet another
				# piece of the same fabric. Share the other atlas entries.
				var edges := mask & 15
				mask &= ~((edges | (edges >> 1) | ((edges & 1) << 3)) << 4)
				n.draw_texture_rect(_edge(style, mask), Rect2(Vector2(tile * 16), Vector2(16, 16)), false)


static func _same(rows: Array, v: Vector2i, cloth: String) -> bool:
	return v.x >= 0 and v.y >= 0 and v.y < rows.size() and v.x < rows[0].length() and rows[v.y][v.x] in cloth


static func _edge(style: int, mask: int) -> Texture2D:
	var k := mask + (style << 8)
	if _edges.has(k):
		return _edges[k]
	var img := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	var tones := RAIL if style == RIM else (SILK if style == TEAL else THREAD)
	for y in T:
		for x in T:
			var dist := [y, T - 1 - x, T - 1 - y, x]
			var d := T
			var u := 0
			for i in 4:
				var j := (i + 1) % 4
				var a: int = dist[i]
				var b: int = dist[j]
				if mask & (1 << i) and a < d:
					d = a
					u = b
				if mask & (1 << i) and mask & (1 << j):
					# Mitred outer corner, following the small bevel in the bake.
					d = mini(d, floori((a + b - 3) * 0.5))
				elif mask & (16 << i) and not (mask & ((1 << i) | (1 << j))):
					# A recess behind a turn, with both straight neighbours present.
					d = mini(d, maxi(maxi(a, b), ceili((a + b + 3) * 0.5)))
			if d < 0 or d > 9:
				continue
			var color := _metal(d, u) if style == RIM else _thread(d, u)
			if color >= 0:
				img.set_pixel(x, y, Color(tones[color], 0.78 if style == RIM else 0.66))
	_edges[k] = ImageTexture.create_from_image(img)
	return _edges[k]


static func _thread(d: int, u: int) -> int:
	var knot := absi(u - 12) + absi(d - 6)
	if knot <= 3:
		return [3, 4, 0, 2][knot]
	match d:
		2, 9: return 0
		3, 8: return 1
		4: return 2 if u % 3 != 0 else 1
		6: return 1 if u % 6 < 2 else -1
	return -1


static func _metal(d: int, u: int) -> int:
	match d:
		0, 4: return 0
		1: return 2
		2: return 3 if u in [11, 12] else 1
		3: return 4 if u in [11, 12] else 1
		5: return 1
	return -1

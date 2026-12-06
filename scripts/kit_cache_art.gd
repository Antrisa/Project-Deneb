extends RefCounted
## The light from Kit's telescope, shared by the navigation marker and the cargo pod.

const FIELD := preload("res://art/ships/kit_beacon/debris_field.png")
const MARKER := preload("res://art/ships/kit_beacon/map_marker.png")
const POD := preload("res://art/ships/kit_beacon/tethered_pod.png")
const PERIOD_MS := 4400
const FLASHES := [Vector2i(0, 600), Vector2i(800, 1400), Vector2i(1600, 2200),
		Vector2i(2400, 2600), Vector2i(2800, 3000)]
const VISITED := Color("8b8985")


static func lit_at(time_ms: int) -> bool:
	var t := posmod(time_ms, PERIOD_MS)
	for flash: Vector2i in FLASHES:
		if t < flash.x: return false
		if t < flash.y: return true
	return false


static func draw_marker(screen, center: Vector2, time_ms: int, visited: bool) -> void:
	var size := Vector2(MARKER.get_width() / 2, MARKER.get_height())
	var area := Rect2(screen.snap(center - size / 2), size)
	var frame := Rect2(Vector2(size.x if not visited and lit_at(time_ms) else 0.0, 0.0), size)
	screen.texture(MARKER, area, frame, VISITED if visited else Color.WHITE)


static func draw_pod(screen, area: Rect2, time_ms: int) -> void:
	if area.size.x < 10.0 or area.size.y < 10.0: return
	var size := Vector2(POD.get_width() / 2, POD.get_height())
	var fit: Transform2D = screen.fit_into(size, area, 3.0, 2.0)
	var frame := Rect2(Vector2(size.x if lit_at(time_ms) else 0.0, 0.0), size)
	screen.texture(POD, Rect2(fit.origin, size * fit.get_scale()), frame)

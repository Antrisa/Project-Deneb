extends Node2D
## The view itself is recessed in the pressure wall (tools/dev/lunar_view.py).
## Only the relay lamp varies. A short double flash lets the player actually
## see the survey beacon described when they look through the telescope.

const PIXEL := 16.0 / 24.0
const LAMP := Vector2(182, 36 - 86) * PIXEL

var elapsed := 0.0
var lit := false


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed = fmod(elapsed + delta, 3.6)
	var pulse := elapsed < 0.22 or (elapsed >= 0.43 and elapsed < 0.61)
	if pulse != lit:
		lit = pulse
		queue_redraw()


func _draw() -> void:
	if not lit:
		return
	draw_set_transform(LAMP, 0, Vector2.ONE * PIXEL)
	draw_rect(Rect2(-2, -2, 5, 5), Color("ff965138"))
	draw_rect(Rect2(-1, -1, 3, 3), Color("ff954f"))
	draw_rect(Rect2(0, 0, 1, 1), Color("ffffde"))

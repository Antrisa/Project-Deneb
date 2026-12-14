extends Node2D
## Four panes over the lunar plain. The same survey beacon that blinks in
## the early game lets the Archivist answer the sky at the end of the book.
const SKY := preload("res://art/story/relay_sky.png")
const PIXEL := 16.0 / 24.0
const LAMP := Vector2(182, 36)
const STARS := [
	Vector2(23, 24), Vector2(51, 15), Vector2(154, 18), Vector2(192, 24), Vector2(238, 18), Vector2(265, 14)
]
const WINDOW := Vector2(252, 22)
const DELAYS := [0.0, 0.37, 0.74, 1.3, 1.67, 2.04]

var elapsed := 0.0
var lit := false
var frame := 0
var answering := false
var porch := false
var bright := 0.0
var sounding := false
var note := -1
var returning := false


func restore(heard: bool, warm: bool) -> void:
	porch = warm
	answering = heard
	bright = 1.0 if heard else 0.0
	queue_redraw()


func play(world, pitches: Array, mode: String) -> void:
	if sounding or not is_visible_in_tree():
		return
	sounding = true
	porch = world._flag("field_porch")
	if mode == "send" or mode == "exchange":
		await _phrase(world, pitches, false)
	if (mode == "reply" or mode == "exchange") and is_visible_in_tree():
		await _phrase(world, pitches, true)
	sounding = false
	note = -1
	queue_redraw()


func _phrase(world, pitches: Array, reply: bool) -> void:
	returning = reply
	if reply:
		answering = true
	for i in DELAYS.size():
		if not is_visible_in_tree():
			return
		note = i
		var pitch: float = pitches[i]
		world.sfx("relic_place", pitch * (1.5 if reply else 1.0), -6.0)
		queue_redraw()
		var gap: float = DELAYS[i + 1] - DELAYS[i] if i + 1 < DELAYS.size() else .86
		if reply and i == 0 and not porch:
			gap += .18
		await get_tree().create_timer(gap * .62).timeout
		note = -1
		queue_redraw()
		await get_tree().create_timer(gap * .38).timeout
	if reply and is_visible_in_tree():
		world.sfx("relic_place", 1.5, -8.0)
		await get_tree().create_timer(.52).timeout


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed = fmod(elapsed + delta, 18.0)
	var t := fmod(elapsed, 3.6)
	var pulse := t < 0.22 or (t >= 0.43 and t < 0.61)
	var next := floori(elapsed * 4.0) % 24
	if pulse != lit or (answering and (frame != next or bright < 1.0)):
		lit = pulse
		frame = next
		if answering:
			bright = minf(1.0, bright + delta * 1.35)
		queue_redraw()


func _lamp(at: Vector2, hue: Color, hot: bool) -> void:
	var r := 4 if hot else 2
	draw_rect(Rect2(at - Vector2.ONE * r, Vector2.ONE * (2 * r + 1)), Color(hue, 0.21))
	if hot:
		draw_rect(Rect2(at - Vector2(1, 5), Vector2(3, 11)), hue)
		draw_rect(Rect2(at - Vector2(5, 1), Vector2(11, 3)), hue)
	draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * 3), hue)
	draw_rect(Rect2(at, Vector2.ONE), Color("ffffde"))


func _draw() -> void:
	draw_set_transform(Vector2(0, -86) * PIXEL, 0, Vector2.ONE * PIXEL)
	if answering and bright > 0:
		var sample := Rect2((frame % 4) * 288, (frame / 4) * 38, 288, 38)
		draw_texture_rect_region(SKY, Rect2(0, 0, 288, 38), sample, Color(1, 1, 1, bright))
		if porch:
			draw_rect(Rect2(WINDOW - Vector2(5, 5), Vector2(11, 11)), Color(1, .76, .29, .11 * bright))
			for at in [Vector2(-2, -2), Vector2(-2, 1), Vector2(1, 1), Vector2(1, -2)]:
				draw_rect(Rect2(WINDOW + at, Vector2(2, 2)), Color(1, .84, .5, bright))
		elif not sounding and fmod(elapsed, 3.6) >= 1.13 and fmod(elapsed, 3.6) < 1.42:
			_lamp(WINDOW, Color("adffb3"), false)
	if sounding:
		if note >= 0:
			if returning:
				_lamp(STARS[note], Color("a7ffb9"), true)
			else:
				_lamp(LAMP, Color("ffb56e"), true)
	elif lit:
		_lamp(LAMP, Color("ff954f"), false)

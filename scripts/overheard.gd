extends CanvasLayer
# Residents chatting to each other near you, in small bubbles over their heads (Z, 25 Dec: "make em more like living
# NPCs"). The conversations are in overheard_data.gd. Nothing to press, and nothing stops for it: when two people who
# have one are standing or sitting near each other on your screen, they start now and then. What's going on (news, a
# strange night, a holiday, the season) comes before their usual chatter. It breaks off if you talk to someone, a
# scene starts or either of them walks away. Each player in co-op overhears their own.

const Data = preload("res://scripts/overheard_data.gd")

const NEAR_EACH_OTHER := 5.5       # tiles
const NEAR_YOU := 9.0              # tiles
const FIRST_WAIT := 5.0            # seconds in a place before anyone starts
const WAIT := [22.0, 40.0]         # seconds between conversations
const AGAIN_DAYS := 5              # before the same one can come round again
const READ := [1.5, 0.05]          # seconds a line stays up: this much, and this much a letter
const HEAD := 50.0                 # bubble tail above their feet, in screen units (640x360)
const TEXT_SIZE := 8
const TEXT_WIDTH := 118.0
const PAD := Vector2(5, 3)
const PAPER := Color("f7ecd6")
const EDGE := Color("6b4a3a")
const INK := Color("3a2a26")

var world                          # main.gd
var speaking := []                 # [[resident, resident], [lines]] while one is on
var _at := 0                       # which line
var _left := 0.0                   # seconds until the next one
var _wait := FIRST_WAIT
var _area := ""
var _said := {}                    # which conversation -> the day it was last had
var _face: Control
var _box := StyleBoxFlat.new()


func _init(main) -> void:
	world = main
	layer = 4                          # under the HUD
	_box.bg_color = PAPER
	_box.border_color = EDGE
	_box.set_border_width_all(1)
	_box.set_corner_radius_all(4)
	_box.anti_aliasing = false
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_bubble)
	add_child(_face)


# quiet: a talk, a menu, a scene or a festival has your attention.
func tick(delta: float, quiet: bool) -> void:
	if quiet or world.current_area != _area:
		if world.current_area != _area:
			_wait = FIRST_WAIT
		_area = world.current_area
		stop()
		return
	if speaking.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = 3.0                # nobody about: look again shortly
			_start()
		return
	for r in speaking[0]:
		if not _can_talk(r):
			stop()
			return
	_left -= delta
	if _left <= 0.0:
		_at += 1
		if _at >= speaking[1].size():
			stop()
			return
		_left = _reading_time(speaking[1][_at])
	_face.queue_redraw()


func stop() -> void:
	if speaking.is_empty():
		return
	speaking = []
	_wait = randf_range(WAIT[0], WAIT[1])
	_face.queue_redraw()


func _reading_time(line: String) -> float:
	return READ[0] + READ[1] * line.length()


func _can_talk(r) -> bool:
	return is_instance_valid(r) and not r.away and not r.in_scene and r._settled and r._act != "sleep" \
		and str(r.area) == world.current_area and r.is_visible_in_tree() \
		and r.position.distance_to(world.player.position) < NEAR_YOU * world.TILE and _on_screen(r)


# With room for a bubble over their head.
func _on_screen(r) -> bool:
	var screen := _face.get_viewport_rect().size
	return Rect2(20, HEAD + 14, screen.x - 40, screen.y - HEAD - 40).has_point(r.get_global_transform_with_canvas().origin)


func _start() -> void:
	var about := {}
	for r in world.residents:
		if _can_talk(r):
			about[r.who] = r
	if about.size() < 2:
		return
	var topical: Array = []
	var usual: Array = []
	for i in Data.TALK.size():
		var t: Array = Data.TALK[i]
		if not about.has(t[1]) or not about.has(t[2]):
			continue
		if _said.has(i) and world.day - int(_said[i]) < AGAIN_DAYS:
			continue
		if about[t[1]].position.distance_to(about[t[2]].position) > NEAR_EACH_OTHER * world.TILE:
			continue
		if not world.talk.holds(t[0], t[1]):
			continue
		(usual if t[0] == "" else topical).append(i)
	if topical.is_empty() and usual.is_empty():
		return
	begin((topical if not topical.is_empty() else usual).pick_random())


func begin(which: int) -> void:
	var t: Array = Data.TALK[which]
	speaking = [[world._resident_named(t[1]), world._resident_named(t[2])], t[3]]
	_said[which] = world.day
	_at = 0
	_left = _reading_time(t[3][0])
	_face.queue_redraw()


func _draw_bubble() -> void:
	if speaking.is_empty():
		return
	var r = speaking[0][_at % 2]
	var line: String = speaking[1][_at]
	var font: Font = ThemeDB.fallback_font
	var text := font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE)
	if text.x > TEXT_WIDTH:
		text = font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, TEXT_SIZE)
	var size := (text + PAD * 2.0).ceil()
	var tail: Vector2 = (r.get_global_transform_with_canvas().origin - Vector2(0, HEAD)).round()
	var screen := _face.get_viewport_rect().size
	var corner := Vector2(clampf(tail.x - size.x / 2.0, 3.0, screen.x - size.x - 3.0), maxf(tail.y - 4.0 - size.y, 3.0)).round()
	tail.x = clampf(tail.x, corner.x + 8.0, corner.x + size.x - 8.0)
	var foot := corner.y + size.y
	_face.draw_style_box(_box, Rect2(corner, size))
	_face.draw_colored_polygon([Vector2(tail.x - 4, foot - 1), Vector2(tail.x + 4, foot - 1), Vector2(tail.x, foot + 4)], EDGE)
	_face.draw_colored_polygon([Vector2(tail.x - 2.6, foot - 1.2), Vector2(tail.x + 2.6, foot - 1.2), Vector2(tail.x, foot + 2.2)], PAPER)
	_face.draw_multiline_string(font, corner + PAD + Vector2(0, font.get_ascent(TEXT_SIZE)), line,
		HORIZONTAL_ALIGNMENT_CENTER, text.x + 1.0, TEXT_SIZE, -1, INK)

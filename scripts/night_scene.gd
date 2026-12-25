extends CanvasLayer
## The few seconds of night shown when something happened while you slept (scripts/night_events.gd): the lounge's own
## sky (lounge_sky.gdshader) over a dark skyline, and a line of what was seen. It plays over the day summary, which is
## there underneath when it ends. Any key or click skips it.
const Pad = preload("res://datapad/art.gd")
const LoungeSky = preload("res://scripts/lounge_sky.gd")
const LENGTH := 6.5
const STRIP := Rect2(0, 88, 640, 128)        # the sky, at two screen pixels to each of its own
const INK := Color("0b1026")
const PALE := Color("e8ecf5")
const GOLD := Color("ffd27f")

var open := false
var t := 0.0
var info := {}
var sky: Sprite2D
var over: Control
var shader := ShaderMaterial.new()


func _init() -> void:
	layer = 30
	visible = false
	set_process(false)
	set_process_input(false)


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("05070f")
	back.size = Vector2(640, 360)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	shader.shader = preload("res://scripts/lounge_sky.gdshader")
	var img := Image.create(912, 64, false, Image.FORMAT_RGBA8)
	sky = Sprite2D.new()
	sky.texture = ImageTexture.create_from_image(img)
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sky.centered = false
	sky.region_enabled = true
	sky.region_rect = Rect2(294, 0, 324, 64)      # (two spare each side, for a shake)
	sky.scale = Vector2(2, 2)
	sky.position = STRIP.position - Vector2(4, 0)
	sky.material = shader
	add_child(sky)
	over = Control.new()
	over.size = Vector2(640, 360)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	over.draw.connect(_paint)
	add_child(over)


func play(world, event: Dictionary) -> void:
	info = event
	t = 0.0
	open = true
	visible = true
	shader.set_shader_parameter("minute", 1380.0)
	shader.set_shader_parameter("event", int(LoungeSky.EVENT_IDS.get(str(info["sky"]), 0)))
	set_process(true)
	set_process_input(true)
	_process(0.0)
	world._play_sound(str(info["sound"]), 0.8, -4.0)


func close() -> void:
	open = false
	visible = false
	set_process(false)
	set_process_input(false)


func _input(event: InputEvent) -> void:
	var press: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed()
	if not press or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if t > 0.4:                      # (not the press that sent you to bed)
		close()


func _process(delta: float) -> void:
	t += delta
	if t >= LENGTH:
		close()
		return
	shader.set_shader_parameter("clock_time", 40.0 + t)
	var jolt := 0.0
	if bool(info.get("shake", false)) and t > 0.8 and t < 3.4:
		jolt = 2.0 * (1.0 if fmod(t, 0.12) < 0.06 else -1.0)
	sky.position = STRIP.position + Vector2(jolt - 4, 0)
	over.position = Vector2(-jolt, 0)
	over.queue_redraw()


func _box(x: float, y: float, w: float, h: float, c: Color) -> void:
	over.draw_rect(Rect2(x, y, w, h), c)


func _paint() -> void:
	var foot := STRIP.end.y
	match str(info.get("show", "")):
		"meteors": _falling()
		"curtains": _curtains()
	match str(info["land"]):
		"forest": _forest(foot)
		"farm": _farm(foot)
		_: _station(foot)
	match str(info.get("show", "")):
		"ship": _ship()
		"crates": _crates()
	# black above and below, so a shake never shows an edge
	_box(-8, foot, 656, 360 - foot, Color("05070f"))
	var fade := clampf(t / 0.8, 0.0, 1.0) * clampf((LENGTH - t) / 0.6, 0.0, 1.0)
	_text_c(236, str(info["name"]).to_upper(), "label", Color(GOLD, clampf((t - 0.6) / 0.6, 0.0, 1.0)))
	var y := 256.0
	# two rows of about the same length, not one long and a word left over
	var words := str(info["night"])
	for row in _wrap(words, 440.0 if _width(words, "body") <= 440.0 else _width(words, "body") / 2.0 + 36.0):
		_text_c(y, row, "body", Color(PALE, clampf((t - 1.0) / 0.8, 0.0, 1.0)))
		y += 16.0
	_box(-8, 0, 656, 360, Color(0.02, 0.027, 0.06, 1.0 - fade))


# Domes and towers in outline, a few windows still lit.
func _station(foot: float) -> void:
	_box(-8, foot - 10, 656, 10, INK)
	for d in [[60, 44], [214, 30], [372, 58], [540, 36]]:
		for row in range(0, int(d[1]), 2):
			var half := sqrt(float(d[1] * d[1] - row * row))
			_box(snappedf(d[0] - half, 2.0), foot - 10 - row, snappedf(half * 2.0, 2.0), 2, INK)
	for b in [[126, 26, 40], [282, 18, 52], [454, 28, 34], [596, 22, 46]]:
		_box(b[0], foot - 10 - b[2], b[1], b[2], INK)
	for w in [[132, 34], [142, 26], [288, 48], [288, 34], [462, 28], [602, 40], [372, 30], [60, 20], [66, 20]]:
		_box(w[0], foot - 10 - w[1], 4, 2, Color("ffcf7a", 0.75 + 0.25 * sin(t * 2.0 + float(w[0]))))


func _farm(foot: float) -> void:
	_box(-8, foot - 14, 656, 14, INK)
	for i in 40:
		var h := 8 + (i * 7) % 5 * 2
		_box(8 + i * 16, foot - 14 - h, 2, h, INK)
		_box(4 + i * 16, foot - 14 - h + 4, 10, 2, INK)
	if str(info["sky"]) == "aurora":         # the green light, going along the rows
		var x := snappedf(-20.0 + 700.0 * t / LENGTH, 2.0)
		for r in [22, 14, 6]:
			_box(x - r, foot - 24 - r / 2, r * 2, r, Color(0.45, 1.0, 0.6, 0.2 if r > 6 else 0.9))


func _forest(foot: float) -> void:
	_box(-8, foot - 8, 656, 8, INK)
	for i in 34:
		var x := i * 20 - 6
		var h := 28 + (i * 13) % 7 * 5
		for row in range(0, h, 4):
			var w := 2 + int(row * 0.45 / 2.0) * 2
			_box(x + 10 - w / 2.0, foot - 8 - h + row, w, 4, INK)


# Meteors, one after another, each with a flash where it lands.
func _falling() -> void:
	for i in 9:
		var k := (t - 0.7 - i * 0.5) / 0.7
		var land_x := 60.0 + (i * 211) % 560
		if k > 0.0 and k < 1.0:
			var at := Vector2(land_x + 150 * (1.0 - k), STRIP.position.y + 110 * k)
			for n in 18:
				var p := (at + Vector2(3.0, -2.2) * n * 1.4).snapped(Vector2(2, 2))
				if p.y > STRIP.position.y:
					_box(p.x, p.y, 4 if n < 3 else 2, 4 if n < 3 else 2, Color(1.0, 0.95 - n * 0.03, 0.8 - n * 0.035, 1.0 - n / 18.0))
		elif k >= 1.0 and k < 1.6:
			var glow := 1.0 - (k - 1.0) / 0.6
			for w in [60, 36, 16]:
				_box(land_x - w / 2.0, STRIP.end.y - 10 - w / 3.0, w, w / 3.0, Color(1.0, 0.7, 0.35, glow * 0.35))


# Green light in folds across the whole sky.
func _curtains() -> void:
	for x in range(0, 640, 4):
		var fold := sin(x * 0.021 + t * 0.7) + 0.6 * sin(x * 0.047 - t * 0.9)
		var top := snappedf(STRIP.position.y + 22 + fold * 9.0, 2.0)
		var glow := 0.55 + 0.45 * sin(x * 0.09 + t * 1.3)
		for n in 7:
			_box(x, top + n * 8, 4, 8, Color(0.3 + n * 0.05, 1.0 - n * 0.07, 0.62 + n * 0.04, glow * 0.36 * (1.0 - n / 7.0)))


# A hauler going over in a hurry, and what it loses.
func _crates() -> void:
	var x := snappedf(-80.0 + 260.0 * t, 2.0)
	for b in [[0, 0, 60, 12], [8, -4, 20, 4], [60, 2, 12, 8]]:
		_box(x + b[0], STRIP.position.y + 24 + b[1], b[2], b[3], Color("46506e"))
	_box(x - 10, STRIP.position.y + 28, 10, 4, Color(1.0, 0.72, 0.4, 0.8))
	for i in 4:
		var k := (t - 0.9 - i * 0.32) / 1.5
		if k > 0.0 and k < 1.0:
			var at := Vector2(150.0 + i * 84 + 60 * k, STRIP.position.y + 34 + 80 * k * k).snapped(Vector2(2, 2))
			_box(at.x, at.y, 10, 10, Color("8a5a36"))
			_box(at.x, at.y + 4, 10, 2, Color("4fb0a5"))


func _ship() -> void:
	var k := clampf(t / 3.0, 0.0, 1.0)
	var gone := clampf((t - 4.2) / 2.0, 0.0, 1.0)
	var at := Vector2(500 - 60 * k - 260 * gone * gone, STRIP.position.y + 14 + 44 * k - 60 * gone).snapped(Vector2(2, 2))
	for b in [[0, 6, 44, 6], [8, 2, 24, 4], [12, 12, 28, 2], [40, 2, 8, 6]]:
		_box(at.x + b[0], at.y + b[1], b[2], b[3], Color("46506e"))
	_box(at.x + 46, at.y + 8, 4, 2, Color(0.55, 0.8, 1.0, 0.5 + 0.4 * sin(t * 9.0)))


# ---------------------------------------------------------------- words, in the datapad's bitmap fonts

func _width(s: String, font: String) -> float:
	var w := 0.0
	for i in s.length():
		w += int(Pad.FONTS[font].advance[clampi(s.unicode_at(i) - 32, 0, 94)])
	return w


func _wrap(s: String, limit: float) -> Array:
	var rows: Array = [""]
	for word in s.split(" "):
		var longer: String = word if rows[-1] == "" else rows[-1] + " " + word
		if _width(longer, "body") > limit:
			rows.append(word)
		else:
			rows[-1] = longer
	return rows


func _text_c(y: float, s: String, font: String, col: Color) -> void:
	var f: Dictionary = Pad.FONTS[font]
	var atlas: Texture2D = Pad.TEXTURES["f_" + font]
	var x := roundf(320 - _width(s, font) / 2.0)
	for i in s.length():
		var n := clampi(s.unicode_at(i) - 32, 0, 94)
		over.draw_texture_rect_region(atlas, Rect2(x, y, int(f.cw), int(f.ch)),
			Rect2((n % 16) * int(f.cw), floori(n / 16.0) * int(f.ch), int(f.cw), int(f.ch)), col)
		x += int(f.advance[n])

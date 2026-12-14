extends RefCounted
## A recorder plate joins two levels. The unique line from IN to OUT
## is visible in the trace and in the numbers cut into both edges.
const WAVES := {
	10: [[3, 1, 6, 4], [2, 0, 1], "The old lift"],
	20: [[6, 2, 5, 3, 1], [1, 3, 0, 2], "The root bed"],
	30: [[2, 7, 4, 1, 5, 3], [3, 2, 4, 1, 0], "The spillway"],
	40: [[4, 1, 5, 7, 3, 6, 2], [5, 3, 1, 0, 2, 4], "The other shore"]
}
const CREAM := "#ffe6b0"
const GLASS := "#abfeec"
const NEON := "#64d5bd"
const BEAT := 0.29
const PANEL := preload("res://art/story/soundings.png")

var level := 0
var strip := []
var selected := -1
var suggesting := false
var elapsed := -1.0
var last_beat := -1


func open(pad, n: int) -> void:
	if not WAVES.has(n):
		return
	level = n
	strip = WAVES[n][1].duplicate()
	elapsed = -1.0
	last_beat = -1
	selected = -1
	suggesting = false
	pad.extra_textures["tide_recorder"] = PANEL
	pad.show_page("Soundings")
	pad._focus_id = "plate/0"
	pad.refresh()


func number(index: int, edge: int) -> int:
	if index < 0:
		return WAVES[level][0][0]
	if index >= strip.size():
		return WAVES[level][0][-1]
	return WAVES[level][0][int(strip[index]) + edge]


func joins(i: int) -> bool:
	return number(i - 1, 1) == number(i, 0)


func solved() -> bool:
	if strip.is_empty():
		return false
	for i in strip.size() + 1:
		if not joins(i):
			return false
	return true


func hint() -> Array:
	for i in strip.size():
		if not joins(i):
			for other in range(i + 1, strip.size()):
				if number(other, 0) == number(i - 1, 1):
					return [i, other]
	return []


func action(pad, cmd: String) -> void:
	if elapsed >= 0:
		return
	match cmd:
		"hint":
			selected = -1
			suggesting = not suggesting
		"reset":
			open(pad, level)
		"record":
			if solved():
				elapsed = 0.0
				selected = -1
				suggesting = false
				pad._hover_id = ""
				pad._focus_id = ""
		_:
			if not cmd.is_valid_int():
				return
			var i := cmd.to_int()
			if i < 0 or i >= strip.size():
				return
			if i == selected:
				selected = -1
			elif selected < 0:
				selected = i
			else:
				var first = strip[selected]
				strip[selected] = strip[i]
				strip[i] = first
				selected = -1
				suggesting = false
				if solved():
					pad.ui_sound.emit("relic_place")
					pad._focus_id = "plate/record"
				else:
					pad.ui_sound.emit("inv_drop")


func back(pad) -> void:
	if elapsed >= 0:
		return
	if selected >= 0 or suggesting:
		selected = -1
		suggesting = false
		pad.refresh()
	else:
		pad.show_page("HUD")


func tick(pad, delta: float) -> void:
	if elapsed < 0:
		return
	elapsed += delta
	var beat := floori(elapsed / BEAT)
	if beat > strip.size():
		elapsed = -1.0
		pad.show_page("HUD")
		pad.sounding_recorded.emit(level)
		return
	if beat != last_beat:
		last_beat = beat
		pad.sounding_note.emit(number(beat, 0))
	pad.refresh()


func _center(pad, x: int, y: int, s: String, font: String, col: String) -> void:
	pad._txt(x - int(pad._width(s, font) * 0.5), y, s, font, col)


func _notch(n: int) -> int:
	return 161 + 20 * (n - 1)


func _plug(pad, x: int, n: int, on: bool, terminal := false) -> void:
	var y := _notch(n)
	var hue := GLASS if on else CREAM
	var ink := "#123341" if on else "#452534"
	var w := 22 if terminal else 18
	var left := x - w / 2
	pad._rect(left - 1, y - 10, w + 2, 21, "#111528")
	pad._rect(left, y - 9, w, 19, ink)
	pad._bevel(left, y - 9, w, 19, hue, "#466975" if on else "#c38050")
	_center(pad, x, y - 9, str(n), "strong", hue)


func _plate(pad, i: int, w: int, helping: bool) -> void:
	var x := 144 + w * i
	var held := i == selected
	var lit := held or helping
	var both := joins(i) and joins(i + 1)
	var trace := CREAM if lit else (GLASS if both else "#80cfcd")
	pad._rect(x + 1, 150, w - 2, 143, "#674051" if held else ("#194358" if both else "#222c4a"))
	pad._bevel(x + 1, 150, w - 2, 143, trace if lit else "#45577a", "#141a30")
	for row in 7:
		pad._rect(x + 3, _notch(row + 1), w - 6, 1, "#835a5c" if held else "#31455c")
	for j in range(10, w - 4, 10):
		pad._rect(x + j, 153, 1, 137, "#ae879629")
	var left := number(i, 0)
	var right := number(i, 1)
	# Scribe the wave in short stair steps. Taper its tremor near the contacts.
	var prev := _notch(left)
	for j in range(16, w - 13, 2):
		var t := clampf(float(j - 16) / float(w - 32), 0.0, 1.0)
		var noise := sin(PI * t) * sin(PI * (3.0 + float(strip[i])) * t) * 7.0
		var y := roundi(lerpf(_notch(left), _notch(right), t * t * (3.0 - 2.0 * t)) + noise)
		var top := mini(prev, y)
		var dy := absi(y - prev)
		var read := elapsed >= 0 and (float(i) + t) * BEAT < elapsed
		pad._rect(x + j - 1, top - 1, 4, dy + 4, "#efffed49" if read else "#69cebd26")
		pad._rect(x + j, top, 2, dy + 2, "#fff4bb" if read else trace)
		prev = y
	_plug(pad, x + 10, left, joins(i))
	_plug(pad, x + w - 10, right, joins(i + 1))
	if lit:
		pad._outline(x + 1, 150, w - 2, 143, "#ffdf99")
		pad._rect(x + w / 2 - 10, 151, 20, 3, "#ffdf99")
		pad._rect(x + w / 2 - 10, 289, 20, 3, "#ffdf99")
	if elapsed < 0:
		pad._hit("plate/" + str(i), x, 150, w, 143)


func _key(pad, id: String, x: int, w: int, caption: String, on := false) -> void:
	var l := x - w / 2
	pad._rect(l, 341, w, 23, "#151933")
	pad._rect(l + 1, 342, w - 2, 20, "#276467" if on else "#353853")
	pad._bevel(l + 1, 342, w - 2, 20, "#91ddbd" if on else "#939ca9", "#231e36")
	_center(pad, x, 344, caption, "label", GLASS if on else "#fff2ce")
	pad._hit(id, l, 341, w, 23)


func draw(pad) -> void:
	pad._rect(
		pad._bounds.position.x, pad._bounds.position.y, pad._bounds.size.x, pad._bounds.size.y, "#100f26bd"
	)
	pad._rect(92, 54, 591, 344, "#0f1128aa")
	pad._img("tide_recorder", 80, 40, 608, 352)
	pad._txt(159, 67, "Tide recorder", "mid", CREAM)
	pad._txt(312, 72, "FLOOR %02d" % level, "micro", GLASS)
	pad._txt(312, 84, str(WAVES[level][2]), "label", "#bed5db")
	var n := strip.size()
	var done := solved()
	var progress := 0
	for i in n + 1:
		if joins(i):
			progress += 1
		var dx := 440 + (142 * i) / n
		pad._rect(dx - 5, 75, 11, 14, "#112339")
		pad._rect(dx - 4, 76, 9, 12, NEON if joins(i) else "#735268")
		pad._rect(dx - 2, 78, 5, 3, GLASS if joins(i) else "#ffa57e")
		if joins(i):
			pad._rect(dx - 2, 84, 5, 2, GLASS)
	_center(
		pad,
		384,
		114,
		"Swap two plates to match the numbers on every seam, including the ends.",
		"label",
		"#362437"
	)
	var tips := hint() if suggesting else []
	for i in n:
		_plate(pad, i, 480 / n, tips.has(i))
	_plug(pad, 126, number(-1, 1), joins(0), true)
	_plug(pad, 641, number(n, 0), joins(n), true)
	if elapsed >= 0:
		var cursor := 144 + clampi(roundi(480.0 * elapsed / (n * BEAT)), 0, 479)
		pad._rect(cursor - 1, 151, 3, 141, "#fff3b588")
	var feedback := "Choose a plate, then choose its partner."
	if not tips.is_empty():
		feedback = "Try swapping the two plates marked in gold."
	elif selected >= 0:
		feedback = "Choose another plate, or pick the same one to release it."
	if done:
		feedback = "The line is whole. Record the signal."
	if elapsed >= 0:
		feedback = "Listening to the rock..."
	pad._txt(134, 318, feedback, "label", GLASS if done else CREAM)
	pad._txt(543, 320, "%d / %d LINKS" % [progress, n + 1], "micro", GLASS)
	if elapsed < 0:
		_key(pad, "back", 183, 112, "Leave")
		_key(pad, "plate/reset", 386, 102, "Start over")
		if done:
			_key(pad, "plate/record", 575, 132, "Record", true)
		else:
			_key(pad, "plate/hint", 575, 132, "Hide hint" if suggesting else "Show hint", true)

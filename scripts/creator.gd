extends CanvasLayer
# The "who are you?" screen (24 Nov: redrawn in the Terran datapad style of the other screens, ui/ship_screen.gd,
# and the clothes are back). Type your name (residents use it), pick a gender (pronouns only; one body for
# everyone), a top and a bottom, and the hair,
# eye, skin and clothes colours, and (24 Nov) the hairstyle again.
# Shown at the start of a new game, and again from the wardrobe in your apartment.
#   - Left: stand, walk or run from four sides (Tab) and browse the styles or mix a colour.
#   - Right: the choices. Click a line's arrows (or Up / Down then Left / Right) to change it. The Name line takes
#     typing: click it (or press Enter on it) and type; Enter, Tab or a click elsewhere finishes.
#   - Shuffle (R) picks random clothes and colours; Starter look (Home) puts the gender's own back; Start / Done
#     (E or Enter) keeps it. Esc leaves the wardrobe without changing anything.
# main.gd passes key presses here while it is open; clicks come straight to the screen.

const WalkCycle = preload("res://scripts/walk_cycle.gd")
const PilotMotion = preload("res://scripts/pilot_motion.gd")
const MakerScript = preload("res://scripts/player_maker.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")

# What each line of the screen changes: [key in the look, label]
const ROWS := [
	["name", "Name"], ["body", "Gender"], ["hair", "Hair"], ["tops", "Top"], ["bottoms", "Bottom"],
	["hairColor", "Hair colour"], ["eyeColor", "Eyes"], ["skinColor", "Skin"],
	["topColor", "Top colour"], ["bottomColor", "Bottom colour"],
]
const ROW_H := 28.0
const SLIDER_STEPS := 32
const AXES := ["HUE", "SATURATION", "LIGHTNESS"]

var world                    # main.gd
var maker                    # scripts/player_maker.gd
var open := false
var look := {}
var row := 0
var first_time := false
var skip_intro := false     # a new game: start on the first morning, without the prologue (Stardew-style, 29 Nov)
var screen: ShipScreen

var _before := {}            # the look the wardrobe opened with (Esc puts it back)
var _sheet: Texture2D
var _walking := true
var _running := false
var _samples: Texture2D
var _sample_key := ""
var _time := 0.0
var _drag := -1              # the slider being dragged (0 hue, 1 saturation, 2 lightness), -1 none
var _sliders: Array = []     # [axis, Rect2] of each slider bar as last drawn
var _typing := false         # keys go into the name


func _ready() -> void:
	layer = 14
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	visible = false


func show_for(start_look: Dictionary, is_first_time: bool) -> void:
	look = maker.tidy(start_look)
	_before = look.duplicate()
	first_time = is_first_time
	row = 0
	_set_preview("walk")
	_drag = -1
	# a new crew member starts by typing their name
	_typing = first_time and str(look.get("name", "")) == ""
	open = true
	visible = true
	_refresh()
	screen.redraw()


func _refresh() -> void:
	_sheet = maker.sheet(look)
	_samples = null


func _process(delta: float) -> void:
	_time += delta
	if not open:
		visible = false
		return
	visible = true
	if _drag >= 0:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_slide_to(_drag, screen.mouse.x)
		else:
			_drag = -1
	screen.redraw()


# ---------------------------------------------------------------- changing things

func _change(index: int, by: int) -> void:
	var key: String = ROWS[index][0]
	if key == "name":
		_typing = true
		return
	if key == "body":
		# the other gender's starter hair and clothes, keeping any colours already picked
		var n: int = maker.option_count(key)
		var next: int = (int(look[key]) + by + n) % n
		var colours := {}
		for k in MakerScript.PALETTES:
			colours[k] = look[k]
		var name_kept: String = str(look.get("name", ""))
		look = maker.defaults(next)
		look["name"] = name_kept
		if not (first_time and _starter_colours(colours, 1 - next)):
			look.merge(colours, true)
	elif MakerScript.NAMES.has(key):
		look[key] = posmod(int(look[key]) + by, maker.choice_count(key))
	else:
		var colours: Array = MakerScript.PALETTES[key]
		var at: int = colours.find(look[key])
		look[key] = colours[(maxi(at, 0) + by + colours.size()) % colours.size()]
	world.sfx("click", 1.2, -6.0)
	_refresh()


func _starter_colours(colours: Dictionary, body: int) -> bool:
	var starter: Dictionary = maker.defaults(body)
	for k in colours:
		if colours[k] != starter[k]:
			return false
	return true


func _shuffle() -> void:
	# Shuffle changes the hairstyle, clothes and colours; the name and gender stay as chosen.
	var keep_body: int = int(look.get("body", 0))
	var name_kept: String = str(look.get("name", ""))
	look = maker.random_look()
	look["body"] = keep_body
	look["name"] = name_kept
	look = maker.tidy(look)
	world.sfx("click", 0.9)
	_refresh()


func _use_starter() -> void:
	var name_kept: String = str(look.get("name", ""))
	look = maker.defaults(int(look.body))
	look["name"] = name_kept
	world.sfx("click", 1.2, -6.0)
	_refresh()


# The prologue can be skipped on a new game, but not by a co-op guest (who never sees it anyway).
func _can_skip() -> bool:
	return first_time and not (world.link != null and world.link.is_guest())


func _finish() -> void:
	_typing = false
	look["name"] = MakerScript.clean_name(str(look.get("name", "")))
	open = false
	visible = false
	_drag = -1
	world.sfx("quest", 1.2)
	world.set_appearance(look)


func _leave() -> void:
	look = _before
	open = false
	visible = false
	_drag = -1
	world.sfx("click", 0.9)


# While the name is being typed, every key goes to it first (before main.gd's own keys such as music).
func _input(event: InputEvent) -> void:
	if not open or not _typing:
		return
	# Not while the title screen is over this one (a new game has both up): its keys aren't for your name. Typing
	# the host's address on the Co-op page was naming the character instead (Zachary and Loki, 29 Nov).
	if world != null and world.title != null and is_instance_valid(world.title) and world.title.open:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	var name_now: String = str(look.get("name", ""))
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_ESCAPE:
			_typing = false
			look["name"] = MakerScript.clean_name(name_now)
			if key.keycode == KEY_TAB:
				row = 1
			return
		KEY_UP, KEY_DOWN:
			_typing = false
			look["name"] = MakerScript.clean_name(name_now)
			row = (row + (1 if key.keycode == KEY_DOWN else ROWS.size() - 1)) % ROWS.size()
			return
		KEY_BACKSPACE:
			if name_now.length() > 0:
				look["name"] = name_now.substr(0, name_now.length() - 1)
			return
	if key.unicode > 31 and name_now.length() < MakerScript.NAME_MAX:
		var c := String.chr(key.unicode)
		if MakerScript.clean_name("a" + c) != "a" or c == " ":
			look["name"] = name_now + c
			world.sfx("click", 1.4, -12.0)


func handle_input(event: InputEvent) -> void:
	if _typing:
		return
	if event.is_action_pressed("move_up", true):
		row = (row + ROWS.size() - 1) % ROWS.size()
	elif event.is_action_pressed("move_down", true):
		row = (row + 1) % ROWS.size()
	elif event.is_action_pressed("move_left", true):
		_change(row, -1)
	elif event.is_action_pressed("move_right", true):
		_change(row, 1)
	elif event.is_action_pressed("interact"):
		if ROWS[row][0] == "name":
			_typing = true
		else:
			_finish()
	elif event.is_action_pressed("cancel") and not first_time:
		_leave()
	else:
		var key_event := event as InputEventKey
		if key_event != null and key_event.pressed and not key_event.echo:
			match key_event.physical_keycode:
				KEY_TAB:
					if _walking and PilotMotion.walk_texture(_sheet) != null:
						_set_preview("run")
					else:
						_set_preview("stand" if _walking or _running else "walk")
				KEY_R:
					_shuffle()
				KEY_HOME:
					_use_starter()
				KEY_ENTER, KEY_KP_ENTER:
					if ROWS[row][0] == "name":
						_typing = true
					else:
						_finish()


# Clicks reach the screen directly (ui/ship_screen.gd); main.gd's own click handling leaves them be.
func handle_click(_button: int) -> void:
	pass


func _click(id: String, at: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_RIGHT and not first_time:
		_leave()
		return
	if button != MOUSE_BUTTON_LEFT:
		return
	if _typing and id != "row/0":
		_typing = false
		look["name"] = MakerScript.clean_name(str(look.get("name", "")))
	var parts := id.split("/")
	match parts[0]:
		"row":
			row = parts[1].to_int()
			if ROWS[row][0] == "name":
				_typing = true
		"prev":
			row = parts[1].to_int()
			_change(row, -1)
		"next":
			row = parts[1].to_int()
			_change(row, 1)
		"preview":
			_set_preview(parts[1])
			world.sfx("click", 1.2, -6.0)
		"style":
			var style_key: String = ROWS[row][0]
			if style_key in MakerScript.CLOTHES and style_key == parts[1]:
				_change(row, int(parts[2]) - int(look[style_key]))
		"swatch":
			var key := _color_key()
			if key != "":
				look[key] = str(MakerScript.PALETTES[key][parts[1].to_int()])
				world.sfx("click", 1.2, -6.0)
				_refresh()
		"slider":
			_drag = parts[1].to_int()
			_slide_to(_drag, at.x)
		"shuffle":
			_shuffle()
		"starter":
			_use_starter()
		"skip":
			skip_intro = not skip_intro
			world.sfx("click", 1.2, -6.0)
			_refresh()
		"start":
			_finish()
		"cancel":
			_leave()


func _color_key() -> String:
	var key: String = ROWS[row][0]
	return key if MakerScript.PALETTES.has(key) else ""


func _slide_to(axis: int, x: float) -> void:
	for s in _sliders:
		if int(s[0]) == axis:
			var r: Rect2 = s[1]
			_set_color_axis(axis, clampf((x - r.position.x) / r.size.x, 0.0, 1.0))
			return


func _set_color_axis(axis: int, value: float) -> void:
	var key: String = _color_key()
	if key.is_empty():
		return
	var color: Color = Color.html(look[key])
	var hsv := Vector3(color.h, color.s, color.v)
	hsv[axis] = clampf(value, 0.0, 1.0)
	var result: String = "#" + Color.from_hsv(hsv.x, hsv.y, hsv.z).to_html(false)
	if result != look[key]:
		look[key] = result
		_refresh()


# ---------------------------------------------------------------- drawing

func _paint() -> void:
	var s := screen
	s.case_fill("New crew" if first_time else "Wardrobe")
	var top := 34.0
	var bottom: float = s.page.y - 44.0
	var right_w := 300.0
	var left := Rect2(12, top, s.page.x - right_w - 34.0, bottom - top)
	var choices := Rect2(left.end.x + 10.0, top, s.page.x - left.end.x - 22.0, bottom - top)
	s.panel(left, "crew", "Who are you?" if first_time else "A change of look")
	var can_run := _sheet != null and PilotMotion.walk_texture(_sheet) != null
	var right := left.end.x - (53 if can_run else 0)
	s.button("preview/stand", Rect2(right - 111, top + 2, 49, 17), "Stand", not _walking and not _running, "micro")
	s.button("preview/walk", Rect2(right - 58, top + 2, 49, 17), "Walk", _walking, "micro")
	if can_run:
		s.button("preview/run", Rect2(left.end.x - 58, top + 2, 49, 17), "Run", _running, "micro")
	_paint_preview(Rect2(left.position.x + 8, left.position.y + 30, left.size.x - 16, 180))
	var under := Rect2(left.position.x + 8, left.position.y + 218, left.size.x - 16, left.end.y - left.position.y - 226)
	if _color_key() != "":
		_paint_colour(under)
	elif ROWS[row][0] in MakerScript.CLOTHES:
		_paint_samples(under, ROWS[row][0])
	else:
		_paint_tips(under)
	s.panel(choices, "skills", "Your look")
	_paint_rows(choices)
	# the bottom row
	s.shift(s.bottom_left())
	var hint := "Type your name; Enter when done. Residents will call you by it." if _typing else "Up / Down choose a line, Left / Right change it. R shuffles."
	s.text_fit(61, ShipScreen.STATUS_Y, 360, hint, "label", ShipScreen.INK)
	s.shift(s.bottom_right())
	s.button("shuffle", Rect2(355, 388, 84, 22), "Shuffle")
	s.button("starter", Rect2(445, 388, 104, 22), "Starter look")
	if not first_time:
		s.button("cancel", Rect2(555, 388, 64, 22), "Cancel")
	elif _can_skip():
		s.button("skip", Rect2(555, 388, 64, 22), "SKIP INTRO", skip_intro, "micro")   # (micro: fits the Cancel slot)
	s.solid_button("start", Rect2(625, 388, 82, 22), "Start" if first_time else "Done")
	s.shift(Vector2.ZERO)


func _set_preview(mode: String) -> void:
	_walking = mode == "walk"
	_running = mode == "run"
	_time = 0.0


# The same frame order and travel speed as the player on the station.
func _paint_preview(r: Rect2) -> void:
	var s := screen
	s.scope(r, 1)
	if _sheet == null:
		return
	var preview := PilotMotion.walk_texture(_sheet)
	var step := 0
	if _running and preview != null:
		step = PilotMotion.Art.RUN - 1 + WalkCycle.pose(int(_time * PilotMotion.RUN_BEATS), 5)
	elif _walking:
		step = WalkCycle.pose(int(_time * PilotMotion.WALK_BEATS), WalkCycle.rows(_sheet))
	elif preview != null:
		step = PilotMotion.idle_row(_time)
	if preview == null:
		preview = _sheet
	var fw: float = preview.get_width() / 4.0
	var fh: float = fw * 2.0
	var cell_w: float = r.size.x / 4.0
	var k: float = s.fit_scale(Vector2(fw, fh), Vector2(cell_w - 8.0, r.size.y - 30.0), 4.0)
	var names := ["FRONT", "BACK", "LEFT", "RIGHT"]
	for d in 4:
		var cx: float = r.position.x + cell_w * (d + 0.5)
		var size := Vector2(fw, fh) * k
		var at: Vector2 = s.snap(Vector2(cx - size.x * 0.5, r.end.y - 20.0 - size.y))
		s.texture(preview, Rect2(at, size), Rect2(d * fw, step * fh, fw, fh))
		s.text_center(cx, r.end.y - 15.0, names[d], "micro", ShipScreen.SCOPE_TEXT)


func _paint_samples(r: Rect2, key: String) -> void:
	var s := screen
	if _samples == null or key != _sample_key:
		_samples = maker.samples(key, look)
		_sample_key = key
	var chosen := int(look[key])
	var choices: int = maker.choice_count(key)
	var label: String = {"hair": "HAIRSTYLES", "tops": "TOPS", "bottoms": "BOTTOMS"}[key]
	s.text(r.position.x, r.position.y + 2, label, "micro", ShipScreen.MUTED)
	s.text_right(r.end.x, r.position.y + 2, "%d / %d" % [chosen + 1, choices], "micro", ShipScreen.MUTED)
	var y_range: Vector2 = {"hair": Vector2(1, 35), "tops": Vector2(21, 16), "bottoms": Vector2(29, 18)}[key]
	var area := Vector2(16 if key == "bottoms" else 20, y_range.y)
	var width := r.size.x / choices
	var height := minf(68.0, r.size.y - 41.0)
	var hovered := -1
	for i in choices:
		var slot := Rect2(r.position.x + width * i + 1, r.position.y + 18, width - 3, height)
		if s.hovering(slot):
			hovered = i
		s.frame(slot, Color("eed1ad") if chosen == i else ShipScreen.FACE_TOP)
		if chosen == i or hovered == i:
			s.outline(slot, ShipScreen.ORANGE, 2 if chosen == i else 1)
		var size := area * s.fit_scale(area, slot.size - Vector2(2, 4))
		var pos := s.snap(slot.get_center() - size * 0.5)
		s.texture(_samples, Rect2(pos, size), Rect2(i * 24 + (24 - area.x) * 0.5, y_range.x, area.x, area.y))
		s.hit("style/%s/%d" % [key, i], slot)
	var y := r.position.y + height + 23
	s.text(r.position.x, y, MakerScript.NAMES[key][hovered if hovered >= 0 else chosen], "label", ShipScreen.INK)
	s.text_right(r.end.x, y, "Tab to switch preview", "micro", ShipScreen.MUTED)


func _paint_tips(r: Rect2) -> void:
	var s := screen
	var y: float = r.position.y + 4.0
	s.text(r.position.x, y, "CLOTHES AND COLOURS", "micro", ShipScreen.MUTED)
	y += 16.0
	y = s.wrap_text(r.position.x, y, r.size.x, "Pick a hairstyle, a top and a bottom, then their colours. Choose a colour line to mix your own shade.", "body", ShipScreen.INK, 17.0)
	y += 6.0
	s.wrap_text(r.position.x, y, r.size.x, "You can change your look any time at the wardrobe in your apartment.", "label", ShipScreen.MUTED, 15.0)


# For a colour line: its preset swatches, then hue, saturation and lightness sliders.
func _paint_colour(r: Rect2) -> void:
	var s := screen
	var key := _color_key()
	var current := Color.html(look[key])
	s.text(r.position.x, r.position.y + 2.0, str(ROWS[row][1]).to_upper(), "micro", ShipScreen.MUTED)
	s.text_right(r.end.x, r.position.y + 2.0, str(look[key]).to_upper(), "micro", ShipScreen.MUTED)
	var colours: Array = MakerScript.PALETTES[key]
	var x: float = r.position.x
	var y: float = r.position.y + 16.0
	for i in colours.size():
		var sw := Rect2(x, y, 18, 18)
		var chosen: bool = str(colours[i]) == str(look[key])
		s.rect(sw, Color.html(colours[i]))
		s.outline(sw, ShipScreen.ORANGE if chosen else Color("8f877a"), 2.0 if chosen else 1.0)
		if s.hovering(sw) and not chosen:
			s.outline(sw.grow(1.0), ShipScreen.ORANGE)
		s.hit("swatch/%d" % i, sw)
		x += 22.0
		if x + 18.0 > r.end.x:
			x = r.position.x
			y += 22.0
	y += 30.0
	var values := [current.h, current.s, current.v]
	_sliders.clear()
	for axis in 3:
		s.text(r.position.x, y, AXES[axis], "micro", ShipScreen.MUTED)
		var bar := Rect2(r.position.x + 78.0, y + 1.0, r.size.x - 82.0, 9.0)
		var seg: float = bar.size.x / SLIDER_STEPS
		for i in SLIDER_STEPS:
			var t: float = (i + 0.5) / SLIDER_STEPS
			var shade: Color
			if axis == 0:
				shade = Color.from_hsv(t, 0.8, 0.9)
			elif axis == 1:
				shade = Color.from_hsv(current.h, t, maxf(current.v, 0.3))
			else:
				shade = Color.from_hsv(current.h, current.s, t)
			s.rect(Rect2(bar.position.x + i * seg, bar.position.y, ceilf(seg), bar.size.y), shade)
		s.outline(bar, Color("8f877a"))
		var knob: float = bar.position.x + float(values[axis]) * bar.size.x
		s.rect(Rect2(knob - 2.0, bar.position.y - 3.0, 4.0, bar.size.y + 6.0), ShipScreen.INK)
		s.rect(Rect2(knob - 1.0, bar.position.y - 2.0, 2.0, bar.size.y + 4.0), ShipScreen.IVORY)
		var grab := bar.grow_individual(4.0, 5.0, 4.0, 5.0)
		_sliders.append([axis, grab])
		s.hit("slider/%d" % axis, grab)
		y += 22.0


# The choices, one line each: the name, and the choice between arrows.
func _paint_rows(r: Rect2) -> void:
	var s := screen
	var y: float = r.position.y + 30.0
	for i in ROWS.size():
		var key: String = ROWS[i][0]
		var line := Rect2(r.position.x + 6.0, y, r.size.x - 12.0, ROW_H - 4.0)
		if i == row:
			s.frame(line, Color("f0d4b9"), Color("c3b8a5"), Color("f9e8d2"), Color("bd8b67"))
		elif s.hovering(line):
			s.frame(line, Color("f7f3ea"), Color("d5cfc1"), Color("fffdf6"), Color("e3ddd0"))
		s.hit("row/%d" % i, line)
		s.text(line.position.x + 8.0, line.position.y + 5.0, str(ROWS[i][1]), "label", ShipScreen.INK if i == row else ShipScreen.MUTED)
		var value_x: float = line.position.x + 104.0
		var value_w: float = line.end.x - value_x - 30.0
		if key == "name":
			# a text box instead of arrows
			var box := Rect2(value_x - 2.0, line.position.y + 2.0, line.end.x - value_x - 2.0, line.size.y - 4.0)
			s.frame(box, ShipScreen.IVORY, ShipScreen.ORANGE if _typing else Color("c3b8a5"), Color("fffdf7"), Color("e6dcc6"))
			var shown: String = str(look.get("name", ""))
			if shown == "" and not _typing:
				s.text(box.position.x + 6.0, line.position.y + 5.0, "Type a name", "label", Color("a8a69e"))
			else:
				s.text(box.position.x + 6.0, line.position.y + 5.0, shown, "label", ShipScreen.INK)
			if _typing and int(_time * 2.0) % 2 == 0:
				s.rect(Rect2(box.position.x + 7.0 + s.width(shown, "label"), line.position.y + 5.0, 1.0, 13.0), ShipScreen.INK)
			y += ROW_H
			continue
		s.button("prev/%d" % i, Rect2(value_x - 2.0, line.position.y + 2.0, 20.0, line.size.y - 4.0), "<")
		s.button("next/%d" % i, Rect2(line.end.x - 24.0, line.position.y + 2.0, 20.0, line.size.y - 4.0), ">")
		var mid := Rect2(value_x + 22.0, line.position.y, value_w - 22.0, line.size.y)
		if key == "body":
			s.text_center(mid.get_center().x, line.position.y + 5.0, str(MakerScript.OPTIONS["body"][int(look["body"])]), "label", ShipScreen.INK)
		elif MakerScript.NAMES.has(key):
			var label: String = str(MakerScript.NAMES[key][int(look[key])])
			s.text_center(mid.get_center().x, line.position.y + 5.0, label, "label", ShipScreen.INK)
		else:
			var sw := Rect2(mid.get_center().x - 22.0, line.position.y + 5.0, 44.0, line.size.y - 10.0)
			s.rect(sw, Color.html(look[key]))
			s.outline(sw, Color("6f675c"))
		y += ROW_H

extends CanvasLayer
# Co-op: chat, and who is on the station with you (2 Dec 2026; the co-op doc's "In-game chat" and "Player list").
#
# Press C (Enter is the keyboard's use-and-talk key) and a panel opens in the bottom-left corner of the screen,
# flush to both edges (the hotbar starts to its right), in the datapad's paper and ochre: a row for each other
# player (where they are and what they're doing; the host also has Remove, pressed twice, which puts a guest off
# the station) with the hearts between the two of you under it (main.gd "the two players"), the last lines said,
# and a box to type in. Enter says it and closes; Esc or a click elsewhere
# closes. With the panel shut, each line said stays up on its own for a few seconds, and clicks pass through it.
# While you type your figure stands still (main.gd counts it as busy, like any menu) and every key is the text
# box's (main.gd _unhandled_input and the datapad's _input both stand aside); with two players the clock keeps
# running for your partner. It opens on foot, from a seat, with a line out and in the space views; not during a
# scene, a talk, or a datapad page.
#
# Made by scripts/net.gd (its `chat`); lines travel by net.gd _chat. Not run in Godot.

const MapData = preload("res://scripts/map_data.gd")
const PAPER := Color("f7f6f0")
const INK := Color("373b36")
const MUTED := Color("595e55")
const OCHRE := Color("a45736")
const WIDTH := 180.0             # the hotbar starts at 186 of the screen's 640
const KEEP := 9.0               # seconds a line stays up with the panel shut
const MAX_LINES := 8
const MAX_LETTERS := 160

var world                       # scripts/main.gd
var link                        # scripts/net.gd
var typing := false
var _panel: PanelContainer
var _who: VBoxContainer         # the other players (shown while the panel is open)
var _log: VBoxContainer
var _edit: LineEdit
var _lines: Array = []          # [Label, seconds left]
var _remove_asked := 0          # the player whose Remove has been pressed once


# A row of little hearts drawn in pixels: `lit` of `shown` filled in.
class HeartRow extends Control:
	const SHAPE := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	var lit := 0
	var shown := 8

	func _init(lit_now: int, shown_now: int) -> void:
		lit = lit_now
		shown = shown_now
		custom_minimum_size = Vector2(shown * 8, 7)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in shown:
			var tone := Color("ac5c36") if i < lit else Color("cfc8b8")
			for r in SHAPE.size():
				var line: String = SHAPE[r]
				for c in line.length():
					if line[c] == "#":
						draw_rect(Rect2(i * 8 + c, r, 1, 1), tone)


func setup(main, net) -> void:
	world = main
	link = net
	layer = 60
	_panel = PanelContainer.new()
	# the bottom-left corner of the screen, flush to both edges, growing upwards
	_panel.anchor_left = 0.0
	_panel.anchor_right = 0.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 0.0
	_panel.offset_right = WIDTH
	_panel.offset_top = 0.0
	_panel.offset_bottom = 0.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_who = VBoxContainer.new()
	_who.add_theme_constant_override("separation", 1)
	column.add_child(_who)
	_log = VBoxContainer.new()
	_log.add_theme_constant_override("separation", 1)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_log)
	_edit = LineEdit.new()
	_edit.max_length = MAX_LETTERS
	_edit.context_menu_enabled = false                 # no right-click menu: a click is the game's
	_edit.caret_blink = true
	_edit.placeholder_text = "Say something (Enter to send, Esc to close)"
	_edit.add_theme_font_size_override("font_size", 8)
	_edit.add_theme_color_override("font_color", INK)
	_edit.add_theme_color_override("font_placeholder_color", MUTED)
	_edit.add_theme_color_override("caret_color", OCHRE)
	_edit.add_theme_stylebox_override("normal", _box(Color("fffdf7"), OCHRE))
	_edit.add_theme_stylebox_override("focus", _box(Color("fffdf7"), OCHRE))
	_edit.text_submitted.connect(_on_said)
	column.add_child(_edit)
	_show_open(false)


func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	return style


func _show_open(on: bool) -> void:
	typing = on
	_edit.visible = on
	_who.visible = on
	# open, a click on the panel is the panel's; shut, clicks go through its lines to the world
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	# open: one paper panel with an ochre edge. Shut: no panel, each line on its own strip of paper.
	_panel.add_theme_stylebox_override("panel", _box(PAPER, OCHRE) if on else StyleBoxEmpty.new())
	for entry in _lines:
		(entry[0] as Label).visible = on or float(entry[1]) > 0.0


func open() -> void:
	if typing:
		return
	_remove_asked = 0
	_fill_who()
	_show_open(true)
	_edit.text = ""
	_edit.grab_focus()


func close() -> void:
	if not typing:
		return
	_edit.release_focus()
	_show_open(false)


func _on_said(text: String) -> void:
	close()
	link.send_chat(text)


func _input(event: InputEvent) -> void:
	if typing and event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


# A click anywhere off the panel shuts it (and isn't a click on the world).
func _unhandled_input(event: InputEvent) -> void:
	if typing and event is InputEventMouseButton and event.pressed:
		close()
		get_viewport().set_input_as_handled()


# A line somebody said. `fresh` false: an old line put back after the guest's morning reload (it shows with the
# panel open, and doesn't come up again on its own).
func say(who: String, colour: Color, text: String, fresh: bool = true) -> void:
	var line := Label.new()
	line.text = ("%s: %s" % [who, text]) if who != "" else text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(WIDTH - 8.0, 0)
	line.add_theme_font_size_override("font_size", 8)
	line.add_theme_color_override("font_color", INK)
	var strip := _box(PAPER, colour)
	strip.set_border_width_all(0)
	strip.border_width_left = 3                        # the speaker's colour down the left of their line
	line.add_theme_stylebox_override("normal", strip)
	line.visible = fresh or typing
	_log.add_child(line)
	_lines.append([line, KEEP if fresh else 0.0])
	while _lines.size() > MAX_LINES:
		(_lines.pop_front()[0] as Label).queue_free()


func _process(delta: float) -> void:
	visible = link != null and link.active() and world != null and (world.title == null or not world.title.open)
	if not visible:
		return
	for entry in _lines:
		entry[1] = float(entry[1]) - delta
		if not typing:
			(entry[0] as Label).visible = float(entry[1]) > 0.0
			(entry[0] as Label).modulate.a = clampf(float(entry[1]), 0.0, 1.0)
		else:
			(entry[0] as Label).modulate.a = 1.0
	if typing and Engine.get_process_frames() % 20 == 0:
		_fill_who()
	if typing and not link.together():
		close()


# The other players: where each is and what they're doing; the host can put a guest off the station.
func _fill_who() -> void:
	for child in _who.get_children():
		child.queue_free()
	for id in world.players:
		var ps = world.players[id]
		if ps == world.me:
			continue
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s: %s" % [world._player_called(int(id)), _where(ps)]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", OCHRE)
		row.add_child(label)
		if link.is_host():
			var out := Button.new()
			out.text = "Sure?" if _remove_asked == int(id) else "Remove"
			out.focus_mode = Control.FOCUS_NONE
			out.add_theme_font_size_override("font_size", 8)
			out.add_theme_color_override("font_color", INK)
			out.add_theme_stylebox_override("normal", _box(Color("f1eee7"), Color("aa917c")))
			out.add_theme_stylebox_override("hover", _box(Color("fffdf5"), OCHRE))
			out.add_theme_stylebox_override("pressed", _box(Color("deaa80"), OCHRE))
			out.pressed.connect(_on_remove.bind(int(id)))
			row.add_child(out)
		_who.add_child(row)
		# the hearts between the two of you (8, or 10 once you're partners)
		var pair: bool = world.bond_pair(int(id))
		var under := HBoxContainer.new()
		under.add_theme_constant_override("separation", 5)
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.add_child(HeartRow.new(int(world.bond_hearts(int(id))), int(world.BOND_HEARTS_PAIR if pair else world.BOND_HEARTS)))
		if pair:
			var note := Label.new()
			note.text = "Partners"
			note.add_theme_font_size_override("font_size", 8)
			note.add_theme_color_override("font_color", MUTED)
			under.add_child(note)
		_who.add_child(under)


func _where(ps) -> String:
	var area: String = str(ps.area)
	var place: String = str(MapData.AREAS.get(area, {}).get("title", "the caverns" if area.begins_with("cav") else area))
	if bool(ps.sleeping):
		return place + ", asleep"
	if bool(ps.in_scene):
		return place + ", in a scene"
	return place


func _on_remove(id: int) -> void:
	if _remove_asked != id:
		_remove_asked = id                             # once to ask, again to do it
		_fill_who()
		return
	_remove_asked = 0
	link.remove_guest(id)
	close()

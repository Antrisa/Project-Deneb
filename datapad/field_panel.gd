extends RefCounted
## The book uses the same native pixel grid, hit list and input focus as
## the rest of the datapad. The bridge supplies only the farmer's own pages.
const BOOK := preload("res://art/story/field_book.png")
const CLIPS := preload("res://art/story/field_clips.png")
const PLATES := preload("res://art/story/field_plates.png")
const INK := "#442d35"
const RED := "#914627"
const TEAL := "#1d4d52"
const LIGHT := "#ffeabd"

var info := {}
var leaf := 0
var parent := "Relics"
var return_focus := ""
var previous_detail := -1
var beat := -1
var elapsed := 0.0


func open(pad, from_job: bool) -> void:
	parent = pad.page
	previous_detail = pad.relic_detail
	return_focus = "book/journal" if from_job else "book/relic"
	beat = -1
	leaf = 0
	pad.extra_textures["notebook"] = BOOK
	pad.extra_textures["field_clips"] = CLIPS
	pad.extra_textures["field_plates"] = PLATES
	pad.show_page("Field book")
	if info.is_empty():
		return
	if from_job:
		for i in info.leaves.size():
			if info.leaves[i].status == "ready":
				leaf = i
				break
	elif pad.relic_index < pad.custodians.size():
		var pick: String = pad.custodians[pad.relic_index].get("id", "")
		for i in info.leaves.size():
			if info.leaves[i].id == pick:
				leaf = i
	pad._focus_id = "leaf/" + str(leaf)
	pad.ui_sound.emit("page_turn")
	pad.refresh()


func back(pad) -> void:
	beat = -1
	pad.show_page(parent)
	if parent == "Relics":
		pad.relic_detail = previous_detail
	pad._focus_id = return_focus
	pad.refresh()


func turn(pad, next: int) -> void:
	if info.is_empty() or next < 0 or next >= info.leaves.size():
		return
	beat = -1
	if leaf != next:
		pad.ui_sound.emit("page_turn")
	leaf = next
	pad._focus_id = "leaf/" + str(leaf)


func play(pad) -> void:
	if info.is_empty() or not info.leaves[leaf].has("sound"):
		return
	if beat >= 0:
		beat = -1
		return
	elapsed = 0.0
	beat = 0
	pad.field_note.emit(info.leaves[leaf].sound[0])


func tick(pad, delta: float) -> void:
	if beat < 0:
		return
	elapsed += delta
	var notes: Array = info.leaves[leaf].sound
	var delay := .56 if beat == notes.size() - 1 or (beat == 2 and notes.size() == 6) else .37
	if elapsed >= delay:
		elapsed -= delay
		beat += 1
		if beat >= notes.size():
			beat = -1
		else:
			pad.field_note.emit(notes[beat])
		pad.refresh()


func center(pad, x: int, y: int, s: String, font: String, col: String) -> void:
	pad._txt(x - int(pad._width(s, font) / 2), y, s, font, col)


func stamp(pad, idx: int, x: int, y: int, scale := 1) -> void:
	pad.commands.append(
		[
			"g",
			"field_clips",
			x - 10 * scale,
			y - 13 * scale,
			20 * scale,
			26 * scale,
			20 * idx,
			0,
			20,
			26,
			"#ffffff"
		]
	)


func _rule(pad, y: int) -> void:
	pad._rect(426, y, 256, 1, "#c7935c")
	pad._rect(426, y + 1, 256, 1, "#ffedbd")
	pad._rect(544, y - 3, 20, 8, "#f6e2b0")
	pad._rect(552, y - 2, 5, 5, "#ab6737")
	pad._rect(553, y - 1, 3, 3, "#eeaf58")


func _key(pad, id: String, x: int, y: int, w: int, text: String) -> void:
	pad._rect(x + 1, y + 2, w, 25, "#361d2c88")
	pad._rect(x, y, w, 25, "#1c3444")
	pad._rect(x + 2, y + 2, w - 4, 21, "#255664")
	pad._bevel(x + 2, y + 2, w - 4, 21, "#7ab1ab", "#172b3b")
	center(pad, x + w / 2, y + 5, text, "label", LIGHT)
	pad._hit(id, x, y, w, 25)


func _tabs(pad) -> void:
	var rows: Array = info.leaves
	var width: int = mini(80, 546 / rows.size())
	for i in rows.size():
		var r: Dictionary = rows[i]
		var on := i == leaf
		var x := 67 + i * width
		var y := 12 if on else 19
		var w := width - 7
		pad._rect(x - 2, y + 2, w + 4, 42, "#221827")
		pad._rect(x + 1, y, w - 2, 45, "#221827")
		pad._rect(x, y + 3, w, 40, "#dcaa69" if on else "#23495b")
		pad._bevel(x, y + 3, w, 40, "#ffebb0" if on else "#78a8ac", "#884d38" if on else "#182536")
		pad._rect(x + 3, y + 7, w - 6, 33, "#f2d59e" if on else "#1e344c")
		var ink := INK if on else LIGHT
		pad._txt(x + 7, y + 13, "%02d" % (i + 1), "label", ink if r.status != "hidden" or on else "#8c9ba7")
		if r.status == "hidden":
			center(pad, x + w - 19, y + 11, "?", "strong", ink)
		else:
			stamp(pad, r.icon, x + w - 19, y + 21)
		if r.status == "ready":
			pad._rect(x + w - 8, y + 1, 6, 6, "#ffe995")
			pad._rect(x + w - 7, y + 2, 4, 4, "#c75131")
		pad._hit("leaf/" + str(i), x, y + 2, w, 40)
	_key(pad, "back", 620, 23, 81, "Back")


func _written(pad, row: Dictionary) -> void:
	var n: int = row.icon + row.version * 8
	pad.commands.append(
		["g", "field_plates", 88, 130, 256, 132, (n % 4) * 256, (n / 4) * 132, 256, 132, "#ffffff"]
	)
	pad._wrap(88, 273, 256, row.text, "label", INK, 15)
	pad._txt(426, 80, "MY TRANSLATION" if row.icon < 6 else "IN MY HAND", "micro", RED)
	pad._txt(426, 97, row.word, "mid", TEAL)
	pad._wrap(426, 135, 256, row.reading, "body", INK, 18)
	_rule(pad, 216)
	pad._txt(426, 231, "TAR'BESH'S MARGIN NOTES", "micro", RED)
	pad._wrap(426, 250, 256, row.aside, "label", TEAL, 15)
	var notes: Array = row.sound
	for i in notes.size():
		var y := 334 - roundi(19.0 * (float(notes[i]) - .75))
		var x := 435 + i * 18
		pad._rect(x, y - 6, 1, 12, "#b48054")
		pad._rect(x + 1, y - 4, 1, 8, "#c19160")
		pad._rect(x - 3, y - 2, 7, 5, "#c15825" if i == beat else TEAL)
		if i == beat:
			pad._rect(x - 2, y - 1, 5, 3, "#ffde90")
	_key(
		pad,
		"play_note",
		568,
		317,
		114,
		"Stop" if beat >= 0 else ("Play note" if notes.size() == 1 else "Play trace")
	)


func _unwritten(pad, row: Dictionary) -> void:
	var locked: bool = row.status == "hidden"
	var ready: bool = row.status == "ready"
	for y in range(144, 307, 23):
		pad._rect(89, y, 254, 1, "#dfbc85")
	pad._rect(159, 158, 116, 120, "#f6e2b0")
	for side in [-1, 1]:
		for j in range(4):
			pad._rect(215 + side * (47 + j * 3), 217 - 5 * j, 2, 1 + 10 * j, "#aa754a")
	if locked:
		center(pad, 216, 196, "?", "title", "#986448")
	else:
		stamp(pad, row.icon, 216, 218, 3)
	var where: String = row.get("place", "")
	pad._txt(426, 80, "NOTES FROM TAR'BESH", "micro", RED)
	pad._txt(426, 97, where if ready else ("Still asleep" if locked else "Waiting for a sign"), "mid", TEAL)
	var clue: String = row.get(
		"text",
		"Some of the Custodians are still out there. When you meet one, its sign will appear on this page."
	)
	pad._wrap(426, 135, 256, clue, "body", INK, 18)
	_rule(pad, 232)
	var help := "Find the bookmark on the object and use it. I'll write down what you hear."
	if locked:
		help = "Follow the Custodians in your journal. We can fill these pages in any order."
	elif not ready:
		help = "Open Relics to check the supplies for each repair."
	elif info.busy:
		help = "Everyone's away for the festival. Come back when the crew is home."
	elif row.icon == 6:
		help = "I'll bring the original book. You bring the last page."
	pad._wrap(426, 251, 256, help, "label", TEAL, 15)
	pad._right(678, 322, "Tar'Besh", "strong", RED)


func draw(pad) -> void:
	pad._rect(
		pad._bounds.position.x, pad._bounds.position.y, pad._bounds.size.x, pad._bounds.size.y, "#0c142de3"
	)
	if info.is_empty():
		_key(pad, "back", 620, 23, 81, "Back")
		return
	leaf = clampi(leaf, 0, info.leaves.size() - 1)
	var row: Dictionary = info.leaves[leaf]
	pad._rect(42, 62, 702, 344, "#0e1025a8")
	_tabs(pad)
	pad._img("notebook", 32, 50, 704, 348)
	pad._txt(88, 80, "FIELD BOOK    /    %02d" % (leaf + 1), "micro", RED)
	pad._right(344, 80, "%d OF 6 SIGNS" % info.written, "micro", TEAL)
	pad._txt(88, 97, row.get("title", "An empty page"), "mid", INK)
	if row.status == "written":
		_written(pad, row)
	else:
		_unwritten(pad, row)
	var label: String = (
		row.get("place", "").to_upper()
		if row.status == "written"
		else {"hidden": "UNDISCOVERED", "ready": "MARKED IN THE FIELD", "waiting": "UNTRANSLATED"}.get(
			row.status, ""
		)
	)
	center(pad, 216, 336, label, "micro", RED)

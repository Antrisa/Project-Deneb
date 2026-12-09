extends RefCounted
# Three in a row at the community table (scripts/arcade.gd draws the frame). The same game as before 9 Dec (you
# are X, the table plays O: it wins if it can, blocks if it must, otherwise takes the middle, then a corner), now
# on the datapad's screen instead of Godot's grey default widgets. Click a square, or press 1 to 9 (laid out like
# a number pad's top row first); Again, or Leave (Esc, right-click).
const LINES := [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]

var host
var cells: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0]
var outcome := "Your turn: make a line of three."
var wins := 0
var losses := 0
var draws := 0
var last_line: Array = []


func _init(h) -> void:
	host = h


func hint() -> String:
	return "CLICK A SQUARE   ESC  LEAVE"


func winner(board: Array) -> int:
	for line in LINES:
		if board[line[0]] != 0 and board[line[0]] == board[line[1]] and board[line[1]] == board[line[2]]:
			return board[line[0]]
	return 0


func _winning_line(board: Array) -> Array:
	for line in LINES:
		if board[line[0]] != 0 and board[line[0]] == board[line[1]] and board[line[1]] == board[line[2]]:
			return line
	return []


func _over() -> bool:
	return winner(cells) != 0 or not cells.has(0)


func _move(i: int) -> void:
	if i < 0 or i > 8 or cells[i] != 0 or _over():
		return
	cells[i] = 1
	host.sfx("build_place", 1.1, -6.0)
	if winner(cells) == 0 and cells.has(0):
		var pick := -1
		for mark in [2, 1]:                      # win if it can, otherwise block
			for j in range(9):
				if cells[j] != 0:
					continue
				var trial: Array = cells.duplicate()
				trial[j] = mark
				if winner(trial) == mark:
					pick = j
					break
			if pick >= 0:
				break
		if pick < 0:
			for j in [4, 0, 2, 6, 8, 1, 3, 5, 7]:
				if cells[j] == 0:
					pick = j
					break
		cells[pick] = 2
	var win := winner(cells)
	last_line = _winning_line(cells)
	if win == 1:
		outcome = "You win!"
		wins += 1
		host.sfx("quest")
	elif win == 2:
		outcome = "The table wins. Another round?"
		losses += 1
		host.sfx("deny")
	elif not cells.has(0):
		outcome = "A draw. Well played."
		draws += 1
	else:
		outcome = "Your turn: make a line of three."


func _again() -> void:
	cells = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	last_line = []
	outcome = "Your turn: make a line of three."


func update(_delta: float) -> void:
	pass


func press(id: String) -> void:
	if id.begins_with("cell/"):
		_move(id.substr(5).to_int())
	elif id == "again":
		_again()
	elif id == "leave":
		host.hide_game()


func click() -> void:
	pass


func cancel() -> void:
	host.hide_game()


func key(code: int) -> void:
	if code >= KEY_1 and code <= KEY_9:
		_move(code - KEY_1)
	elif code == KEY_R or code == KEY_SPACE or code == KEY_ENTER:
		if _over():
			_again()


func draw(area: Rect2) -> void:
	var c := area.get_center()
	var side := 44.0
	var gap := 4.0
	var board := Rect2(c.x - (side * 3 + gap * 2) / 2.0 - 96, c.y - (side * 3 + gap * 2) / 2.0, side * 3 + gap * 2, side * 3 + gap * 2)
	host.scope(board.grow(6))
	for i in 9:
		var r := Rect2(board.position.x + (i % 3) * (side + gap), board.position.y + floori(i / 3.0) * (side + gap), side, side)
		var id := "cell/%d" % i
		host.hits.append([id, r, cells[i] == 0 and not _over()])
		var lit: bool = last_line.has(i)
		host.canvas.draw_rect(r, Color("#2f3a33") if host.hover != id else Color("#3a4840"))
		host.canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color("#3f4c44"))
		if cells[i] == 1:
			_draw_x(r.get_center(), 13.0, host.GOLD if lit else host.COPPER_LIT)
		elif cells[i] == 2:
			_draw_o(r.get_center(), 13.0, host.GOLD if lit else host.SCREEN_TEXT)
	# the side panel: what happened, the tally, and the buttons
	var p := Rect2(board.end.x + 22, board.position.y - 6, 170, board.size.y + 12)
	host.panel(p)
	host.txt(Vector2(p.position.x + 10, p.position.y + 8), "COMMUNITY TABLE", "micro", host.MUTED)
	host.wrap(Vector2(p.position.x + 10, p.position.y + 24), p.size.x - 20, outcome, "label", host.INK, 13.0)
	host.canvas.draw_rect(Rect2(p.position.x + 10, p.position.y + 62, p.size.x - 20, 1), host.RULE)
	host.txt(Vector2(p.position.x + 10, p.position.y + 68), "WON %d   LOST %d   DRAWN %d" % [wins, losses, draws], "micro", host.TEAL)
	host.txt(Vector2(p.position.x + 10, p.position.y + 82), "YOU  X     THE TABLE  O", "micro", host.MUTED)
	host.button("again", Rect2(p.position.x + 10, p.end.y - 30, 70, 20), "Again", _over())
	host.button("leave", Rect2(p.end.x - 80, p.end.y - 30, 70, 20), "Leave")


# X and O from straight strokes (the O is an octagon: the game has no circles).
func _draw_x(c: Vector2, s: float, col: Color) -> void:
	host.canvas.draw_line(c + Vector2(-s, -s), c + Vector2(s, s), col, 4.0)
	host.canvas.draw_line(c + Vector2(-s, s), c + Vector2(s, -s), col, 4.0)


func _draw_o(c: Vector2, s: float, col: Color) -> void:
	var k := s * 0.42
	var pts := PackedVector2Array([c + Vector2(-k, -s), c + Vector2(k, -s), c + Vector2(s, -k), c + Vector2(s, k),
		c + Vector2(k, s), c + Vector2(-k, s), c + Vector2(-s, k), c + Vector2(-s, -k), c + Vector2(-k, -s)])
	host.canvas.draw_polyline(pts, col, 4.0)

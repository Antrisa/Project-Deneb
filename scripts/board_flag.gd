extends Node2D
# The slip of paper that bobs over a notice board while it has a new week's notes you haven't looked at, like the
# envelope over your mailbox (scripts/mail_flag.gd). main.gd makes one for each board (_spawn_board_flags).

var world                      # main.gd: board.unread
var which := "town"
var _t := 0.0

const EDGE := Color("4a3a32")
const PAPER := Color("fbf3dc")
const SHADE := Color("e2d2ac")
const MARK := Color("c4463a")


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if world == null or world.board == null or not world.board.unread(which):
		return
	var y: float = -16.0 + roundf(sin(_t * 3.2) * 2.0)
	draw_rect(Rect2(-4, -3, 8, 2), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-5, y, 10, 11), EDGE)
	draw_rect(Rect2(-4, y + 1, 8, 9), PAPER)
	draw_rect(Rect2(-4, y + 9, 8, 1), SHADE)
	draw_rect(Rect2(-1, y + 2, 2, 4), MARK)          # an exclamation mark
	draw_rect(Rect2(-1, y + 7, 2, 2), MARK)

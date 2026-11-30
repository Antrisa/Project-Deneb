extends Sprite2D
# A terminal (art/lunar/terminal.png, with its own painted, moving screen). The message pad by your front door is
# one: while a letter waits, its screen shows an envelope that blinks amber.
#
# 29 Nov (Zachary: the "mail box has a white screen on it"): this used to draw a screen of its own over every
# terminal, 22 x 29 pixels with an icon, made for older art. The terminals' shader (shaders/mess_lights.gdshader)
# paints plain drawn shapes white, so it showed as a white block over the painted screen. Now nothing is drawn
# over a terminal's own screen except the message pad's envelope, on a child the shader doesn't touch, and only
# while mail waits.
var title := ""
var phase := 0.0
var mail_world = null          # main.gd, for the message pad by your front door: its screen lights up when mail waits
var _over: Node2D

# The painted screen, in the art's own pixels from the picture's top-left corner.
const SCREEN := Rect2(4, 8, 17, 15)


func _ready() -> void:
	_over = Node2D.new()
	_over.draw.connect(_paint)
	add_child(_over)


func _process(delta: float) -> void:
	if visible:
		phase += delta
		if _over != null and mail_world != null:
			_over.queue_redraw()


func _paint() -> void:
	if texture == null or mail_world == null or not ("Message" in title) or mail_world.mail_waiting.is_empty():
		return
	var top: float = -texture.get_height()
	var ink := Color("f2c94c") if fmod(phase, 1.0) < 0.6 else Color("79dfd0")
	_over.draw_rect(Rect2(SCREEN.position + Vector2(0, top), SCREEN.size), Color("163742"))
	var mid: Vector2 = SCREEN.position + Vector2(0, top) + Vector2(8.5, 7.5)
	_over.draw_rect(Rect2(mid - Vector2(6, 4), Vector2(12, 8)), ink, false, 1)
	_over.draw_line(mid + Vector2(-6, -4), mid + Vector2(0, 1), ink, 1)
	_over.draw_line(mid + Vector2(6, -4), mid + Vector2(0, 1), ink, 1)

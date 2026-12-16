extends Control
# The ZAUBERFEST Studios splash that plays before the title's opening (12 Dec 2026; Z: "drop it into screen, play
# some cute sounds then transition to game intro"). Art from ZAUBERFEST_Studios_v7.zip, unchanged:
# art/splash/package.png (the brat tray and nameplate, transparent space) and art/splash/wave_sheet.png (the
# astronaut's 4 s peek-and-wave, 240 frames of 96x88 in 16 columns, drawn at (174, 162) on the tray, 60 fps, holding
# the last frame). Drawn at 1x on the 640x360 screen, so it stays pixel-sharp at every whole-number window size.
# The tray falls in and lands with a squash and a bounce, the astronaut pops up and waves, then the picture holds
# and fades to the title's own dark. Sound: audio/splash/zauberfest.wav (tools/dev/studio_splash_sounds.py, timed
# to the moments below). Any key or click skips it. title_screen.gd starts the opening when `finished` fires.
signal finished

const PACKAGE := preload("res://art/splash/package.png")
const SHEET := preload("res://art/splash/wave_sheet.png")
const SOUND := "res://audio/splash/zauberfest.wav"
const SCREEN := Vector2(640, 360)
const BACKDROP := Color("070717")          # the title's own dark, so the fade runs straight into the opening
const AT := Vector2(160, 0)                # the tray's 320x320 canvas, centred (its art spans y 72-289)
const FLOOR := 289.0                       # the tray's bottom edge on that canvas: the squash pivots here
const ASTRONAUT_AT := Vector2(174, 162)
const FRAME := Vector2(96, 88)
const COLUMNS := 16
const FRAMES := 240

const DROP_START := 0.2                    # the tray falls...
const LAND := 0.62                         # ...and lands (the sound's thump)
const WAVE_START := 1.15                   # the astronaut's animation starts
const HOLD_END := 5.4                      # the finished logo holds until here
const FADE_END := 6.0                      # then fades to the dark; the opening starts

var _time := 0.0
var _done := false
var _sound: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"Sounds"
	if ResourceLoader.exists(SOUND):
		_sound.stream = load(SOUND)
	add_child(_sound)
	_sound.play()


func _process(delta: float) -> void:
	if _done:
		return
	_time += delta
	queue_redraw()
	if _time >= FADE_END:
		finish()


# Ends the splash now (a key or click, or the fade done).
func finish() -> void:
	if _done:
		return
	_done = true
	_sound.stop()
	finished.emit()
	queue_free()


func _draw() -> void:
	var scale_k := minf(size.x / SCREEN.x, size.y / SCREEN.y)
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	var origin := ((size - SCREEN * scale_k) * 0.5).round()
	# The fall: eases in under gravity from above the screen to its resting place.
	var drop := 0.0
	if _time < LAND:
		var k := clampf((_time - DROP_START) / (LAND - DROP_START), 0.0, 1.0)
		drop = -(FLOOR + 10.0) * (1.0 - k * k)
	# The landing: a quick squash, then a springy settle.
	var squash := 0.0
	if _time >= LAND:
		var s := _time - LAND
		squash = 0.13 * exp(-s * 7.0) * cos(s * 24.0)
	var sx := 1.0 + squash * 0.6
	var sy := 1.0 - squash
	var pivot := AT + Vector2(160.0, FLOOR)
	var xf := Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
	var place := Transform2D(0.0, origin) * Transform2D(0.0, Vector2(scale_k, scale_k), 0.0, Vector2.ZERO) \
		* Transform2D(0.0, pivot + Vector2(0.0, round(drop))) * xf * Transform2D(0.0, -pivot)
	draw_set_transform_matrix(place)
	draw_texture(PACKAGE, AT)
	if _time >= WAVE_START:
		var frame := clampi(int((_time - WAVE_START) * 60.0), 0, FRAMES - 1)
		var cell := Rect2(Vector2(frame % COLUMNS, frame / COLUMNS) * FRAME, FRAME)
		draw_texture_rect_region(SHEET, Rect2(AT + ASTRONAUT_AT, FRAME), cell)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# The fade to the dark at the end.
	var dark := 0.0
	if _time > HOLD_END:
		dark = clampf((_time - HOLD_END) / (FADE_END - HOLD_END), 0.0, 1.0)
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(BACKDROP, dark))

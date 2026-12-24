extends Sprite2D
## Native-grid renderer for the pilot. As a child it follows the controller's
## visibility, hurt tint, camera and tool draw order, including on a guest.
const Art = preload("res://scripts/pilot_art.gd")
const FALLBACK := "res://art/player_motion.png"
const WALK_BEATS := 6.0
const RUN_BEATS := 8.75
const BREATH_SECONDS := 3.6

var body: Sprite2D


static func walk_texture(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if tex is Art.WalkSheet:
		return tex.motion
	if tex.resource_path == "res://art/player.png" and ResourceLoader.exists(FALLBACK):
		var sheet: Texture2D = load(FALLBACK)
		if sheet.get_size() == Vector2(64, Art.ROWS * 32):
			return sheet
	return null


func setup(parent: Sprite2D) -> void:
	body = parent
	name = "PilotMotion"
	centered = false
	scale = Vector2.ONE * 1.5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(self)
	body.frame_changed.connect(sync)


func bind(picture: Texture2D, columns: int = 4) -> void:
	frame = 0
	texture = picture
	visible = picture != null
	body.self_modulate.a = 0.0 if visible else 1.0
	if visible:
		hframes = columns
		vframes = picture.get_height()/32
		sync()


func bind_action(active: bool) -> void:
	if active and body.texture != null:
		bind(ImageTexture.create_from_image(Art.native(body.texture.get_image())))
	else:
		bind(null)


func sync() -> void:
	if visible:
		frame_coords = body.frame_coords


static func idle_row(t: float, seated := false, can_gesture := true) -> int:
	# The pilot wakes the wrist display once, taps it and lowers both hands.
	var check := fmod(t, 16.8) - 9.42
	if not seated and can_gesture and check >= 0.0 and check < 1.48:
		if check < 0.19 or check >= 1.26:
			return Art.GLANCE
		return Art.TAP if check >= .71 and check < .88 else Art.CHECK
	var breath := fmod(t, BREATH_SECONDS)
	var inhale := breath >= 1.12 and breath < 2.18
	var cycle := fmod(t, 11.5)
	var eye := 1.0
	for at in [2.52, 6.13, 6.46, 8.77]:
		eye = minf(eye,absf(cycle-at))
	if seated:
		return Art.SIT_BLINK if eye < .065 else Art.SIT_BREATH if inhale else Art.SIT
	if eye < .055:
		return Art.SQUINT if inhale else Art.BLINK
	if not inhale and eye < .094:
		return Art.HALF
	return Art.BREATH if inhale else 0


func sit_from(source: Texture2D, d: int, keep: int) -> void:
	var poses := Image.create_empty(16, 96, false, Image.FORMAT_RGBA8)
	var image := source.get_image()
	for i in 3:
		var rect := Rect2i(16*d, (Art.SIT+i)*32, 16, clampi(keep,0,32))
		if rect.size.y > 0:
			poses.blit_rect(image, rect, Vector2i(0,i*32))
	bind(ImageTexture.create_from_image(poses),1)


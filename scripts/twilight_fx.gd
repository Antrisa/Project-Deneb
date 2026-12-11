extends CanvasLayer
# Everlight Falls' one long dusk (Zachary, 29 Nov: "the atmosphere should be at dusk at all times cause its in the
# twilight zone"). The planet is tidally locked, so the light never changes with the clock (main.gd _light_color
# holds it). Over that, in screen space, under the HUD:
#   - a sky glow: violet at the top of the screen fading to a low amber haze at the bottom, where the sun sits;
#   - motes drifting in the air: warm dust and fireflies in the village, cold violet spores in Nightfall;
# Indoors (the villagers' houses, "el_*") only a soft warm glow from the windows; no motes.

const MOTES := 46

var world                      # main.gd
var _haze: TextureRect
var _motes: Array = []         # [ColorRect, speed Vector2, phase, glow]
var _mode := ""


func setup(main) -> void:
	world = main
	layer = 4                                  # over the world, under the HUD (5) and menus (8)
	_haze = TextureRect.new()
	_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_haze.stretch_mode = TextureRect.STRETCH_SCALE
	_haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_haze)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2911
	for i in MOTES:
		var m := ColorRect.new()
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.size = Vector2(2, 2) if i % 3 else Vector2(3, 3)
		m.position = Vector2(rng.randf() * 1280.0, rng.randf() * 720.0)
		add_child(m)
		_motes.append([m, Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-9.0, -2.0)), rng.randf() * TAU, rng.randf() < 0.35])
	visible = false


static func _gradient(top: Color, mid: Color, bottom: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([top, mid, bottom])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 128
	return t


func _mode_for(area: String) -> String:
	if area.begins_with("nightfall") or area == "warden":
		return "night"
	if area in ["tidelight", "sunward", "upperlake", "timber"]:
		return "dusk"
	if area.begins_with("el_"):
		return "inside"
	return ""


func update(delta: float) -> void:
	var mode: String = _mode_for(str(world.current_area))
	if mode != _mode:
		_mode = mode
		visible = mode != ""
		match mode:
			"dusk":
				_haze.texture = _gradient(Color(0.42, 0.26, 0.62, 0.20), Color(0.95, 0.55, 0.35, 0.04), Color(1.0, 0.62, 0.30, 0.16))
			"night":
				_haze.texture = _gradient(Color(0.10, 0.06, 0.24, 0.34), Color(0.20, 0.14, 0.40, 0.10), Color(0.06, 0.04, 0.16, 0.30))
			"inside":
				_haze.texture = _gradient(Color(1.0, 0.70, 0.40, 0.06), Color(1.0, 0.70, 0.40, 0.0), Color(0.30, 0.16, 0.30, 0.12))
		for e in _motes:
			var m: ColorRect = e[0]
			m.visible = mode == "dusk" or mode == "night"
	if not visible:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var t: float = Time.get_ticks_msec() / 1000.0
	for e in _motes:
		var m: ColorRect = e[0]
		if not m.visible:
			continue
		var v: Vector2 = e[1]
		var ph: float = e[2]
		var glow: bool = e[3]
		m.position += (v + Vector2(sin(t * 0.7 + ph) * 5.0, 0.0)) * delta
		if m.position.y < -4.0:
			m.position = Vector2(randf() * view.x, view.y + 2.0)
		if m.position.x < -4.0:
			m.position.x = view.x
		elif m.position.x > view.x + 4.0:
			m.position.x = -2.0
		var pulse: float = 0.5 + 0.5 * sin(t * (2.4 if glow else 0.9) + ph * 3.0)
		if _mode == "night":
			m.color = Color(0.70, 0.55, 1.0, 0.25 + 0.45 * pulse) if glow else Color(0.55, 0.85, 0.95, 0.12 + 0.18 * pulse)
		else:
			# fireflies (yellow-green, blinking) and warm dust catching the low sun
			m.color = Color(0.85, 1.0, 0.45, 0.10 + 0.75 * pulse * pulse) if glow else Color(1.0, 0.82, 0.55, 0.10 + 0.16 * pulse)

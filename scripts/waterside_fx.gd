extends Node2D
## Ground effects sit behind people, furniture and docks. Draw on the
## same 24-pixel art grid as the terrain. No scene-wide particle layer.
const UNIT := 24.
const FRAME := 1.0 / 15.0
const FOAM := Color("c3eeff")
const GLINT := Color("f4fff7")
const WATER := Color("68d5e8")
var _rng := RandomNumberGenerator.new()
var _area := ""
var _items: Array = []
var _elapsed := 0.
var _next_steam := 0.


func _ready() -> void:
	scale = Vector2.ONE * (16. / UNIT)
	_rng.randomize()


func _add(kind: String, origin: Vector2, life: float, velocity := Vector2.ZERO) -> void:
	_items.append({"kind": kind, "p": origin, "t": 0., "life": life, "v": velocity, "phase": _rng.randf() * TAU})


func on_cue(sound: String, spot: Vector2) -> void:
	if sound == "ripple":
		var point := spot * UNIT / 16.
		_add("ring", point, 1.12)
		_spray(point, 5)
	elif sound == "steam":
		for x in [-5, 0, 6]:
			_add("steam", spot * UNIT / 16. + Vector2(x, 0), _rng.randf_range(1.7, 2.5))


func _spray(point: Vector2, count: int) -> void:
	for n in count:
		var rise := _rng.randf_range(17., 38.)
		_add("drop", point, 2. * rise / 135., Vector2(_rng.randf_range(-16., 16.), -rise))


func update(world, delta: float) -> void:
	var field = world.music_director.environment
	var area: String = field.location()
	if _area != area:
		_area = area
		_items.clear()
		_next_steam = 0.
		queue_redraw()
	if area == "":
		return
	_elapsed += delta
	if _elapsed < FRAME:
		return
	var dt := _elapsed
	_elapsed = fmod(_elapsed, FRAME)
	dt -= _elapsed
	var redraw := not _items.is_empty()
	for i in range(_items.size() - 1, -1, -1):
		_items[i].t += dt
		if _items[i].t >= _items[i].life:
			_items.remove_at(i)
	var listener: Vector2 = world.player.position / 16.
	if field.LOG_FIRES.has(area) and _rng.randf() < .38:
		# Small flecks rise only as far as the lip of the firebox.
		var coal: Vector2 = field.LOG_FIRES[area] * UNIT + Vector2(_rng.randf_range(-9., 9.), 2.)
		_add("ember", coal, _rng.randf_range(.45, .88), Vector2(0., -21.))
	for site: Array in field.SITES.get(area, []):
		var pos: Vector2 = site[1]
		if listener.distance_squared_to(pos) > 19 * 19:
			continue
		if site[0] == "hearth" and area == "tidelight" and _rng.randf() < .24:
			var spark := pos * UNIT + Vector2(_rng.randf_range(-12, 12), -17)
			_add("ember", spark, _rng.randf_range(.58, 1.52), Vector2(_rng.randf_range(-5, 5), -23.))
		# Upper Lake runs off the map. Its spray lands in the valley.
		if site[0] == "cascade" and area != "upperlake":
			var width := 67. if area == "tidelight" else 43.
			_spray(pos * UNIT + Vector2(_rng.randf_range(-width, width), 9.), 2)
	if area in ["east", "agri", "bathhouse"] or (area.begins_with("cav_") and area.contains("_steam")):
		_next_steam -= dt
		if _next_steam <= 0.:
			_next_steam = _rng.randf_range(.42, .86)
			# Emit only over a heated pool. The pool chosen for a hiss
			# or wisp must have water to both sides of the centre pixel.
			var spot := preload("res://scripts/location_cues.gd").bank(area, listener * 16., true, _rng)
			if spot != Vector2.INF:
				var at := spot * UNIT / 16. + Vector2(_rng.randf_range(-5., 5.), 0)
				_add("steam", at, 2.4)
				_add("bubble", at, .8)
	if redraw or not _items.is_empty():
		queue_redraw()


func _dash(at: Vector2, width: int, ink: Color, strength: float) -> void:
	draw_rect(Rect2(at.round(), Vector2(width, 1)), Color(ink, strength))


func _ring(at: Vector2, u: float, radius: float) -> void:
	var rx := roundi(2 + u * radius)
	var ry := roundi(rx * .38)
	var alpha := (1 - u) * .9
	# Trace short horizontal runs on a pixel ellipse. Keep the lower
	# rim broken so it catches the light like the painted wavelets.
	for y in range(ry + 1):
		var v := float(y) / ry
		var x := roundi(rx * sqrt(maxf(0., 1. - v * v)))
		var end := roundi(rx * sqrt(1. - pow(maxf(0., (y - .65) / ry), 2)))
		var width := maxi(1, end - x + 1)
		_dash(at + Vector2(-end, -y), width, GLINT, alpha)
		_dash(at + Vector2(x, -y), width, FOAM, alpha)
		if y > 0:
			_dash(at + Vector2(x, y), width, WATER, alpha)
			if y != 2:
				_dash(at + Vector2(-end, y), width, FOAM, alpha * .86)


func _draw() -> void:
	for item in _items:
		var t: float = item.t
		var u: float = t / item.life
		var pos: Vector2 = item.p + item.v * t
		match item.kind:
			"drop":
				pos.y += 67.5 * t * t
				_dash(pos, 1, FOAM, .35 + .60 * sin(u * PI))
			"ember":
				pos.x += 2 * sin(t * 8 + item.phase)
				_dash(pos + Vector2.DOWN, 1, Color("ff613a"), .68 * (1 - u))
				_dash(pos, 1, Color("ffde72"), .94 * (1 - u*u))
			"bubble", "ring":
				_ring(pos, u, 4. if item.kind == "bubble" else 12.)
				if item.kind == "ring" and u > .23:
					_ring(pos, (u - .23) / .77, 7.)
			"steam":
				for j in 21:
					var age := t - j * .05
					if age <= 0.:
						continue
					var dx := 3. * sin(item.phase + age * 5.8) + 1.8 * age
					var weight := sin(u * PI) * sin(j * PI / 21.)
					_dash(pos + Vector2(dx, -age * 20.), 4, FOAM, .29 * weight)
					_dash(pos + Vector2(dx - 2, -age * 20.), 8, GLINT, .125 * weight)

# Light animation over the space backdrops (Zachary, 8 Dec: "lets add some light animation details to them all").
# The pictures stay still (art/ships/backdrops); this draws small moving things over them, in page pixels, each
# frame: stars that twinkle on the dark sky, a shooting star now and then, faint dust drifting past (rock and ice
# debris in the fields), and one thing of each scene's own: lightning in the ion storm, sparks shed by the comet,
# sparks lifting off the eclipse's corona, glints in the nebula and on the ice, and a ship's lights crossing the
# home orbit and the ocean world.
#
# Each scene's things are placed in the picture's own terms (0..1 across and down, LIFE below), so they stay put
# whatever size the window is, and they still fit when a picture is redrawn with the same layout (the 8 Dec handoff
# keeps each scene's layout for this). The twinkling stars are picked from the picture itself: dark sky only, never
# on a planet or a cloud.
#
# ship_battle.gd calls paint() after drawing the backdrop (its _paint_space). Everything is worked out from the
# clock, so nothing here needs updating between frames.

const ShipScreen = preload("res://ui/ship_screen.gd")

# By scene (fight["backdrop"]):
#   "debris": the dust is rock or ice of this colour, more of it and bigger
#   "comet": [its head, the way its tail streams] (sparks come off the head and drift down the tail)
#   "corona": [the dark disc's centre, its radius as a share of the picture's width, the part of the rim that's in
#             the picture (from and to, radians, clockwise from the right)] (sparks lift off the rim)
#   "bolts": the box the storm's lightning strikes in
#   "glints": [a box, how many, their colour] (bright glints that flash in it, over anything)
#   "traffic": a far-off ship's lights cross the upper sky now and then
const LIFE := {
	"asteroids": {"debris": Color("b08a6a")},
	"comet": {"comet": [Vector2(0.336, 0.278), Vector2(-0.9, -0.42)]},
	"eclipse": {"corona": [Vector2(-0.02, 0.694), 0.31, -1.25, 0.58]},
	"ion_storm": {"bolts": Rect2(0.62, 0.18, 0.35, 0.62)},
	"nebula": {"glints": [Rect2(0.0, 0.08, 0.38, 0.86), 9, Color("c8ffe6")]},
	"ice_field": {"debris": Color("c4d6e8"), "glints": [Rect2(0.28, 0.58, 0.7, 0.4), 7, Color("f2f8ff")]},
	"ringed_planet": {"debris": Color("a89cb8")},
	"home": {"traffic": true},
	"ocean_planet": {"traffic": true},
	"moons": {},
	"ice_moon": {"glints": [Rect2(0.6, 0.05, 0.38, 0.4), 5, Color("e6fffa")]},
	"empty": {},
}
const STARS := 34                    # twinkling stars, picked from the dark sky of each picture
const STAR_TINTS := [Color(1, 1, 1), Color("cfe0ff"), Color("ffe8c8"), Color("e8d8ff")]
const SHOOT_EVERY := 11.0            # seconds: about one shooting star in each such stretch
const BOLT_EVERY := 3.6              # seconds: the storm's lightning
const TRAFFIC_EVERY := 40.0          # seconds: a ship's lights cross once in each such stretch (taking TRAFFIC_TIME)
const TRAFFIC_TIME := 26.0

static var _stars := {}              # picture -> its twinkling stars, [where (0..1), period, phase, tint, big]


static func paint(s: ShipScreen, tex: Texture2D, scene: String, r: Rect2, area: Rect2) -> void:
	if tex == null:
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	var xf: Transform2D = s.backdrop_xf(tex, area)
	var pic: Vector2 = tex.get_size()
	var spec: Dictionary = LIFE.get(scene, {})
	_dust(s, scene, r, t, spec.get("debris", null))
	_twinkle(s, tex, scene, r, t, xf, pic)
	if spec.has("glints"):
		_glints(s, scene, r, t, xf, pic, spec["glints"])
	if spec.has("comet"):
		_comet(s, scene, r, t, xf, pic, spec["comet"])
	if spec.has("corona"):
		_corona(s, scene, r, t, xf, pic, spec["corona"])
	if spec.has("bolts"):
		_bolts(s, scene, r, t, xf, pic, spec["bolts"])
	if spec.has("traffic"):
		_traffic(s, scene, r, t)
	_shooting_star(s, scene, r, t)


static func _rng(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	return rng


static func _dot(s: ShipScreen, r: Rect2, at: Vector2, col: Color, size: float = 1.0) -> void:
	var p: Vector2 = s.snap(at)
	if r.grow(-1.0).has_point(p):
		s.rect(Rect2(p, Vector2(size, size)), col)


# Stars that twinkle: mostly faint, now and then a short sparkle (the bigger ones flash a small cross).
static func _twinkle(s: ShipScreen, tex: Texture2D, scene: String, r: Rect2, t: float, xf: Transform2D, pic: Vector2) -> void:
	for st in _stars_of(tex, scene):
		var w: float = 0.5 + 0.5 * sin(t * TAU / float(st[1]) + float(st[2]))
		var a: float = pow(w, 4.0)
		if a < 0.04:
			continue
		var col: Color = st[3]
		var at: Vector2 = xf * ((st[0] as Vector2) * pic)
		_dot(s, r, at, Color(col, 0.85 * a))
		if bool(st[4]) and a > 0.45:
			var arm := Color(col, 0.5 * (a - 0.45) / 0.55)
			for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				_dot(s, r, at + d, arm)


# The twinkling stars of one picture, picked once: points on dark sky (the picture's own colour there, and a few
# pixels round it, no brighter than its usual sky), so none lands on a planet, a cloud or the comet.
static func _stars_of(tex: Texture2D, scene: String) -> Array:
	var key: String = tex.resource_path if tex.resource_path != "" else scene
	if _stars.has(key):
		return _stars[key]
	var out: Array = []
	_stars[key] = out
	var img: Image = tex.get_image()
	if img == null:
		return out
	if img.is_compressed():
		img.decompress()
	var size := Vector2(img.get_width() - 1, img.get_height() - 1)
	var rng := _rng("stars/" + key)
	# the usual sky: the middle brightness of a spread of points
	var lums: Array = []
	for i in range(240):
		lums.append(img.get_pixelv(Vector2i(Vector2(rng.randf(), rng.randf()) * size)).get_luminance())
	lums.sort()
	var sky: float = float(lums[lums.size() / 2]) + 0.04
	var step: float = maxf(2.0, size.x / 320.0)
	var tries := 0
	while out.size() < STARS and tries < 900:
		tries += 1
		var p := Vector2(rng.randf_range(0.02, 0.98), rng.randf_range(0.04, 0.96))
		var ok := true
		for d in [Vector2.ZERO, Vector2(step, 0), Vector2(-step, 0), Vector2(0, step), Vector2(0, -step)]:
			var q: Vector2 = (p * size + d).clamp(Vector2.ZERO, size)
			if img.get_pixelv(Vector2i(q)).get_luminance() > sky:
				ok = false
				break
		if ok:
			out.append([p, rng.randf_range(2.2, 5.8), rng.randf() * TAU, STAR_TINTS[rng.randi() % STAR_TINTS.size()], rng.randf() < 0.25])
	return out


# Faint dust drifting slowly past, at a few speeds (nearer specks quicker), right to left; in the rock and ice
# fields it's debris, more of it and bigger.
static func _dust(s: ShipScreen, scene: String, r: Rect2, t: float, debris: Variant) -> void:
	var rocky: bool = debris is Color
	var n: int = 18 if rocky else 10
	for i in range(n):
		var rng := _rng("dust/%s/%d" % [scene, i])
		var y: float = rng.randf_range(r.position.y + 3.0, r.end.y - 3.0)
		var speed: float = rng.randf_range(4.0, 11.0) if rocky else rng.randf_range(2.0, 6.0)
		var x: float = r.end.x - fposmod(rng.randf() * r.size.x + t * speed, r.size.x)
		var col: Color = (debris as Color) if rocky else Color(0.85, 0.9, 1.0)
		var a: float = rng.randf_range(0.3, 0.55) if rocky else rng.randf_range(0.12, 0.28)
		_dot(s, r, Vector2(x, y), Color(col, a), 2.0 if rocky and rng.randf() < 0.35 else 1.0)


# A shooting star: about one in each SHOOT_EVERY seconds, a short bright streak across the upper part of the view.
static func _shooting_star(s: ShipScreen, scene: String, r: Rect2, t: float) -> void:
	var n: int = floori(t / SHOOT_EVERY)
	var rng := _rng("shoot/%s/%d" % [scene, n])
	if rng.randf() < 0.25:
		return                                       # (not every time)
	var life := 0.7
	var lt: float = t - n * SHOOT_EVERY - rng.randf_range(0.0, SHOOT_EVERY - life)
	if lt < 0.0 or lt > life:
		return
	var from := Vector2(rng.randf_range(r.position.x + 20.0, r.end.x - 20.0), rng.randf_range(r.position.y + 6.0, r.position.y + r.size.y * 0.45))
	var dir := Vector2(rng.randf_range(0.7, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(0.2, 0.45)).normalized()
	var reach: float = rng.randf_range(70.0, 130.0)
	var u: float = lt / life
	var head: Vector2 = from + dir * reach * u
	var tail: Vector2 = head - dir * minf(30.0, reach * u)
	var a: float = 1.0 - u * u
	if r.has_point(head) and r.has_point(tail):
		s.line(tail, head, Color(0.85, 0.92, 1.0, 0.45 * a), 1.0)
		_dot(s, r, head, Color(1, 1, 1, 0.9 * a))


# Glints that flash in a box (the nebula's bright knots, light on ice): a quick bright cross, then dark a while.
static func _glints(s: ShipScreen, scene: String, r: Rect2, t: float, xf: Transform2D, pic: Vector2, g: Array) -> void:
	var box: Rect2 = g[0]
	var col: Color = g[2]
	for i in range(int(g[1])):
		var rng := _rng("glint/%s/%d" % [scene, i])
		var period: float = rng.randf_range(3.0, 7.0)
		var phase: float = rng.randf() * period
		var cyc: int = floori((t + phase) / period)
		var lt: float = fposmod(t + phase, period)
		if lt > 0.5:
			continue
		var at_rng := _rng("glint/%s/%d/%d" % [scene, i, cyc])     # (somewhere new each time)
		var at: Vector2 = xf * ((box.position + Vector2(at_rng.randf(), at_rng.randf()) * box.size) * pic)
		var a: float = sin(lt / 0.5 * PI)
		_dot(s, r, at, Color(col, 0.95 * a))
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			_dot(s, r, at + d, Color(col, 0.55 * a))
		if a > 0.7:
			for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
				_dot(s, r, at + d, Color(col, 0.3 * a))


# Sparks shed by the comet's head, drifting back down its tail and fading.
static func _comet(s: ShipScreen, scene: String, r: Rect2, t: float, xf: Transform2D, pic: Vector2, c: Array) -> void:
	var head: Vector2 = xf * ((c[0] as Vector2) * pic)
	var dir: Vector2 = (c[1] as Vector2).normalized()
	var life := 2.6
	var n := 16
	for i in range(n):
		var u: float = t + i * life / n
		var age: float = fposmod(u, life)
		var rng := _rng("comet/%s/%d/%d" % [scene, i, floori(u / life)])
		var side: float = rng.randf_range(-1.0, 1.0)
		var speed: float = rng.randf_range(12.0, 24.0)
		var at: Vector2 = head + dir * speed * age + dir.orthogonal() * side * (1.5 + age * 4.0)
		var a: float = (1.0 - age / life) * 0.75
		_dot(s, r, at, Color(0.78, 1.0, 0.96, a), 2.0 if age < 0.25 else 1.0)


# Sparks lifting off the eclipse's corona: born on the bright rim, rising a little and fading, gold to red.
static func _corona(s: ShipScreen, scene: String, r: Rect2, t: float, xf: Transform2D, pic: Vector2, c: Array) -> void:
	var centre: Vector2 = xf * ((c[0] as Vector2) * pic)
	var radius: float = float(c[1]) * pic.x * xf.x.x
	var life := 1.9
	var n := 14
	for i in range(n):
		var u: float = t + i * life / n
		var age: float = fposmod(u, life)
		var rng := _rng("corona/%s/%d/%d" % [scene, i, floori(u / life)])
		var ang: float = rng.randf_range(float(c[2]), float(c[3]))
		var rise: float = rng.randf_range(4.0, 10.0) * age / life
		var at: Vector2 = centre + Vector2(cos(ang), sin(ang)) * (radius + 1.0 + rise)
		var k: float = age / life
		_dot(s, r, at, Color(1.0, 0.86 - 0.5 * k, 0.4 - 0.25 * k, 0.9 * (1.0 - k)))


# The storm's lightning: about three strikes in four BOLT_EVERY stretches, a forked line that flickers twice.
static func _bolts(s: ShipScreen, scene: String, r: Rect2, t: float, xf: Transform2D, pic: Vector2, box: Rect2) -> void:
	var n: int = floori(t / BOLT_EVERY)
	var rng := _rng("bolt/%s/%d" % [scene, n])
	if rng.randf() < 0.25:
		return
	var lt: float = t - n * BOLT_EVERY - rng.randf_range(0.0, BOLT_EVERY - 0.5)
	if lt < 0.0 or lt > 0.36 or (lt > 0.07 and lt < 0.12):
		return                                       # (dark between its two flickers)
	var a: float = 1.0 if lt < 0.22 else (0.36 - lt) / 0.14
	var b: Rect2 = Rect2(xf * (box.position * pic), box.size * pic * xf.x.x)
	var p := Vector2(b.position.x + rng.randf() * b.size.x, b.position.y + rng.randf() * b.size.y * 0.3)
	var pts := PackedVector2Array([p])
	var fork := PackedVector2Array()
	for step in range(6):
		p += Vector2(rng.randf_range(-0.07, 0.07) * b.size.x, b.size.y * rng.randf_range(0.07, 0.12))
		pts.append(p)
		if step == 2:
			fork.append(p)
	if fork.size() > 0:
		var q: Vector2 = fork[0]
		for step in range(3):
			q += Vector2(rng.randf_range(0.02, 0.06) * b.size.x * (1.0 if rng.randf() < 0.5 else -1.0), b.size.y * 0.07)
			fork.append(q)
	for line in [pts, fork]:
		var ok := true
		for v in line:
			ok = ok and r.has_point(v)
		if ok and line.size() >= 2:
			s.polyline(line, Color(0.78, 0.62, 1.0, 0.3 * a), 3.0)
			s.polyline(line, Color(1.0, 0.96, 1.0, 0.9 * a), 1.0)


# A far-off ship crossing the upper sky: a faint steady light with a red blink, once in each TRAFFIC_EVERY seconds.
static func _traffic(s: ShipScreen, scene: String, r: Rect2, t: float) -> void:
	var n: int = floori(t / TRAFFIC_EVERY)
	var lt: float = t - n * TRAFFIC_EVERY
	if lt > TRAFFIC_TIME:
		return
	var rng := _rng("traffic/%s/%d" % [scene, n])
	var y0: float = r.position.y + r.size.y * rng.randf_range(0.08, 0.3)
	var y1: float = y0 + r.size.y * rng.randf_range(-0.06, 0.06)
	var u: float = lt / TRAFFIC_TIME
	if rng.randf() < 0.5:
		u = 1.0 - u
	var at := Vector2(lerpf(r.position.x - 4.0, r.end.x + 4.0, u), lerpf(y0, y1, u))
	_dot(s, r, at, Color(0.95, 0.95, 1.0, 0.45))
	if fposmod(lt, 1.3) < 0.14:
		_dot(s, r, at + Vector2(1, 0), Color(1.0, 0.35, 0.3, 0.95))

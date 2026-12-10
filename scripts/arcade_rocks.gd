extends RefCounted
# Belt Runner (9 Dec 2026), the left arcade cabinet in the community centre: Asteroids as a short roguelike.
# Zachary: "a play on astroids would be fun and easy". Name and numbers are Claude's placeholders.
#
# - Your fighter on a scope screen that wraps at the edges. Turn with A/D or the arrows, thrust with W or up,
#   fire with Space (or the left mouse button). B drops a seismic charge if you've fitted one.
# - Each sector is a field of rocks: big ones split in two, then two again. From sector 3 Chernobog cutters cut
#   across the screen and shoot at you. Clear every rock and cutter and the sector is done.
# - Between sectors you pick one of three refits (twin guns, quicker trigger, deflector and the rest), so every run
#   builds a different ship. Three hulls to start; lose them all and the run is over. Your best score is kept.
# - Zachary's first long run (9 Dec, sector 25, every refit fitted): "i got so far in astroids i broke it i cant
#   continue, also the sismnic charge is way to OP to make it a single use then you have to find it again. it gets
#   pretty easy later stages so be sure to add more obsuclues later game". So: there is always something to pick
#   (a field repair or a survey bounty once the refits run out); the seismic charge is one charge, spent when used,
#   and has to turn up again; spare hulls stop at three; and the belt gets nastier: iron rocks that take three hits
#   from sector 6, seeker mines that drift after you from sector 9, and cutters that come oftener, tougher, and
#   fire two shots from sector 12.
# Everything is drawn in straight lines (rocks are jagged polygons, shots are squares): the game has no circles.
const FIELD := Vector2(480, 290)
const TURN := 3.6               # radians a second
const THRUST := 190.0           # px a second squared
const DRAG := 0.55              # velocity kept after a second without thrust
const MAX_SPEED := 170.0
const SHOT_SPEED := 300.0
const SHOT_LIFE := 0.85
const SHOT_GAP := 0.26
const SIZES := {3: 17.0, 2: 10.5, 1: 6.0}
const POINTS := {3: 20, 2: 50, 1: 100}
const CUTTER_POINTS := 150
const REFITS := {
	"twin": ["Twin guns", "Two shots side by side.", 1],
	"spread": ["Fan guns", "Three shots in a fan. Needs twin guns.", 1],
	"rapid": ["Quick trigger", "Shots come a quarter faster.", 3],
	"range": ["Long barrels", "Shots fly half again as far.", 2],
	"pierce": ["Piercing rounds", "Each shot goes through one rock.", 1],
	"shield": ["Deflector", "Shrug off one hit every sector.", 2],
	"hull": ["Spare hull", "One more life.", 3],
	"engine": ["Bigger engine", "Faster, and quicker to turn.", 2],
	"bomb": ["Seismic charge", "One charge: B cracks every rock on screen, then it's spent.", 1],
	"salvage": ["Salvage claws", "Rocks score half again.", 2],
	# never in the normal pool (their limit is 0): they fill the offer when the refits run short, and can repeat
	"patch": ["Field repair", "One lost hull back.", 0],
	"bounty": ["Survey bounty", "Bank 300 points for every sector cleared so far.", 0],
}
# Sector 25 is the last (Zachary, 9 Dec: "maybe 25 is last round so ad a you win and a scoreboard with some other
# NPC scores to see how u did"). The board's names and scores are Claude's placeholders.
const LAST_SECTOR := 25
const BOARD := [["Quill", 412000], ["Kit", 268500], ["Saffi", 151200], ["Garrick", 88400], ["Maren", 37900]]
const START_LIVES := 3
const MINE_POINTS := 80

var host
var rng := RandomNumberGenerator.new()
var state := "play"             # play, refit, dead (between lives), over, paused
var sector := 1
var score := 0
var lives := 3
var refits := {}                # id -> level
var offers: Array = []
var ship_pos := FIELD / 2.0
var ship_vel := Vector2.ZERO
var ship_angle := -PI / 2.0
var thrusting := false
var invuln := 2.0
var cooldown := 0.0
var shield := 0
var bombs := 0
var shots: Array = []           # {p, v, life, pierce, enemy}
var rocks: Array = []           # {p, v, size, rot, spin, shape}
var cutters: Array = []         # {p, v, hp, fire}
var mines: Array = []           # {p, v}: seeker mines, from sector 9
var bits: Array = []            # {p, v, life, col}: bits of rock and sparks
var banner := ""
var banner_time := 0.0
var respawn := 0.0
var new_best := false
var cutter_timer := 0.0
var _uid := 0                   # every shot, rock, cutter and bit gets its own number, so erase() finds that one


func _id() -> int:
	_uid += 1
	return _uid


func _init(h) -> void:
	host = h
	rng.randomize()
	_begin_sector()


func hint() -> String:
	return "W/A/D  FLY   SPACE  FIRE   B  CHARGE   ESC  PAUSE"


# ---------------------------------------------------------------- the run
func _level(id: String) -> int:
	return int(refits.get(id, 0))


func _begin_sector() -> void:
	rocks.clear()
	cutters.clear()
	shots.clear()
	mines.clear()
	shield = _level("shield")
	ship_pos = FIELD / 2.0
	ship_vel = Vector2.ZERO
	ship_angle = -PI / 2.0
	invuln = 2.0
	var count := mini(2 + sector, 12)            # past sector 10 the belt gets harder, not just fuller
	var iron_share := clampf(0.1 * (sector - 5), 0.0, 0.6)
	for i in count:
		_add_rock(_far_spot(90.0), 3, Vector2.ZERO, rng.randf() < iron_share)
	for i in clampi(int((sector - 7) / 2.0), 0, 6):
		mines.append({"id": _id(), "p": _far_spot(130.0), "v": Vector2.ZERO})
	cutter_timer = rng.randf_range(6.0, 10.0) if sector >= 3 else -1.0
	banner = "SECTOR %d OF %d" % [sector, LAST_SECTOR]
	banner_time = 1.8
	state = "play"
	host.sfx("map_jump", 1.0, -6.0)


# Somewhere on the field at least d from the middle, where the fighter starts.
func _far_spot(d: float) -> Vector2:
	var p := Vector2(rng.randf_range(0, FIELD.x), rng.randf_range(0, FIELD.y))
	while p.distance_to(FIELD / 2.0) < d:
		p = Vector2(rng.randf_range(0, FIELD.x), rng.randf_range(0, FIELD.y))
	return p


# An iron rock takes three hits to break (its pieces are ordinary rock).
func _add_rock(p: Vector2, size: int, from_v: Vector2 = Vector2.ZERO, iron: bool = false) -> void:
	var speed := rng.randf_range(18.0, 34.0) * (1.0 + 0.08 * (sector - 1)) * (1.0 + (3 - size) * 0.35)
	var dir := Vector2.RIGHT.rotated(rng.randf_range(0, TAU))
	var shape := PackedVector2Array()
	var corners := rng.randi_range(7, 10)
	for k in corners:
		var a := TAU * k / corners + rng.randf_range(-0.2, 0.2)
		shape.append(Vector2.RIGHT.rotated(a) * float(SIZES[size]) * rng.randf_range(0.72, 1.12))
	rocks.append({"id": _id(), "p": p, "v": from_v * 0.4 + dir * speed, "size": size, "rot": rng.randf_range(0, TAU),
		"spin": rng.randf_range(-1.2, 1.2), "shape": shape, "hp": 3 if iron else 1, "iron": iron})


func _offer_refits() -> void:
	var pool: Array = []
	for id in REFITS:
		if _level(id) >= int(REFITS[id][2]):
			continue
		if id == "spread" and _level("twin") == 0:
			continue
		if id == "bomb" and bombs > 0:
			continue                     # one charge at a time
		pool.append(id)
	offers.clear()
	while offers.size() < 3 and not pool.is_empty():
		var i := rng.randi_range(0, pool.size() - 1)
		offers.append(pool[i])
		pool.remove_at(i)
	# never an empty offer (a run past every refit used to stop here for good)
	if offers.size() < 3 and lives < START_LIVES + _level("hull"):
		offers.append("patch")
	if offers.size() < 3:
		offers.append("bounty")
	state = "refit"
	host.sfx("level_up", 1.0, -4.0)


func _take_refit(i: int) -> void:
	if i < 0 or i >= offers.size():
		return
	var id: String = offers[i]
	if id == "patch":
		lives += 1
	elif id == "bounty":
		score += 300 * sector
	elif id == "bomb":
		bombs = 1                        # a charge is carried, not fitted: use it and it has to turn up again
	else:
		refits[id] = _level(id) + 1
		if id == "hull":
			lives += 1
	host.sfx("perk_pick")
	sector += 1
	_begin_sector()


func _lose_life() -> void:
	if shield > 0:
		shield -= 1
		invuln = 1.2
		host.sfx("sh_shield", 1.0, -4.0)
		return
	_burst(ship_pos, 18, host.COPPER_LIT)
	host.sfx("sh_explode", 1.0, -4.0)
	lives -= 1
	if lives <= 0:
		state = "over"
		new_best = host.record(score)
		host.sfx("lose_sting")
	else:
		state = "dead"
		respawn = 1.4


func _restart() -> void:
	sector = 1
	score = 0
	lives = START_LIVES
	bombs = 0
	refits.clear()
	bits.clear()
	new_best = false
	_begin_sector()


func _fire() -> void:
	if cooldown > 0.0 or state != "play":
		return
	cooldown = SHOT_GAP * pow(0.75, _level("rapid"))
	var dir := Vector2.RIGHT.rotated(ship_angle)
	var nose := ship_pos + dir * 9.0
	var angles: Array = [0.0]
	if _level("spread") > 0:
		angles = [-0.22, 0.0, 0.22]
	var sides: Array = [0.0]
	if _level("twin") > 0 and _level("spread") == 0:
		sides = [-3.5, 3.5]
	for a in angles:
		for side in sides:
			var d := dir.rotated(float(a))
			shots.append({"id": _id(), "p": nose + dir.orthogonal() * float(side), "v": d * SHOT_SPEED + ship_vel * 0.3,
				"life": SHOT_LIFE * (1.0 + 0.5 * _level("range")), "pierce": _level("pierce"), "enemy": false})
	host.sfx("sh_laser", rng.randf_range(1.25, 1.4), -12.0)


func _bomb() -> void:
	if bombs <= 0 or state != "play":
		return
	bombs -= 1
	host.sfx("rock_break", 0.7, -2.0)
	for r in rocks.duplicate():
		_damage_rock(r)


# One hit on a rock: an ordinary one breaks, an iron one takes three.
func _damage_rock(r: Dictionary) -> void:
	r["hp"] = int(r["hp"]) - 1
	if int(r["hp"]) > 0:
		_burst(r["p"], 3, host.COPPER_LIT)
		host.sfx("sh_hit", 0.8, -8.0)
	else:
		_hit_rock(r)


func _hit_rock(r: Dictionary) -> void:
	rocks.erase(r)
	var size: int = int(r["size"])
	score += roundi(int(POINTS[size]) * (1.0 + 0.5 * _level("salvage")))
	_burst(r["p"], 4 + size * 3, host.SCREEN_TEXT)
	host.sfx("rock_crack" if size > 1 else "rock_break", rng.randf_range(0.9, 1.15), -8.0)
	if size > 1:
		for k in 2:
			_add_rock(r["p"], size - 1, r["v"])


func _burst(p: Vector2, n: int, col: Color) -> void:
	for k in n:
		bits.append({"id": _id(), "p": p, "v": Vector2.RIGHT.rotated(rng.randf_range(0, TAU)) * rng.randf_range(20, 90),
			"life": rng.randf_range(0.3, 0.7), "col": col})


func _wrap(p: Vector2) -> Vector2:
	return Vector2(fposmod(p.x, FIELD.x), fposmod(p.y, FIELD.y))


# Distance across the wrapped screen.
func _near(a: Vector2, b: Vector2, d: float) -> bool:
	var dx := absf(a.x - b.x)
	var dy := absf(a.y - b.y)
	dx = minf(dx, FIELD.x - dx)
	dy = minf(dy, FIELD.y - dy)
	return dx * dx + dy * dy < d * d


# ---------------------------------------------------------------- each frame
func update(delta: float) -> void:
	banner_time = maxf(0.0, banner_time - delta)
	for b in bits.duplicate():
		b["life"] = float(b["life"]) - delta
		b["p"] = Vector2(b["p"]) + Vector2(b["v"]) * delta
		if float(b["life"]) <= 0.0:
			bits.erase(b)
	if state in ["refit", "over", "won", "paused"]:
		return
	for r in rocks:
		r["p"] = _wrap(Vector2(r["p"]) + Vector2(r["v"]) * delta)
		r["rot"] = float(r["rot"]) + float(r["spin"]) * delta
	if state == "dead":
		respawn -= delta
		if respawn <= 0.0:
			state = "play"
			ship_pos = FIELD / 2.0
			ship_vel = Vector2.ZERO
			invuln = 2.0
		return
	# the fighter
	var engine := 1.0 + 0.25 * _level("engine")
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("ui_left")
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("ui_right")
	thrusting = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up")
	if left:
		ship_angle -= TURN * engine * delta
	if right:
		ship_angle += TURN * engine * delta
	if thrusting:
		ship_vel += Vector2.RIGHT.rotated(ship_angle) * THRUST * engine * delta
	ship_vel *= pow(DRAG, delta)
	if ship_vel.length() > MAX_SPEED * engine:
		ship_vel = ship_vel.normalized() * MAX_SPEED * engine
	ship_pos = _wrap(ship_pos + ship_vel * delta)
	cooldown = maxf(0.0, cooldown - delta)
	invuln = maxf(0.0, invuln - delta)
	if Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_fire()
	# shots
	for s in shots.duplicate():
		s["life"] = float(s["life"]) - delta
		s["p"] = _wrap(Vector2(s["p"]) + Vector2(s["v"]) * delta)
		if float(s["life"]) <= 0.0:
			shots.erase(s)
			continue
		if bool(s["enemy"]):
			if invuln <= 0.0 and _near(s["p"], ship_pos, 6.0):
				shots.erase(s)
				_lose_life()
				return
			continue
		for r in rocks:
			if _near(s["p"], r["p"], float(SIZES[int(r["size"])])):
				_damage_rock(r)
				if int(s["pierce"]) > 0:
					s["pierce"] = int(s["pierce"]) - 1
				else:
					shots.erase(s)
				break
		if not shots.has(s):
			continue
		for m in mines:
			if _near(s["p"], m["p"], 7.0):
				shots.erase(s)
				mines.erase(m)
				score += MINE_POINTS
				_burst(m["p"], 10, host.RED)
				host.sfx("sh_explode", 1.5, -8.0)
				break
		if not shots.has(s):
			continue
		for c in cutters:
			if _near(s["p"], c["p"], 8.0):
				shots.erase(s)
				c["hp"] = int(c["hp"]) - 1
				host.sfx("sh_hit", 1.2, -8.0)
				if int(c["hp"]) <= 0:
					cutters.erase(c)
					score += CUTTER_POINTS
					_burst(c["p"], 14, host.COPPER_LIT)
					host.sfx("sh_explode", 1.3, -8.0)
				break
	# the Chernobog
	if cutter_timer >= 0.0:
		cutter_timer -= delta
		if cutter_timer <= 0.0 and cutters.size() < 1 + int((sector - 3) / 2.0) and not (rocks.is_empty() and mines.is_empty()):
			var from_left := rng.randf() < 0.5
			cutters.append({"id": _id(), "p": Vector2(0.0 if from_left else FIELD.x, rng.randf_range(30, FIELD.y - 30)),
				"v": Vector2(1 if from_left else -1, rng.randf_range(-0.3, 0.3)) * (40.0 + 4.0 * sector),
				"hp": 2 + int(sector / 6.0), "fire": 1.5, "life": 14.0})
			cutter_timer = rng.randf_range(9.0, 14.0) * maxf(0.35, 1.0 - 0.04 * (sector - 3))
	for c in cutters.duplicate():
		c["p"] = _wrap(Vector2(c["p"]) + Vector2(c["v"]) * delta)
		c["fire"] = float(c["fire"]) - delta
		c["life"] = float(c["life"]) - delta
		if float(c["fire"]) <= 0.0:
			c["fire"] = maxf(1.2, 2.4 - 0.1 * sector)
			var aim := (ship_pos - Vector2(c["p"])).normalized().rotated(rng.randf_range(-0.15, 0.15))
			for turn in ([-0.12, 0.12] if sector >= 12 else [0.0]):
				shots.append({"id": _id(), "p": c["p"], "v": aim.rotated(float(turn)) * 150.0, "life": 1.6, "pierce": 0, "enemy": true})
			host.sfx("sh_blaster", 0.9, -12.0)
		if float(c["life"]) <= 0.0:
			cutters.erase(c)             # it jumps out
		elif invuln <= 0.0 and _near(c["p"], ship_pos, 10.0):
			cutters.erase(c)
			_lose_life()
			return
	# seeker mines: they drift after the fighter, the short way round the wrapped screen
	var mine_speed := minf(70.0, 24.0 + 1.5 * sector)
	for m in mines.duplicate():
		var to := ship_pos - Vector2(m["p"])
		if absf(to.x) > FIELD.x / 2.0:
			to.x -= signf(to.x) * FIELD.x
		if absf(to.y) > FIELD.y / 2.0:
			to.y -= signf(to.y) * FIELD.y
		m["v"] = Vector2(m["v"]).move_toward(to.normalized() * mine_speed, 60.0 * delta)
		m["p"] = _wrap(Vector2(m["p"]) + Vector2(m["v"]) * delta)
		if invuln <= 0.0 and _near(m["p"], ship_pos, 8.0):
			mines.erase(m)
			_burst(m["p"], 10, host.RED)
			_lose_life()
			return
	# rocks against the fighter
	if invuln <= 0.0:
		for r in rocks:
			if _near(r["p"], ship_pos, float(SIZES[int(r["size"])]) + 4.0):
				_hit_rock(r)
				_lose_life()
				return
	if rocks.is_empty() and cutters.is_empty() and mines.is_empty():
		score += 100 * sector
		if sector >= LAST_SECTOR:
			state = "won"                # the belt is run
			new_best = host.record(score)
			host.sfx("fest_fanfare")
		else:
			_offer_refits()


# ---------------------------------------------------------------- input
func press(id: String) -> void:
	if id.begins_with("refit/"):
		_take_refit(id.substr(6).to_int())
	elif id == "again":
		_restart()
	elif id == "resume":
		state = "play"
	elif id == "leave":
		host.hide_game()


func click() -> void:
	pass


func cancel() -> void:
	if state == "paused":
		state = "play"
	elif state in ["play", "dead"]:
		state = "paused"
	elif state in ["over", "won"]:
		host.hide_game()


func key(code: int) -> void:
	if code == KEY_B or code == KEY_Q:
		_bomb()
	elif state == "refit" and code >= KEY_1 and code <= KEY_3:
		_take_refit(code - KEY_1)
	elif state in ["over", "won"] and (code == KEY_ENTER or code == KEY_R):
		_restart()


# ---------------------------------------------------------------- drawing
func draw(area: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var side := 136.0
	var play := Rect2(area.position.x + floorf((area.size.x - side - 10 - FIELD.x) / 2.0), area.position.y + floorf((area.size.y - FIELD.y) / 2.0), FIELD.x, FIELD.y)
	host.scope(play)
	var o := play.position
	for r in rocks:
		var pts := PackedVector2Array()
		for v in r["shape"]:
			pts.append(o + Vector2(r["p"]) + Vector2(v).rotated(float(r["rot"])))
		var iron: bool = bool(r.get("iron", false))
		cv.draw_colored_polygon(pts, Color("#4d4136") if iron else Color("#3b463f"))
		pts.append(pts[0])
		cv.draw_polyline(pts, host.OCHRE if iron else host.SCREEN_TEXT, 2.0 if iron and int(r["hp"]) > 1 else 1.0)
	for m in mines:
		var p: Vector2 = o + Vector2(m["p"])
		cv.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), Color("#2a1614"))
		cv.draw_polyline(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0), p + Vector2(0, -6)]), host.RED, 1.0)
		if int(Time.get_ticks_msec() / 250.0) % 2 == 0:
			cv.draw_rect(Rect2(p.x - 1, p.y - 1, 3, 3), host.RED)
	for c in cutters:
		var p: Vector2 = o + Vector2(c["p"])
		var f := 1.0 if Vector2(c["v"]).x >= 0 else -1.0
		cv.draw_colored_polygon(PackedVector2Array([p + Vector2(8 * f, 0), p + Vector2(-6 * f, -6), p + Vector2(-3 * f, 0), p + Vector2(-6 * f, 6)]), host.OCHRE)
		cv.draw_rect(Rect2(p.x - 1, p.y - 1, 2, 2), host.COPPER_LIT)
	for s in shots:
		var p: Vector2 = o + Vector2(s["p"])
		cv.draw_rect(Rect2(p.x - 1, p.y - 1, 3, 3), host.RED if bool(s["enemy"]) else host.COPPER_LIT)
	for b in bits:
		var p: Vector2 = o + Vector2(b["p"])
		var col: Color = b["col"]
		col.a = clampf(float(b["life"]) * 2.0, 0.0, 1.0)
		cv.draw_rect(Rect2(p.x, p.y, 2, 2), col)
	if state in ["play", "paused", "refit"] and not (invuln > 0.0 and int(invuln * 10) % 2 == 1):
		var d := Vector2.RIGHT.rotated(ship_angle)
		var n := d.orthogonal()
		var p: Vector2 = o + ship_pos
		var hull := PackedVector2Array([p + d * 9, p - d * 6 + n * 6, p - d * 3, p - d * 6 - n * 6])
		cv.draw_colored_polygon(hull, host.IVORY)
		hull.append(hull[0])
		cv.draw_polyline(hull, host.TEAL, 1.0)
		if thrusting and state == "play":
			cv.draw_colored_polygon(PackedVector2Array([p - d * 4 + n * 2, p - d * 4 - n * 2, p - d * rng.randf_range(8, 12)]), host.COPPER_LIT)
		if shield > 0:
			var k := 13.0
			var ring := PackedVector2Array()
			for a in 8:
				ring.append(p + Vector2.RIGHT.rotated(TAU * a / 8.0 + PI / 8.0) * k)
			ring.append(ring[0])
			cv.draw_polyline(ring, Color(host.TEAL, 0.7), 1.0)
	if banner_time > 0.0:
		host.txt_c(play.get_center().x, play.position.y + 40, banner, "strong", host.SCREEN_TEXT)
	_draw_side(Rect2(play.end.x + 12, play.position.y - 2, side, play.size.y + 4))
	if state == "refit":
		_draw_refits(play)
	elif state in ["over", "won"]:
		_draw_over(play)
	elif state == "paused":
		_draw_paused(play)


func _draw_side(p: Rect2) -> void:
	host.panel(p)
	var x := p.position.x + 9
	var y := p.position.y + 8
	host.txt(Vector2(x, y), "SECTOR", "micro", host.MUTED)
	host.txt(Vector2(x, y + 9), str(sector), "strong", host.INK)
	host.txt(Vector2(x + 62, y), "SCORE", "micro", host.MUTED)
	host.txt(Vector2(x + 62, y + 9), str(score), "strong", host.OCHRE)
	y += 36
	host.txt(Vector2(x, y), "HULLS", "micro", host.MUTED)
	for i in mini(lives, 9):
		var c := Vector2(x + 5 + i * 12, y + 17)
		host.canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(4, 4), c + Vector2(0, 2), c + Vector2(-4, 4)]), host.TEAL)
	y += 30
	host.txt(Vector2(x, y), "DEFLECTOR %d   CHARGES %d" % [shield, bombs], "micro", host.MUTED)
	y += 14
	host.canvas.draw_rect(Rect2(x, y, p.size.x - 18, 1), host.RULE)
	y += 6
	host.txt(Vector2(x, y), "REFITS", "micro", host.MUTED)
	y += 12
	if refits.is_empty():
		host.txt(Vector2(x, y), "None yet", "label", host.MUTED)
	for id in refits:
		var lv: int = int(refits[id])
		host.txt(Vector2(x, y), str(REFITS[id][0]) + ("" if lv == 1 else "  x%d" % lv), "label", host.INK)
		y += 13
	host.txt(Vector2(x, p.end.y - 20), "BEST  %d" % int(host.best.get("rocks", 0)), "micro", host.TEAL)


func _draw_refits(play: Rect2) -> void:
	host.canvas.draw_rect(play, Color(0, 0, 0, 0.45))
	host.txt_c(play.get_center().x, play.position.y + 26, "SECTOR %d CLEAR" % sector, "strong", host.SCREEN_TEXT)
	host.txt_c(play.get_center().x, play.position.y + 46, "PICK A REFIT FOR THE NEXT ONE", "micro", host.SCREEN_TEXT)
	var w := 140.0
	var x0 := play.get_center().x - (w * offers.size() + 10 * (offers.size() - 1)) / 2.0
	for i in offers.size():
		var r := Rect2(x0 + i * (w + 10), play.position.y + 70, w, 150)
		var id: String = offers[i]
		var lit: bool = host.hover == "refit/%d" % i
		host.panel(r, lit)
		host.txt(Vector2(r.position.x + 8, r.position.y + 8), "%d" % (i + 1), "micro", host.OCHRE)
		host.txt(Vector2(r.position.x + 8, r.position.y + 22), str(REFITS[id][0]), "strong", host.INK)
		host.wrap(Vector2(r.position.x + 8, r.position.y + 46), w - 16, str(REFITS[id][1]), "label", host.MUTED, 13.0)
		if _level(id) > 0:
			host.txt(Vector2(r.position.x + 8, r.end.y - 44), "NOW LEVEL %d" % _level(id), "micro", host.TEAL)
		host.button("refit/%d" % i, Rect2(r.position.x + 8, r.end.y - 28, w - 16, 20), "Fit it", lit)


# The end of a run, lost or won: your score, and where it lands on the cabinet's board.
func _draw_over(play: Rect2) -> void:
	host.canvas.draw_rect(play, Color(0, 0, 0, 0.5))
	var r := Rect2(play.get_center().x - 120, play.get_center().y - 118, 240, 236)
	host.panel(r)
	var won: bool = state == "won"
	host.txt_c(r.get_center().x, r.position.y + 10, "BELT CLEARED" if won else "RUN OVER", "micro", host.TEAL if won else host.MUTED)
	host.txt_c(r.get_center().x, r.position.y + 24, "You win!  %d" % score if won else "Score %d" % score, "strong", host.OCHRE)
	host.txt_c(r.get_center().x, r.position.y + 48, "All %d sectors run." % LAST_SECTOR if won else "You reached sector %d of %d." % [sector, LAST_SECTOR], "label", host.INK)
	host.txt_c(r.get_center().x, r.position.y + 63, "A new best!" if new_best else "Best: %d" % int(host.best.get("rocks", 0)), "label", host.TEAL)
	var rows: Array = BOARD.duplicate()
	rows.append(["You", score])
	rows.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	var y := r.position.y + 84
	host.canvas.draw_rect(Rect2(r.position.x + 14, y - 4, r.size.x - 28, 1), host.RULE)
	for i in rows.size():
		var mine_row: bool = str(rows[i][0]) == "You"
		var col: Color = host.OCHRE if mine_row else host.INK
		if mine_row:
			host.canvas.draw_rect(Rect2(r.position.x + 14, y - 1, r.size.x - 28, 15), host.PANEL_HOVER)
		host.txt(Vector2(r.position.x + 20, y), "%d" % (i + 1), "label", host.MUTED)
		host.txt(Vector2(r.position.x + 40, y), str(rows[i][0]), "label", col)
		var pts := str(int(rows[i][1]))
		host.txt(Vector2(r.end.x - 20 - host.width(pts, "label"), y), pts, "label", col)
		y += 16
	host.button("again", Rect2(r.position.x + 14, r.end.y - 30, 100, 20), "Play again", true)
	host.button("leave", Rect2(r.end.x - 114, r.end.y - 30, 100, 20), "Leave")


func _draw_paused(play: Rect2) -> void:
	host.canvas.draw_rect(play, Color(0, 0, 0, 0.45))
	var r := Rect2(play.get_center().x - 90, play.get_center().y - 45, 180, 90)
	host.panel(r)
	host.txt_c(r.get_center().x, r.position.y + 12, "PAUSED", "strong", host.INK)
	host.button("resume", Rect2(r.position.x + 12, r.end.y - 32, 74, 20), "Resume", true)
	host.button("leave", Rect2(r.end.x - 86, r.end.y - 32, 74, 20), "Leave")

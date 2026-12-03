extends Node2D
# The Leviathan, cavern floor 45 (2 Dec 2026). Zachary: "classic boss fight, mainly it will throw rocks at you that
# you have to dodge, since it is in the water, you use the blaster pistol, then it changes to going underwater and
# sneding tenticals out from pools in the fight arena you can swing your melee weapon for better damage when they cool
# down after they swing at you. then like maybe at have health it has a 3rd attack where it bangs the celing sending
# random falling rocks down you have to dodge by seeing their shadow. along with the other 2 attack phases"
#
# It never leaves the water. The fight goes round:
#   rocks      it stands up out of the sea and throws rocks at you; a shadow grows where each will land. Only the
#              blaster reaches it out there.
#   dive       it sinks
#   tentacles  a tentacle bursts from the tide pool nearest you, rears back (its strike shows on the ground), slams
#              down, then lies stunned: hit it then, and your melee weapon does triple damage to the Leviathan
#              itself (the blaster does its usual). It pulls back after a few blows or when the stun wears off.
#   surface    it comes back up
#   slam       from half health on, between tentacles and rocks: it beats the cavern roof and rocks fall at random
#              (and some where you stand), each with a shadow that grows before it lands. It can be shot meanwhile.
# Numbers agreed 2 Dec: 80 health alone (half again with a partner), each rock or tentacle takes 2 of your 10
# hearts, triple melee damage on a stunned tentacle. All the numbers are the constants below.
#
# Co-op (3 Dec; Zachary: "lets work on the levian fight then adding co op for the fight"): both games keep a copy of
# the fight. One copy runs it (role "auth": it picks every throw, tentacle and falling rock, aims them at either
# player, keeps the health, and tells the other game); the other follows ("puppet"): it sends its player's hits to
# the runner and plays the rocks and tentacles it's told about by itself, so each game judges whether its own player
# was hit. A copy that has just arrived (or come back) follows and asks who's running it; if nobody answers for
# 1.5 s, it runs the fight itself. Messages go through scripts/net.gd boss_send. Played together it has half again
# the health (120), whichever of you is down there.
#
# Art (Claude's stand-ins, tools/dev/mine_boss_art.py; what the artist's must hold is in the Project doc
# claude/echo-landing-leviathan-art-handoff.md): art/boss/leviathan_boss.png, tentacle_segment.png, tentacle_tip.png,
# boss_rock.png; the tide pools are main.gd's (art/boss/tide_pool.png). Shadows, the strike marks, the water round it
# and the health bar are drawn here in code.
# Made by main.gd _wake_leviathan; main.gd ticks it with the creatures, sends it melee swings (_swing_hits), blaster
# bolts (scripts/blaster_bolt.gd) and the other game's messages (leviathan_net), and is told when it dies
# (leviathan_defeated).

const SHEET = preload("res://art/boss/leviathan_boss.png")
const SEGMENT = preload("res://art/boss/tentacle_segment.png")
const TIP = preload("res://art/boss/tentacle_tip.png")
const ROCK = preload("res://art/boss/boss_rock.png")

const HP_SOLO := 80
const HIT_DAMAGE := 2            # a rock, a falling rock or a tentacle's slam
const MELEE_MULT := 3            # on a stunned tentacle
const TENTACLE_BLOWS := 3        # a stunned tentacle pulls back after this many melee blows
const ROCKS_FOR := 9.0           # seconds of throwing before it dives
const ROCK_EVERY := 1.3          # seconds between throws (ROCK_EVERY_HURT below half health)
const ROCK_EVERY_HURT := 1.0
const ROCK_FLIGHT := 1.1         # seconds a thrown rock is in the air
const TENTACLES := 3             # tentacles each time it dives (TENTACLES_HURT below half health)
const TENTACLES_HURT := 4
const SLAM_FOR := 5.0            # seconds of falling rocks
const FALL_EVERY := 0.32         # seconds between falling rocks
const FALL_TIME := 1.0           # seconds from a falling rock's shadow appearing to it landing
const LAND_RADIUS := 11.0        # px: a landing rock hits you this close to its middle
const STRIKE_LENGTH := 60.0      # px: how far a tentacle's slam reaches from its pool
const STRIKE_WIDTH := 9.0        # px either side of that line
# Sizes on screen, in world units (a tile is 16), whatever the art's own size: the artist draws at the game's 24 px a
# tile (a 192 x 192 frame for the body), Claude's stand-ins are coarser; both are scaled to these.
const BODY_SIZE := 128.0         # a frame of leviathan_boss.png, 8 tiles across
const WATERLINE := 0.875         # where the water cuts each frame, from its top (168 of 192)
const ROCK_SIZE := 16.0          # a rock, one tile
const HIT_INSET := 0.12          # bolts hit the idle frame's drawn part above the water, less this much each side
const MOUTH_AT := 0.3            # rocks are thrown from this far down from the top of it
# Tentacle timings: bubbling in the pool, rising, rearing back (its strike shows), the slam, lying stunned, going back
const T_BUBBLE := 0.6
const T_RISE := 0.35
const T_REAR := 0.6
const T_SLAM := 0.1
const T_STUN := 1.5
const T_BACK := 0.35
const HP_TOGETHER := 120         # in co-op (agreed 2 Dec: half again)
const SYNC_EVERY := 0.5          # co-op: the runner's copy sends where the fight stands this often
const QUIET_FOR := 1.5           # co-op: a following copy that hears nothing this long runs the fight itself

# frames of art/boss/leviathan_boss.png
const F_IDLE := 0
const F_IDLE2 := 1
const F_REAR := 2
const F_THROW := 3
const F_ROAR := 4
const F_HURT := 5
const F_HALF := 6
const F_LOW := 7

var world                        # main.gd
var area := ""
var hp := HP_SOLO
var max_hp := HP_SOLO
var state := "wait"              # wait (for the talk box), rise, rocks, dive, tentacles, surface, slam, dead, gone
var pools: Array = []            # the tide pools: {"at": Vector2 (middle), "sprite": Sprite2D}
var _t := 0.0                    # seconds in this state
var _anim := 0.0
var _next := 0.0                 # countdown to the next throw, tentacle or falling rock
var _hurt := 0.0
var _rocks: Array = []           # {"from", "to", "t", "dur", "fall"}: thrown or falling
var _bits: Array = []            # broken rock flying apart: {"at", "v", "t"}
var _tents: Array = []           # {"id", "node", "pool", "aim", "phase", "t", "dir", "blows"}
var _tents_left := 0
var _slammed := false            # this time round, it has beaten the roof
var _shake := 0.0
var _rng := RandomNumberGenerator.new()
var _body: Sprite2D
var _hit := Rect2(-24, -76, 48, 76)  # where bolts hit it, from where it meets the water (set from the art in setup)
var _mouth := Vector2(0, -50)       # where its rocks come from
var _front: Node2D               # the water in front of it
var _ground: Node2D              # shadows and strike marks, under everyone (in main.gd ground_fx)
var _air: Node2D                 # rocks in the air, over everyone
var _bar_layer: CanvasLayer
var _bar: Control
var role := "auth"               # co-op: "auth" runs the fight, "puppet" follows the partner's game (see the top)
var _quiet := 0.0                # co-op, following: seconds since the runner last said anything
var _sync_t := 0.0
var _tid := 0                    # the last tentacle's number (both games name tentacles by it)
var _was_here := false


func setup(main, area_key: String, at: Vector2, tide_pools: Array) -> void:
	world = main
	area = area_key
	position = at
	pools = tide_pools
	_rng.randomize()
	if _linked():
		max_hp = HP_TOGETHER
		hp = max_hp
		role = "puppet"                 # until it hears who's running the fight (tick asks)
	_body = Sprite2D.new()
	_body.texture = SHEET
	_body.hframes = 8
	var fh: float = float(SHEET.get_height())
	_body.scale = Vector2.ONE * (BODY_SIZE / (float(SHEET.get_width()) / 8.0))
	_body.offset = Vector2(0, fh * (0.5 - WATERLINE))      # the frame's waterline on this node
	_measure()
	_body.frame = F_LOW
	add_child(_body)
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	draw.connect(_draw_back)
	_ground = Node2D.new()                 # at the world's origin, like ground_fx: it draws in world positions
	_ground.draw.connect(_draw_ground)
	world.ground_fx.add_child(_ground)
	_air = Node2D.new()
	_air.z_index = 20
	_air.draw.connect(_draw_air)
	world.actors.add_child(_air)
	_bar_layer = CanvasLayer.new()
	_bar_layer.layer = 9
	add_child(_bar_layer)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.draw.connect(_draw_bar)
	_bar_layer.add_child(_bar)


# Where bolts hit it and where its rocks come from, read off the idle frame's drawn pixels, so any art fits.
func _measure() -> void:
	var fw: int = int(float(SHEET.get_width()) / 8.0)
	var fh: int = SHEET.get_height()
	var img: Image = SHEET.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var used: Rect2i = img.get_region(Rect2i(0, 0, fw, fh)).get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return
	var k: float = BODY_SIZE / float(fw)
	var water: float = float(fh) * WATERLINE
	var x0: float = (float(used.position.x) - fw * 0.5) * k
	var top: float = (float(used.position.y) - water) * k
	var w: float = float(used.size.x) * k
	_hit = Rect2(x0 + w * HIT_INSET, top, w * (1.0 - 2.0 * HIT_INSET), -top)
	_mouth = Vector2(0, top * (1.0 - MOUTH_AT))


func _exit_tree() -> void:
	for n in [_ground, _air]:
		if is_instance_valid(n):
			n.queue_free()
	for tt in _tents:
		if is_instance_valid(tt["node"]):
			tt["node"].queue_free()
	_cam_offset(Vector2.ZERO)


func alive() -> bool:
	return state != "dead" and state != "gone"


# ---------------------------------------------------------------- each frame (main.gd, with the creatures)

func tick(delta: float) -> void:
	var here: bool = world.current_area == area
	visible = here
	_ground.visible = here
	_air.visible = here
	_bar_layer.visible = here and not (state in ["wait", "gone"])
	if here and not _was_here and _linked():
		role = "puppet"                    # just come (back) down: ask who's running the fight
		_quiet = 0.0
		_tell("hello", [_snapshot()])
	_was_here = here
	if state == "gone" or not here:
		return                             # (you've climbed away: it waits for you)
	_t += delta
	_anim += delta
	_hurt = maxf(0.0, _hurt - delta)
	var runs: bool = role == "auth"
	if not runs:
		_quiet += delta
		if _quiet >= QUIET_FOR or not _linked():
			role = "auth"                  # nobody else is running it (or the link has gone): this copy does
			runs = true
	else:
		_sync_t += delta
		if _sync_t >= SYNC_EVERY and _linked():
			_sync_t = 0.0
			_tell("sync", [state, _t, hp, max_hp, _next, _tents_left, _slammed])
	match state:
		"wait":
			if runs and not world.dialogue.active:
				_go("rise")
		"rise":
			if runs and _t >= 1.4:
				_next = 0.6
				_go("rocks")
		"rocks":
			_next -= delta                 # (following, only for the wind-up pose: the runner says when it throws)
			if runs and _next <= 0.0:
				_throw()
				_next = ROCK_EVERY_HURT if hp * 2 <= max_hp else ROCK_EVERY
			if runs and _t >= ROCKS_FOR:
				_go("dive")
		"dive":
			if runs and _t >= 1.2:
				_tents_left = TENTACLES_HURT if hp * 2 <= max_hp else TENTACLES
				_next = 0.4
				_go("tentacles")
		"tentacles":
			if runs:
				_next -= delta
				if _tents_left > 0 and _next <= 0.0 and _tents.size() < 2:
					_send_tentacle()
					_tents_left -= 1
					_next = 99.0               # the next waits for this one to strike
				if _tents_left <= 0 and _tents.is_empty():
					_go("surface")
		"surface":
			if runs and _t >= 1.2:
				if hp * 2 <= max_hp and not _slammed:
					_slammed = true
					_next = 0.9
					_go("slam")
				else:
					_slammed = false
					_next = 0.5
					_go("rocks")
		"slam":
			if _t >= 0.9:
				if _t - delta < 0.9:
					world.sfx("crash_impact", 0.55)
					world.sfx("rock_crack", 0.6)
					_shake = 0.8
				if runs:
					_next -= delta
					if _next <= 0.0 and _t < 0.9 + SLAM_FOR:
						_drop_rock()
						_next = FALL_EVERY
					if _t >= 0.9 + SLAM_FOR + FALL_TIME:
						_next = 0.8
						_go("rocks")
		"dead":
			if _t >= 2.2:
				state = "gone"
				_body.visible = false
	_tick_rocks(delta)
	_tick_tentacles(delta)
	_tick_pools()
	_pose()
	if _shake > 0.0:
		_shake -= delta
		_cam_offset(Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3)) if _shake > 0.0 else Vector2.ZERO)
	queue_redraw()
	_front.queue_redraw()
	_ground.queue_redraw()
	_air.queue_redraw()
	_bar.queue_redraw()


# A new phase: what both games see and hear as it starts. The runner tells the other game.
func _go(next: String) -> void:
	state = next
	_t = 0.0
	match next:
		"rise":
			world.sfx("fish_splash", 0.5)
			world.sfx("hull_groan", 0.6, -2.0)
			_shake = 0.6
		"dive":
			world.sfx("fish_splash", 0.6)
		"surface":
			world.sfx("fish_splash", 0.5)
	if role == "auth":
		_tell("go", [next, hp, max_hp, _next, _tents_left, _slammed])


func _cam_offset(o: Vector2) -> void:
	if world == null or not is_instance_valid(world.player) or not is_instance_valid(world.cutscene):
		return
	if not world.cutscene.running:
		world.player._cam.offset = o


# Who it can aim at: you, and your partner if they're on the shore with you (by peer id).
func _target_ids() -> Array:
	var out: Array = []
	for id in world.players:
		var ps = world.players[id]
		if ps == world.me or (world._with_me(ps) and not bool(ps.in_scene)):
			out.append(id)
	return out


func _player_pos(id) -> Vector2:
	var ps = world.players.get(id)
	if ps == null or ps == world.me:
		return world.player.position
	return ps.pos


# One of you, at random.
func _target() -> Vector2:
	return _player_pos(_pick())


func _pick():
	var ids: Array = _target_ids()
	return ids[_rng.randi() % ids.size()] if not ids.is_empty() else world.me.id


# How it looks this frame.
func _pose() -> void:
	_body.visible = not (state in ["tentacles", "gone"])
	_body.modulate = Color(1, 0.55, 0.55) if _hurt > 0.0 and int(_hurt * 20.0) % 2 == 0 else Color.WHITE
	var f := F_IDLE if int(_anim * 2.5) % 2 == 0 else F_IDLE2
	match state:
		"wait":
			f = F_LOW
		"rise", "surface":
			f = F_LOW if _t < 0.4 else (F_HALF if _t < 0.8 else F_IDLE)
		"dive":
			f = F_IDLE if _t < 0.3 else (F_HALF if _t < 0.7 else F_LOW)
			_body.visible = _t < 1.0
		"rocks":
			if _next < 0.35:
				f = F_REAR                 # winding up the next throw
			elif _next > (ROCK_EVERY_HURT if hp * 2 <= max_hp else ROCK_EVERY) - 0.25:
				f = F_THROW
		"slam":
			f = F_ROAR if _t < 1.3 else f
		"dead":
			f = F_HURT if _t < 0.5 else (F_HALF if _t < 1.2 else F_LOW)
	if _hurt > 0.15 and state in ["rocks", "slam"]:
		f = F_HURT
	_body.frame = f
	_body.position.y = sin(_anim * 1.7) * 1.5


# ---------------------------------------------------------------- rocks

func _throw() -> void:
	var to: Vector2 = _target() + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-8, 8))
	_rocks.append({"from": position + _mouth, "to": to, "t": 0.0, "dur": ROCK_FLIGHT, "fall": false})
	world.sfx("weapon_swing", 0.55, -2.0)
	_tell("rock", [position + _mouth, to, ROCK_FLIGHT, false])


func _drop_rock() -> void:
	var to: Vector2
	if _rng.randf() < 0.35:
		to = _target() + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6))   # some where you stand
	else:
		to = _shore_spot()
	_rocks.append({"from": to + Vector2(0, -200), "to": to, "t": 0.0, "dur": FALL_TIME, "fall": true})
	_tell("rock", [to + Vector2(0, -200), to, FALL_TIME, true])


# A random spot on the shore (floor you could stand on, not the sea, a wall or a pool).
func _shore_spot() -> Vector2:
	for k in 30:
		var p := Vector2(_rng.randf_range(2 * 16, 31 * 16), _rng.randf_range(2 * 16, 35 * 16))
		if not world.solid_at(p) and p.distance_to(position) > 80.0:
			return p
	return _target()


func _tick_rocks(delta: float) -> void:
	for r in _rocks.duplicate():
		r["t"] = float(r["t"]) + delta
		if float(r["t"]) >= float(r["dur"]):
			_rocks.erase(r)
			_land(r["to"])
	for b in _bits.duplicate():
		b["t"] = float(b["t"]) + delta
		b["at"] = (b["at"] as Vector2) + (b["v"] as Vector2) * delta
		if float(b["t"]) > 0.35:
			_bits.erase(b)


func _land(at: Vector2) -> void:
	if world.current_area == area:
		world.sfx("rock_break", _rng.randf_range(0.8, 1.0), -4.0)
	for k in 5:
		_bits.append({"at": at, "v": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 70), "t": 0.0})
	if world.current_area == area and world.player.position.distance_to(at) < LAND_RADIUS:
		world.hurt_player(HIT_DAMAGE, at)


# ---------------------------------------------------------------- tentacles

func _send_tentacle() -> void:
	if pools.is_empty():
		_tents_left = 0
		return
	var aim = _pick()                     # the one of you it goes for
	var me: Vector2 = _player_pos(aim)
	var best := 0
	var order: Array = range(pools.size())
	order.sort_custom(func(a, b): return (pools[a]["at"] as Vector2).distance_to(me) < (pools[b]["at"] as Vector2).distance_to(me))
	for i in order:                       # the nearest pool that hasn't a tentacle in it already
		if not _tents.any(func(tt): return int(tt["pool"]) == int(i)):
			best = int(i)
			break
	_tid += 1
	_spawn_tentacle(_tid, best, aim, false)
	_tell("tent", [_tid, best, aim])


func _spawn_tentacle(id: int, pool: int, aim, quiet: bool) -> Dictionary:
	var node := Node2D.new()
	node.position = pools[clampi(pool, 0, pools.size() - 1)]["at"]
	world.actors.add_child(node)
	var tt := {"id": id, "node": node, "pool": pool, "aim": aim, "phase": "bubble", "t": 0.0, "dir": Vector2.RIGHT,
		"blows": 0}
	node.draw.connect(_draw_tentacle.bind(tt))
	_tents.append(tt)
	if not quiet:
		world.sfx("water_pour", 0.6, -6.0)
	return tt


func _tick_tentacles(delta: float) -> void:
	for tt in _tents.duplicate():
		tt["t"] = float(tt["t"]) + delta
		var t: float = tt["t"]
		match str(tt["phase"]):
			"bubble":
				if t >= T_BUBBLE:
					_phase(tt, "rise")
					world.sfx("fish_splash", 0.8, -2.0)
			"rise":
				if t >= T_RISE:
					_phase(tt, "rear")
					var to: Vector2 = _player_pos(tt["aim"]) - (tt["node"] as Node2D).position
					tt["dir"] = to.normalized() if to.length() > 1.0 else Vector2.RIGHT
					_tell_if_runs("taim", [tt["id"], tt["dir"]])     # (the following game's guess is put right)
			"rear":
				if t >= T_REAR:
					_phase(tt, "slam")
			"slam":
				if t >= T_SLAM:
					_phase(tt, "stun")
					world.sfx("crash_impact", 1.1, -2.0)
					_shake = maxf(_shake, 0.2)
					if world.current_area == area and _on_strike(tt, world.player.position, STRIKE_WIDTH):
						world.hurt_player(HIT_DAMAGE, (tt["node"] as Node2D).position)
					_next = 0.5                # the next tentacle comes while this one lies there
			"stun":
				if t >= T_STUN or int(tt["blows"]) >= TENTACLE_BLOWS:
					_phase(tt, "back")
					_tell_if_runs("tback", [tt["id"]])
			"back":
				if t >= T_BACK:
					(tt["node"] as Node2D).queue_free()
					_tents.erase(tt)
		if is_instance_valid(tt["node"]):
			(tt["node"] as Node2D).queue_redraw()


func _phase(tt: Dictionary, p: String) -> void:
	tt["phase"] = p
	tt["t"] = 0.0


# Is this point on the line the tentacle strikes along (within w px of it)?
func _on_strike(tt: Dictionary, p: Vector2, w: float) -> bool:
	var a: Vector2 = (tt["node"] as Node2D).position
	var b: Vector2 = a + (tt["dir"] as Vector2) * STRIKE_LENGTH
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= w


func _tick_pools() -> void:
	for i in pools.size():
		var sp = pools[i]["sprite"]       # (untyped: a freed sprite can't go in a typed variable)
		if not is_instance_valid(sp):
			continue
		var f := 0
		for tt in _tents:
			if int(tt["pool"]) == i:
				f = 1 if str(tt["phase"]) == "bubble" else 2
		sp.frame = f


# ---------------------------------------------------------------- being hit

# A melee swing (main.gd _swing_hits): a stunned tentacle in the arc takes it, three times over.
func melee(origin: Vector2, dir: Vector2, reach: float, half_angle: float, damage: int) -> bool:
	if not alive():
		return false
	for tt in _tents:
		if str(tt["phase"]) != "stun":
			continue
		var a: Vector2 = (tt["node"] as Node2D).position
		var b: Vector2 = a + (tt["dir"] as Vector2) * STRIKE_LENGTH
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(origin, a, b)
		var v: Vector2 = near - origin
		if v.length() <= reach + 6.0 and (v.length() < 4.0 or absf(dir.angle_to(v)) <= half_angle + 0.3):
			tt["blows"] = int(tt["blows"]) + 1
			if role == "auth":
				take(damage * MELEE_MULT)
			else:
				_feel()
				_tell("thit", [tt["id"], damage * MELEE_MULT])     # the runner counts the blow on its copy too
			return true
	return false


# A blaster bolt at this point (scripts/blaster_bolt.gd): any of it above the water, or any tentacle that's out.
func bolt_hit(p: Vector2, damage: int) -> bool:
	if not bolt_touches(p):
		return false
	take(damage)
	return true


# Would a bolt here hit it? (Your partner's bolts on your screen stop here too, without doing anything.)
func bolt_touches(p: Vector2) -> bool:
	if not alive():
		return false
	var local: Vector2 = p - position - Vector2(0, _body.position.y)
	var up: bool = state in ["rocks", "slam"] or (state in ["rise", "surface"] and _t >= 0.8)     # (not while sunk)
	if _body.visible and up and _hit.has_point(local):
		return true
	for tt in _tents:
		var ph: String = str(tt["phase"])
		var up_at: Vector2 = (tt["node"] as Node2D).position + Vector2(0, -30)
		if (ph == "stun" and _on_strike(tt, p, 8.0)) or (ph in ["rear", "slam"] and p.distance_to(up_at) < 14.0):
			return true
	return false


# Damage to the Leviathan. A following copy only shows it and sends it to the runner, which keeps the health.
func take(amount: int) -> void:
	if not alive():
		return
	_feel()
	if role != "auth":
		_tell("hit", [amount])
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		_die()
	else:
		_tell("hp", [hp, max_hp])


func _feel() -> void:
	_hurt = 0.3
	world.sfx("hit", _rng.randf_range(0.6, 0.75))


func _die() -> void:
	_go("dead")
	_rocks.clear()
	for tt in _tents:
		_phase(tt, "back")
	world.sfx("hull_groan", 0.5)
	world.sfx("fish_splash", 0.4)
	_shake = 0.8
	world.leviathan_defeated(self, role == "auth")       # (in co-op the 500 credits are paid once, by the runner)


# ---------------------------------------------------------------- co-op (see the top; scripts/net.gd boss_send)

func _linked() -> bool:
	return world.link != null and world.link.together()


func _tell(what: String, args: Array, to_id: int = 0) -> void:
	if _linked():
		world.link.boss_send(what, args, to_id)


func _tell_if_runs(what: String, args: Array) -> void:
	if role == "auth":
		_tell(what, args)


func _snapshot() -> Dictionary:
	var tents: Array = []
	for tt in _tents:
		tents.append({"id": tt["id"], "pool": tt["pool"], "aim": tt["aim"], "phase": tt["phase"], "t": tt["t"],
			"dir": tt["dir"], "blows": tt["blows"]})
	var rocks: Array = []
	for r in _rocks:
		rocks.append((r as Dictionary).duplicate())
	return {"role": role, "state": state, "t": _t, "hp": hp, "max_hp": max_hp, "next": _next, "left": _tents_left,
		"slammed": _slammed, "tid": _tid, "tents": tents, "rocks": rocks}


# Take on the fight as the runner's game has it.
func _adopt(snap: Dictionary) -> void:
	state = str(snap["state"])
	_t = float(snap["t"])
	hp = int(snap["hp"])
	max_hp = int(snap["max_hp"])
	_next = float(snap["next"])
	_tents_left = int(snap["left"])
	_slammed = bool(snap["slammed"])
	_tid = int(snap["tid"])
	for tt in _tents:
		if is_instance_valid(tt["node"]):
			tt["node"].queue_free()
	_tents.clear()
	for d in snap["tents"]:
		var tt: Dictionary = _spawn_tentacle(int(d["id"]), int(d["pool"]), d["aim"], true)
		tt["phase"] = str(d["phase"])
		tt["t"] = float(d["t"])
		tt["dir"] = d["dir"]
		tt["blows"] = int(d["blows"])
	_rocks.clear()
	for r in snap["rocks"]:
		_rocks.append((r as Dictionary).duplicate())


# Who runs the fight, once two copies have met: a runner already at it keeps it; two that have both just come
# down leave it to the host's.
func _settle(theirs: Dictionary) -> void:
	if str(theirs.get("role", "")) == "auth":
		if role != "auth" or not world.link.is_host():
			_adopt(theirs)
			role = "puppet"
			_quiet = 0.0
		else:
			_tell("snap", [_snapshot()])       # two runners at once (a slow link): the host's goes on
	elif role == "puppet" and world.link.is_host():
		role = "auth"
		_tell("snap", [_snapshot()])


func _tent_by_id(id) -> Variant:
	for tt in _tents:
		if int(tt["id"]) == int(id):
			return tt
	return null


# A message from the other game's copy (main.gd leviathan_net).
func net_in(what: String, args: Array, from_id: int) -> void:
	if world.current_area != area:
		return                             # (you've climbed away: this copy is paused, and doesn't answer for the fight)
	if what in ["go", "sync", "rock", "tent", "taim", "tback", "hp"]:
		if role == "auth":
			return                         # (a runner going on from where it was, before the two have settled)
		_quiet = 0.0
	match what:
		"hello":                           # they've just come down: tell them how it stands, then settle
			_tell("snap", [_snapshot()], from_id)
			_settle(args[0])
		"snap":
			_settle(args[0])
			if role == "puppet":
				_quiet = 0.0
		"go":
			hp = int(args[1])
			max_hp = int(args[2])
			_next = float(args[3])
			_tents_left = int(args[4])
			_slammed = bool(args[5])
			if str(args[0]) == "dead":
				if alive():
					_die()
			elif alive():
				_go(str(args[0]))
		"sync":
			if alive() and str(args[0]) != state and str(args[0]) != "dead":
				state = str(args[0])
				_t = float(args[1])
			elif absf(_t - float(args[1])) > 0.4:
				_t = float(args[1])
			hp = int(args[2])
			max_hp = int(args[3])
			_next = float(args[4])
			_tents_left = int(args[5])
			_slammed = bool(args[6])
		"rock":
			_rocks.append({"from": args[0], "to": args[1], "t": 0.0, "dur": float(args[2]), "fall": bool(args[3])})
			if not bool(args[3]):
				world.sfx("weapon_swing", 0.55, -2.0)
				_next = ROCK_EVERY_HURT if hp * 2 <= max_hp else ROCK_EVERY      # (the throw pose)
		"tent":
			if _tent_by_id(args[0]) == null:
				_tid = maxi(_tid, int(args[0]))
				_spawn_tentacle(int(args[0]), int(args[1]), args[2], false)
		"taim":
			var tt = _tent_by_id(args[0])
			if tt != null:
				tt["dir"] = args[1]
		"tback":
			var tt = _tent_by_id(args[0])
			if tt != null and str(tt["phase"]) != "back":
				_phase(tt, "back")
		"hp":
			if int(args[0]) < hp:
				_hurt = maxf(_hurt, 0.2)       # your partner's hit
			hp = int(args[0])
			max_hp = int(args[1])
		"hit":                             # your partner's game hit it: the runner takes it
			if role == "auth":
				take(int(args[0]))
		"thit":                            # ... on a stunned tentacle, with their melee weapon
			if role == "auth":
				var tt = _tent_by_id(args[0])
				if tt != null:
					tt["blows"] = int(tt["blows"]) + 1
				take(int(args[1]))


# ---------------------------------------------------------------- drawing

func _draw_back() -> void:
	# rings on the water round it
	if state == "gone":
		return
	var k: float = fmod(_anim * 0.6, 1.0)
	for i in 2:
		var kk: float = fmod(k + i * 0.5, 1.0)
		var col := Color(0.6, 0.85, 0.95, 0.35 * (1.0 - kk))
		_ellipse(self, Vector2.ZERO, 30.0 + 40.0 * kk, 7.0 + 9.0 * kk, col, 1.0)
	if state in ["rise", "dive", "surface", "dead"] and _t < 1.2:
		_ellipse(self, Vector2.ZERO, 46.0, 12.0, Color(0.85, 0.95, 1.0, 0.5 * (1.0 - _t / 1.2)), 2.0)


func _draw_front() -> void:
	if not _body.visible:
		return
	# foam where it meets the water, along the bottom of its picture (cut off at the waterline)
	var half := PackedVector2Array()
	for i in 5:                           # faceted, like everything round in the game
		var a: float = PI * float(i) / 4.0
		half.append(Vector2(cos(a) * 34.0, sin(a) * 8.0))
	_front.draw_colored_polygon(half, Color(0.55, 0.75, 0.9, 0.35))
	_front.draw_polyline(half, Color(0.8, 0.95, 1.0, 0.8), 1.5)


func _draw_ground() -> void:
	for r in _rocks:
		var k: float = clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
		var at: Vector2 = r["to"]
		_ellipse(_ground, at, 3.0 + 8.0 * k, 1.5 + 4.0 * k, Color(0, 0, 0, 0.25 + 0.35 * k), 0.0)
	for tt in _tents:
		if str(tt["phase"]) in ["rise", "rear"]:
			var a: Vector2 = (tt["node"] as Node2D).position
			var k2: float = float(tt["t"]) / T_REAR if str(tt["phase"]) == "rear" else 0.0
			var b: Vector2 = a + (tt["dir"] as Vector2) * STRIKE_LENGTH
			if str(tt["phase"]) == "rear":
				var col := Color(0.9, 0.2, 0.15, 0.18 + 0.25 * k2)
				_ground.draw_line(a, b, col, STRIKE_WIDTH * 2.0)
				_ellipse(_ground, b, STRIKE_WIDTH, STRIKE_WIDTH, col, 0.0)


func _draw_air() -> void:
	for r in _rocks:
		var k: float = clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
		var at: Vector2
		var frame := 0
		if bool(r["fall"]):
			frame = 1
			at = (r["to"] as Vector2) + Vector2(0, -180.0 * (1.0 - k) * (1.0 - k))
		else:
			at = (r["from"] as Vector2).lerp(r["to"], k) + Vector2(0, -70.0 * 4.0 * k * (1.0 - k))
		var cell: float = float(ROCK.get_height())
		_air.draw_texture_rect_region(ROCK, Rect2(at - Vector2.ONE * ROCK_SIZE * 0.5, Vector2.ONE * ROCK_SIZE),
			Rect2(cell * frame, 0, cell, cell))
	for b in _bits:
		var fade: float = 1.0 - float(b["t"]) / 0.35
		_air.draw_rect(Rect2((b["at"] as Vector2) - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.45, 0.5, 0.6, fade))


func _draw_tentacle(tt: Dictionary) -> void:
	var node: Node2D = tt["node"]
	var t: float = tt["t"]
	var dir: Vector2 = tt["dir"]
	var tip: Vector2
	var ctrl: Vector2
	var shown := 1.0                     # how much of it is out of the pool
	match str(tt["phase"]):
		"bubble":
			return
		"rise":
			shown = t / T_RISE
			tip = Vector2(0, -44.0)
			ctrl = Vector2(4, -22)
		"rear":
			var wob: float = sin(t * 40.0) * 1.5
			tip = -dir * 16.0 + Vector2(wob, -46.0)
			ctrl = Vector2(-dir.x * 4.0, -30.0)
		"slam":
			var k: float = t / T_SLAM
			tip = (-dir * 16.0 + Vector2(0, -46.0)).lerp(dir * STRIKE_LENGTH, k)
			ctrl = Vector2(0, -24.0).lerp(dir * STRIKE_LENGTH * 0.5, k)
		"stun":
			tip = dir * STRIKE_LENGTH + Vector2(0, sin(t * 6.0) * 1.0)
			ctrl = dir * STRIKE_LENGTH * 0.5 + dir.orthogonal() * sin(t * 4.0) * 3.0
		"back":
			shown = 1.0 - t / T_BACK
			tip = dir * STRIKE_LENGTH * shown
			ctrl = tip * 0.5
	var stunned: bool = str(tt["phase"]) == "stun"
	var flash: bool = stunned and int(t * 6.0) % 2 == 0
	var n := 11
	var last := Vector2.ZERO
	for i in n:
		var s: float = float(i) / float(n - 1) * shown
		var p: Vector2 = _bez(Vector2.ZERO, ctrl, tip, s)
		var size: float = lerpf(15.0, 8.0, s)
		if i == n - 1:
			var ang: float = (p - last).angle() if (p - last).length() > 0.01 else dir.angle()
			node.draw_set_transform(p, ang, Vector2.ONE * (size / float(TIP.get_width())))
			node.draw_texture(TIP, -TIP.get_size() * 0.5, Color(1.6, 1.6, 1.6) if flash else Color.WHITE)
			node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			node.draw_texture_rect(SEGMENT, Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), false,
				Color(1.6, 1.6, 1.6) if flash else Color.WHITE)
		last = p


func _bez(a: Vector2, c: Vector2, b: Vector2, s: float) -> Vector2:
	return a.lerp(c, s).lerp(c.lerp(b, s), s)


# A flattened octagon (the game's house rule: no circles, round things are faceted): filled, or an outline width px.
func _ellipse(on: CanvasItem, at: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a: float = PI / 8.0 + TAU * float(i) / 8.0
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	if width <= 0.0:
		on.draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		on.draw_polyline(pts, col, width)


# The health bar across the top of the screen.
func _draw_bar() -> void:
	var view: Vector2 = _bar.get_viewport_rect().size
	var w: float = minf(420.0, view.x * 0.5)
	var x: float = (view.x - w) * 0.5
	var y: float = 18.0
	var font: Font = ThemeDB.fallback_font
	_bar.draw_rect(Rect2(x - 4, y - 4, w + 8, 30), Color(0.05, 0.06, 0.1, 0.85))
	_bar.draw_string(font, Vector2(x, y + 9), "THE LEVIATHAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.95, 1.0))
	_bar.draw_rect(Rect2(x, y + 13, w, 9), Color(0.2, 0.08, 0.1))
	_bar.draw_rect(Rect2(x, y + 13, w * float(hp) / float(max_hp), 9), Color(0.75, 0.2, 0.25) if _hurt <= 0.0 else Color(1, 0.8, 0.8))
	_bar.draw_rect(Rect2(x + w * 0.5, y + 13, 1, 9), Color(1, 1, 1, 0.35))      # half: where it starts beating the roof

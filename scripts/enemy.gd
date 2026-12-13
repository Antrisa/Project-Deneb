extends Sprite2D
# A cave creature. It wanders near where it started, chases the player when they come close,
# and bites on contact. Where they start is set in tools/build.py (ENEMIES).

# (11 Dec: health is 100 points now, so "damage" is in points: 10 is the old heart.)
const KINDS := {
	"bug": {"art": "res://art/enemy_bug.png", "w": 16.0, "hp": 2, "speed": 34.0, "damage": 10, "drop": "chitin", "sight": 70.0},
	"lizard": {"art": "res://art/enemy_lizard.png", "w": 16.0, "hp": 4, "speed": 24.0, "damage": 20, "drop": "hide", "sight": 90.0},
	"spore_crawler": {"art": "res://art/enemy_spore_crawler.png", "w": 16.0, "hp": 3, "speed": 30.0, "damage": 10, "drop": "chitin", "sight": 80.0},
	"vent_crab": {"art": "res://art/enemy_vent_crab.png", "w": 16.0, "hp": 5, "speed": 26.0, "damage": 20, "drop": "hide", "sight": 85.0},
	# A flier (23 Nov), like Stardew's bats: flies straight through walls, rocks and props (only the map's edge stops
	# it), and once it has seen you it never gives up, flitting at you on a jittery zigzag that overshoots and loops back.
	"echo_bat": {"art": "res://art/enemy_echo_bat.png", "w": 16.0, "hp": 3, "speed": 46.0, "damage": 10, "drop": "hide", "sight": 110.0, "fly": true},
	"leviathan": {"art": "res://art/enemy_leviathan.png", "w": 16.0, "hp": 40, "speed": 22.0, "damage": 30, "drop": "leviathan_scale", "sight": 420.0},
	# Nightfall Forest (29 Nov), for the Warden's Hunt: shade crawlers on the night ground, hollow stalkers out of the
	# ravines, and the gloamhound by the split cedar, drawn two tiles wide (its sheet's frames are 48 pixels, not 24).
	"shade_crawler": {"art": "res://art/enemy_shade_crawler.png", "w": 16.0, "hp": 3, "speed": 32.0, "damage": 10, "drop": "shade_silk", "sight": 80.0},
	"hollow_stalker": {"art": "res://art/enemy_hollow_stalker.png", "w": 16.0, "hp": 6, "speed": 28.0, "damage": 20, "drop": "chitin", "sight": 100.0},
	"gloamhound": {"art": "res://art/enemy_gloamhound.png", "w": 32.0, "hp": 24, "speed": 30.0, "damage": 30, "drop": "moon_opal", "sight": 140.0},
	# The Glare (9 Dec; docs: echo-landing-sunward-dungeon): Tidelight's day side, the game's hardest fights, and the
	# Kindler's failed attempts at life. Each band's three are hard in different ways (main.gd CAV_MOBS):
	# the Glass Flats: the glass beetle's amber brow-shield turns blaster bolts that hit it from the front ("armour");
	# the sun-skimmer dives like an echo bat, faster; the mirage is all but invisible until it's close ("fade").
	"glass_beetle": {"art": "res://art/enemy_glass_beetle.png", "w": 18.0, "hp": 12, "speed": 22.0, "damage": 20, "drop": "glass_carapace", "sight": 90.0, "armour": "front"},
	"sun_skimmer": {"art": "res://art/enemy_sun_skimmer.png", "w": 18.0, "hp": 6, "speed": 58.0, "damage": 20, "drop": "ember_dust", "sight": 150.0, "fly": true},
	"mirage": {"art": "res://art/enemy_mirage.png", "w": 16.0, "hp": 8, "speed": 34.0, "damage": 30, "drop": "ember_dust", "sight": 100.0, "fade": true},
	# the Sunscar Canyons: the cinder hound crouches, then charges in a straight line ("charge"); the slag spitter keeps
	# its distance and spits globs that splash where they land ("shoot"); embers come in swarms of three or four
	"cinder_hound": {"art": "res://art/enemy_cinder_hound.png", "w": 30.0, "hp": 18, "speed": 34.0, "damage": 30, "drop": "cinder_hide", "sight": 130.0, "charge": true},
	"slag_spitter": {"art": "res://art/enemy_slag_spitter.png", "w": 18.0, "hp": 12, "speed": 16.0, "damage": 30, "drop": "ember_dust", "sight": 150.0, "shoot": "glob", "keep": 72.0, "reload": 2.4},
	"ember_swarm": {"art": "res://art/enemy_ember_swarm.png", "w": 10.0, "hp": 3, "speed": 52.0, "damage": 10, "drop": "ember_dust", "sight": 130.0, "fly": true},
	# the Anchor: the Precursor sentinel is slow and hits very hard; the lens drone hangs back and fires a beam; the
	# shard mite splits into two smaller mites the first time it's hit and lives ("split")
	"sentinel": {"art": "res://art/enemy_sentinel.png", "w": 30.0, "hp": 24, "speed": 14.0, "damage": 50, "drop": "sentinel_core", "sight": 110.0},
	"lens_drone": {"art": "res://art/enemy_lens_drone.png", "w": 18.0, "hp": 10, "speed": 26.0, "damage": 30, "drop": "sun_crystal", "sight": 170.0, "shoot": "beam", "keep": 96.0, "reload": 1.8},
	"shard_mite": {"art": "res://art/enemy_shard_mite.png", "w": 14.0, "hp": 8, "speed": 36.0, "damage": 20, "drop": "sun_crystal", "sight": 100.0, "split": true},
}

# Nightfall's creatures have voices of their own (29 Nov, tools/el_sounds.py group everlight; main.gd CREATURE_SOUNDS):
# a sound when one first sees you, when it bites, when it's hit and when it's beaten (main.gd enemy_died), plus the
# crawlers' skittering as they run and the gloamhound's howl while it prowls. Quieter the further away it is.
const VOICES := {
	"shade_crawler": {"notice": "crawler_skitter", "bite": "crawler_hiss", "hurt": "crawler_hurt", "die": "crawler_die",
		"move": "crawler_skitter"},
	"hollow_stalker": {"notice": "stalker_moan", "bite": "stalker_swipe", "hurt": "stalker_hurt", "die": "stalker_die"},
	"gloamhound": {"notice": "hound_growl", "bite": "hound_bite", "hurt": "hound_hurt", "die": "hound_die", "idle": "hound_howl"},
}
const VOICE_RANGE := 320.0   # px: further than this, you don't hear it

var world                    # main.gd
var kind := ""
var area := ""
var home := Vector2.ZERO
var hp := 1
var alive := true

var _info: Dictionary = {}
var _wander := Vector2.ZERO
var _wander_time := 0.0
var _hurt_time := 0.0
var _bite_time := 0.0
var _knock := Vector2.ZERO
var _anim := 0.0
var _dir := 0                # 0 down, 1 up, 2 left, 3 right (the sheet's columns)
var _walked := 0.0           # distance walked, for the walk cycle
var _fly := false            # a flier: passes over rocks and props, flaps by time, bobs in the air
var _base_offset := Vector2.ZERO
var _vel := Vector2.ZERO     # a flier's current velocity (it steers, so it drifts and overshoots)
var _aim := Vector2.ZERO     # the velocity it is currently steering towards
var _jitter := 0.0           # time left before it picks a new zigzag heading
var _aggro := false          # a flier that has seen you chases you until you leave the floor
var _chasing := false        # it has seen you (for the sound it makes when it first does)
var _voice_wait := 0.0       # seconds before it may skitter or howl again
var _host_at := Vector2.ZERO # co-op guest: where the host's game has it
var _host_time := 0.0        # seconds that place is good for (0: this game moves it itself)
var _charge_state := 0       # the cinder hound: 0 stalking, 1 crouched to spring, 2 charging
var _charge_t := 0.0
var _charge_dir := Vector2.ZERO
var _charge_cd := 0.0
var _shot_cd := 1.0          # a spitter's or a drone's seconds until it can fire again
var _shown := 0.0            # a mirage: seconds it stays plain to see after being hit
const WalkCycle := preload("res://scripts/walk_cycle.gd")


func setup(main, enemy_kind: String, area_name: String, start: Vector2) -> void:
	world = main
	kind = enemy_kind
	area = area_name
	home = start
	_info = KINDS[kind]
	texture = load(_info["art"])
	# Laid out like the residents' sheets (23 Nov): four columns (down, up, left, right) and five rows
	# (standing, then the walk). A frame is drawn "w" units wide (the art is 24 pixels a tile; the Harbinger's
	# sheet is drawn for four times its "w", since boost() makes it four times bigger).
	hframes = 4
	vframes = 5
	centered = false
	var fw: float = texture.get_width() / 4.0
	var fh: float = texture.get_height() / 5.0
	var k: float = float(_info.get("w", 16.0)) / fw
	scale = Vector2(k, k)
	offset = Vector2(-fw * 0.5, -(fh - 2.0))       # centred, feet at the bottom
	_base_offset = offset
	_fly = bool(_info.get("fly", false))
	if _fly:
		z_index = 1          # drawn over the walls it flies through (and over the overhead wall tops)
	if get_node_or_null("Shadow") == null:          # a soft ground shadow, like the residents'
		var sh: Sprite2D = preload("res://scripts/prop_fx.gd").make_shadow(int(fw * 0.75), Vector2(0, -1.0 / k), Vector2.ONE * (2.0 / 3.0) / k)
		sh.name = "Shadow"
		add_child(sh)
	reset()


# Deeper in the caverns: tougher, harder-biting and bigger (main.gd CAV_POWER).
func boost(hp_mult: float, extra_damage: int, size: float) -> void:
	_info = _info.duplicate()
	_info["hp"] = maxi(1, int(round(float(_info["hp"]) * hp_mult)))
	_info["damage"] = int(_info["damage"]) + extra_damage
	scale *= size
	reset()


# Back to full health at its starting spot (each morning, and after the player collapses).
func reset() -> void:
	alive = true
	hp = int(_info["hp"])
	position = home
	_walked = 0.0
	_anim = 0.0
	offset = _base_offset
	frame_coords = Vector2i(_dir, 0)
	_aggro = false
	_vel = Vector2.ZERO
	modulate = Color.WHITE
	_knock = Vector2.ZERO
	_hurt_time = 0.0
	_bite_time = 0.0
	_charge_state = 0
	_charge_cd = 0.0
	_shot_cd = 1.0
	if bool(_info.get("fade", false)):
		modulate.a = 0.12


# The way it faces (the sheet's column): 0 down, 1 up, 2 left, 3 right.
func _facing() -> Vector2:
	return [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT][_dir]


# A shard mite's halves (main.gd enemy_split): smaller and weaker, and they don't split again.
func make_child() -> void:
	_info = _info.duplicate()
	_info["split"] = false
	_info["hp"] = maxi(1, int(_info["hp"]) / 3)
	_info["damage"] = maxi(10, int(_info["damage"]) - 10)
	scale *= 0.7
	reset()


func drop_item() -> String:
	var item: String = _info["drop"]
	return item


func tick(delta: float) -> void:
	visible = alive and area == world.current_area
	if not visible:
		return
	_anim += delta
	_bite_time = maxf(0.0, _bite_time - delta)
	var alpha: float = modulate.a          # (a mirage keeps its own see-through-ness)
	if _hurt_time > 0.0:
		_hurt_time -= delta
		modulate = Color(1.0, 0.5, 0.5) if int(_hurt_time * 20.0) % 2 == 0 else Color.WHITE
	else:
		modulate = Color.WHITE
	if bool(_info.get("fade", false)):
		modulate.a = alpha

	var ppos: Vector2 = world.enemy_target(self) if world.has_method("enemy_target") else world.player.position   # co-op: the nearest player
	var to_player: Vector2 = ppos - position
	var dist: float = to_player.length()
	var speed: float = _info["speed"]
	var sight: float = _info["sight"]
	var move := Vector2.ZERO
	if _fly and _knock.length() <= 2.0:
		move = _fly_move(delta, to_player, dist, speed, sight)
	elif _knock.length() > 2.0:
		# Knocked back by a hit.
		move = _knock
		_knock = _knock.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
		if _fly:
			_vel = move          # a bat you hit tumbles away, then picks up its chase from there
	elif dist < sight and bool(_info.get("charge", false)):
		move = _charge_move(delta, to_player, dist, speed)
	elif dist < sight and _info.has("shoot"):
		move = _keep_away(to_player, dist, speed)
	elif dist < sight:
		if dist > 8.0:
			move = to_player.normalized() * speed
	else:
		_wander_time -= delta
		if _wander_time <= 0.0:
			_wander_time = randf_range(0.8, 2.2)
			if position.distance_to(home) > 40.0:
				_wander = (home - position).normalized() * speed * 0.5
			elif randf() < 0.5:
				_wander = Vector2.ZERO
			else:
				_wander = Vector2.from_angle(randf() * TAU) * speed * 0.5
		move = _wander

	var previous := position
	if _host_time > 0.0:
		# co-op guest: go where the host has it, not where this game would send it
		_host_time -= delta
		var gap: Vector2 = _host_at - position
		if gap.length() > 96.0:
			position = _host_at
			previous = position   # a network correction is not a stride
			move = Vector2.ZERO
		else:
			move = gap.normalized() * minf(maxf(speed, gap.length() * 8.0), gap.length() / maxf(delta, 0.001))
			position += move * delta
	else:
		_step(move * delta)
	# A wall can cancel one or both axes. Footfalls and the facing of a
	# sliding creature follow the distance actually travelled.
	if not _fly and delta > 0.0:
		move = (position - previous) / delta
	if VOICES.has(kind):
		var sees: bool = dist < sight
		_voice_wait -= delta
		if sees and not _chasing:
			_voice("notice")
			_voice_wait = randf_range(1.5, 3.0)
		elif _voice_wait <= 0.0:
			if sees and move.length() > 1.0 and voice_name("move") != "":
				_voice("move", -6.0)
				_voice_wait = randf_range(1.2, 2.6)
			elif not sees and voice_name("idle") != "":
				_voice("idle", -3.0)
				_voice_wait = randf_range(14.0, 28.0)
			else:
				_voice_wait = randf_range(1.0, 2.0)
		_chasing = sees
	if _fly:
		# always flapping (rows 1-4 in turn), facing the way it last moved, bobbing a pixel or two in the air
		if move.length() > 1.0:
			if absf(move.x) > absf(move.y):
				_dir = 2 if move.x < 0.0 else 3
			else:
				_dir = 1 if move.y < 0.0 else 0
		frame_coords = Vector2i(_dir, 1 + int(_anim * 10.0) % 4)
		offset = _base_offset + Vector2(0, sin(_anim * 4.0) * 1.5)
		var sh: Node2D = get_node_or_null("Shadow")
		if sh != null:
			sh.visible = not world.wall_at(position)     # no shadow on top of a wall it is crossing
	elif move.length() > 1.0:
		if absf(move.x) > absf(move.y):
			_dir = 2 if move.x < 0.0 else 3
		else:
			_dir = 1 if move.y < 0.0 else 0
		_walked += position.distance_to(previous)
		frame_coords = Vector2i(_dir, WalkCycle.pose(WalkCycle.phase(_walked), 5))
	else:
		frame_coords = Vector2i(_dir, 0)

	if _info.has("shoot"):
		_shoot_tick(delta, ppos, dist, sight)
	if bool(_info.get("fade", false)):
		# a mirage: a faint shimmer until it's close, or for a moment after it's hit
		_shown = maxf(0.0, _shown - delta)
		var want: float = 1.0 if (dist < 56.0 or _shown > 0.0) else 0.12
		modulate.a = lerpf(modulate.a, want, minf(1.0, delta * 6.0))
	if dist < 11.0 and _bite_time <= 0.0 and _hurt_time <= 0.0:
		_bite_time = 0.9
		_voice("bite")
		var damage: int = _info["damage"]
		if ppos.distance_to(world.player.position) < 1.0:     # your partner is bitten on their own screen
			world.hurt_player(damage, position)


# The cinder hound: stalks you, and when you're in reach it stops, crouches (shuddering) and charges straight at
# where you were, fast, for half a second. Step aside. Then it has to catch its breath.
func _charge_move(delta: float, to_player: Vector2, dist: float, speed: float) -> Vector2:
	_charge_cd = maxf(0.0, _charge_cd - delta)
	if _charge_state == 1:
		_charge_t -= delta
		offset = _base_offset + Vector2(randf_range(-1.0, 1.0), 0.0)
		if _charge_t <= 0.0:
			_charge_state = 2
			_charge_t = 0.55
			offset = _base_offset
			_voice("notice")
		return Vector2.ZERO
	if _charge_state == 2:
		_charge_t -= delta
		if _charge_t <= 0.0:
			_charge_state = 0
			_charge_cd = 2.4
			return Vector2.ZERO
		return _charge_dir * speed * 4.2
	if _charge_cd <= 0.0 and dist < 120.0 and dist > 24.0:
		_charge_state = 1
		_charge_t = 0.6
		_charge_dir = to_player.normalized()
		return Vector2.ZERO
	return to_player.normalized() * speed if dist > 8.0 else Vector2.ZERO


# A shooter (the slag spitter, the lens drone) keeps its distance: it backs off when you close in and comes on when
# you're far, so you have to chase it down.
func _keep_away(to_player: Vector2, dist: float, speed: float) -> Vector2:
	var keep: float = float(_info.get("keep", 70.0))
	if dist < keep * 0.7:
		return -to_player.normalized() * speed
	if dist > keep * 1.3:
		return to_player.normalized() * speed
	return Vector2.ZERO


# ...and fires at whoever is nearest when it can see them (main.gd enemy_shoot; scripts/enemy_shot.gd). Each co-op
# game fires its own copy's shots, at its own player.
func _shoot_tick(delta: float, target: Vector2, dist: float, sight: float) -> void:
	_shot_cd = maxf(0.0, _shot_cd - delta)
	if _shot_cd > 0.0 or dist > sight or dist < 12.0 or _hurt_time > 0.0:
		return
	_shot_cd = float(_info.get("reload", 2.2)) * randf_range(0.85, 1.15)
	if world.has_method("enemy_shoot"):
		world.enemy_shoot(self, str(_info["shoot"]), position + Vector2(0, -6), target + Vector2(0, -6))


# How a flier moves: flutters in loose loops round where it started until it sees you, then chases you for good,
# steering towards a new, jittery heading every fraction of a second (sometimes with a burst of speed).
func _fly_move(delta: float, to_player: Vector2, dist: float, speed: float, sight: float) -> Vector2:
	if not _aggro and dist < sight:
		_aggro = true
	if _aggro:
		_jitter -= delta
		if _jitter <= 0.0:
			_jitter = randf_range(0.12, 0.4)
			var burst: float = randf_range(0.7, 1.6) if randf() < 0.8 else 2.2
			_aim = to_player.normalized().rotated(randf_range(-1.2, 1.2)) * speed * burst
		_vel = _vel.lerp(_aim, minf(1.0, delta * 4.0))
	else:
		var loop := Vector2(cos(_anim * 1.3), sin(_anim * 2.1)) * speed * 0.35
		if position.distance_to(home) > 30.0:
			loop += (home - position).normalized() * speed * 0.4
		_vel = _vel.lerp(loop, minf(1.0, delta * 3.0))
	return _vel


func _step(v: Vector2) -> void:
	var next_x: Vector2 = position + Vector2(v.x, 0)
	if not _blocked(next_x):
		position = next_x
	var next_y: Vector2 = position + Vector2(0, v.y)
	if not _blocked(next_y):
		position = next_y


func _blocked(p: Vector2) -> bool:
	for off in [Vector2(-4, -5), Vector2(4, -5), Vector2(-4, 0), Vector2(4, 0)]:
		var corner: Vector2 = p + off
		if (world.outside_map(corner) if _fly else world.solid_at(corner)):
			return true
	return false


func voice_name(what: String) -> String:
	return str(VOICES.get(kind, {}).get(what, ""))


func _voice(what: String, volume_db: float = 0.0) -> void:
	var sound := voice_name(what)
	if sound == "" or world.player == null:
		return
	var d: float = position.distance_to(world.player.position)
	if d > VOICE_RANGE:
		return
	world.sfx(sound, randf_range(0.92, 1.08), volume_db - d / VOICE_RANGE * 12.0)


# Called by main.gd when a weapon swing lands. push is the direction of the blow.
func full_hp() -> int:
	return int(_info["hp"])


# Co-op: your partner hit it on their game. The same blow here; the drop and the kill are theirs.
func hurt_by_partner(amount: int, push: Vector2) -> void:
	if not alive:
		return
	hp -= amount
	_hurt_time = 0.25
	_knock = push * 140.0
	_shown = 1.5
	if hp > 0 and bool(_info.get("split", false)) and world.has_method("enemy_split"):
		world.enemy_split(self, false)              # the same split on this game (the kill and drop stay theirs)
		return
	if hp <= 0:
		alive = false
		visible = false


# Co-op guest: the host's game says where it is (ten times a second while you're both in its area), so you both
# see it in the same place. It still bites you here if it reaches you.
func follow_host(at: Vector2) -> void:
	_host_at = at
	_host_time = 0.35


func hurt(amount: int, push: Vector2, ranged: bool = false) -> void:
	if not alive:
		return
	# the glass beetle's amber brow-shield: a bolt that hits it from the front glances off (go round it, or use a blade)
	if ranged and str(_info.get("armour", "")) == "front" and push.dot(_facing()) < -0.5:
		world.sfx("click", 1.7, -4.0)
		_hurt_time = 0.08
		return
	if world.has_method("enemy_was_hit"):
		world.enemy_was_hit(self, amount, push)      # co-op: the same blow on your partner's copy of it
	hp -= amount
	_hurt_time = 0.25
	_knock = push * 140.0
	_shown = 1.5
	if hp > 0 and bool(_info.get("split", false)) and world.has_method("enemy_split"):
		world.enemy_split(self)                     # a shard mite: in two, and this one is gone
		return
	if hp <= 0:
		alive = false
		visible = false
		world.enemy_died(self)
	else:
		world.sfx("hit", randf_range(0.9, 1.1))
		_voice("hurt", -2.0)
		if randf() < 0.5 and kind.contains("bug"):
			world.sfx("bug_noise", randf_range(0.9, 1.15), -4.0)

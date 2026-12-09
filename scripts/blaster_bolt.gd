extends Sprite2D
# A blaster bolt (2 Dec 2026, main.gd _fire_blaster): flies straight at the pointer, over water and holes, and stops
# at the first creature it reaches (or the Leviathan, scripts/leviathan_boss.gd bolt_hit), a wall, or its range.
# Art: art/fx/blaster_bolt.png, pointing right (Claude's stand-in, tools/dev/mine_boss_art.py; the Project doc
# claude/echo-landing-leviathan-art-handoff.md says what the artist's must hold).

const SPEED := 300.0             # px a second
const RANGE := 280.0             # px before it fizzles out
const LENGTH := 12.0             # px long on screen, whatever the art's size (the artist's is 18 x 9)

var world                        # main.gd
var area := ""
var damage := 1
var dir := Vector2.RIGHT
var _gone := 0.0
var ghost := false               # co-op: your partner's bolt on your screen. It stops where it hits, but their game
                                 # does the damage (and tells yours: creatures by enemy_was_hit, the Leviathan by net)


func setup(main, area_key: String, at: Vector2, aim: Vector2, dmg: int) -> void:
	world = main
	area = area_key
	position = at
	dir = aim.normalized()
	damage = dmg
	texture = load("res://art/fx/blaster_bolt.png")
	scale = Vector2.ONE * (LENGTH / float(texture.get_width()))
	rotation = dir.angle()
	z_index = 15


# main.gd, each frame with the creatures. True when it's done (main.gd frees it).
func tick(delta: float) -> bool:
	if world.current_area != area:
		return true
	var step: float = SPEED * delta
	# in two halves, so a fast bolt can't skip over something small
	for half in 2:
		position += dir * step * 0.5
		_gone += step * 0.5
		for en in world.enemies:
			if en.alive and en.area == area and (en.position + Vector2(0, -6)).distance_to(position) < 9.0:
				if not ghost:
					en.hurt(damage, dir, true)        # (true: a bolt, which the glass beetle's shield can turn)
				_spark()
				return true
		var boss = world.leviathan_boss
		if boss != null and is_instance_valid(boss) and boss.area == area \
				and (boss.bolt_touches(position) if ghost else boss.bolt_hit(position, damage)):
			_spark()
			return true
		if world.bolt_blocked(position) or _gone >= RANGE:
			_spark()
			return true
	return false


func _spark() -> void:
	world.sfx("zap", 1.6, -12.0)

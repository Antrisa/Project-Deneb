extends Sprite2D
# A creature's shot (9 Dec 2026, the Glare; main.gd enemy_shoot). Two kinds:
#   glob  the slag spitter's: a lump of molten slag lobbed at where you stood. It lands there (or on a wall) and
#         splashes; you're burnt if you're inside the splash. Slow enough to step out of the way.
#   beam  the lens drone's: a fast bolt of light that flies straight on and stops at the first wall, or at you.
# Art: art/fx/slag_glob.png and art/fx/lens_beam.png (Claude's stand-ins, tools/dev/sunward_creatures.py).

const KINDS := {
	"glob": {"art": "res://art/fx/slag_glob.png", "speed": 110.0, "range": 220.0, "size": 7.0, "splash": 13.0, "arc": 14.0},
	"beam": {"art": "res://art/fx/lens_beam.png", "speed": 250.0, "range": 300.0, "size": 12.0, "hit": 8.0},
}

var world                        # main.gd
var area := ""
var kind := "glob"
var damage := 20       # health points (11 Dec)
var dir := Vector2.RIGHT
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _gone := 0.0
var _info: Dictionary = {}


func setup(main, area_key: String, shot_kind: String, at: Vector2, target: Vector2, dmg: int) -> void:
	world = main
	area = area_key
	kind = shot_kind
	_info = KINDS[kind]
	damage = dmg
	position = at
	_from = at
	dir = (target - at).normalized() if target.distance_to(at) > 0.5 else Vector2.RIGHT
	_to = at + dir * minf(at.distance_to(target), float(_info["range"]))
	texture = load(str(_info["art"]))
	scale = Vector2.ONE * (float(_info["size"]) / float(texture.get_width()))
	if kind == "beam":
		rotation = dir.angle()
	z_index = 15


# main.gd, each frame with the creatures. True when it's done (main.gd frees it).
func tick(delta: float) -> bool:
	if world.current_area != area:
		return true
	var step: float = float(_info["speed"]) * delta
	if kind == "glob":
		var total: float = maxf(1.0, _from.distance_to(_to))
		_gone += step
		var t: float = clampf(_gone / total, 0.0, 1.0)
		var flat: Vector2 = _from.lerp(_to, t)
		position = flat + Vector2(0, -sin(t * PI) * float(_info["arc"]))       # a lob
		if t >= 1.0 or world.bolt_blocked(flat):
			_splash(flat)
			return true
		return false
	for half in 2:
		position += dir * step * 0.5
		_gone += step * 0.5
		if world.player.position.distance_to(position + Vector2(0, 6)) < float(_info["hit"]):
			world.hurt_player(damage, position)
			return true
		if world.bolt_blocked(position) or _gone >= float(_info["range"]):
			return true
	return false


func _splash(at: Vector2) -> void:
	world.sfx("hit", 0.7, -8.0)
	if world.player.position.distance_to(at + Vector2(0, 6)) < float(_info["splash"]):
		world.hurt_player(damage, at)

extends "res://scripts/fallen_log.gd"

# The other natural roadblocks in Nightfall's deep sectors (10 Dec): the boulder piles and the thorn thickets
# (tools/dev/everlight/plan_nightdeep.py OBSTACLES). Like the fallen logs, they block the way until cleared, and a
# cleared one stays cleared (main.gd trees_felled, "log:" keys). A thicket is cut back with an axe; a boulder pile is
# broken up with a steel laser or better, like the caverns' boulders.
# Each picture (art/roadblocks/<kind>_<area>_<x>_<y>.png, sec_nightdeep.py) runs one tile out past the footprint on
# each side, two tiles above it and 8 art pixels below it.
# Keep this order stable: the shared axe protocol appends these targets after the fallen logs.
const ROADBLOCKS := {
	"nightfall2": [["bramble", Rect2i(15, 26, 4, 3)], ["bramble", Rect2i(22, 20, 3, 3)], ["boulders", Rect2i(28, 26, 3, 3)],
		["boulders", Rect2i(50, 14, 3, 2)], ["bramble", Rect2i(62, 15, 4, 3)], ["boulders", Rect2i(70, 4, 3, 2)],
		["bramble", Rect2i(6, 9, 3, 3)]],
	"nightfall3": [["boulders", Rect2i(8, 46, 3, 3)], ["bramble", Rect2i(34, 42, 3, 3)], ["boulders", Rect2i(44, 52, 3, 3)],
		["boulders", Rect2i(30, 21, 3, 2)], ["bramble", Rect2i(25, 15, 3, 2)], ["bramble", Rect2i(40, 10, 3, 3)]],
	"nightfall4": [["boulders", Rect2i(10, 47, 2, 2)], ["bramble", Rect2i(31, 46, 3, 3)], ["boulders", Rect2i(17, 11, 2, 2)],
		["boulders", Rect2i(29, 11, 2, 2)]],
}
# blows to clear one, by the tool's tier: a thicket by the axe's (basic, steel), a pile by the laser's (steel,
# titanium, Precursor; the basic laser can't)
const CLEAR_HITS := {"bramble": {1: 3, 2: 2}, "boulders": {2: 4, 3: 3, 4: 2}}
const NAMES := {"bramble": "Thorn thicket", "boulders": "Boulder pile"}
const HINTS := {"bramble": "Cut it back with an axe", "boulders": "Break it up with a steel laser"}
var kind := ""
var _shake: Tween
var _home := Vector2.ZERO


func setup_roadblock(what: String, area: String, footprint: Rect2i, tile_size: float, art_scale: float) -> void:
	kind = what
	texture = load("res://art/roadblocks/%s_%s_%d_%d.png" % [what, area, footprint.position.x, footprint.position.y])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 1
	frame = 0
	centered = false
	scale = Vector2.ONE * art_scale
	# sorted by the footprint's bottom edge, the picture hanging up from it
	position = Vector2(footprint.position.x - 1, footprint.end.y) * tile_size
	_home = Vector2(0, -(texture.get_height() - 8))
	offset = _home
	set_process(false)


static func hits_needed(what: String, tier: int) -> int:
	return int(CLEAR_HITS.get(what, {}).get(tier, 0))


func set_notch(_hits: int, _need: int) -> void:
	if not visible or self_modulate.a == 0.0:
		return
	if _shake != null:
		_shake.kill()
	offset = _home
	modulate = Color(1.25, 1.2, 1.3)
	_shake = create_tween()
	_shake.tween_property(self, "offset:x", _home.x + 1.5, 0.05)
	_shake.parallel().tween_property(self, "modulate", Color.WHITE, 0.12)
	_shake.tween_property(self, "offset:x", _home.x, 0.08)


func restore(cleared: bool, _reset_hits: bool) -> void:
	if _shake != null:
		_shake.kill()
		_shake = null
	offset = _home
	scale.y = scale.x
	modulate = Color.WHITE
	# (main.gd shows and hides every area's sprites as you come and go, so a cleared one is see-through, not hidden)
	self_modulate.a = 0.0 if cleared else 1.0


func split() -> void:
	if _shake != null:
		_shake.kill()
	offset = _home
	_shake = create_tween()
	_shake.tween_property(self, "modulate", Color(1.4, 1.35, 1.5, 1.0), 0.06)
	_shake.tween_property(self, "modulate:a", 0.0, 0.28)
	_shake.parallel().tween_property(self, "offset:y", _home.y + 6.0, 0.28)
	_shake.tween_callback(func() -> void:
		self_modulate.a = 0.0
		offset = _home
		modulate = Color.WHITE)


func _process(_delta: float) -> void:
	set_process(false)

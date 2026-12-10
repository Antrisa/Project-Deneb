extends Node2D
# The fish swimming in one of the museum's wall tanks (10 Dec). Zachary: "i did have an idea about an aqaruim
# somwhere to donate fish and see em swimming like in a wall". Two long tanks are set into the museum's north wall
# (tools/survey.py, art/lunar/aquarium_tank.png): the west one holds the station's fish (the ponds and the
# underground lake), the east one Everlight's (the streams and the Upper Lake). Each fish you give swims here.
#
# This node is a child of the tank's prop sprite, so it draws in the tank picture's own pixels: the picture is
# 432 x 96 (as tall as the wall) and stands on its bottom edge, so (0, -96) is its top-left corner. The picture is the housing, the water
# and the sand; the fish, the bubbles and the glint on the glass are drawn here.
#   - Most fish swim back and forth at their own depth and speed, bob a little, stop now and then, turn at the glass.
#   - Crayfish, the king crab and the sculpin crawl along the sand.
#   - Eels wiggle. Ghost koi, duskfin, lantern-eels and glow tetras glow at night.
# Pictures are the fish's own item icons (art/items.png) until the tank art is drawn. Most of those are drawn head
# down-left, tail up-right, so they're turned an eighth of a turn to swim level; TILT says which aren't.

const ItemData = preload("res://scripts/item_data.gd")

const W := 432.0
const H := 96.0
const WATER := Rect2(6, -82, 420, 64)      # where a fish can be: inside the glass, above the sand
const SAND_Y := -19.0                       # where crawlers walk

# id: [size in art pixels, depth (0 top - 1 bottom), speed (px/s), how it moves ("swim", "crawl", "eel"), glows at night]
const FISH := {
	"cave_trout": [16, 0.45, 14.0, "swim", false],
	"thermal_crayfish": [14, 1.0, 5.0, "crawl", false],
	"moon_carp": [17, 0.6, 9.0, "swim", false],
	"ghost_koi": [18, 0.35, 8.0, "swim", true],
	"blind_cavefish": [15, 0.75, 7.0, "swim", false],
	"lantern_eel": [20, 0.8, 10.0, "eel", true],
	"abyssal_king_crab": [20, 1.0, 4.0, "crawl", false],
	"ancient_coelacanth": [24, 0.7, 5.0, "swim", false],
	"dusk_trout": [16, 0.4, 15.0, "swim", false],
	"twilight_perch": [15, 0.55, 12.0, "swim", false],
	"moonscale_char": [17, 0.5, 13.0, "swim", false],
	"duskfin": [19, 0.3, 18.0, "swim", true],
	"lily_sunfish": [14, 0.25, 11.0, "swim", false],
	"frostfin_dace": [13, 0.35, 16.0, "swim", false],
	"glow_tetra": [11, 0.3, 17.0, "swim", true],
	"rime_sculpin": [14, 1.0, 6.0, "crawl", false],
	"amber_darter": [12, 0.45, 20.0, "swim", false],
	"dusk_salmon": [21, 0.5, 15.0, "swim", false],
	"sunscale_pike": [22, 0.4, 12.0, "swim", false],
	"rimefin_cisco": [15, 0.3, 14.0, "swim", false],
}
const DEFAULT := [16, 0.5, 10.0, "swim", false]
# Icons that aren't drawn head down-left: the trout swims level already; the crayfish and the crab face you.
const TILT := {"cave_trout": 0.0, "thermal_crayfish": 0.0, "abyssal_king_crab": 0.0, "rime_sculpin": 0.0}
const GLOW := Color(0.75, 1.0, 0.85, 0.09)

var world                                   # main.gd: its items_tex and the hour
var swimmers: Array = []                    # one Dictionary a fish: id, pos, dir, speed, depth, pause, phase
var bubbles: Array = []                     # [x, y, speed]
var _shown: Array = []                      # the ids last given to show_fish()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 7:
		bubbles.append([randf_range(WATER.position.x, WATER.end.x), randf_range(WATER.position.y, WATER.end.y), randf_range(6.0, 12.0)])


# The fish in this tank, in the order they were given. Fish already swimming keep swimming where they are.
func show_fish(ids: Array) -> void:
	if ids == _shown:
		return
	_shown = ids.duplicate()
	var keep: Array = []
	for s in swimmers:
		if ids.has(s["id"]):
			keep.append(s)
	swimmers = keep
	for id in ids:
		var have := false
		for s in swimmers:
			if s["id"] == id:
				have = true
		if not have:
			swimmers.append(_new_swimmer(str(id)))
	queue_redraw()


func _new_swimmer(id: String) -> Dictionary:
	var info: Array = FISH.get(id, DEFAULT)
	var size: float = float(info[0])
	var y: float = SAND_Y - size * 0.4 if str(info[3]) == "crawl" else lerpf(WATER.position.y + size * 0.5, WATER.end.y - size * 0.5, float(info[1]))
	return {"id": id, "pos": Vector2(randf_range(WATER.position.x + size, WATER.end.x - size), y), "home_y": y,
		"dir": -1.0 if randf() < 0.5 else 1.0, "speed": float(info[2]) * randf_range(0.8, 1.2), "pause": 0.0,
		"phase": randf() * TAU, "size": size, "move": str(info[3]), "glow": bool(info[4])}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for s in swimmers:
		_step(s, delta)
	for b in bubbles:
		b[1] -= float(b[2]) * delta
		b[0] += sin(b[1] * 0.3) * delta * 2.0
		if b[1] < WATER.position.y:
			b[0] = randf_range(WATER.position.x + 4, WATER.end.x - 4)
			b[1] = WATER.end.y
	queue_redraw()


func _step(s: Dictionary, delta: float) -> void:
	s["phase"] = float(s["phase"]) + delta
	if float(s["pause"]) > 0.0:
		s["pause"] = float(s["pause"]) - delta
		return
	var half: float = float(s["size"]) * 0.5
	var p: Vector2 = s["pos"]
	p.x += float(s["dir"]) * float(s["speed"]) * delta
	if p.x < WATER.position.x + half or p.x > WATER.end.x - half:
		p.x = clampf(p.x, WATER.position.x + half, WATER.end.x - half)
		s["dir"] = -float(s["dir"])
		s["pause"] = randf_range(0.2, 0.8)
	elif randf() < delta * (0.25 if s["move"] == "crawl" else 0.08):
		# now and then: stop and look about, and sometimes turn round
		s["pause"] = randf_range(0.6, 2.4) if s["move"] == "crawl" else randf_range(0.3, 1.2)
		if randf() < 0.5:
			s["dir"] = -float(s["dir"])
	if s["move"] != "crawl":
		var bob: float = sin(float(s["phase"]) * 1.3) * 2.0
		p.y = clampf(float(s["home_y"]) + bob, WATER.position.y + half, WATER.end.y - half)
	s["pos"] = p


func _night() -> bool:
	if world == null:
		return false
	var hour: int = int(float(world.minutes) / 60.0) % 24
	return hour >= 20 or hour < 6


func _draw() -> void:
	var tex: Texture2D = world.items_tex if world != null else null
	var night: bool = _night()
	# bubbles, behind the fish
	for b in bubbles:
		draw_rect(Rect2(floorf(float(b[0])), floorf(float(b[1])), 1, 1), Color(0.85, 0.95, 1.0, 0.55))
	if tex != null:
		var cell: int = tex.get_height()
		for s in swimmers:
			var id: String = s["id"]
			if not ItemData.ITEMS.has(id):
				continue
			var size: float = float(s["size"])
			var at: Vector2 = Vector2(s["pos"]).floor()
			if night and bool(s["glow"]):
				# a soft square glow, three steps (no circles in this game)
				for g in 3:
					var r: float = size * 0.5 + 2.0 + g * 2.0
					draw_rect(Rect2(at - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.4)), GLOW)
			var tilt: float = float(TILT.get(id, PI * 0.25))
			if s["move"] == "eel":
				tilt += sin(float(s["phase"]) * 6.0) * 0.18
			elif s["move"] == "crawl" and float(s["pause"]) <= 0.0:
				at.y += float(int(float(s["phase"]) * 6.0) % 2)          # a little scuttle
			# Facing left: the icon turned level. Facing right: the same, mirrored.
			var right: bool = float(s["dir"]) > 0.0 and s["move"] != "crawl"
			draw_set_transform(at, -tilt if right else tilt, Vector2(-1.0 if right else 1.0, 1.0) * (size / float(cell)))
			draw_texture_rect_region(tex, Rect2(-cell * 0.5, -cell * 0.5, cell, cell), Rect2(int(ItemData.ITEMS[id]["icon"]) * cell, 0, cell, cell))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the glint on the glass: two thin 45-degree streaks near the left end
	for k in 2:
		var x0: float = 30.0 + k * 9.0
		for i in 18:
			draw_rect(Rect2(x0 + i, WATER.position.y + 2 + i, 2, 1), Color(1, 1, 1, 0.10))

extends RefCounted
## Surfaces are evaluated at each actor's feet, never at the camera or at
## the tile being aimed at. The same contact can sound different across a
## doorway. No footsteps travel over the network.
const Map = preload("res://scripts/map_data.gd")
const Bus = preload("res://scripts/sound_bus.gd")
const TILE := 16.0
# Relative levels of the contact and the brush Zachary picked for the boot.
const MIX := {
	"tile": [0.0, -4.5], "cloth": [-2.0, -11.0], "board": [-0.8, -6.0],
	"deck": [-0.4, -5.0], "grit": [-0.3, -7.0], "earth": [-0.8, -7.0],
	"leaf": [-0.9, -9.0], "damp": [-0.9, -9.0],
}
const PAVING := {
	"deck_plating": "deck", "grated_deck": "deck", "regolith_pavers": "grit",
	"crater_cobbles": "grit", "brick_path": "tile", "basketweave_brick": "tile",
	"parquet": "board", "duskwood_boards": "board", "moss_tiles": "leaf",
	"marble": "tile", "checker_tile": "tile", "diamond_tile": "tile",
	"gravel_bed": "grit", "glow_strip_path": "deck",
	"gloak_boards": "board", "gloak_herringbone": "board",
	"nightstone_pavers": "grit", "gloak_chip_path": "earth",
}
var _rugs := {}
var _pavers := {}
var _next_resident := 0


# Track just the walkable layers. A room full of machines or chests should
# cost nothing per step. Removing a rug reveals whatever is underneath.
func cover(area: String, item: String, tiles: Array, remove := false) -> void:
	var index := _pavers if PAVING.has(item) else _rugs
	if not index.has(area):
		index[area] = {}
	for t in tiles:
		if remove:
			index[area].erase(t)
		else:
			index[area][t] = PAVING.get(item, "cloth")


func underfoot(world, feet: Vector2) -> String:
	var area: String = world.current_area
	var t := Vector2i(((feet - Vector2(0, 3)) / TILE).floor())
	if _rugs.get(area, {}).has(t):
		return "cloth"
	if _pavers.get(area, {}).has(t):
		return _pavers[area][t]
	var rows: Array = Map.AREAS.get(area, {}).get("floor", [])
	if t.y < 0 or t.y >= rows.size() or t.x < 0 or t.x >= rows[t.y].length():
		return "tile"
	var ch: String = rows[t.y][t.x]
	if ch == "a" and area in ["agri", "springfarm"]:
		var bed: Dictionary = world.plots_in(area).get(t, {})
		if bed.get("bed", false) or bed.get("sprinkler", false):
			return "deck"
		if int(bed.get("watered", -1)) == world.day:
			return "damp"
		# The two grassy clearings on the farm are also tillable.
		if area == "springfarm" and bed.is_empty() and (t.y < 32 or t.y >= 47):
			return "leaf"
		return "earth"
	return surface(area, ch, t)


# Symbols are local to the map that painted them. For example, "p" is a
# wooden landing on the lake but terracotta in the hotel's dining room.
static func surface(area: String, ch: String, t: Vector2i) -> String:
	if area.begins_with("el_"):
		return "board"
	if area in ["springfarm", "tidelight", "sunward", "timber", "upperlake"]:
		if ch == "p": return "board"
		if ch == "e": return "leaf"
		if ch == "f": return "deck"  # the shuttle apron
		if area == "tidelight" and Rect2i(62, 22, 27, 15).has_point(t): return "tile"
		return "earth"
	if area.begins_with("nightfall") or area == "warden":
		if ch == "p": return "grit" if area == "nightfall2" else "board"
		return "leaf" if ch == "k" else "earth"
	if area.begins_with("cav_") or area.begins_with("sun_") or area in ["mine", "tunnels", "lake", "crash_site"]:
		if ch == "p": return "board"
		if area == "mine" and ch in "hof": return "deck"
		return "grit"
	if area.begins_with("apt") or area.begins_with("home") or area.begins_with("flat") or area == "bar":
		if ch in "ha" or (ch == "j" and area not in ["aptA", "aptMoog", "flatQuill"]): return "cloth"
		if ch == "s" and area == "flatQuill": return "cloth"
		if ch == "o" or (area == "flatIxali" and ch == "f"): return "board"
		return "tile"
	match area:
		"bay", "armoury", "fab":
			return "deck"
		"eng":
			return "cloth" if ch == "h" else "deck"
		"library", "weaver", "furn", "bram":
			return "cloth" if ch == "j" else "board"
		"common", "bathhouse", "mess":
			if ch in "jh": return "cloth"
			if ch == "o": return "board"
		"hotel":
			if ch in "uiho": return "board"
			if ch == "t": return "cloth"
		"east":
			if ch == "s": return "leaf"
			if ch == "a": return "earth"
			if ch == "p": return "board"
			if ch == "j": return "grit"
			if ch == "k": return "cloth"
			if ch == "e": return "deck"
		"west":
			if ch in "fh": return "cloth"
			if t.x <= 20: return "deck"
		"agri":
			if ch == "." and t.x >= 34 and t.x <= 75 and t.y <= 36: return "leaf"
		"top":
			if ch == "f": return "board"
		"museum":
			if ch == "u": return "board"
			if ch == "t": return "cloth"
		"sanctum", "lounge":
			if ch == "t": return "cloth"
		"main":
			if ch == "i": return "deck"
	return "tile"


func play(world, at: Vector2, level: float, dx := 0.0) -> void:
	var material := underfoot(world, at)
	var mix: Array = MIX[material]
	var bus := Bus.at(&"Footsteps", dx)
	var pitch: float = world.sound_rng.randf_range(0.94, 1.06)
	world._play_sound("step_base", pitch, level + mix[1], bus)
	world._play_sound("sole_" + material, pitch, level + mix[0], bus)


# Keep the public square quiet. At most one nearby resident gets a contact
# in each window, even as the whole lunch crowd heads down the same hall.
func resident(world, at: Vector2) -> void:
	if world.player == null or not world.player.visible:
		return
	var offset: Vector2 = at - world.player.position
	var distance := offset.length() / TILE
	if distance >= 6.0 or Time.get_ticks_msec() < _next_resident:
		return
	if world._in_space() or (world.title != null and world.title.open) or (world.creator != null and world.creator.open):
		return
	if world.community_game != null and world.community_game.open:
		return
	if world.cutscene != null and world.cutscene.running and world.cutscene.amb_mode == "none":
		return
	_next_resident = Time.get_ticks_msec() + 175
	play(world, at, -22.0 - distance * 2.6, offset.x)

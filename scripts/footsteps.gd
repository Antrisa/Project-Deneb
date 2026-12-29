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
# Published with the map by station_districts.py and everlight.py.
const FINISH := {
	".": "tile", "b": "board", "c": "cloth", "d": "deck",
	"l": "leaf", "e": "earth", "g": "grit",
}
# Woven into the cottage paintings in dev/everlight/{interiors,sec_spring}.
# The room plan itself records only its subfloor and furniture.
const WOVEN := {
	"el_farmhouse": [Rect2i(6, 5, 6, 4), Rect2i(8, 10, 3, 1)],
	"el_farmshed": [Rect2i(6, 8, 4, 2)],
	"el_wren": [Rect2i(3, 6, 5, 2)], "el_okko": [Rect2i(5, 6, 4, 2)],
	"el_garo": [Rect2i(3, 6, 4, 2)], "el_ilvessa": [Rect2i(4, 6, 6, 2)],
	"el_bow": [Rect2i(5, 6, 5, 3)], "el_corvin": [Rect2i(3, 5, 4, 2)],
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
	var garden: bool = area in world.OPEN_GROUND and world.plots_in(area).has(t)
	if (ch == "a" and area in world.FARM_AREAS) or garden:
		var bed: Dictionary = world.plots_in(area).get(t, {})
		if bed.get("bed", false) or bed.get("sprinkler", false):
			return "deck"
		if int(bed.get("watered", -1)) == world.day:
			return "damp"
		# The two grassy clearings on the farm are also tillable.
		if area == "springfarm" and bed.is_empty() and (t.y < 32 or t.y >= 47):
			return "leaf"
		return "earth"
	if Map.FLOOR_CONTACTS.has(area):
		return FINISH[Map.FLOOR_CONTACTS[area][t.y][t.x]]
	if WOVEN.has(area):
		for rug: Rect2i in WOVEN[area]:
			if rug.has_point(t):
				return "cloth"
		return "deck" if area == "el_ilvessa" else "board"
	return surface(area, ch)


# Symbols are local to the map that painted them. For example, "p" is a
# boardwalk on the lake but painted tile on the main level.
static func surface(area: String, ch: String) -> String:
	if area in ["springfarm", "sunward", "timber", "upperlake"]:
		if ch == "p": return "board"
		if ch == "e": return "leaf"
		if ch == "f": return "deck"  # the shuttle apron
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
		"armoury", "fab":
			return "deck"
		"library", "weaver", "furn", "bram":
			return "cloth" if ch == "j" else "board"
	return "tile"


# Only footsteps feed this short reflection. Both local and panned steps
# share the room, with the Footsteps slider after the reflected sound.
static func _room_bus(area: String) -> StringName:
	if area not in ["mine", "tunnels", "lake"] and not area.begins_with("cav_"):
		return &"Footsteps"
	const CAVE := &"Cave steps"
	if AudioServer.get_bus_index(CAVE) < 0:
		var index := Bus.ensure(CAVE, &"Footsteps")
		var walls := AudioEffectReverb.new()
		walls.predelay_msec = 42.
		walls.predelay_feedback = .18
		walls.room_size = .52
		walls.damping = .43
		walls.hipass = .24
		walls.spread = .75
		walls.dry = 1.
		walls.wet = .16
		AudioServer.add_bus_effect(index, walls)
	return CAVE


func play(world, at: Vector2, level: float, dx := 0.0) -> void:
	var material := underfoot(world, at)
	var mix: Array = MIX[material]
	var bus := Bus.at(_room_bus(world.current_area), dx)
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

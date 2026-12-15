extends RefCounted

## A piece belongs to a physical place. In the caverns and Glare the same
## background can be used at several depths, even on the same expedition.
const Map = preload("res://scripts/map_data.gd")
const GIFTS := ["deputy_badge", "nub_drawing", "toy_rocket", "heirloom_chair"]
const SIDE := [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


static func layout(game, depth: int) -> String:
	for piece in game.placed:
		if int(piece.get("depth", 0)) == depth:
			return str(piece.area)
	return ""


# Freeze this mask at the beginning of the visit. Someone joining a floor
# after their partner moved a chest must roll the same rocks and creatures.
static func reserved(game, depth: int) -> Dictionary:
	var result := {}
	for e in game.placed:
		if int(e.get("depth", 0)) != depth:
			continue
		var size: Vector2i = game.piece_size(e.item, str(e.get("f", "")))
		for x in size.x:
			for y in size.y:
				result[Vector2i(int(e.x) + x, int(e.y) + y)] = true
	return result


static func mount(game, depth: int) -> void:
	for e in game.placed:
		if int(e.get("depth", 0)) == depth:
			game._spawn_placed(e)


static func unmount(game, depth: int) -> void:
	for e in game.placed:
		if int(e.get("depth", 0)) == depth:
			game._remove_placed(game._placed_key(e), true)


# One floor can be occupied only on the other machine. Its record still
# lives in both saves, but it contributes no sprites or collision here.
static func active(game, e: Dictionary) -> bool:
	if not e.has("depth"):
		return true
	var floor_data: Dictionary = game.cav_floors.get(int(e.depth), {})
	return floor_data.get("key", "") == e.area


static func conflict(game, e: Dictionary) -> bool:
	var layer: String = game._layer(e.item)
	var footprint := Rect2i(Vector2i(e.x, e.y), game.piece_size(e.item, e.get("f", "")))
	for other in game.placed:
		if other.area != e.area or other.get("depth", 0) != e.get("depth", 0):
			continue
		if layer != game._layer(other.item):
			continue
		if footprint.intersects(
			Rect2i(Vector2i(other.x, other.y), game.piece_size(other.item, other.get("f", "")))
		):
			return true
	return false


# Keep the landing side clear as well as the active cells of every exit.
static func arrivals() -> Dictionary:
	var pads := {}
	for area in Map.AREAS:
		for link in Map.AREAS[area].warps:
			if not pads.has(link[2]):
				pads[link[2]] = {}
			pads[link[2]][Vector2i(link[3], link[4])] = true
	return pads


static func open_floor(game, item: String, origin: Vector2i, size: Vector2i) -> String:
	var area: String = game.current_area
	var flat: String = game.flat_base(area)
	if item in GIFTS and flat in ["aptPlayer", "aptCoop"] and flat != game.my_flat():
		return "This keepsake belongs in your quarters or on shared ground."
	if game._layer(item) != "solid":
		return ""
	var occupied := {}
	var footprint := Rect2i(origin, size)
	for ps in game.players.values():
		if ps == game.me or not game._with_me(ps) or not is_instance_valid(ps.avatar):
			continue
		var feet := Rect2(ps.avatar.position - Vector2(6, 7), Vector2(12, 8))
		if feet.intersects(Rect2(Vector2(origin) * game.TILE, Vector2(size) * game.TILE)):
			return "Leave room for your partner"
	for resident in game.residents:
		if not resident.away and resident.area == area and footprint.has_point(resident.tile):
			return "Someone's standing there"
	for th in game.things:
		if th.get("area") == area and th.get("kind") not in ["placed", "person"]:
			occupied[Vector2i((th.pos / game.TILE).floor())] = true
	var doors: Dictionary = game.warps.get(area, {}).duplicate()
	for door in game.inner_doors:
		if door.area == area and not door.hotel:
			for cell in door.tiles:
				doors[cell] = true
	if game.cav_floor > 0:
		var level: Dictionary = Map.SUNWARD.maps.get(area, Map.CAVERNS.maps.get(area, {}))
		if level.has("up"):
			doors[Vector2i(level.up[0], level.up[1])] = true
		if game.cav_shaft:
			doors[game._floor_rec().shaft_at] = true
	for dx in size.x:
		for dy in size.y:
			var t := origin + Vector2i(dx, dy)
			for d in SIDE:
				if doors.has(t + d):
					return "Keep doorways clear"
			if game.arrival_tiles.get(area, {}).has(t):
				return "Keep the landing clear"
			if area == "mine" and game.mine_access.MOUTH.has_point(t):
				return "Keep the mine entrance clear"
			if area == "tidelight" and game.Wellspring.GATE.has_point(t):
				return "Keep the farm gate clear"
			if game.player_overlaps_tile(area, t):
				return "You're standing there"
			if occupied.has(t) or game.blocked.get(area, {}).has(t) or game._solid_in(area, t):
				return "Something's already there"
	return ""

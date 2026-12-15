extends RefCounted
## Walkable hotel floor connected to the transport. A walled-in door,
## a blocked passage or a bed filling the whole room cannot take a guest.
## Building mode asks often, so reuse the flood until an obstacle changes.

const Map = preload("res://scripts/map_data.gd")
const DIRS := [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]

var _floor := {}
var _solids := {}
var _reachable := {}
var _ready := false


func connected(world, walls: Dictionary) -> Dictionary:
	var obstacles: Dictionary = world.placed_solid.get("hotel", {}).duplicate()
	obstacles.merge(world.decor_solid.get("hotel", {}))
	obstacles.merge(world.fixed.get("hotel", {}))
	obstacles.merge(walls)
	if _ready and obstacles == _solids:
		return _reachable

	var data: Dictionary = Map.AREAS.hotel
	if _floor.is_empty():
		for y in data.floor.size():
			var row: String = data.floor[y]
			var things: String = data.obj[y]
			for x in row.length():
				if Map.SOLID_FLOOR.contains(row[x]):
					continue
				if things[x] != " " and not Map.OPEN_OBJ.contains(things[x]):
					continue
				var tile := Vector2i(x, y)
				if not world.beds.hotel.has(tile) and not world.warps.hotel.has(tile):
					_floor[tile] = true

	_ready = true
	_solids = obstacles
	_reachable = {}
	var todo: Array[Vector2i] = []
	for warp in data.warps:
		if warp[2] == "west":
			todo.append(Vector2i(warp[0],warp[1]))
	while not todo.is_empty():
		var tile: Vector2i = todo.pop_back()
		for offset: Vector2i in DIRS:
			var pos := tile + offset
			if _reachable.has(pos) or obstacles.has(pos) or not _floor.has(pos):
				continue
			_reachable[pos] = true
			todo.append(pos)
	return _reachable


# Return places where guests can actually stand, with a route to a bed.
# Prefer a quiet place inside. A compact room may have only its entrance
# square beside the bed. Keep that usable instead of losing the booking.
static func places(room: Dictionary, accessible: Dictionary) -> Array:
	var spots := []
	var entrance := []
	var bedside := false
	for tile: Vector2i in room.tiles:
		if not accessible.has(tile):
			continue
		var by_door := false
		for offset: Vector2i in DIRS:
			var next := tile + offset
			if room.beds.has(next):
				bedside = true
			if room.doors.has(next):
				by_door = true
		if by_door:
			entrance.append(tile)
		else:
			spots.append(tile)
	if not bedside or (entrance.is_empty() and spots.is_empty()):
		return []
	return spots if not spots.is_empty() else entrance

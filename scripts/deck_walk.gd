extends RefCounted
## Cardinal routes on the same station grid as the player.
## Cache each deck once. Reserve placed furniture just for the search,
## including when smoothing corners across a guest suite.

const Map = preload("res://scripts/map_data.gd")
var deck := AStarGrid2D.new()


# A pressure bulkhead on the promenade projects one tile above its
# footprint. Narrow openings with another wall to the north stay open.
static func under_cap(rows: Array, x: int, y: int) -> bool:
	return y+1 < rows.size() and rows[y+1][x] in "#Wwz" \
		and (y == 0 or not rows[y-1][x] in "#Wwz")


func _init(area: String = "main") -> void:
	var room: Dictionary = Map.AREAS[area]
	var rows: Array = room.floor
	var width: int = rows[0].length()
	deck.region = Rect2i(0,0,width,rows.size())
	deck.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	deck.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	deck.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	deck.update()
	for y in rows.size():
		var floor_row: String = rows[y]
		var objects: String = room.obj[y]
		for x in width:
			var under_roof: bool = area == "main" and under_cap(rows, x, y)
			if under_roof or Map.SOLID_FLOOR.contains(floor_row[x]) or (objects[x] != " " and not Map.OPEN_OBJ.contains(objects[x])):
				deck.set_point_solid(Vector2i(x,y))
	for w in room.warps:
		deck.set_point_solid(Vector2i(w[0],w[1]))

	# Keep the middle of each aisle a little cheaper. Narrow gaps beside
	# pylons stay open but do not draw foot traffic along every wall step.
	for y in rows.size():
		for x in width:
			var pos := Vector2i(x,y)
			if deck.is_point_solid(pos):
				continue
			var rail := false
			for offset: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				if not deck.is_in_boundsv(pos+offset) or deck.is_point_solid(pos+offset):
					rail = true
					break
			if rail:
				deck.set_point_weight_scale(pos,2.25)
			elif not rows[y][x] in ".p":
				deck.set_point_weight_scale(pos,1.08)


func _clear(a: Vector2i, b: Vector2i) -> bool:
	var step := (b-a).sign()
	while a != b:
		a += step
		if deck.is_point_solid(a):
			return false
	return true


# The last turn in a shortcut can land a step beyond the next straight.
# Cancel that overshoot before it appears as a single backwards frame.
func _append(out: Array, a: Vector2i, b: Vector2i) -> void:
	var step := (b-a).sign()
	while a != b:
		a += step
		if out.size()>1 and out[-2] == a:
			out.pop_back()
		else:
			out.append(a)


func _sweep(path: Array[Vector2i], walker: int) -> Array:
	# Replace each staircase with the longest clear pair of straight runs.
	# Prefer the current stride. Let residents split evenly on open plazas.
	var out := [path[0]]
	var i := 0
	while i < path.size()-1:
		var start := path[i]
		var horiz := (walker & 1) == 0
		if out.size() > 1:
			var last: Vector2i = out[-2]
			horiz = last.y == start.y
		var previous := i
		for j in range(path.size()-1,i,-1):
			var dest := path[j]
			var elbow := Vector2i(dest.x,start.y) if horiz else Vector2i(start.x,dest.y)
			if not _clear(start,elbow) or not _clear(elbow,dest):
				elbow = start + dest - elbow
				if not _clear(start,elbow) or not _clear(elbow,dest):
					continue
			_append(out,start,elbow)
			_append(out,elbow,dest)
			i = j
			break
		if i == previous:
			return []
	out.pop_front()
	return out


func _score(path: Array) -> int:
	# Four tiles per straight run plus an extra seven for a one-step
	# dogleg. At nine a direct walk or one elbow cannot improve.
	var turns := 0
	var short := 0
	var prev := Vector2i.ZERO
	var length := 0
	for i in range(1,path.size()):
		var step: Vector2i = path[i]-path[i-1]
		if step != prev:
			if length == 1 and turns > 1:
				short += 1
			turns += 1
			length = 0
		prev = step
		length += 1
	return turns*4+short*7+path.size()


func _choose(path: Array[Vector2i], walker: int) -> Array:
	var best := []
	var score := 100000
	for backwards in 2:
		if backwards == 1:
			path.reverse()
		for parity in 2:
			var result := _sweep(path, walker+parity)
			if result.is_empty():
				return []
			result.push_front(path[0])
			var value := _score(result)
			if value < score:
				score = value
				best = result
				if backwards:
					best.reverse()
				best.pop_front()
				if score - best.size() <= 9:
					return best
	return best


func route(from: Vector2i, goals: Array, walker: int, furnishings: Dictionary = {}) -> Array:
	# Don't permanently wall off a square when the player picks a piece
	# back up, or open a structural wall when clearing the temporary mask.
	var changed: Array[Vector2i] = []
	for t: Vector2i in furnishings:
		if deck.is_in_boundsv(t) and not deck.is_point_solid(t):
			deck.set_point_solid(t)
			changed.append(t)
	var result := _find(from, goals, walker)
	for t in changed:
		deck.set_point_solid(t, false)
	return result


func _find(from: Vector2i, goals: Array, walker: int) -> Array:
	if not deck.is_in_boundsv(from):
		return []
	var chosen: Array[Vector2i] = []
	var target := Vector2i.ZERO
	var closed := deck.is_point_solid(from)
	deck.set_point_solid(from,false)
	for g: Vector2i in goals:
		if not deck.is_in_boundsv(g):
			continue
		var blocked := deck.is_point_solid(g)
		deck.set_point_solid(g,false)
		var path := deck.get_id_path(from,g)
		deck.set_point_solid(g,blocked)
		if path.size() >= 2 and (chosen.is_empty() or path.size() < chosen.size()):
			chosen = path
			target = g
	if chosen.is_empty():
		deck.set_point_solid(from,closed)
		return []
	var last := deck.is_point_solid(target)
	deck.set_point_solid(target,false)
	var result := _choose(chosen,walker)
	# If the returned route winds through a market, try the other
	# direction of native search too. A tie stays with the first walk.
	if _score([from]+result) > result.size()+13:
		var reverse := deck.get_id_path(target,from)
		reverse.reverse()
		var other := _choose(reverse,walker)
		if not other.is_empty() and _score([from]+other) < _score([from]+result):
			result = other
	deck.set_point_solid(from,closed)
	deck.set_point_solid(target,last)
	return result

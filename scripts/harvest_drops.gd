extends Node2D
## One physical pickup per piece. Only the farmer who rolled the harvest
## can collect it. The other screen gets a visual copy of the same throw.

const Items = preload("res://scripts/item_data.gd")
const PropFx = preload("res://scripts/prop_fx.gd")
const Fall = preload("res://scripts/falling_tree.gd")
const RANGE := 48.0
const HOP := 0.19
const REST := 0.32


class Piece extends Node2D:
	var id: String
	var peer: int
	var area: String
	var day: int
	var start: Vector2
	var landing: Vector2
	var age: float
	var flight: float
	var arc: float
	var tilt: float
	var pulling := false
	var speed := 75.0
	var shadow := Sprite2D.new()
	var icon := Sprite2D.new()

	func setup(item: String, art: Texture2D, owner_id: int, origin: Vector2,
			target: Vector2, index: int, tree: bool) -> void:
		id = item
		peer = owner_id
		start = origin
		landing = target
		position = start.round()
		visible = false
		age = -(Fall.LAND + 0.06 if tree else 0.13) - 0.034 * (index % 4)
		flight = (0.43 if tree else 0.38) + 0.035 * (index % 3)
		arc = (18.0 if tree else 12.0) + (index * 7) % 9
		tilt = 1.0 if index % 2 else -1.0
		shadow.texture = PropFx.shadow_texture(11)
		add_child(shadow)
		icon.texture = art
		icon.flip_h = tree and index % 2 == 1 and item in ["hardwood", "gloak_wood"]
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.scale = Vector2.ONE * (14.0 / art.get_height())
		add_child(icon)

	func settle() -> void:
		pulling = false
		speed = 75.0
		age = flight + HOP + REST
		advance(0.0, landing, false)

	# Analytic arcs keep the two impacts at the same times at any frame rate.
	func advance(delta: float, feet: Vector2, collect: bool) -> bool:
		age += delta
		if age < 0.0:
			return false
		visible = true
		var height := 0.0
		if age < flight:
			var u := age / flight
			position = start.lerp(landing, 0.83 * u).round()
			height = 4.0 * u * (1.0 - u) * arc + 5.0 * (1.0 - u)
			icon.rotation = tilt * sin(u * PI) * 0.5
		elif age < flight + HOP:
			var u := (age - flight) / HOP
			position = start.lerp(landing, 0.83 + 0.17 * u).round()
			height = 4.0 * u * (1.0 - u) * 4.0
			icon.rotation = -tilt * sin(u * PI) * 0.14
		elif not pulling:
			icon.rotation = 0.0
			position = landing
			var rest := age - flight - HOP
			if rest >= REST and collect and position.distance_squared_to(feet) <= RANGE * RANGE:
				pulling = true
			elif rest > REST:
				height = 0.75 + 0.75 * sin((rest - REST) * 3.6)
		if pulling and collect:
			speed = minf(290.0, speed + 1100.0 * delta)
			position = position.move_toward(feet, speed * delta)
			height = 4.0
			if position.distance_squared_to(feet) < 9.0:
				return true
		icon.position.y = -6.0 - roundf(height)
		shadow.modulate.a = clampf(1.0 - height / 30.0, 0.3, 1.0)
		return false


var pieces: Array[Piece] = []
var _receipt := {}
var _quiet := 0.0
var _chime := 0.0


# Choose landing spots on the local connected patch of walkable ground.
# This keeps a stream, a cliff or a closed door from stranding a reward.
func _patch(world, center: Vector2, feet: Vector2, tree: bool) -> Array[Vector2]:
	var start := Vector2i(((feet - Vector2(0, 3)) / world.TILE).floor())
	var home := Vector2i(((center - Vector2(0, 3)) / world.TILE).floor())
	var radius := 3 if tree else 2
	var fringe := [start]
	var seen := {start: true}
	var spots: Array[Vector2] = []
	var bare: Array[Vector2] = []
	var nearby: Array[Vector2] = []
	var plots: Dictionary = world.plots_in(world.current_area)
	while not fringe.is_empty():
		var tile: Vector2i = fringe.pop_back()
		var point: Vector2 = world._feet(tile)
		if world.solid_at(point) or world.warps.get(world.current_area, {}).has(tile):
			continue
		spots.append(point)
		# Avoid the player's silhouette and the tall crop below the tile.
		if not tree and tile != start and not (tile.x == start.x and tile.y < start.y) \
				and point.distance_squared_to(feet) < 36.0 * 36.0 and point.distance_squared_to(center) < 32.0 * 32.0 \
				and (tile == home or str(plots.get(tile, {}).get("crop", "")) == ""):
			nearby.append(point)
			if str(plots.get(tile + Vector2i.DOWN, {}).get("crop", "")) == "":
				bare.append(point)
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next: Vector2i = tile + d
			if seen.has(next) or absi(next.x - home.x) > radius or absi(next.y - home.y) > radius:
				continue
			seen[next] = true
			fringe.append(next)
	if bare.size() >= 3:
		return bare
	if nearby.size() >= 3:
		return nearby
	if spots.is_empty():
		spots.append(feet.round())
	return spots


func _nearest(spots: Array[Vector2], aim: Vector2, used: Array[Vector2]) -> Vector2:
	var best: Vector2 = spots.front()
	var cost := INF
	for point in spots:
		var test := aim.distance_squared_to(point)
		if used.has(point):
			test += 2500.0
		if test < cost:
			cost = test
			best = point
	used.append(best)
	# A few pixels of variation, staying within the selected tile.
	return best + (aim - best).clamp(Vector2(-4, -6), Vector2(4, 2)).round()


func _icon(world, item: String) -> Texture2D:
	if world.datapad != null and world.datapad.pad != null:
		var art: Texture2D = world.datapad.pad.extra_textures.get(item)
		if art != null:
			return art
	return world._held_item_picture(item)


func scatter(world, origin: Vector2, away: Vector2, rewards: Dictionary, peer := 0) -> void:
	var tree := not away.is_zero_approx()
	var feet: Vector2 = world.player.position if peer == 0 else world.players[peer].avatar.position
	var spots := _patch(world, origin, feet, tree)
	var used: Array[Vector2] = []
	var direction := away.normalized() if tree else (origin - feet).normalized()
	if direction.is_zero_approx():
		direction = Vector2.DOWN
	var n := 0
	for item in rewards:
		if not Items.ITEMS.has(item) or not rewards[item] is int:
			continue
		var art := _icon(world, item)
		if art == null:
			continue
		for i in int(rewards[item]):
			if peer != 0 and n >= 12:
				return
			var offset := direction.rotated(2.4 * n - 1.28 if tree else 2.1 * n - 1.05)
			var center := origin + direction * (16.0 if tree else 0.0)
			var launch := center + direction * ((n % 4) * 6 - 5) if tree else center
			var aim := center + offset * ((15.0 + 4.0 * (n % 3)) if tree else 13.0)
			var target := _nearest(spots, aim, used)
			var piece := Piece.new()
			piece.area = world.current_area
			piece.day = world.day
			piece.setup(str(item), art, peer, launch, target, n, tree)
			add_child(piece)
			pieces.append(piece)
			n += 1


# Only ground items belonging to this farmer travel in their save. Even
# a piece in flight saves at its landing point, never in the inventory.
func snapshot() -> Array:
	var records := []
	for p in pieces:
		if p.peer == 0:
			records.append({"day": p.day, "area": p.area, "id": p.id, "at": p.landing})
	return records


func restore(world, records: Variant) -> void:
	clear()
	if not records is Array:
		return
	for record in records:
		if not record is Dictionary or record.get("day") != world.day:
			continue
		var item := str(record.get("id", ""))
		var area := str(record.get("area", ""))
		var at = record.get("at")
		if not Items.ITEMS.has(item) or not world.area_nodes.has(area) or not at is Vector2 or not at.is_finite():
			continue
		var art := _icon(world, item)
		if art == null:
			continue
		var p := Piece.new()
		p.area = area
		p.day = world.day
		p.setup(item, art, 0, at, at, 0, false)
		p.settle()
		p.visible = p.area == world.current_area
		add_child(p)
		pieces.append(p)


func _remove(i: int) -> void:
	var p := pieces[i]
	p.visible = false
	p.queue_free()
	pieces.remove_at(i)


# Crossing a door stops a throw or magnet pull. Come back today to
# collect it. Remote visual copies are never authoritative or saved.
func change_area(area: String) -> void:
	for i in range(pieces.size() - 1, -1, -1):
		var p := pieces[i]
		if p.peer != 0:
			_remove(i)
			continue
		p.settle()
		p.visible = p.area == area
	_receipt.clear()
	_quiet = 0.0


func clear() -> void:
	for i in range(pieces.size() - 1, -1, -1):
		_remove(i)
	_receipt.clear()
	_quiet = 0.0
	_chime = 0.0


func collect_stack(world, item: String, amount: int, pitch_step := 0) -> void:
	world._give(item, amount)
	_receipt[item] = int(_receipt.get(item, 0)) + amount
	_quiet = 0.19
	if _chime <= 0.0:
		world.sfx("item_pickup", 1.02 + 0.03 * mini(pitch_step, 5), -6.0)
		_chime = 0.075


func tick(world, delta: float, collect: bool) -> void:
	_chime = maxf(0.0, _chime - delta)
	for i in range(pieces.size() - 1, -1, -1):
		var p := pieces[i]
		if p.day != world.day:
			_remove(i)
			continue
		if p.area != world.current_area:
			continue
		var feet: Vector2 = world.player.position
		if p.peer != 0:
			var visitor = world.players.get(p.peer)
			if visitor == null or not is_instance_valid(visitor.avatar) or visitor.area != world.current_area:
				_remove(i)
				continue
			feet = visitor.avatar.position
		if not p.advance(delta, feet, collect or p.peer != 0):
			continue
		if p.peer == 0:
			collect_stack(world, p.id, 1, i)
		_remove(i)
	if _receipt.is_empty() or not collect:
		return
	_quiet -= delta
	if _quiet <= 0.0:
		var lines := PackedStringArray()
		for item in _receipt:
			lines.append("+%d %s" % [_receipt[item], world._item_name(item)])
		world._toast("  ".join(lines))
		_receipt.clear()

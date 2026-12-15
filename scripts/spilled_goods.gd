extends RefCounted

## A broken piece and its contents belong to the station, unlike a
## farmer's own harvest. One throw per stack, one host ruling per pickup.
const Drops = preload("res://scripts/harvest_drops.gd")
const Items = preload("res://scripts/item_data.gd")
var goods := {}  # ticket -> saved record
var visuals := {}  # ticket -> HarvestDrops.Piece
var waiting := {}
var serial := 0


# A resident can be in a different district from either player. Walk from
# the cleared tile on that map, avoiding crops, water, walls and exits.
func _ground(game, area: String, start: Vector2i) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var queue := [start]
	var seen := {start: true}
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_front()
		if (
			tile != start
			and (
				game.blocked.get(area, {}).has(tile)
				or game._solid_in(area, tile)
				or game.warps[area].has(tile)
				or game.beds.get(area, {}).has(tile)
			)
		):
			continue
		if not game.plots_in(area).has(tile):
			points.append(game._feet(tile))
		for step in game.PATH_DIRS:
			var next: Vector2i = tile + step
			if not seen.has(next) and next.distance_squared_to(start) <= 10:
				seen[next] = true
				queue.append(next)
	if points.is_empty():
		points.append(game._feet(start))
	return points


func scatter(game, area: String, tile: Vector2i, stacks: Dictionary) -> Dictionary:
	var spots := _ground(game, area, tile)
	var used: Array[Vector2] = []
	var origin: Vector2 = game._feet(tile)
	var records := {}
	for id in stacks:
		if int(stacks[id]) <= 0 or not Items.ITEMS.has(id):
			continue
		var i := records.size()
		var aim := origin + Vector2.RIGHT.rotated(.57 + i * 2.4) * (15 + minf(26, i * 2.3))
		var at: Vector2 = game.harvest_drops._nearest(spots, aim, used)
		serial += 1
		records[serial] = {"area": area, "day": game.day, "id": id, "n": int(stacks[id]), "at": at}
	receive(game, records, origin)
	return records


func receive(game, records: Variant, origin := Vector2.INF) -> void:
	if not records is Dictionary:
		return
	for key in records:
		var row = records[key]
		if not (key is int and row is Dictionary) or goods.has(key):
			continue
		if row.get("day") != game.day or not game.area_nodes.has(row.get("area", "")):
			continue
		if not Items.ITEMS.has(row.get("id", "")) or int(row.get("n", 0)) <= 0:
			continue
		if not row.get("at") is Vector2 or not row.at.is_finite():
			continue
		var art: Texture2D = game.harvest_drops._icon(game, row.id)
		if art == null:
			# The ration normally uses the eating pose in place of a held icon.
			var icon := AtlasTexture.new()
			var side: int = game.items_tex.get_height()
			icon.atlas = game.items_tex
			icon.region = Rect2(game._item_icon(row.id) * side, 0, side, side)
			art = icon
		var live: bool = origin.is_finite() and row.area == game.current_area
		var p := Drops.Piece.new()
		p.area = row.area
		p.day = row.day
		p.setup(row.id, art, 0, origin if live else row.at, row.at, visuals.size(), false)
		if not live:
			p.settle()
			p.visible = p.area == game.current_area
		game.harvest_drops.add_child(p)
		visuals[key] = p
		goods[key] = row
		serial = maxi(serial, key)


func change_area(area: String) -> void:
	for p in visuals.values():
		p.settle()
		p.visible = p.area == area


func clear() -> void:
	for p in visuals.values():
		p.hide()
		p.queue_free()
	goods.clear()
	visuals.clear()
	waiting.clear()


func resolve(game, ticket: int, credit: bool) -> void:
	waiting.erase(ticket)
	if not goods.has(ticket):
		return
	var row: Dictionary = goods[ticket]
	if credit and row.day == game.day:
		game.harvest_drops.collect_stack(game, row.id, row.n)
	var p = visuals[ticket]
	p.hide()
	p.queue_free()
	visuals.erase(ticket)
	goods.erase(ticket)


func tick(game, delta: float, collect: bool) -> void:
	for ticket in goods.keys():
		var row: Dictionary = goods[ticket]
		if row.day != game.day:
			resolve(game, ticket, false)
			continue
		if row.area != game.current_area or waiting.has(ticket):
			continue
		var room: bool = game.slots.has(row.id) or game.slots.has("")
		var p = visuals[ticket]
		if not p.advance(delta, game.player.position, collect and room):
			continue
		if game.link != null and game.link.together():
			if game.link.is_guest():
				waiting[ticket] = true
				game.link.request_stack(ticket, game.day)
				continue
			game.link.stack_taken(ticket)
		resolve(game, ticket, true)

extends RefCounted
## Cross the public deck revision once, before building any placed sprites.
## Keep good placements in situ. A displaced chest keeps its contents and
## a running machine keeps its original finish time.
const Map := preload("res://scripts/map_data.gd")
const DeckWalk := preload("res://scripts/deck_walk.gd")
# v2 closes the tiles under transfer posts and behind two side hatches.
# v3 clears overlaps between public fixtures and the new shop porches.
# v4 moves the menu out of the shortcut across the mess hall terrace.
# Two v5 layouts shipped independently. One changed concourse footprints
# and street props, the other refitted cabinets and cleared public aisles.
# Run recovery once on either layout using the combined geometry.
# v7 moves the community sofas a step out and shifts a signpost by the Armoury.
# v8 sets the furniture in the East homes against their walls and moves
# fixtures in the shops, washrooms, bar, common room and lounge.
const VERSION := 8
# These interiors also gained solid furniture tiles. Reserve their door
# approaches during recovery without changing everyday decorating rules.
const REFURNISHED := [
	"fab", "library", "bram", "medbay", "aptA", "aptB", "aptCoop",
	"aptPlayer_mc", "aptPlayer_msc", "aptCoop_mc", "aptCoop_msc",
	"home1", "home2", "home3", "home4", "home5", "home6", "home7", "home8",
	"aptDoc", "aptSec", "aptMoog", "flatQuill", "flatIxali", "flatTarBesh", "weaver", "bar"
]
const LOCKS := {
	"main:128:122": "main:149:116",
	"top:23:4": "top:23:7",
	"agri:55:82": "agri:55:81",
	"hotel:60:1": "hotel:60:6",
	"east:36:39": "east:28:32",
	"east:38:34": "east:39:32",
	"east:75:52": "east:75:60",
	"east:73:57": "east:39:60",
	"east:73:34": "east:74:32",
	"east:75:39": "east:85:32",
	"east:38:57": "east:28:60",
	"east:36:52": "east:17:60"
}
const STEP := {"S": Vector2i.DOWN, "N": Vector2i.UP, "W": Vector2i.LEFT, "E": Vector2i.RIGHT}
var world: Node
var reserved := {}
var occupied := {}
var barriers := {}
var accessible := {}
var moved := 0
var packed := 0


static func restore_locks(locks: Dictionary) -> void:
	for old in LOCKS:
		if locks.has(old):
			var gate: String = LOCKS[old]
			if not locks.has(gate):
				locks[gate] = locks[old]
			locks.erase(old)


# Door tiles and the clear space in front of moving doors must stay open.
# Hotel doors built by the player already have their own placement rules.
static func thresholds(interiors: Array = []) -> Dictionary:
	var pads := {}
	for area in Map.INSET_DECKS + ["main"] + interiors:
		pads[area] = {}
	# A district link can be several tiles wide, with no door sprite.
	# Protect the warp and its arrival tile on the adjoining deck.
	for area in Map.AREAS:
		for link in Map.AREAS[area].warps:
			if pads.has(area):
				pads[area][Vector2i(link[0], link[1])] = true
			if pads.has(link[2]):
				pads[link[2]][Vector2i(link[3], link[4])] = true
	for e in Map.ENTRANCES:
		if pads.has(e[0]):
			var t := Vector2i(e[1], e[2])
			var forward: Vector2i = STEP[e[6]]
			for i in 2 if e[6] == "S" else 3:
				pads[e[0]][t + forward * i] = true
			# The enamel inlay is wider than the centre of the track.
			if e[6] != "S":
				var side := Vector2i(-forward.y, forward.x)
				for sign in [-1, 1]:
					pads[e[0]][t + forward * 2 + side * sign] = true
	for door in Map.INNER_DOORS:
		if not pads.has(door[0]):
			continue
		var through: Vector2i = STEP[door[5]]
		for x in door[3]:
			for y in door[4]:
				var t := Vector2i(door[1] + x, door[2] + y)
				for i in [-1, 0, 1]:
					pads[door[0]][t + through * i] = true
	return pads


static func position(e: Dictionary) -> Vector2i:
	return Vector2i(int(e.x), int(e.y))


func footprint(e: Dictionary) -> Vector2i:
	return world.piece_size(str(e.item), str(e.get("f", "")))


# A clear tile can still be behind a sealed door or in a room fenced in
# by the player's furniture. Start at actual arrival pads and follow
# unlocked passages. Only affected decks need this check, once on load.
func open_floor(area: String) -> Dictionary:
	var closed: Dictionary = barriers[area].duplicate()
	for d in Map.INNER_DOORS:
		if d[0] != area or d[6] == "" or not world._inner_locked(d[6]):
			continue
		for dx in d[3]:
			for dy in d[4]:
				closed[Vector2i(d[1] + dx, d[2] + dy)] = true
	var queue: Array[Vector2i] = []
	# An expanded flat shares its original porch and arrival tile.
	var entrance: String = Map.FLAT_BASE.get(area, area)
	for source in Map.AREAS:
		for w in Map.AREAS[source].warps:
			if w[2] == entrance:
				queue.append(Vector2i(w[3], w[4]))
	var floor := {}
	var i := 0
	while i < queue.size():
		var t := queue[i]
		i += 1
		if closed.has(t):
			continue
		closed[t] = true
		if world._solid_in(area, t) or world.blocked[area].has(t) or world.warps[area].has(t):
			continue
		if area == "main" and DeckWalk.under_cap(Map.AREAS[area].floor, t.x, t.y):
			continue
		if area == "hotel" and world.EAST_WING_DOOR.has_point(t) and not world.east_wing_open():
			continue
		floor[t] = true
		for step: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
			queue.append(t + step)
	return floor


func fits(e: Dictionary, here: Vector2i, relocating: bool) -> bool:
	var area: String = e.area
	var layer: String = world._layer(e.item)
	var size := footprint(e)
	var floor_rows: Array = Map.AREAS[area].floor
	if (
		here.x < 0
		or here.y < 0
		or here.x + size.x > floor_rows[0].length()
		or here.y + size.y > floor_rows.size()
	):
		return false
	if layer == "hung":
		return (
			world._solid_in(area, here)
			and not world._solid_in(area, here + Vector2i.DOWN)
			and not occupied[area].has(here)
			and not reserved[area].has(here + Vector2i.DOWN)
			and (not relocating or accessible[area].has(here + Vector2i.DOWN))
		)
	for x in size.x:
		for y in size.y:
			var t := here + Vector2i(x, y)
			if area == "main" and DeckWalk.under_cap(floor_rows, t.x, t.y):
				return false
			if world._solid_in(area, t) or world.blocked[area].has(t) or reserved[area].has(t):
				return false
			if not relocating:
				continue
			if not accessible[area].has(t) or occupied[area].has(t) or world.plots_in(area).has(t):
				return false
			# Leave a reserved suite, sleeping quarters and repaired rooms
			# empty. Only seek new homes on public, unlocked floor.
			if area == "hotel" and (floor_rows[t.y][t.x] == "e" or world.EAST_WING_DOOR.has_point(t)):
				return false
			if area == "bay" and t.x >= 35 and t.y >= 26:
				return false
			if area == "agri" and floor_rows[t.y][t.x] == "a":
				return false
	if not relocating:
		return true
	var proposed := e.duplicate()
	proposed.x = here.x
	proposed.y = here.y
	var key: String = world._placed_key(proposed)
	return not (world.chests.has(key) or world.machines.has(key))


func reserve(e: Dictionary) -> void:
	var size := footprint(e)
	for x in size.x:
		for y in size.y:
			var t := position(e) + Vector2i(x, y)
			occupied[e.area][t] = true
			if world._layer(e.item) == "solid" and not world.PLACEABLE[e.item].get("walk", false):
				barriers[e.area][t] = true
				if accessible.has(e.area):
					accessible[e.area].erase(t)


# Search in a fixed order so the host and a joining farmhand agree. Try
# the closest legal tiles first, regardless of the area's overall size.
func locate(e: Dictionary) -> Vector2i:
	var rows: Array = Map.AREAS[e.area].floor
	var origin := position(e)
	var limit := maxi(rows.size(), rows[0].length())
	for r in range(1, limit + 1):
		for i in range(-r, r + 1):
			for s in [-1, 1]:
				var offset := Vector2i(i, r * s)
				if fits(e, origin + offset, true):
					return origin + offset
				if abs(i) != r:
					offset = Vector2i(r * s, i)
					if fits(e, origin + offset, true):
						return origin + offset
	return Vector2i(-1, -1)


func move_piece(e: Dictionary) -> void:
	var old: String = world._placed_key(e)
	var tile := locate(e)
	if tile.x < 0:
		# A fully furnished deck can genuinely run out of space. Unpack
		# the item and contents, including the batch already paid for.
		world._give(e.item, 1)
		for id in world.chest_items(old):
			world._give(id, int(world.chests[old][id]))
		world.chests.erase(old)
		if world.machines.has(old):
			var job: Dictionary = world.machines[old]
			world._give(str(job.makes), int(job.get("n", 1)))
			world.machines.erase(old)
		world.placed.erase(e)
		packed += 1
		return
	var delta := Vector2(tile - position(e)) * 16.0
	e.x = tile.x
	e.y = tile.y
	var current: String = world._placed_key(e)
	if world.chests.has(old):
		world.chests[current] = world.chests[old]
		world.chests.erase(old)
	if world.machines.has(old):
		var job: Dictionary = world.machines[old]
		job.pos += delta
		world.machines[current] = job
		world.machines.erase(old)
	reserve(e)
	moved += 1


func settle(game: Node, previous_version := 0) -> String:
	world = game
	reserved = thresholds(REFURNISHED)
	var changes: Array[Dictionary] = []
	for e in world.placed:
		if not reserved.has(e.area):
			continue
		if not occupied.has(e.area):
			occupied[e.area] = {}
			barriers[e.area] = {}
		# Saves that already have the new deck only need a footprint check
		# against the updated walls. Keep decorations on their chosen layers.
		var original_deck: bool = previous_version < 1 and e.area not in REFURNISHED
		var fits_here: bool = fits(e, position(e), false) if original_deck else world._fits_in(e, e.area)
		if fits_here:
			reserve(e)
		else:
			changes.append(e)
	if changes.is_empty():
		return ""
	# These keep-outs apply only when looking for new space. They should
	# never evict a valid piece a player placed next to an old fixture.
	for area in occupied:
		for gate in world.warps[area]:
			for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				reserved[area][gate + step] = true
	for t in Map.THINGS:
		if occupied.has(t[3]):
			occupied[t[3]][Vector2i(t[4][0] / 16, t[4][1] / 16)] = true
	for e in changes:
		if not accessible.has(e.area):
			accessible[e.area] = open_floor(e.area)
		move_piece(e)
	if packed:
		return "Station repairs moved %d pieces nearby and returned %d to your pack." % [moved, packed]
	if moved == 1:
		return "Station repairs moved one of your items to a clear spot nearby."
	return "Station repairs moved %d of your items to clear spots nearby." % moved

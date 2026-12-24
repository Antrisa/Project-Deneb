extends SceneTree
## Player-footprint sweep in the real maps, with closed and repaired rooms.
const Map = preload("res://scripts/map_data.gd")
const DIRS = [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]


class Game:
	extends "res://scripts/main.gd"

	func _start_fullscreen() -> void:
		pass


var g: Game
var checks := 0
var errors := 0
var visited := 0
var picks := 0
var seats := 0
var approach := {}
var steps := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 16:
			push_error(why)


func passable(t: Vector2i) -> bool:
	return not g.player._blocked(g._feet(t))


func explore(room: String, start: Vector2i, inspect: bool) -> Dictionary:
	var reached := {start: true}
	approach.clear()
	var queue := [start]
	var index := 0
	while index < queue.size():
		var p: Vector2i = queue[index]
		index += 1
		for step: Vector2i in DIRS:
			var t := p + step
			if reached.has(t):
				continue
			var ok := passable(t)
			reached[t] = ok
			if ok:
				approach[t] = p
				queue.append(t)
	if not inspect:
		return reached
	visited += queue.size()
	var islands := []
	var rows: Array = Map.AREAS[room].floor
	for y in rows.size():
		for x in rows[y].length():
			var t := Vector2i(x, y)
			if not reached.has(t) and passable(t):
				islands.append(t)
	check(islands.is_empty(), room + " isolated squares " + str(islands.slice(0, 6)))
	return reached


func reach(t: Dictionary, open: Dictionary) -> bool:
	var center := Vector2i((Vector2(t.pos) / 16.0).floor())
	var radius := ceili(t.radius / 16.0) + 1
	if t.has("base"):
		radius += ceili(maxf(t.base.size.x, t.base.size.y) / 16.0)
	for i in range(-radius, radius + 1):
		for j in range(-radius, radius + 1):
			var at := center + Vector2i(i, j)
			if open.get(at, false):
				g.player.position = g._feet(at)
				if g._in_reach(t):
					return true
	return false


func click(t: Dictionary) -> bool:
	var s: Sprite2D = t.picture
	if not is_instance_valid(s) or not s.visible:
		return false
	var r := s.get_rect()
	for y in [.65, .4, .8, .25, .5, .95, .1]:
		for x in [.5, .3, .7, .12, .88]:
			var at := s.to_global(r.position + r.size * Vector2(x, y))
			if not g._on_picture(s, at, t.get("glass", Rect2())):
				continue
			var hit = g._thing_at(at)
			if hit != null and hit.get("picture") == s:
				return true
	return false


func sit(t: Dictionary, label: String) -> void:
	var here: Vector2i = g._player_tile()
	var path: Array[Vector2i] = [here]
	while approach.has(here):
		here = approach[here]
		path.push_front(here)
	g.player.position = g._feet(path[0])
	for i in range(1, path.size()):
		var p := g._feet(path[i])
		var midpoint: Vector2 = (g.player.position + p) * 0.5
		if g.player._blocked(midpoint) or g.player._blocked(p):
			check(false, "walk to " + label + " at " + str(path[i]))
			return
		steps += 1
		g.player.position = p
	var stood: Vector2 = g.player.position
	g.player.face(t.pos)
	g._interact(t)
	check(g.seated and g.player.frozen, "sit on " + label)
	if g.seated:
		seats += 1
		g._stand_from_seat()
		check(
			g.player.position == stood and not g.player._blocked(stood) and not g.player.frozen,
			"leave " + label
		)


func inspect(room: String) -> void:
	# A home expansion changes the interior behind the same porch.
	var entrance := g.flat_base(room)
	if entrance != room:
		g._move_flat(entrance, g.flat_key(entrance), room)
	var start := Vector2i.ZERO
	for spawn in Map.AREAS:
		for w in Map.AREAS[spawn].warps:
			if w[2] == entrance:
				start = Vector2i(w[3], w[4])
				break
		if start != Vector2i.ZERO:
			break
	g._go_to(room, start, false)
	for d in g.inner_doors:
		if d.area == room:
			d.locked = g._inner_locked(d.room_owner)
			d.opening = 0.0 if d.locked else 1.0
	check(passable(start), room + " blocked start " + str(start))
	var open := explore(room, start, true)
	for other in Map.AREAS:
		for w in Map.AREAS[other].warps:
			if w[2] == entrance:
				check(open.get(Vector2i(w[3], w[4]), false), room + " isolated entrance " + other)
	for t in g.things:
		if (
			t.area != room
			or t.kind in ["person", "guest", "drop", "pickup", "forage", "tree", "portal", "enemy", "ore"]
			or not g._usable(t)
		):
			continue
		var label := room + " " + str(t.name) + " " + str(t.kind) + " " + str(Vector2(t.pos) / 16.0)
		check(reach(t, open), "no approach " + label)
		if t.has("picture"):
			picks += 1
			check(click(t), "no click " + label)
		if t.kind == "seat":
			sit(t, label)


func seals(owner: String, unlocked: bool) -> void:
	var count := 0
	for door in g.inner_doors:
		if door.room_owner != owner:
			continue
		count += 1
		var tile: Vector2i = door.tiles.front()
		var entry := Vector2i.LEFT if door.facing == "E" else Vector2i.UP
		g._go_to(door.area, tile + entry, false)
		g._update_inner_doors(.4)
		var edge := owner + " " + str(tile)
		check(door.locked != unlocked and door.blocks() != unlocked, "door status " + edge)
		for t in door.tiles:
			check(passable(t) == unlocked, "door physics " + edge)
			if unlocked:
				for offset in [-entry, entry]:
					check(passable(t + offset), "door approach " + edge)
		g.player.position = g._feet(tile + entry * 6)
		g._update_inner_doors(.4)
		check(door.blocks(), "close behind player " + edge)
	check(count == (1 if owner == "suite_restored" else 2), "all entrances for " + owner)


func repairs() -> void:
	for id in ["repair:ponds", "repair:storage", "suite_restored"]:
		seals(id, false)
	check(g.repair_state("ponds") == "locked", "Leviathan gates the springs")
	g.leviathan_slain = true
	g.credits = 100000
	for item in g.StationRepair.REPAIRS.ponds.needs:
		g._give(item, g.StationRepair.REPAIRS.ponds.needs[item])
	g.pay_station_repair("ponds")
	check(g.repair_state("ponds") == "due", "overnight booking")
	g.custodians_found.append_array(["sovereign", "forgemaster"])
	for cid in ["sovereign", "forgemaster"]:
		var id: String = "starter" if cid == "sovereign" else "gantry"
		var bundle: Dictionary = g._bundle(g.bundle_key(cid, id))
		for item in bundle.items:
			g._give(item, bundle.items[item])
		g.Offerings.accept(g, cid, id, g.items, g.Offerings.plan(g, cid, id, g.items).takes)
		check(g.bundle_state(cid, id) == "due", "brought materials " + id)
	for id in ["repair:ponds", "repair:storage", "suite_restored"]:
		seals(id, false)
	g._finish_repairs()
	g._custodian_rewards()
	for id in ["repair:ponds", "repair:storage", "suite_restored"]:
		seals(id, true)
	g._go_to("bay", Vector2i(41, 29), false)
	var suite := []
	for t in g.things:
		if (
			t.area == "bay"
			and t.name in ["Old shipwright's bench", "Shipwright's logbooks", "Hull blueprints"]
		):
			suite.append(t)
			check(g._usable(t), "restored " + t.name)
		if t.area == "bay" and t.name == "Shipwright's Suite":
			check(not g._usable(t), "remove broken door prompt")
	check(suite.size() == 3, "suite fixtures")


func run() -> void:
	g = Game.new()
	g.save_path = "user://decks_%d.cfg" % Time.get_ticks_usec()
	root.add_child(g)
	await process_frame
	g.creator.first_time = false
	g.creator.open = false
	g.title.open = false
	g.welcomed = true
	g.set_process(false)
	g.player.set_process(false)
	g.me.sleeping = false
	g.day = 16
	g.minutes = 831
	g.events_seen.append_array(["station_history", "tidelight_arrival", "custodians_wake", "prologue"])
	g._go_to("agri", Vector2i(55, 64), false)
	var before := explore("agri", Vector2i(55, 64), false)
	for point in [Vector2i(20, 22), Vector2i(88, 51), Vector2i(79, 63)]:
		check(not before.get(point, false), "bypass " + str(point))
	g._go_to("bay", Vector2i(32, 29), false)
	check(not explore("bay", Vector2i(32, 29), false).get(Vector2i(40, 29), false), "bypass shipwright seal")
	repairs()
	g.story_flags["hotel_wing"] = true
	g._sync_hotel_wing()
	# Inspect the furniture between shifts, without an occupied seat
	# returning the intended "Someone is using that seat" response.
	for npc in g.residents:
		npc._settled = false
	var decks := Map.INSET_DECKS + ["mine", "main"]
	for k in decks:
		inspect(k)
	# Once invited inside, check both sides of each private door.
	for who in g.persons:
		g.persons[who].friendship = g.BEDROOM_HEARTS * g.FRIEND_PER_HEART
	var interiors := {}
	for e in Map.ENTRANCES:
		if e[0] not in decks:
			interiors[e[0]] = true
	for k in interiors:
		inspect(k)
	print("Indoor rooms ", interiors.size())
	print("Seats ", seats, " on ", steps, " approach steps")
	print("DECK CHECKS ", checks, " errors ", errors, " tiles ", visited, " pictures ", picks)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.queue_free()
	for f in 9:
		await process_frame
	quit(1 if errors else 0)

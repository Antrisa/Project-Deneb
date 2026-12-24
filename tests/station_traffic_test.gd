extends SceneTree
# Exercise real doors and the same movement/pose code used in a normal day.
var game
var actors := {}
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func trip(who: String, start: Vector2i, finish: Vector2i, area := "main", due := 900):
	var r = actors[who]
	r.schedule = [[700, area, start.x, start.y, 26, "d", "idle", -1],
		[750, "main", finish.x, finish.y, 26, "r", "idle", -1],
		[due, "main", 116, 99, 26, "d", "idle", -1]]
	r.snap(749.0)
	return r


func doors(hz: int, reverse: bool) -> void:
	var near = trip("Kit", Vector2i(12, 12), Vector2i(123, 92), "library", 830)
	var far = trip("Nub", Vector2i(8, 12), Vector2i(121, 92), "library", 820)
	var order := [far, near] if reverse else [near, far]
	var gap := INF
	for tick in 26 * hz:
		var now: float = 750.0 + tick / (hz * game.SECONDS_PER_GAME_MINUTE)
		for r in order:
			r.tick(1.0 / hz, now)
		if tick == 0:
			check(near._settled and not far._settled, "Earlier appointment lost priority")
			check(game.blocked.library.has(near.tile), "Waiting spot was released too early")
		if near.area == "main" and far.area == "main":
			gap = minf(gap, near.position.distance_to(far.position))
	check(gap >= 12.0, "Library exit overlap at %d Hz, gap %.2f" % [hz, gap])
	for r in order:
		check(r._settled and r._entry == 1, r.who + " missed the stop")
		r._unsettle()


func junction(hz: int, reverse: bool) -> void:
	var a = trip("Ana", Vector2i(111, 104), Vector2i(124, 104))
	var b = trip("Merrow", Vector2i(114, 101), Vector2i(122, 104))
	var order := [b, a] if reverse else [a, b]
	# Force a tie at the junction, independent of each resident's lane.
	for r in order:
		r._lane = Vector2.ZERO
		r.tick(0.0, 750.0)
	b._path = [Vector2i(114, 102), Vector2i(114, 103), Vector2i(114, 104)]
	for x in range(115, 123):
		b._path.append(Vector2i(x, 104))
	var yielded := false
	var gap := INF
	for tick in 6 * hz:
		for r in order:
			r.tick(1.0 / hz, 750.0 + tick / (hz * game.SECONDS_PER_GAME_MINUTE))
			if r._give_way > 0.0:
				yielded = true
				r.station_motion.present()
				check(r.station_motion.action == "idle", "Walked in place while yielding")
		if a.tile.x >= 115 and b.tile.x >= 115:
			gap = minf(gap, a.position.distance_to(b.position))
	check(yielded and gap >= 12.0, "Merged on the same spot at %d Hz" % hz)
	for r in order:
		check(r._settled, r.who + " did not clear the junction")
		r._unsettle()


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.player.position = Vector2(-500, -500)
	game.current_area = "main"
	for r in game.residents:
		r._unsettle()
		r.area = ""
		r.away = false
		actors[r.who] = r
	for hz in [12, 30, 48, 60, 144]:
		for reverse in [false, true]:
			doors(hz, reverse)
			junction(hz, reverse)
	print("Station traffic: two orders, five tick rates, %d failures." % failures)
	actors.clear()
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)

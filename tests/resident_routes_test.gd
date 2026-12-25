extends SceneTree

# Run a whole week through Resident.tick. A schedule entry starts a trip.
# Checking a snap to its destination alone misses late arrivals, missing
# transfers, and the fallback that teleports someone when no route exists.
const Maps = preload("res://scripts/map_data.gd")
const FRAMES_PER_MINUTE := 15  # 10 Hz, with several frames per tile
var world
var errors := {}
var stops := 0
var steps := 0
var transfers := 0
var onboard := {}
var walks := {}
var games := {}


func _initialize() -> void:
	run.call_deferred()


func fail(message: String) -> void:
	if not errors.has(message):
		printerr("Day %d, minute %d: %s" % [world.day, int(world.minutes), message])
		errors[message] = true


func linked(area: String, tile: Vector2i, r) -> bool:
	# The station and Everlight have no shared walkable edge.
	if (area == "west" and r.area == "tidelight") or (area == "tidelight" and r.area == "west"):
		var home_gate := "tidelight" if Maps.EVERLIGHT_PEOPLE.has(r.who) else "west"
		if area == home_gate:
			if onboard.has(r.who):
				fail(r.who + " took two outbound flights")
			onboard[r.who] = true
		elif not onboard.erase(r.who):
			fail(r.who + " returned without a departure")
		transfers += 1
		return true
	for pad in world.warps[area]:
		var dest: Array = world.warps[area][pad]
		if tile.distance_squared_to(pad) <= 1 and dest[0] == r.area and Vector2i(dest[1], dest[2]) == r.tile:
			return true
	var lamp: Array = world._lamp_link(area)
	return not lamp.is_empty() and tile.distance_squared_to(lamp[0]) <= 1 and lamp[1][0] == r.area and Vector2i(lamp[1][1], lamp[1][2]) == r.tile


func advance(r, delta: float) -> void:
	var area: String = r.area
	var tile: Vector2i = r.tile
	var entry: int = r._entry
	var settled: bool = r._settled
	r.tick(delta, world.minutes)
	if r._entry != entry:
		stops += 1
		if not settled:
			fail("%s left before arriving at %s" % [r.who, r.schedule[entry]])
	if area != r.area:
		if not linked(area, tile, r):
			fail("%s skipped a door from %s %s to %s %s" % [r.who, area, tile, r.area, r.tile])
	elif tile != r.tile:
		steps += 1
		if tile.distance_squared_to(r.tile) != 1 or not world._npc_walkable(area, r.tile, {r.tile: true}):
			fail("%s crossed a wall or skipped a tile at %s %s" % [r.who, area, r.tile])
		if r.tile != r._target_tile and world._seat_tiles(area).has(r.tile):
			fail("%s walked over a chair at %s %s" % [r.who, area, r.tile])
	if r.thing.area != r.area:
		fail("%s left an interaction in %s" % [r.who, r.thing.area])
	if not r._settled:
		if r.self_modulate.a < 0.5 or (r.texture != r._walk_tex and not r.texture.resource_path.ends_with("luggage_walk.png")):
			fail("%s has no visible walk sprite" % r.who)
		elif r.frame_coords.y > 0:
			walks[r.who] = walks.get(r.who, 0) | (1 << (r.frame_coords.y - 1))


func occupied(people: Array) -> void:
	var taken := {}
	var partners := {}
	for r in people:
		if not r._settled:
			continue
		var spot := [r.area, r.tile]
		if taken.has(spot):
			fail("%s and %s share %s" % [taken[spot], r.who, spot])
		taken[spot] = r.who
		if r.area != r._target_area or r.tile != r._target_tile or not world.blocked[r.area].has(r.tile):
			fail("%s stopped off target at %s" % [r.who, spot])
		# Several weekday schedules label a game as an idle stop with a
		# specific action row. Check both players actually get to the table.
		var game: String = r._row_label(r._act_row).get_slice(" ", 0) if r._act_row >= 0 else ""
		if game in ["chess", "hologame"]:
			var other = partners.get([game, r.area])
			if other != null and r.tile.distance_to(other.tile) <= 4.0:
				games[game] = true
			partners[[game, r.area]] = r


func run() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://routes_%s.cfg" % Time.get_ticks_usec()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	world.welcomed = true
	world.creator.first_time = false
	world.events_seen.append_array(["tidelight_arrival", "station_history", "warden_found", "custodians_wake", "prologue"])
	for flag in ["ward_lamps", "warden_home", "warden_found", "storm_ends", "gates", "weather_fixed", "farm_restored"]:
		world.story_flags[flag] = true
	world.ana_found_day = 1
	world.artie_found_day = 1
	world.flights = 5
	world._go_to("agri", Vector2i(28, 30), false)
	var delta: float = world.SECONDS_PER_GAME_MINUTE / FRAMES_PER_MINUTE
	for day in range(8, 15):
		world.day = day
		world.minutes = 360
		world._snap_residents()
		var people: Array = world.residents.filter(func(r): return not r.away)
		var moving := []
		for minute in range(360, 1560):
			world.minutes = minute
			# Skip idle animation frames between minute boundaries. Only
			# residents with a new stop or a route in progress need to walk.
			moving.clear()
			for r in people:
				if not r._settled or r._entry != r._entry_for(minute):
					moving.append(r)
				else:
					r.tick(world.SECONDS_PER_GAME_MINUTE, minute)
			for frame in FRAMES_PER_MINUTE:
				if moving.is_empty():
					break
				world.minutes = minute + frame / float(FRAMES_PER_MINUTE)
				for i in range(moving.size() - 1, -1, -1):
					advance(moving[i], delta)
					if moving[i]._settled:
						moving.remove_at(i)
			occupied(people)
		for r in people:
			if not r._settled:
				fail("%s did not reach their last stop" % r.who)
		await process_frame
	for who in Maps.SCHEDULES:
		if walks.get(who, 0) != 15:
			fail("%s did not use all four walking poses" % who)
	if transfers == 0 or not onboard.is_empty() or not games.has_all(["chess", "hologame"]):
		fail("Expected return flights and both games. Transfers %d, games %s" % [transfers, games])
	print("resident_routes_test: %d residents, %d tile steps, %d stops, %d flights, %d errors" % [walks.size(), steps, stops, transfers, errors.size()])
	world.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)

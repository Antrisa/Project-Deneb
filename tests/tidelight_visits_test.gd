extends SceneTree

# Station residents' days out at Everlight Falls (11 Dec, scripts/tidelight_visits.gd):
# - every named spot the schedules use is on the map, on an open tile, and never on a villager's own stop (this is
#   the check that tells you what to repoint after the Everlight map is redone: docs/TIDELIGHT_VISITS.md);
# - nobody goes before the Warden has gone home; afterwards a few residents with the day off go, never more than
#   MAX_A_DAY, never on a festival day, never someone already away (Artie's Fridays, Zaas's Sundays);
# - on a day out they take the shuttle from Gate 2, settle at their spots at Everlight, never two on one place, and
#   are home again before bed.
const MapData = preload("res://scripts/map_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")
const FestivalData = preload("res://scripts/festival_data.gd")
const Visits = preload("res://scripts/tidelight_visits.gd")
const STEP := 0.025
var failures: Array[String] = []


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr(label)
		failures.append(label)


func _initialize() -> void:
	call_deferred("run")


func clock(m: float) -> String:
	return "%02d:%02d" % [int(m) / 60, int(m) % 60]


func spots() -> void:
	var visits: Dictionary = MapData.TIDELIGHT.get("visits", {})
	check(Visits.has_spots(), "MapData.TIDELIGHT has its visit spots")
	var villager_tiles := {}
	for who in MapData.EVERLIGHT_PEOPLE:
		var days: Array = [MapData.SCHEDULES[who]]
		for v in MapData.SCHEDULE_DAYS.get(who, []):
			days.append(v[1])
		for stops in days:
			for s in stops:
				villager_tiles["%s:%d:%d" % [s[1], int(s[2]), int(s[3])]] = who
	var names: Array = Visits.FALLBACK.duplicate() + ["apron", "stream_bar", "fire"]
	for who in Visits.FAVOURITES:
		names.append_array(Visits.FAVOURITES[who])
	for name in Visits.DOING:
		names.append(name)
	for name in names:
		check(visits.has(name), "visit spot '%s' is in MapData.TIDELIGHT.visits (tools/everlight.py VISIT_SPOTS)" % name)
	var seen := {}
	for name in visits:
		var area := str(visits[name][0])
		check(MapData.AREAS.has(area), "spot %s: area %s exists" % [name, area])
		for t in visits[name][1]:
			var k := "%s:%d:%d" % [area, int(t[0]), int(t[1])]
			check(Visits.open(area, Vector2i(int(t[0]), int(t[1]))), "spot %s: %s is open ground" % [name, k])
			check(not villager_tiles.has(k), "spot %s: %s is %s's stop" % [name, k, villager_tiles.get(k, "")])
			check(not seen.has(k), "spot %s: %s is also %s" % [name, k, seen.get(k, "")])
			seen[k] = name
	for g in Visits.GATE:
		check(Visits.open("west", Vector2i(int(g[0]), int(g[1]))), "Gate 2 place %s is open ground" % str(g))


func run() -> void:
	spots()
	var world = load("res://main.tscn").instantiate()
	world.save_path = "user://visits_%s.cfg" % Time.get_ticks_usec()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	world.artie_found_day = 0
	world.ana_found_day = 0
	world.events_seen.append("tidelight_arrival")
	world.day = 10
	check(world.tidelight_visitors().is_empty(), "nobody goes before the Warden has gone home")
	world.story_flags["warden_home"] = true
	# four weeks: who goes, and when
	var busiest := -1
	var most := 0
	var total := 0
	for d in range(8, 36):
		world.day = d
		var group: Array = world.tidelight_visitors()
		total += group.size()
		var weekday: int = (d - 1) % 7
		check(group.size() <= Visits.MAX_A_DAY, "day %d: at most %d go (%d)" % [d, Visits.MAX_A_DAY, group.size()])
		if FestivalData.on_day(d) != "":
			check(group.is_empty(), "day %d: nobody goes on a festival day" % d)
		for who in group:
			check(NpcData.DAYS_OFF.get(who, []).has(weekday), "day %d: %s has the day off" % [d, who])
			check(not (who == "Artie" and weekday == 4) and not (who == "Zaas" and weekday == 6), "day %d: %s isn't already away" % [d, who])
		check(group == world.tidelight_visitors(), "day %d: the same people every time it's asked" % d)
		if group.size() > most:
			most = group.size()
			busiest = d
	print("%d days out in four weeks; busiest day %d (%d)" % [total, busiest, most])
	check(total >= 10, "residents go most weeks (%d days out in four weeks)" % total)
	check(busiest > 0, "some day has visitors")
	# the busiest day, walked through
	world.day = busiest
	world.minutes = 6 * 60
	world._snap_residents()
	world._go_to("agri", Vector2i(44, 19), false)
	var group: Array = world.tidelight_visitors()
	print("day %d: %s" % [busiest, ", ".join(group)])
	var people: Array = world.residents.filter(func(r): return group.has(r.who))
	check(people.size() == group.size(), "the visitors are all on the station")
	var taken := {}
	for r in people:
		for e in r.schedule:
			if Visits.LAND <= int(e[0]) and int(e[0]) < Visits.BACK:
				var k := "%d %s:%d:%d" % [int(e[0]), e[1], int(e[2]), int(e[3])]
				check(not taken.has(k), "%s and %s share %s" % [r.who, taken.get(k, ""), k])
				taken[k] = r.who
	var reached := {}
	var at_everlight := {}
	var home := {}
	while world.minutes < 23 * 60:
		for r in people:
			r.tick(STEP, world.minutes)
			if Visits.LAND <= world.minutes and world.minutes < Visits.BACK and world.EVERLIGHT_OUTDOORS.has(r.area):
				at_everlight[r.who] = true
			if r._settled and r._entry >= 0:
				var e: Array = r.schedule[r._entry]
				if r.area == str(e[1]) and r.tile == Vector2i(int(e[2]), int(e[3])):
					reached["%s@%d" % [r.who, int(e[0])]] = true
		if world.minutes >= 22 * 60 and not home.has("done"):
			home["done"] = true
			for r in people:
				home[r.who] = not world.EVERLIGHT_OUTDOORS.has(r.area) and r.area != "west"
		world.minutes += STEP / world.SECONDS_PER_GAME_MINUTE
	for r in people:
		check(at_everlight.has(r.who), r.who + " spends the day at Everlight")
		for e in r.schedule:
			if Visits.LEAVE <= int(e[0]) and int(e[0]) <= Visits.HOME:
				check(reached.has("%s@%d" % [r.who, int(e[0])]), "%s settles at %s %s at %s" % [r.who, e[1], str(Vector2i(int(e[2]), int(e[3]))), clock(float(e[0]))])
		check(bool(home.get(r.who, false)), r.who + " has left Gate 2 for home by 22:00")
	if failures.is_empty():
		print("tidelight_visits_test: ok")
		quit(0)
	else:
		printerr("tidelight_visits_test: %d failures" % failures.size())
		quit(1)

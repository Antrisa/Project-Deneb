extends SceneTree

# Everlight's villagers on a weekday once the ward lamps are lit (10 Dec):
# - Tav'rin and Garo go to the evening watch in the Warden's Hollow by the ward lamp at the root gate, never through
#   the three deep sectors, and are there and home again in good time;
# - the villagers reach and settle at their stops by the village's new buildings and gardens.
const MapData = preload("res://scripts/map_data.gd")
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


func run() -> void:
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	for f in ["ward_lamps", "warden_found"]:
		world.story_flags[f] = true
	world.events_seen.append("tidelight_arrival")
	world.day = 8                       # a Monday
	world.minutes = 6 * 60
	world._snap_residents()
	world._go_to("agri", Vector2i(44, 19), false)
	var people: Array = world.residents.filter(func(r): return MapData.EVERLIGHT_PEOPLE.has(r.who) and not r.away)
	check(people.size() == 7, "all seven villagers at home (%d)" % people.size())
	# the new stops: who, the stop's time, the tile they should settle on
	var want := {}
	for who in MapData.EVERLIGHT_PEOPLE:
		var r = world._resident_named(who)
		if r != null:
			for e in r.schedule:
				want[who + "@" + clock(float(e[0]))] = [str(e[1]), Vector2i(int(e[2]), int(e[3])), false]
	var seen_areas := {}
	var reached := {}
	var home_by := {}
	while world.minutes < 23 * 60 + 30:
		for r in people:
			r.tick(STEP, world.minutes)
			seen_areas[r.who] = seen_areas.get(r.who, {})
			seen_areas[r.who][r.area] = true
			if r._settled and r._entry >= 0:
				var e: Array = r.schedule[r._entry]
				var k: String = r.who + "@" + clock(float(e[0]))
				if want.has(k) and r.area == str(e[1]) and r.tile == Vector2i(int(e[2]), int(e[3])) and not want[k][2]:
					want[k][2] = true
					reached[k] = world.minutes
		if world.minutes >= 22 * 60 + 30 and not home_by.has("done"):
			home_by["done"] = true
			for r in people:
				if r.who in ["Tav'rin", "Garo"] and r.area.begins_with("el_"):
					home_by[r.who] = r.area
		world.minutes += STEP / world.SECONDS_PER_GAME_MINUTE
	for who in ["Tav'rin", "Garo"]:
		var areas: Dictionary = seen_areas.get(who, {})
		check(areas.has("warden"), who + " reaches the Hollow")
		for deep in ["nightfall2", "nightfall3", "nightfall4"]:
			check(not areas.has(deep), who + " doesn't walk through " + deep)
	# every stop from breakfast to the evening (the last ones give way to bedtime)
	for k in want:
		var at := float(k.get_slice("@", 1).get_slice(":", 0)) * 60 + float(k.get_slice(":", 1))
		if at >= 6 * 60 and at < 20 * 60:
			check(reached.has(k) and reached[k] >= at, k + " settles at its stop")
	for k in ["Tav'rin@18:45", "Garo@18:45"]:
		check(reached.has(k) and reached[k] <= 20 * 60, k + " at the watch by 20:00 (%s)" % clock(reached.get(k, 0.0)))
		print(k + " at the Warden's crystal at " + clock(reached.get(k, 0.0)))
	for who in ["Tav'rin", "Garo"]:
		check(str(home_by.get(who, "")) != "", who + " home by 22:30")
	if failures.is_empty():
		print("PASS: the watch goes by the ward lamp, and every villager reaches every stop, the new ones included.")
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

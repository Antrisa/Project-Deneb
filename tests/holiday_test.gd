extends SceneTree
# Run two years in a disposable game. Use the actual dialogue choices, residents,
# props, collision and closing scenes, including both Winter 21 venues.
const Festivals = preload("res://scripts/festival_data.gd")
const Calendar = preload("res://scripts/station_calendar.gd")
const DATES = {
	"hotel_open_day": 24,
	"midsummer": 50,
	"forge_tourney": 57,
	"cook_off": 80,
	"founders_fair": 84,
	"aurora_watch": 111,
	"deep_soak": 111,
	"yule_tide": 116,
	"winter_lights": 121
}
var world
var failures: Array[String] = []
var checks := 0
var current := ""
var near := {}
var targets := {}
var scenes := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		var detail = current + " / " + label
		if not failures.has(detail):
			failures.append(detail)
			push_error(detail)


func start() -> void:
	world = load("res://main.tscn").instantiate()
	world.save_path = "user://test_holidays_%d.cfg" % Time.get_ticks_usec()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	world.player.set_process(false)
	for menu in [world.title, world.creator]:
		menu.open = false
		menu.visible = false
	world.welcomed = true
	world.creator.first_time = false
	world.events_seen.append_array(["welcome", "station_history", "tidelight_arrival"])
	world.artie_found_day = 1
	world.ana_found_day = 1
	world.hotel.stage = 1


func advance(answer := 0) -> void:
	var talk = world.dialogue
	if not talk.active:
		return
	if talk._choosing():
		check(answer < talk._options.size(), "missing choice " + str(answer))
		talk._option_at = mini(answer, talk._options.size() - 1)
	talk.advance()


func read(answer := 0) -> void:
	var started := Time.get_ticks_msec()
	var scene := false
	while world.dialogue.active or world.cutscene.running:
		if Time.get_ticks_msec() - started > 20000:
			check(false, "scene stuck " + world.cutscene.event_id)
			quit(1)
			return
		if world.cutscene.running:
			scene = true
		advance(answer)
		await process_frame
	if scene:
		scenes += 1


# Find a place from which a player using only the interact key can reach
# each station or guest, without stepping through any scenery.
func walk(entry: Vector2i, f: Dictionary) -> void:
	near.clear()
	targets.clear()
	for r in world.residents:
		check(r.area != f.area or not r.visible or f.spots.has(r.who), "unexpected visitor " + r.who)
		if not f.spots.has(r.who) or not world._arrived(r.who):
			continue
		check(r.visible and r.in_scene and r.area == f.area, "missing guest " + r.who)
		targets[r.who] = r.thing
	for row in world._fest_nodes:
		if not row[1].is_empty():
			targets[row[1].what] = row[1]
	check(targets.size() == f.spots.size() + f.use.size(), "guest and activity count")
	var seen = {entry: true}
	var queue = [entry]
	var index = 0
	while index < queue.size():
		var tile: Vector2i = queue[index]
		index += 1
		for off in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
			var at = tile + off
			if at.distance_to(entry) > 35 or seen.has(at):
				continue
			seen[at] = true
			if not world.player._blocked(world._feet(at)):
				queue.append(at)
	for key in targets:
		var t = targets[key]
		check(is_same(world._thing_at(t.pos), t), "obscured " + key)
		var valid = false
		for tile in queue:
			var pos: Vector2 = world._feet(tile)
			if pos.distance_to(t.pos) > 60.0:
				continue
			world.player.position = pos
			if not world._in_reach(t):
				continue
			valid = true
			if is_same(world._nearest_thing(), t):
				near[key] = tile
				break
		check(valid, "unreachable " + key)
		check(near.has(key), "interact key unreachable " + key)
	world.player.position = world._feet(entry)


func visit(key: String, answer := 0) -> void:
	check(targets.has(key), "no target " + key)
	if not targets.has(key):
		return
	if near.has(key):
		world.player.position = world._feet(near[key])
		world._interact(world._nearest_thing())
	else:
		world._interact(targets[key])
	await read(answer)


func activity(f: Dictionary) -> void:
	var play = world.holidays
	check(play.progress() != "", "no objective")
	match f.activity:
		"hotel_open_day":
			await visit("keys", 0)
			check(play.marks.is_empty(), "hotel wrong answer")
			await visit("keys", 1)
			await visit("linen")
			await visit("breakfast", 2)
		"midsummer":
			await visit("Quill")
			check(play.companion == "Quill", "no stargazing partner")
			await visit("wish", 2)
		"forge_tourney":
			for step in ["flame", "press", "water"]:
				await visit(step)
		"cook_off":
			var dish = "mess_hall_stew"
			world._give(dish, 2)
			world.selected = world.slots.find(dish)
			var n = world._own(dish)
			await visit("dish", 3)
			check(world._own(dish) == n and play.dish == "", "cancelled dish removed")
			await visit("dish")
			await visit("dish")
			check(world._own(dish) == n - 1 and play.dish == dish, "one portion")
			check(play.votes.size() == 3, "winning dish " + str(play.votes))
		"founders_fair":
			for stall in ["loom", "seed", "loom", "glass", "reed", "grain"]:
				await visit(stall)
			check(play.marks.size() == 5, "five different stamps")
		"gumbo":
			await visit("spice", 1)
		"yule_tide":
			for answer in [2, 0, 1]:
				await visit("parcels", answer)
		"winter_lights":
			for lamp in ["dawn", "tide", "tide", "dusk"]:
				await visit(lamp)
			check(play.marks == ["dawn", "tide", "dusk"], "lamp order")
	check(play.score() == (25 if f.activity == "midsummer" else 30), "score " + str(play.score()))


func attend(id: String, year: int) -> void:
	current = id + " year " + str(year + 1)
	print("TRY ", current)
	world.fest_state = ""
	world.day = DATES[id] + year * 121 - 1
	world.station_fixed.erase("ponds")
	if id == "deep_soak":
		world.station_fixed.append("ponds")
	var f = Festivals.FESTIVALS[id]
	check(world.festival_on(world.day + 1) == id, "wrong day")
	world._deliver_mail()
	check(world.mail_days.has(f.invite), "missing invitation")
	world.day += 1
	if id == "deep_soak":
		# Test the other branch on the very same date with a distinct attendance record.
		world.story_flags.erase("holiday_done_%d" % world.day)
	check(world.festival_today() == id, "wrong festival")
	check(Calendar.events_for(world.day, world.festival_today()).has(Festivals.label(id)), "calendar")
	world.minutes = f.opens - 91
	if f.opens >= 960:
		check(not world._festival_closed(f.area), "shut too early")
	world.minutes = f.opens - 1
	world._festival_tick()
	check(world._festival_closed(f.area), "open during setup")
	var cell = world.cutscene.scene_def(f.arrive).player
	var entry = Vector2i(cell[0], cell[1])
	world.minutes = f.opens
	check(not world._festival_closed(f.area), "locked on opening")
	# An evening arrival at the normal supper hour used to put a diner
	# on top of Garrick, making him impossible to click.
	if id == "yule_tide" and year == 0:
		world.minutes = 1080
	var walked_in: float = world.minutes
	world._go_to(f.area, entry, false)
	world._snap_residents()
	check(world._festival_due(), "entry denied")
	world._festival_start()
	await read()
	check(world.events_seen.has(f.arrive), "arrival unseen")
	check(world.fest_state == "on" and world.minutes == walked_in, "clock or early close")
	check(
		world.journal().any(func(row): return row[0] == f.name and row[1].has(world.holidays.progress())),
		"journal"
	)
	walk(entry, f)
	if year == 0:
		await activity(f)
	else:
		check(world.holidays.score() == 0, "last year's entry")
	var amount = world.holidays.score()
	await visit(f.host, 1)
	check(world.fest_state == "on", "ended on 'not yet'")
	var before = world.persons[f.host].friendship
	await visit(f.host)
	check(world.events_seen.has(f.main), "closing unseen")
	check(world.fest_state == "over", "not over")
	check(world.minutes == f.ends, "clock after closing")
	check(world.mail_due.has(f.mail) or world.mail_days.has(f.mail), "missing thank you")
	check(world._flag("fest_" + id), "missed annual flag")
	check(world._flag("holiday_" + f.activity), "no personal flag")
	world.datapad._cal_to(world.day)
	var card = world.datapad.pad.calendar.days[f.date]
	check(card.festival and card.gold and card.lines.has("You earned the gold pennant."), "calendar award")
	check(
		world.persons[f.host].friendship == before + amount,
		"friendship " + str(world.persons[f.host].friendship - before)
	)
	if year == 0 and id == "midsummer":
		check(world._flag("holiday_star_Quill") and world._flag("holiday_wish_2"), "memory")
	check(world.holidays.kind == "" and world._fest_nodes.is_empty(), "scenery after party")
	for r in world.residents:
		check(not r.in_scene, "stuck in scene " + r.who)
	world.fest_state = ""
	check(world._fest().is_empty(), "can receive twice on reload")
	print("ATTENDED ", current, " score ", amount)


func edges() -> void:
	current = "Late gate and departure"
	world.artie_found_day = -1
	world.ana_found_day = -1
	world.fest_state = ""
	world.day = 57 + 2 * 121
	world.minutes = Festivals.FESTIVALS.forge_tourney.opens - 1
	world._go_to("eng", Vector2i(116, 38), false)
	world._snap_residents()
	var gate := {}
	for t in world.things:
		if t.kind == "portal" and t.area == "eng" and t.entry[3] == "bay":
			gate = t
			break
	check(not gate.is_empty(), "missing bay door")
	if gate.is_empty():
		return
	world._interact(gate)
	check(not world.travelling and world.current_area == "eng", "setup door")
	world.minutes += 1
	world._interact(gate)
	var start_ms = Time.get_ticks_msec()
	while world.travelling and Time.get_ticks_msec() - start_ms < 8000:
		await process_frame
	check(world._festival_due() and world.current_area == "bay", "through bay doors")
	if not world._festival_due():
		return
	world._process(0.016)
	await read()
	check(world.fest_state == "on", "automatic start")
	check(not world._resident_named("Ana").visible, "newcomer before rescue")
	var fixed_time = world.minutes
	world._process(0.5)
	check(world.minutes == fixed_time, "frozen clock")
	world._launch_console()
	check(not world.dialogue.active and world.fest_state == "on", "private flight during tournament")
	world.holidays.use("press")
	await read()
	check(world.holidays.mistakes == 1, "pattern retry")
	for what in ["flame", "press", "flame", "press", "water"]:
		world.holidays.use(what)
	check(world.holidays.score() == 20, "third pattern after a retry")
	var before = world.persons["Ix'ali"].friendship
	world._festival_leave_ask(Callable(world, "_snap_residents"))
	await read(1)
	check(world.fest_state == "on" and world.holidays.score() == 20, "stay with progress")
	world._festival_leave_ask(Callable(world, "_snap_residents"))
	await read()
	check(world.fest_state == "over" and world._fest_nodes.is_empty(), "early exit cleanup")
	check(world.persons["Ix'ali"].friendship == before, "no score for walking out")
	world.fest_state = ""
	world.day = 84 + 2 * 121
	world.minutes = 570
	world._go_to("west", Vector2i(60, 39), false)
	world._snap_residents()
	world._festival_start()
	await read()
	world._shuttle_to("tidelight")
	check(world.dialogue.active and world.current_area == "west", "shuttle confirmation")
	await read(1)
	check(world.fest_state == "on", "stay in terminal")
	world._shuttle_to("tidelight")
	await read()
	check(world.current_area == "tidelight" and world.fest_state == "over", "shuttle departs after closing")
	world.fest_state = ""
	world.day = 111 + 2 * 121
	world.station_fixed.erase("ponds")
	world.station_due.append("ponds")
	check(world.festival_today() == "aurora_watch", "unfinished springs tonight")
	world.day -= 1
	check(world.festival_on(world.day + 1) == "deep_soak", "springs will be ready for tomorrow's guests")
	world.station_due.erase("ponds")


func run() -> void:
	Engine.time_scale = 6
	await start()
	world.hotel.stage = 0
	check(world.festival_on(24) == "", "unbuilt hotel opens")
	world.hotel.stage = 1
	check(world.festival_on(20) == "landing_day", "Landing Day changed")
	check(world.festival_on(42) == "fishing_derby", "Fishing Derby changed")
	world.day = 50
	world.minutes = Festivals.FESTIVALS.midsummer.last_entry
	world._festival_tick()
	check(world.fest_state == "missed", "last entry inclusivity")
	for year in 2:
		for id in DATES:
			await attend(id, year)
	check(scenes == 36, "arrival or closing skipped")
	await edges()
	if FileAccess.file_exists(world.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))
	print("HOLIDAYS ", checks, " checks, ", scenes, " scenes, ", failures.size(), " failures")
	world.queue_free()
	# Give the mixer a real update after freeing active audio players.
	await create_timer(0.45, true, false, true).timeout
	quit(0 if failures.is_empty() else 1)

extends SceneTree
## Every overnight event (scripts/night_events.gd): what it leaves, that it survives a save, and how often they come.

class Quiet extends "res://scripts/main.gd":
	func _start_fullscreen() -> void:
		pass


var file := "user://nights_%d.cfg" % Time.get_ticks_usec()
var game: Quiet
var ne
var bad := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		push_error(what)
		bad += 1


func _initialize() -> void:
	run.call_deferred()


func start() -> void:
	game = Quiet.new()
	game.save_path = file
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.welcomed = true
	game.creator.first_time = false
	game.creator.open = false
	if game.title != null:
		game.title.open = false
	ne = game.night_events
	ne.enabled = false


func reload() -> void:
	game.queue_free()
	await process_frame
	await start()


func night(id: String) -> void:
	ne.force = id
	game._end_day()
	check(ne.last_night() == id and ne.nights_since(id) == 0, "%s happened" % id)
	check(game.night_scene != null and game.night_scene.open, "%s has its night scene" % id)
	check(ne.news() != "" and not ne.news().contains("{"), "%s has its news" % id)
	game.night_scene.close()
	game.datapad._on_recap_closed()
	check(game.hud_toast.text == ne.news(), "%s: S.A.R.A. says so" % id)


func plant(area: String, corner: Vector2i, crop: String, age: int, wide := 4, high := 3) -> void:
	for y in high:
		for x in wide:
			game.plots_in(area)[corner + Vector2i(x, y)] = {"crop": crop, "age": age, "watered": -1}


func lying(area: String) -> Dictionary:
	var out := {}
	for row in game.spills.goods.values():
		if row.area == area:
			out[row.id] = int(out.get(row.id, 0)) + int(row.n)
	return out


func meteors() -> Array:
	return game.things.filter(func(t): return t.name == "Meteorite" and t.area != "")


func run() -> void:
	await start()
	game._save_game()
	await reload()
	check(ne.last_night() == "" and ne.nights_since("meteors") == -1 and ne.where() == "" and ne.news() == "", "an old save has no events")
	for id in ["meteors", "night_bloom", "power_surge", "tremor", "field_pests", "wild_aurora", "windfall"]:
		check(not ne._possible(id), id + " waits until it means something")
	for id in ne.EVENTS:
		check(game.sounds.has(str(ne.EVENTS[id]["sound"])), id + " sound")

	game.day = 9
	game.job_quest = 2
	game.events_seen.append_array(["prologue", "station_history", "tidelight_arrival", "custodians_wake"])
	game._give("laser", 1)

	# meteorites
	plant("agri", Vector2i(40, 14), "crater_potato", 1)
	await night("meteors")
	var fell := meteors()
	check(fell.size() >= 3 and fell.size() <= 5, "three to five meteorites")
	check(ne.where() == "agri", "in the dome before Wellspring opens")
	for t in fell:
		var tile: Vector2i = game.ore_nodes[t.node].tile
		check(not game.farm.has(tile) and game.blocked.agri.has(tile), "on bare soil, in the way")
	game._go_to("agri", game.ore_nodes[fell[0].node].tile + Vector2i(0, 1), false)
	check(game.ore_nodes[fell[0].node].sprite.visible, "seen in the field")
	game.selected = game.slots.find("laser")
	var ore: String = game.ore_nodes[fell[0].node].give
	var had: int = game._count(ore)
	var spot: Vector2i = game.ore_nodes[fell[0].node].tile
	check(game._can_cut(fell[0]), "a basic laser cuts it")
	game._mine(fell[0])
	check(game._count(ore) >= had + 2 and int(ne._rows()[0][4]) == 2, "one cut taken")
	game._save_game()
	await reload()
	fell = meteors()
	check(fell.size() == ne._rows().size() and int(game.ore_nodes[ne.slots[0]].hits) == 2, "a part-cut meteorite is saved")
	game.ore_nodes[ne.slots[0]].sprite.visible = true
	game._go_to("agri", spot + Vector2i(0, 1), false)
	var geodes: int = game._count("cavern_geode")
	for i in 2:
		game._mine(game.ore_nodes[ne.slots[0]].thing)
	check(game._count("cavern_geode") == geodes + 1, "a geode at its heart")
	check(not game.blocked.agri.has(spot) and game.farmable(spot), "and its soil is free again")
	game._end_day()
	check(ne.last_night() == "" and ne.nights_since("meteors") == 1, "an ordinary night after")
	check(meteors().size() == fell.size() - 1, "the others are still there")
	for t in meteors():
		game._go_to("agri", game.ore_nodes[t.node].tile + Vector2i(0, 1), false)
		while int(game.ore_nodes[t.node].hits) > 0:
			game._mine(t)
	check(game._count("meteorite_chunk") == 1, "the last one holds a chunk to keep")
	check(ne._live_meteors() == 0, "all cut")
	ne._meteors()
	game.day += ne.METEOR_DAYS
	ne._age_meteors()
	check(meteors().is_empty(), "left alone, they crumble")

	# a patch of crops ripens; pests eat a few
	game.farm.clear()
	plant("agri", Vector2i(41, 15), "crater_potato", 2)
	game.farm[Vector2i(43, 19)] = {"crop": "moon_peach_tree", "age": 1, "watered": -1}
	plant("agri", Vector2i(41, 19), "crater_potato", 2, 2, 1)
	for x in 2:
		game.farm[Vector2i(41 + x, 19)]["dead"] = true
	await night("night_bloom")
	var ripe: int = game.farm.values().filter(func(p): return p.crop != "" and not ne._growing(p)).size()
	check(ripe == 12 and int(game.farm[Vector2i(43, 19)].age) == 1, "the patch is ripe, the tree isn't, and withered crops stay withered (%d)" % ripe)
	check(int(game.farm[Vector2i(41, 19)].age) == 2, "nothing brings those back")
	game.farm.clear()
	plant("agri", Vector2i(41, 15), "crater_potato", 3)
	game.farm[Vector2i(45, 20)] = {"crop": "crater_potato", "age": 3, "watered": -1, "bed": true}
	await night("field_pests")
	var chewed: int = game.farm.values().filter(func(p): return int(p.age) == 0).size()
	check(chewed in [2, 3] and int(game.farm[Vector2i(45, 20)].age) > 0, "two or three chewed, not the bed")
	check(int(lying("agri").get("chitin", 0)) >= 2, "shells left behind")

	await night("lost_cargo")
	check(lying("west").size() == 4, "cargo in the terminal")
	var goods: int = game.spills.goods.size()
	game._save_game()
	await reload()
	check(game.spills.goods.size() == goods and ne.last_night() == "lost_cargo", "cargo and the event are saved")

	game.machines["test"] = {"makes": "gold_bar", "n": 1, "ready": float(game.day + 5) * 1440.0, "area": "eng", "pos": Vector2.ZERO, "kind": "furnace"}
	await night("power_surge")
	check(float(game.machines["test"].ready) <= game.clock_now(), "machines are done")

	await night("tremor")
	var vein := -1
	for i in game.cav_static_nodes:
		if game.ore_nodes[i].item == "iron_ore":
			vein = i
			break
	check(int(game.ore_nodes[vein].hits) == game.NODE_HITS * 2, "veins hold twice as much")
	check(game.static_node_hits().keys().all(func(i): return ne.slots.has(i)), "and count as untouched")
	game._save_game()
	await reload()
	check(int(game.ore_nodes[vein].hits) == game.NODE_HITS * 2, "after loading, too")
	game._end_day()
	check(int(game.ore_nodes[vein].hits) == game.NODE_HITS, "for one day")

	await night("night_visitor")
	check(lying("agri").has("crystal_spire"), "a gift at the door")
	await night("night_visitor")
	check(not lying("agri").has("crystal_spire") and lying("agri").size() == 1, "something else the next time")

	await night("wild_aurora")
	check(ne.sky_today() == "aurora", "the lounge still shows it")
	var bush: Dictionary = game.things.filter(func(t): return t.kind == "forage")[0]
	game.skill_xp["foraging"] = 0
	had = game._count(bush.name)
	game.current_area = bush.area
	game._forage(bush)
	check(game._count(bush.name) - had >= 2, "forage doubled")
	game.current_area = "aptPlayer"

	await night("windfall")
	check(int(lying("timber").get("hardwood", 0)) >= 7, "timber on the ground")
	game._end_day()
	check(lying("timber").is_empty(), "until morning")

	# how often, over ten years of nights with everything possible
	ne.enabled = true
	var count := 0
	var kinds := {}
	var last := -99
	var closest := 99
	var start_day: int = game.day
	for i in 1210:
		game.day += 1
		game.season_news = ""
		plant("springfarm", Vector2i(10, 18), "nebula_grape", 2)
		game.machines["test"].ready = game.clock_now() + 5000.0
		ne.record["meteors"] = []
		var id: String = ne._roll()
		if id != "":
			count += 1
			kinds[id] = int(kinds.get(id, 0)) + 1
			closest = mini(closest, game.day - last)
			last = game.day
			ne.record["id"] = id
			ne.record["day"] = game.day
			ne.record["log"][id] = game.day
			check(game.festival_today() == "", "never on a holiday")
	print("Events in %d days: %d  %s" % [game.day - start_day, count, kinds])
	check(count > 120 and count < 300 and kinds.size() == ne.EVENTS.size() and closest >= ne.QUIET_NIGHTS, "about one a week, every kind")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("%d checks, %d failures" % [checks, bad])
	quit(bad)

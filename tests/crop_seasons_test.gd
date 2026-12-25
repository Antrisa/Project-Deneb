extends SceneTree
# Crop seasons: what can be sown when, what the turn of the season takes, winter under the dome, and the places the
# seasons don't reach (hydroponic beds, Wellspring Farm). Also a save from before they existed.

class Farmer extends "res://scripts/main.gd":
	var target := Vector2i.ZERO

	func farm_target() -> Vector2i:
		return target

	func _start_fullscreen() -> void:
		pass


const I := preload("res://scripts/item_data.gd")
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const FIRST := {"Spring": 1, "Summer": 29, "Autumn": 60, "Winter": 91}
const AT := Vector2i(46, 19)
var file := "user://crop_seasons_%d.cfg" % Time.get_ticks_usec()
var game: Farmer
var failures := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		push_error(what)
		failures += 1


func _initialize() -> void:
	run.call_deferred()


func start() -> void:
	game = Farmer.new()
	game.night_events.enabled = false     # no surprises in a count of days
	game.save_path = file
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.welcomed = true
	game.creator.first_time = false
	game.creator.open = false
	game.title.open = false
	game.me.sleeping = false


func on(when: int) -> void:
	game.day = when
	game.farm_season = game.season_name()


func plot(crop: String, age: int, more := {}) -> Dictionary:
	var t := {"crop": crop, "age": age, "watered": game.day}
	t.merge(more)
	return t


func sow(seeds: String, more := {}) -> bool:
	var plots: Dictionary = game.plots_in(game.current_area)
	plots[game.target] = {"crop": "", "age": 0, "watered": -1}
	plots[game.target].merge(more)
	game._give(seeds, 1)
	var had: int = game._own(seeds)
	game._farm_use("plant", seeds)
	var sown: bool = plots[game.target].crop != ""
	check(game._own(seeds) == had - (1 if sown else 0), "Seeds only spent when sown: " + seeds)
	return sown


func seeds() -> void:
	game._go_to("agri", AT + Vector2i.DOWN, false)
	game.target = AT
	var seen := {}
	for id in I.ITEMS:
		var crop: String = str(I.ITEMS[id].get("crop", ""))
		if crop == "":
			continue
		var c: Dictionary = game.CROPS[crop]
		seen[crop] = true
		check(not c.seasons.is_empty() and c.seasons.all(func(s): return s in SEASONS), "Seasons for " + crop)
		if crop != "duskwood_tree":
			check(str(I.ITEMS[id].desc).ends_with(" in %s." % game.crop_seasons_text(crop)), "Description of " + id)
		for s in SEASONS:
			on(FIRST[s])
			check(sow(id) == (c.seasons.has(s) or c.get("tree", false)), "%s in %s soil" % [id, s])
			check(sow(id, {"bed": true}), "%s in a bed in %s" % [id, s])
	check(seen.size() == game.CROPS.size(), "Every crop has seeds")
	on(FIRST.Winter)
	game._go_to("springfarm", Vector2i(62, 33), false)
	game.target = Vector2i(62, 32)
	check(sow("star_tomato_seeds"), "Wellspring sows summer crops in winter")
	on(1)
	var rows: Array = game.shops._buy_rows("Bram").map(func(r): return r[0])
	check(rows.slice(0, 3) == ["crater_potato_seeds", "moon_wheat_seeds", "dust_carrot_seeds"], "Spring seeds first at Bram's")
	check(rows.has("star_tomato_seeds"), "The rest still sold, for beds")


func turn() -> void:
	on(28)
	game._go_to("agri", AT + Vector2i.DOWN, false)
	var a := AT
	game.farm = {
		a: plot("crater_potato", 1), a + Vector2i(1, 0): plot("moon_wheat", 5), a + Vector2i(2, 0): plot("crater_potato", 1, {"bed": true}),
		a + Vector2i(3, 0): plot("moon_peach_tree", 21), a + Vector2i(4, 0): plot("", 0),
		a + Vector2i(5, 0): plot("star_apple_tree", 16), a + Vector2i(6, 0): plot("star_apple_tree", 17),
	}
	game.spring_plots = {Vector2i(62, 32): plot("crater_potato", 1)}
	game._next_day()
	var f: Dictionary = game.farm
	check(game.day == 29 and f[a].get("dead", false) and f[a + Vector2i(1, 0)].get("dead", false), "Spring crops wither")
	check(game.season_news.contains("Summer has begun") and game.season_news.contains("2 crops withered"), "Told: " + game.season_news)
	check(not f[a + Vector2i(2, 0)].has("dead") and f[a + Vector2i(2, 0)].age == 2, "The bed's potato grows on")
	check(not game.spring_plots[Vector2i(62, 32)].has("dead") and game.spring_plots[Vector2i(62, 32)].age == 2, "Wellspring too")
	check(not f[a + Vector2i(3, 0)].has("dead"), "Trees live on")
	check(f[a + Vector2i(5, 0)].age == 17 and f[a + Vector2i(6, 0)].age == 17, "An apple tree grows in spring but waits for summer to fruit")
	game._go_to("agri", AT + Vector2i.DOWN, false)
	game.sync_fields("agri")
	check(game.farm_views["agri"].crop_sprites[a].material != null and game.farm_views["agri"].crop_sprites[a + Vector2i(2, 0)].material == null, "Withered crops look it")
	game.target = a
	var had: int = game._own("crater_potato")
	check(game._try_harvest() and f[a].crop == "" and not f[a].has("dead") and game._own("crater_potato") == had, "Cleared by hand, nothing gained")
	game.target = a + Vector2i(1, 0)
	game.swing_cd = 0.0
	game._farm_use("hoe", "hoe")
	check(f[a + Vector2i(1, 0)].crop == "" and not f[a + Vector2i(1, 0)].has("dead"), "Cleared with the hoe")
	game.target = a + Vector2i(3, 0)
	check(game._try_harvest() and f[a + Vector2i(3, 0)].age == 17, "Last spring peach still on the branch")
	f[a + Vector2i(3, 0)].watered = game.day
	f[a + Vector2i(6, 0)].watered = game.day
	game._next_day()
	check(f[a + Vector2i(3, 0)].age == 17 and f[a + Vector2i(6, 0)].age == 18, "Summer is for apples, not peaches")


func warnings() -> void:
	game.farm = {AT: plot("star_tomato", 1), AT + Vector2i.RIGHT: plot("star_tomato", 1, {"bed": true})}
	for e in [[56, ""], [57, "3 days of summer left. 1 crop in"], [58, ""], [59, "Last day of summer. 1 crop in"]]:
		on(e[0] - 1)
		game._next_day()
		check(game.season_news.begins_with(e[1]) and (e[1] != "" or game.season_news == ""), "Day %d: %s" % [e[0], game.season_news])


func winter() -> void:
	on(90)
	game.farm = {AT: plot("ember_aster", 2), AT + Vector2i(1, 0): plot("sun_fig_tree", 18), AT + Vector2i(2, 0): plot("ion_pepper", 1, {"bed": true}),
		AT + Vector2i(3, 0): plot("duskwood_tree", 12), AT + Vector2i(4, 0): plot("moon_peach_tree", 3)}
	game._next_day()
	check(game.season_news.begins_with("Winter has come"), "Winter's news")
	for t in game.farm.values():
		t.watered = game.day
	var before: Dictionary = game.farm.duplicate(true)
	game._next_day()
	for tile in before:
		check(game.farm[tile].age == before[tile].age + (1 if before[tile].get("bed", false) else 0), "Only the bed grows in winter: " + str(before[tile]))
	game._go_to("agri", AT + Vector2i.DOWN, false)
	game.sync_fields("agri")
	var sprites: Dictionary = game.farm_views["agri"].crop_sprites
	check(sprites[AT + Vector2i(1, 0)].region_rect.position.x == 4 * 48, "Grown orchard tree is bare")
	check(sprites[AT + Vector2i(3, 0)].region_rect.position.x < 4 * 48, "Duskwood isn't drawn full of resin")
	check(sprites[AT + Vector2i(4, 0)].region_rect.position.x == 0, "Sapling is still a sapling")
	on(121)
	game._next_day()
	check(game.day == 122 and game.season_name() == "Spring", "Year two")
	check(game.farm[AT + Vector2i(1, 0)].crop == "sun_fig_tree", "The orchard comes through")


func old_save() -> void:
	on(40)
	game.farm = {AT: plot("moon_wheat", 0), AT + Vector2i.RIGHT: plot("star_tomato", 0)}
	game._save_game()
	var cfg := ConfigFile.new()
	cfg.load(file)
	cfg.erase_section_key("farm", "season")
	cfg.save(file)
	game.queue_free()
	await process_frame
	await start()
	check(game.farm[AT].get("old", false), "What was planted before the rule is let off")
	game.farm[AT].watered = game.day
	game._next_day()
	check(game.farm[AT].age == 1, "It keeps growing this season")
	game._save_game()
	game.queue_free()
	await process_frame
	await start()
	check(game.farm_season == "Summer" and game.farm[AT].get("old", false), "Still let off after another load")
	game.day = 59
	game._next_day()
	check(not game.farm[AT].get("dead", false) and not game.farm[AT].has("old"), "Wheat is in season again in autumn")
	check(game.farm[AT + Vector2i.RIGHT].get("dead", false), "The tomatoes go with the summer")


func run() -> void:
	await start()
	seeds()
	turn()
	warnings()
	winter()
	await old_save()
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Crop seasons, %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

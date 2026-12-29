extends SceneTree
## Gate, planting, water, fishing, storage and sleeping exercised against
## the playable maps. Also load a save made before the second farm.

class Farmer extends "res://scripts/main.gd":
	var target := Vector2i.ZERO

	func farm_target() -> Vector2i:
		return target

	func _start_fullscreen() -> void:
		pass


const FIELD := "springfarm"
const HOUSE := "el_farmhouse"
const SHED := "el_farmshed"
const KEY := Vector2i(62, 32)
const REST := "slept_at_wellspring"
const OPEN := "spring_farm_open"
var file := "user://farm_gate_%d.cfg" % Time.get_ticks_usec()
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


func find(kind: String) -> Dictionary:
	for t in game.things:
		if t.area == game.current_area and t.kind == kind:
			check(game._usable(t), kind + " available")
			check(game._in_reach(t), kind + " in reach from " + str(game._player_tile()))
			return t
	check(false, kind + " missing")
	return {}


func use(kind: String) -> void:
	var t := find(kind)
	if not t.is_empty():
		game._interact(t)


func enter(area: String, at: Vector2i) -> void:
	game._go_to(area, at, false)
	check(not game.solid_at(game._feet(at)), "Blocked arrival at " + area + str(at))


func sow(where: Vector2i, crop: String, water: bool) -> void:
	game.target = where
	game.swing_cd = 0.0
	check(game.farmable(where), "Tillable at " + str(where))
	game._farm_use("hoe", "hoe")
	game._give(crop + "_seeds", 1)
	game._farm_use("plant", crop + "_seeds")
	if water:
		game.swing_cd = 0.0
		game._farm_use("water", "watering_can")
	var plot: Dictionary = game.plots_in(game.current_area).get(where, {})
	check(plot.get("crop") == crop and (plot.get("watered") == game.day) == water, "Sown " + crop)


func old_save() -> void:
	await start()
	enter("agri", KEY + Vector2i.DOWN)
	game._give("watering_can", 1)
	game.can_water = 10
	sow(KEY, "moon_wheat", true)
	game._save_game()
	var cfg := ConfigFile.new()
	check(cfg.load(file) == OK, "Saved station farm")
	cfg.erase_section_key("farm", "spring_tiles")
	cfg.erase_section_key("farm", "outside")
	check(cfg.save(file) == OK, "Legacy save")
	game.queue_free()
	await process_frame
	await start()
	check(game.farm.get(KEY, {}).get("crop") == "moon_wheat" and game.spring_plots.is_empty(), "Keep old farm")
	check(not game._flag(OPEN) and game.wellspring.latch.visible, "Gate starts closed")


func gate() -> void:
	enter("tidelight", Vector2i(9, 5))
	var t := find("spring_gate")
	if t.is_empty():
		return
	for x in [8, 9]:
		check(game.solid_at(game._feet(Vector2i(x, 4))), "Broken gate blocks both sides")
	game._give("hardwood", 2 - game._own("hardwood"))
	game._give("resin", 1 - game._own("resin"))
	game._interact(t)
	check(game.dialogue.active and not game.dialogue._on_yes.is_valid(), "Missing one wood")
	game.dialogue._close()
	game._give("hardwood", 4)
	game._give("resin", 1)
	game._interact(t)
	check(game.dialogue._options.has("Repair"), "Repair prompt")
	game.dialogue.cancel()
	check(not game._flag(OPEN) and game._own("hardwood") == 6, "Cancel repair")
	game._interact(t)
	game.dialogue._pick(0)
	game.wellspring.repair(game)
	check(game._flag(OPEN) and not game.wellspring.latch.visible and not game._usable(t), "Open gate")
	check(game._own("hardwood") == 3 and game._own("resin") == 1, "Repair once")
	for x in [8, 9]:
		check(not game.solid_at(game._feet(Vector2i(x, 4))), "Cross repaired gate")
	check(not game.is_own_flag(OPEN) and game.is_own_flag(REST), "Share repair, keep personal bed")
	# A second confirmation from another player would be refused.
	game.wellspring.awaiting_repair = true
	game._give("hardwood", -3)
	game._give("resin", -1)
	game.wellspring.answer(game, false)
	game.wellspring.answer(game, false)
	check(game._own("hardwood") == 3 and game._own("resin") == 1, "One refund")


func creek() -> void:
	for y in [19, 20]:
		enter(FIELD, Vector2i(47, y))
		game.player.face(game._feet(Vector2i(50, y)))
		game.fishing.cast()
		check(game.fishing.active() and game.fishing.water == "stream", "Fish off dock lane %s" % y)
		check(game.fishing._pick_fish() != "", "Stream has fish")
		game.fishing.stop()
	game.target = Vector2i(48, 20)
	game.can_water = 0
	game.swing_cd = 0
	game._farm_use("water", "watering_can")
	check(game.garden_busy, "Stream refill started")
	await create_timer(1.1).timeout
	check(not game.garden_busy and game.can_water == game._can_capacity(), "Stream refills can")
	enter(FIELD, Vector2i(33, 24))
	game.can_water = 0
	use("garden")
	await create_timer(1.1).timeout
	check(not game.garden_busy and game.can_water == game._can_capacity(), "Pump refills can")


func tile_joins() -> void:
	var view = game.farm_views[FIELD]
	var field := game.spring_plots
	var tile := Vector2i(22, 40)
	field[tile] = {"crop": "star_tomato", "age": 30, "watered": game.day}
	field[tile + Vector2i.UP] = {"crop": "", "age": 0, "watered": game.day}
	field[tile + Vector2i.RIGHT] = {"crop": "", "age": 0, "watered": -1}
	field[tile + Vector2i.DOWN] = {"crop": "", "age": 0, "watered": game.day, "bed": true}
	check(view._joins(tile, false) == 3 and view._joins(tile, true) == 1, "Separate wet edge, dry neighbour and bed")
	game.sync_fields(FIELD)
	game.player.position = game._feet(tile)
	view._reveal_player()
	var plant: Sprite2D = view.crop_sprites[tile]
	check(plant.self_modulate.a < 0.5, "Farmer visible behind crop")
	game.player.position = game._feet(tile + 3 * Vector2i.LEFT)
	view._reveal_player()
	check(plant.self_modulate.a == 1.0, "Uncovered crop returns to full colour")
	field.clear()
	game.sync_fields(FIELD)


func fields() -> void:
	var n := 0
	for y in 70:
		for x in 92:
			if game.farmable(Vector2i(x, y)):
				n += 1
	check(n == 693, "693 growing tiles, got %d" % n)
	check(game.farm_views[FIELD].art_wet != game.farm_views["agri"].art_wet, "Distinct field art")
	for p in [Vector2i(52, 28), Vector2i(40, 50), Vector2i(9, 2), Vector2i(26, 22), Vector2i(48, 20)]:
		check(not game.farmable(p), "No planting on roads, water or woods")
		check(game.place_blocked("storage_chest", p) != "", "No building on roads, water or woods")
	for t in [Vector2i(15, 32), Vector2i(32, 46), Vector2i(76, 43), Vector2i(9, 17), Vector2i(77, 56)]:
		enter(FIELD, t + (Vector2i.UP if t.y in [46, 56, 43] else Vector2i.DOWN))
		sow(t, "crater_potato", false)
	enter(FIELD, KEY + Vector2i.DOWN)
	sow(KEY, "star_tomato", true)
	check(game.farm[KEY].crop == "moon_wheat", "Same coordinates, separate beds")
	game._give("sprinkler", 1)
	game.target = KEY + Vector2i.RIGHT
	game._farm_use("place", "sprinkler")
	check(game.spring_plots.get(game.target, {}).get("sprinkler", false), "Place sprinkler")
	check(game.place_blocked("storage_chest", KEY) != "", "Protect plants")
	check(game.place_blocked("storage_chest", Vector2i(65, 35)) == "", "Can use empty plot")
	enter(FIELD, Vector2i(21, 25))
	use("ship")
	check(game.datapad.pad.page == "Shipping", "Shipping crate")
	game.datapad.pad.show_page("HUD")
	game._give("crater_potato", 3)
	game._ship("crater_potato", 3)


func shed() -> void:
	enter(SHED, Vector2i(3, 6))
	use("farm_chest")
	check(game.datapad.pad.page == "Storage" and game.open_chest == game.Wellspring.CHEST, "Shed chest")
	game.datapad._on_storage_moved("hardwood", true, 1)
	check(game._own("hardwood") == 2, "Stored one wood")
	game._give("moon_wheat", 2)
	game._give("moon_wheat_gold", 3)
	game.datapad._on_storage_moved("moon_wheat", true, -1)
	check(game._own("moon_wheat_gold") == 3 and game.chest_items(game.open_chest).get("moon_wheat") == 2, "Only the selected grade")
	game.datapad._on_storage_moved("moon_wheat", false, 1)
	check(game._own("moon_wheat") == 1 and game.chest_items(game.open_chest).get("moon_wheat") == 1, "Take one back")
	game.datapad.pad.show_page("HUD")
	enter(SHED, Vector2i(7, 5))
	use("craft")
	check(game.datapad.pad.page == "Crafting", "Workbench")
	game.datapad.pad.show_page("HUD")
	check(game.place_blocked("storage_chest", Vector2i(8, 8)) != "", "Clear front aisle")
	check(game.place_blocked("storage_chest", Vector2i(4, 6)) != "", "Clear side aisle")
	var site := Vector2i(11, 8)
	check(game.place_blocked("storage_chest", site) == "", "Room for another chest")
	game.place_piece("storage_chest", site)
	check(game.solid_at(game._feet(site)), "Chest occupies its tile")


func house() -> void:
	enter(HOUSE, Vector2i(17, 4))
	use("farm_stove")
	check(game.shops.shop == "Cook", "Farmhouse stove")
	game.shops.shop = ""
	game.datapad.pad.show_page("HUD")
	enter(HOUSE, Vector2i(15, 4))
	use("wardrobe")
	check(game.creator.open and not game.creator.first_time, "Dressing mirror")
	game.creator.open = false
	for x in [14, 15]:
		check(game._is_own_bed(Vector2i(x, 7)), "Farm bed accessible")
	enter(HOUSE, Vector2i(14, 8))
	var before := game.day
	use("bed")
	check(game.dialogue._options.has("Sleep"), "Sleep confirmation")
	game.dialogue.cancel()
	check(game.day == before and not game._flag(REST), "Declined sleep")
	use("bed")
	game.dialogue._pick(0)
	check(game.day == before + 1 and game.current_area == HOUSE and game._flag(REST), "Woke at farm")
	check(game.bed_prompted and game._is_own_bed(game._player_tile()), "In bed without repeated prompt")
	check(game.crops_shipped() == 3, "Nightly shipments from farm")
	check(game.spring_plots.get(KEY, {}).get("age") == 1, "Crop watered here grew")
	check(game.farm.get(KEY, {}).get("age") == 1, "Distant crop grew")
	check(game.spring_plots.get(Vector2i(9, 17), {}).get("age") == 0, "Dry crop waited")
	check(game.spring_plots.get(KEY, {}).get("watered") == game.day and game.farm[KEY].watered != game.day, "Local sprinkler")
	game._save_game()
	game.queue_free()
	await process_frame
	await start()
	check(game.current_area == HOUSE and game._flag(REST), "Reload in farm bed")
	check(not game.wellspring.latch.visible and game._flag(OPEN), "Reload repaired gate")
	check(game.chest_items(game.Wellspring.CHEST).get("hardwood") == 1, "Stored item survives load")
	check(game.spring_plots.get(KEY, {}).get("crop") == "star_tomato" and game.farm[KEY].crop == "moon_wheat", "Both fields restored")
	enter(SHED, Vector2i(8, 8))
	check(game.solid_at(game._feet(Vector2i(11, 8))), "Shed placement restored")
	enter("tidelight", Vector2i(9, 5))
	check(not game.solid_at(game._feet(Vector2i(9, 4))), "Restored open path")
	game._go_home()
	var home := game.current_area
	check(home != HOUSE, "Returning home still uses the station")
	game._try_sleep()
	check(game.current_area == home and not game._flag(REST), "Wake in station bed again")
	check(game.spring_plots.get(KEY, {}).get("age") == 2, "Remote sprinkler grows crop")
	check(game.farm[KEY].age == 1, "Station farm unaffected by farm sprinkler")
	enter(FIELD, KEY + Vector2i.DOWN)
	game.target = KEY
	game.spring_plots[KEY].age = 100
	game.sync_fields(FIELD)
	check(game._try_harvest() and game.farm[KEY].crop == "moon_wheat", "Pick on the right planet")


func public_garden() -> void:
	var spot := Vector2i(159, 39)
	var spare := spot + Vector2i.RIGHT
	enter("east", spot + Vector2i.DOWN)
	var ground := game.plots_in("east")
	var view = game.farm_views.east
	check(ground.is_empty(), "Old save starts with untouched public grass")
	for p in [Vector2i(55, 12), Vector2i(98, 66), Vector2i(163, 6), Vector2i(192, 46)]:
		check(not game.farmable(p), "No digging in decking, machinery, water or door at " + str(p))
	game.target = spot
	game.swing_cd = 0
	game.can_water = 6
	var strength: int = game.energy
	game._farm_use("water", "watering_can")
	check(game.player._held_kind == "water" and game.player._held_time > 0, "Pour on undug grass")
	check(ground.is_empty() and game.can_water == 6 and game.energy == strength, "No cost on grass")
	game.swing_cd = 0
	game._farm_use("hoe", "hoe")
	check(ground.has(spot) and game.energy < strength, "Hoe turns public turf")
	check(view._joins(spare, false, true) == 0, "No new bank during windup")
	view._process(0.25)
	check(view._joins(spare, false, true) == 8, "Bank joins at contact")
	game.swing_cd = 0
	game._farm_use("water", "watering_can")
	view._process(0.3)
	check(view._joins(spare, true, true) == 0, "Dry until the first drop")
	view._process(0.13)
	check(view._joins(spare, true, true) == 8 and game.can_water == 5, "Water lands on the bank")
	check(game.footsteps.underfoot(game, game._feet(spot)) == "damp", "Wet ground underfoot")
	game._give("moon_wheat_seeds", 1)
	game._farm_use("plant", "moon_wheat_seeds")
	game.target = spare
	game.swing_cd = 0
	game._farm_use("hoe", "hoe")
	check(game.plots_in("tidelight").is_empty(), "Other maps unaffected")
	check(game._save_game() == OK, "Save an outdoor plot")
	game.queue_free()
	await process_frame
	await start()
	check(game.plots_in("east").has(spare), "Empty furrow survives reload")
	game._grow_crops()
	ground = game.plots_in("east")
	check(not ground.has(spare), "Unplanted public ground recovers overnight")
	check(ground.get(spot, {}).get("age") == 1, "Watered crop survives reload and grows")
	enter("tidelight", Vector2i(9, 5))
	check(not game.farmable(Vector2i(59, 78)), "Tree site protected")
	check(not game.farmable(Vector2i(9, 4)), "Gate protected even after repair")


func run() -> void:
	await old_save()
	gate()
	await creek()
	tile_joins()
	fields()
	shed()
	await house()
	await public_garden()
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Wellspring Farm, %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

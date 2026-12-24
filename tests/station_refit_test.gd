extends SceneTree
## A pre-refit farm with a machine and a chest in the retired link to
## storage, a chest in the workshop and a hive under a new terrace.
const Refit = preload("res://scripts/station_refit.gd")
const Map = preload("res://scripts/map_data.gd")


class Farm:
	extends "res://scripts/main.gd"

	func _start_fullscreen() -> void:
		pass


var game: Farm
var path := ""
var checks := 0
var failures := 0
const CHEST := {"moon_wheat": 32, "fire_opal": 4}
const GRAIN := Vector2i(44, 22)
const PLACED := [
	{"item": "storage_chest", "area": "agri", "x": 37, "y": 44},
	{"item": "arc_smelter", "area": "agri", "x": 36, "y": 45},
	{"item": "bee_hive", "area": "east", "x": 42, "y": 31},
	{"item": "storage_chest", "area": "agri", "x": 22, "y": 57},
	{"item": "berry_rug", "area": "hotel", "x": 9, "y": 68},
	{"item": "potted_plant", "area": "hotel", "x": 9, "y": 68},
	{"item": "hotel_door", "area": "hotel", "x": 11, "y": 66}
]


func _initialize() -> void:
	run.call_deferred()


func check(test: bool, note: String) -> void:
	checks += 1
	if not test:
		failures += 1
		push_error(note)


func fixture() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "day", 18)
	cfg.set_value("home", "placed", PLACED.duplicate(true))
	cfg.set_value("home", "chests", {"agri:37:44": CHEST.duplicate(), "agri:22:57": {"duskwood": 12}})
	cfg.set_value(
		"home",
		"machines",
		{
			"agri:36:45":
			{
				"area": "agri",
				"pos": Vector2(592, 728),
				"kind": "furnace",
				"makes": "iron_bar",
				"ready": 37000.5
			},
			"east:42:31":
			{
				"area": "east",
				"pos": Vector2(680, 504),
				"kind": "hive",
				"makes": "honey",
				"n": 3,
				"ready": 43000.0
			}
		}
	)
	var locks := {}
	for old in Refit.LOCKS:
		locks[old] = true
	locks["east:17:60"] = false
	cfg.set_value("access", "doors", locks)
	cfg.set_value("farm", "tiles", {GRAIN: {"crop": "moon_wheat", "age": 3, "watered": 18}})
	check(cfg.save(path) == OK, "write legacy home")


func load_station() -> void:
	game = Farm.new()
	game.save_path = path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.creator.first_time = false
	game.creator.open = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false


func close_station() -> void:
	game.queue_free()
	for i in 5:
		await process_frame


func verify() -> void:
	check(game.placed.size() == PLACED.size(), "all pieces present")
	check(game.placed_nodes.size() == PLACED.size(), "no key collisions on reload")
	check(game.farm.has(GRAIN) and game.farm[GRAIN].age == 3, "cultivated land unchanged")
	check(game.chests.size() == 2 and game.machines.size() == 2, "two chests and two active batches")
	check(game.chests.get("agri:22:57", {}).get("duskwood", 0) == 12, "untouched chest")
	for old in Refit.LOCKS:
		var door: String = Refit.LOCKS[old]
		check(game.portals.has(door) and not game.door_locks.has(old), "old lock " + old)
		check(game.door_locks[door] == (door != "east:17:60"), "explicit lock wins " + door)
		check(game.portals[door].locked == game.door_locks[door], "sliding frame lock " + door)
	for i in game.placed.size():
		var e: Dictionary = game.placed[i]
		var key: String = game._placed_key(e)
		var at := Refit.position(e)
		check(game._fits_in(e, e.area), "accessible map tile " + key)
		check((e != PLACED[i]) == (i < 3), "keep valid positions " + key)
		if i == 0:
			check(game.chests.get(key, {}) == CHEST, "chest contents")
		if i in [1, 2]:
			var job: Dictionary = game.machines.get(key, {})
			check(not job.is_empty(), "new key for " + key)
			check(job.get("ready") == [0.0, 37000.5, 43000.0][i], "machine keeps deadline")
			check(job.get("pos") == game.placed_nodes[key].thing.pos, "output on moved machine")
		check(not game.station_thresholds.get(e.area, {}).has(at), "clear threshold " + key)
		if i < 3:
			var from := Vector2i(55, 64) if e.area == "agri" else Vector2i(28, 36)
			var walk: Array = game.find_path(
				e.area,
				from,
				[at + Vector2i.LEFT, at + Vector2i.RIGHT, at + Vector2i.UP, at + Vector2i.DOWN],
				720
			)
			check(not walk.is_empty(), "route to relocated piece " + key)
	check(not game.chests.has("agri:37:44") and not game.machines.has("agri:36:45"), "no stale keys")
	game._go_to("agri", Vector2i(54, 77), false)
	for t in [Vector2i(55, 80), Vector2i(55, 79), Vector2i(59, 57), Vector2i(33, 29)]:
		check(not game.place_blocked("storage_chest", t).is_empty(), "door protected " + str(t))
	# A walk up the storage aisle should pass the bench on its right.
	for y in range(56, 61):
		check(not game.player._blocked(game._feet(Vector2i(20, y))), "clear workshop aisle")
	game.player.position = game._feet(Vector2i(28, 59))
	game.player.scene_face(1)
	var bench = game._nearest_thing()
	check(bench != null and bench.kind == "craft", "workbench within reach from the front")
	game._interact_nearest()
	check(game.datapad.pad.page == "Crafting", "workbench opens Crafting")
	game.datapad.pad.show_page("HUD")


func check_access() -> void:
	var refit = Refit.new()
	refit.world = game
	refit.barriers.agri = {}
	var open: Dictionary = refit.open_floor("agri")
	for tile in [Vector2i(6, 21), Vector2i(22, 16), Vector2i(85, 58)]:
		check(not open.has(tile), "no recovery inside sealed rooms " + str(tile))
	var in_workshop := Vector2i(17, 65)
	check(open.has(in_workshop), "workshop is reachable before repairs")
	for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		refit.barriers.agri[in_workshop + step] = true
	check(not refit.open_floor("agri").has(in_workshop), "avoid a fenced-in square")
	game.station_fixed.append("storage")
	open = refit.open_floor("agri")
	for tile in [Vector2i(6, 21), Vector2i(22, 16)]:
		check(open.has(tile), "storage recovery after repairs " + str(tile))
	game.station_fixed.erase("storage")
	for area in Map.AREAS:
		for w in Map.AREAS[area].warps:
			if game.station_thresholds.has(area):
				check(game.station_thresholds[area].has(Vector2i(w[0], w[1])), "protected warp " + area)
			if game.station_thresholds.has(w[2]):
				check(game.station_thresholds[w[2]].has(Vector2i(w[3], w[4])), "protected arrival " + w[2])


func check_door_posts() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("home", "deck_version", 1)
	var keep := {"item": "storage_chest", "area": "agri", "x": 22, "y": 57}
	cfg.set_value("home", "placed", [
		{"item": "storage_chest", "area": "east", "x": 189, "y": 62},
		{"item": "arc_smelter", "area": "sanctum", "x": 41, "y": 21},
		{"item": "potted_plant", "area": "agri", "x": 53, "y": 81},
		keep
	])
	cfg.set_value("home", "chests", {"east:189:62": CHEST.duplicate(), "agri:22:57": {"duskwood": 12}})
	cfg.set_value("home", "machines", {"sanctum:41:21": {
		"area": "sanctum", "pos": Vector2(672, 344), "kind": "furnace", "makes": "iron_bar", "ready": 37000.5
	}})
	check(cfg.save(path) == OK, "write pre-shutter home")
	await load_station()
	check(game.placed.size() == 4 and game.placed[3] == keep, "leave valid workshop storage alone")
	for i in 3:
		var e: Dictionary = game.placed[i]
		var key := game._placed_key(e)
		check(game._fits_in(e, e.area), "moved off the post " + key)
		check(not game.station_thresholds[e.area].has(Refit.position(e)), "clear threshold " + key)
		check(not game.warps[e.area].has(Refit.position(e)), "no warp " + key)
		if i == 0:
			check(game.chests.get(key) == CHEST, "stock on new key")
		elif i == 1:
			check(game.machines.get(key, {}).get("ready") == 37000.5, "batch keeps its due date")
			check(game.machines.get(key, {}).get("pos") == game.placed_nodes[key].thing.pos, "batch location")
	check(not game.chests.has("east:189:62") and not game.machines.has("sanctum:41:21"), "old keys retired")
	var layout := game.placed.duplicate(true)
	game._save_game()
	await close_station()
	await load_station()
	check(game.station_notice.is_empty() and game.placed == layout, "post migration runs once")
	await close_station()


func check_public_fixtures() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("home", "deck_version", 2)
	# Both placements were clear on v2. The tool rack and the
	# inventory terminal now occupy the left tiles of their footprints.
	var keep := {"item": "storage_chest", "area": "agri", "x": 22, "y": 57}
	cfg.set_value("home", "placed", [
		{"item": "storage_chest", "area": "main", "x": 104, "y": 80},
		{"item": "arc_smelter", "area": "eng", "x": 102, "y": 31},
		keep
	])
	cfg.set_value("home", "chests", {"main:104:80": CHEST.duplicate(), "agri:22:57": {"duskwood": 12}})
	cfg.set_value("home", "machines", {"eng:102:31": {
		"area": "eng", "pos": Vector2(102 * 16 + 16, 31 * 16 + 8), "kind": "furnace", "makes": "iron_bar", "ready": 64200.5
	}})
	check(cfg.save(path) == OK, "write pre-furniture home")
	await load_station()
	check(game.placed.size() == 3 and game.placed[2] == keep, "leave valid storage in place")
	var chest: Dictionary = game.placed[0]
	var furnace: Dictionary = game.placed[1]
	check(chest.area == "main" and game._fits_in(chest, chest.area), "clear aisle at book exchange")
	check(furnace.area == "eng" and game._fits_in(furnace, furnace.area), "clear space by terminal")
	var stock: String = game._placed_key(chest)
	var job: String = game._placed_key(furnace)
	check(stock != "main:104:80" and game.chests.get(stock) == CHEST, "stock follows storage")
	check(job != "eng:102:31" and game.machines.get(job, {}).get("ready") == 64200.5, "paid job follows smelter")
	check(game.machines[job].pos == game.placed_nodes[job].thing.pos, "position follows smelter")
	check(not game.chests.has("main:104:80") and not game.machines.has("eng:102:31"), "old keys retired")
	var layout := game.placed.duplicate(true)
	game._save_game()
	await close_station()
	await load_station()
	check(game.station_notice.is_empty() and game.placed == layout, "fixture migration runs once")
	await close_station()


func check_mess_board() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("home", "deck_version", 3)
	var keep := {"item": "potted_plant", "area": "main", "x": 158, "y": 62}
	cfg.set_value("home", "placed", [
		{"item": "storage_chest", "area": "main", "x": 159, "y": 58}, keep
	])
	cfg.set_value("home", "chests", {"main:159:58": CHEST.duplicate()})
	check(cfg.save(path) == OK, "write prior terrace")
	await load_station()
	var chest: Dictionary = game.placed[0]
	var stock: String = game._placed_key(chest)
	check(game._fits_in(chest, "main") and game.placed[1] == keep, "only the obstructed chest moves")
	check(stock != "main:159:58" and game.chests.get(stock) == CHEST, "stock moved clear of the menu")
	check(not game.chests.has("main:159:58"), "old menu key retired")
	var layout := game.placed.duplicate(true)
	game._save_game()
	await close_station()
	await load_station()
	check(game.station_notice.is_empty() and game.placed == layout, "terrace migration runs once")
	await close_station()


func check_furniture(version: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("home", "deck_version", version)
	cfg.set_value("home", "works", {"aptPlayer": {"level": 2}})
	# Previously open tiles now occupied by furniture, including the
	# toy rocket in the child's room of a fully expanded apartment.
	var keep := {"item": "potted_plant", "area": "aptCoop", "x": 10, "y": 14}
	cfg.set_value("home", "placed", [
		{"item": "storage_chest", "area": "lounge", "x": 14, "y": 16},
		{"item": "storage_chest", "area": "aptCoop", "x": 9, "y": 14},
		{"item": "storage_chest", "area": "fab", "x": 12, "y": 6},
		{"item": "storage_chest", "area": "agri", "x": 27, "y": 58},
		{"item": "storage_chest", "area": "aptPlayer_mc", "x": 34, "y": 22},
		keep
	])
	var keys := ["lounge:14:16", "aptCoop:9:14", "fab:12:6", "agri:27:58", "aptPlayer_mc:34:22"]
	var contents := {}
	for i in keys.size():
		contents[keys[i]] = {"duskwood": i + 1}
	cfg.set_value("home", "chests", contents)
	check(cfg.save(path) == OK, "write pre-furniture v%d station" % version)
	await load_station()
	check(game.flat_key("aptPlayer") == "aptPlayer_mc", "keep the child's room")
	check(game.placed.size() == keys.size() + 1 and game.placed.back() == keep, "valid decoration stays put")
	var pads := Refit.thresholds(Refit.REFURNISHED)
	for i in keys.size():
		var e: Dictionary = game.placed[i]
		var stock: String = game._placed_key(e)
		check(e.area == keys[i].get_slice(":", 0) and game._fits_in(e, e.area), "same room, clear floor")
		check(not pads[e.area].has(Refit.position(e)), "recovered chest clear of door")
		check(not game.chests.has(keys[i]) and game.chests.get(stock) == contents[keys[i]], "contents follow chest")
	var layout := game.placed.duplicate(true)
	game._save_game()
	await close_station()
	await load_station()
	check(game.station_notice.is_empty() and game.placed == layout, "furniture migration runs once")
	await close_station()


func check_old_buildings() -> void:
	# The other v5 already had the new furniture. Its Agri porch went
	# one tile farther west, and the shop at the south court was narrower.
	var cfg := ConfigFile.new()
	cfg.set_value("home", "deck_version", 5)
	var keep := {"item": "potted_plant", "area": "aptCoop", "x": 10, "y": 14}
	cfg.set_value("home", "placed", [
		{"item": "storage_chest", "area": "agri", "x": 45, "y": 59},
		{"item": "arc_smelter", "area": "main", "x": 107, "y": 111},
		keep
	])
	cfg.set_value("home", "chests", {"agri:45:59": CHEST.duplicate()})
	cfg.set_value("home", "machines", {"main:107:111": {
		"area": "main", "pos": Vector2(107 * 16 + 16, 111 * 16 + 8),
		"kind": "furnace", "makes": "iron_bar", "ready": 64200.5
	}})
	check(cfg.save(path) == OK, "write pre-building v5 station")
	await load_station()
	check(game.placed.size() == 3 and game.placed[2] == keep, "leave valid v5 furniture alone")
	var stock: String = game._placed_key(game.placed[0])
	var job: String = game._placed_key(game.placed[1])
	check(game._fits_in(game.placed[0], "agri") and game.placed[0].area == "agri", "clear Agri porch")
	check(game._fits_in(game.placed[1], "main") and game.placed[1].area == "main", "clear new shop wall")
	check(not game.chests.has("agri:45:59") and game.chests.get(stock) == CHEST, "porch stock follows chest")
	check(not game.machines.has("main:107:111") and game.machines.get(job, {}).get("ready") == 64200.5,
		"keep paid batch and deadline")
	check(game.machines[job].pos == game.placed_nodes[job].thing.pos, "batch at recovered machine")
	var layout := game.placed.duplicate(true)
	game._save_game()
	await close_station()
	check(cfg.load(path) == OK and cfg.get_value("home", "deck_version") == Refit.VERSION, "save current deck")
	await load_station()
	check(game.station_notice.is_empty() and game.placed == layout, "v5 shop migration runs once")
	check(game.chests.get(stock) == CHEST and game.machines.get(job, {}).get("ready") == 64200.5,
		"stock and paid batch survive reload")
	await close_station()


func run() -> void:
	path = "user://refit_%d.cfg" % Time.get_ticks_usec()
	fixture()
	await load_station()
	check(not game.station_notice.is_empty(), "notify once")
	verify()
	check_access()
	var layout := game.placed.duplicate(true)
	print("Recovered ", layout.slice(0, 3))
	game._save_game()
	await close_station()
	await load_station()
	check(game.station_notice.is_empty() and game.placed == layout, "stable reload")
	verify()
	await close_station()
	await check_door_posts()
	await check_public_fixtures()
	await check_mess_board()
	await check_furniture(4)
	await check_furniture(5)
	await check_old_buildings()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Station refit ", checks, " checks, ", failures, " failures")
	quit(int(failures > 0))

extends SceneTree

const Game = preload("res://scripts/main.gd")

var game
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)


func run():
	# This case checks the real floor, placement and contact code without
	# loading a world save or opening the splash screen.
	game = Game.new()
	game.set_process(false)
	game._setup_sounds()
	for name in game.Footsteps.MIX:
		var key := "sole_" + str(name)
		check(game.sound_takes.get(key, []).size() == 5, key + " takes")
		check(game.sounds.get(key, []).size() == 3, key + " voices")
	for item in game.PLACEABLE:
		if game._layer(item) == "floor":
			check(game.Footsteps.PAVING.has(item), "No contact for " + item)
	for area in game.Footsteps.Map.FLOOR_CONTACTS:
		var contacts: Array = game.Footsteps.Map.FLOOR_CONTACTS[area]
		var floor_rows: Array = game.Footsteps.Map.AREAS[area].floor
		check(contacts.size() == floor_rows.size(), "contact height " + area)
		for y in contacts.size():
			check(contacts[y].length() == floor_rows[y].length(), "contact width " + area)
			for code: String in contacts[y]:
				check(game.Footsteps.FINISH.has(code), "unmapped contact " + code)
	for row in [
		["main", 107, 95, "tile"], ["main", 106, 99, "tile"], ["main", 88, 61, "deck"],
		["aptPlayer", 6, 7, "cloth"], ["aptPlayer", 14, 14, "board"],
		["aptPlayer", 4, 13, "tile"], ["eng", 58, 54, "deck"],
		["hotel", 16, 10, "tile"], ["hotel", 83, 10, "board"],
		["east", 153, 21, "board"], ["east", 136, 6, "leaf"],
		["mine", 27, 14, "grit"], ["cav_1_rock", 10, 5, "grit"],
		["lake", 31, 16, "board"], ["nightfall2", 36, 18, "grit"],
		["agri", 44, 18, "earth"], ["springfarm", 10, 19, "leaf"],
		["springfarm", 24, 40, "earth"], ["springfarm", 21, 31, "leaf"],
		["springfarm", 49, 28, "board"], ["springfarm", 48, 28, "earth"],
		# Different finishes under the same generic walk code.
		["agri", 17, 27, "board"], ["agri", 18, 27, "tile"],
		["agri", 16, 62, "board"], ["agri", 47, 60, "leaf"],
		["agri", 50, 60, "board"], ["agri", 60, 60, "board"], ["agri", 63, 60, "leaf"],
		["agri", 55, 64, "tile"], ["east", 33, 39, "tile"],
		["west", 71, 40, "tile"], ["west", 41, 36, "board"],
		["agri", 73, 28, "leaf"], ["top", 23, 16, "cloth"],
		["hotel", 58, 46, "cloth"], ["hotel", 67, 25, "tile"],
		["hotel", 60, 25, "tile"], ["hotel", 60, 28, "tile"],
		["hotel", 19, 17, "tile"], ["hotel", 52, 47, "board"],
		["hotel", 95, 24, "cloth"], ["hotel", 93, 14, "tile"],
		["museum", 29, 21, "cloth"], ["bathhouse", 49, 5, "deck"],
		["tidelight", 107, 29, "tile"], ["tidelight", 76, 54, "tile"],
		["tidelight", 51, 7, "earth"], ["tidelight", 74, 32, "tile"],
		["tidelight", 67, 62, "deck"], ["el_farmhouse", 5, 7, "board"],
		["el_farmhouse", 6, 7, "cloth"], ["el_farmhouse", 9, 10, "cloth"],
		["el_farmshed", 7, 8, "cloth"], ["el_wren", 4, 7, "cloth"],
		["el_okko", 6, 7, "cloth"], ["el_garo", 6, 7, "cloth"],
		["el_ilvessa", 4, 6, "cloth"], ["el_ilvessa", 3, 6, "deck"],
		["el_bow", 7, 6, "cloth"], ["el_corvin", 4, 6, "cloth"],
	]:
		game.current_area = row[0]
		var at: Vector2 = game._feet(Vector2i(row[1], row[2]))
		check(game.footsteps.underfoot(game, at) == row[3], str(row))
	var cave: StringName = game.Footsteps._room_bus("mine")
	var channels := AudioServer.bus_count
	for area in ["tunnels", "lake", "cav_1_rock", "cav_45"]:
		check(game.Footsteps._room_bus(area) == cave, "one shared cave reflection " + area)
	for area in ["main", "springfarm", "el_farmhouse", "nightfall2", "crash_site"]:
		check(game.Footsteps._room_bus(area) == &"Footsteps", "no cave reflection " + area)
	check(cave != &"Footsteps" and AudioServer.bus_count == channels, "no extra room buses")
	var tile := Vector2i(10, 19)
	var feet: Vector2 = game._feet(tile)
	var steps = game.footsteps
	game.current_area = "springfarm"
	game.spring_plots[tile] = {"watered": -1}
	check(steps.underfoot(game, feet) == "earth", "tilled meadow")
	game.spring_plots[tile].watered = game.day
	check(steps.underfoot(game, feet) == "damp", "wet soil")
	game.day += 1
	check(steps.underfoot(game, feet) == "earth", "next day")
	game.spring_plots[tile].bed = true
	check(steps.underfoot(game, feet) == "deck", "hydroponic bed")
	steps.cover("springfarm", "gloak_boards", [tile])
	steps.cover("springfarm", "rug", [tile, tile + Vector2i.RIGHT])
	check(steps.underfoot(game, feet) == "cloth", "rug over flooring")
	steps.cover("springfarm", "rug", [tile, tile + Vector2i.RIGHT], true)
	check(steps.underfoot(game, feet) == "board", "rug picked up")
	steps.cover("springfarm", "gloak_boards", [tile], true)
	check(steps.underfoot(game, feet) == "deck", "floor picked up")
	check(steps.underfoot(game, Vector2(-1, -1)) == "tile", "cutscene outside map")
	game.free()
	if failures == 0:
		print("PASS: material takes, room tiles, bridges, garden beds and placed floors.")
	quit(failures)

extends SceneTree
# The orbit turns on station time. The village and its interiors have
# summer art and an unchanging dusk even in the middle of station winter.
const Fx = preload("res://scripts/twilight_fx.gd")
const Data = preload("res://scripts/map_data.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game = preload("res://main.tscn").instantiate()
	game.save_path = "user://dusk_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var checked := 0
	for area in Data.AREAS:
		var inside: bool = area.begins_with("el_")
		var summer: bool = area in ["tidelight", "upperlake", "timber", "sunward", "springfarm"] or inside
		var night: bool = area.begins_with("nightfall") or area == "warden"
		var sun: bool = area.begins_with("sun_")
		if not (summer or night or sun):
			continue
		game._go_to(area, Vector2i(1, 1), false)
		game.twilight.update(.016)
		assert(Fx.summer(area) == summer)
		assert(game.twilight._dusk.visible == (summer and not inside), "Dusk on " + area)
		assert(game.twilight.visible == (not sun), "No twilight haze in " + area)
		if night:
			assert(game.twilight._mode == "night")
		if inside:
			assert(game.twilight._mode == "inside")
		var first: Color = game._light_color()
		for d in [1, 40, 67, 93]:
			game.day = d
			if summer:
				assert(game._portrait_climate() == "summer")
				assert(game.portrait_path("corvin").begins_with("res://art/summer/"))
			for m in [360, 720, 1110, 1320, 1500]:
				game.minutes = m
				assert(game._light_color() == first, "Fixed twilight in " + area)
				checked += 1
	game._go_to("main", Vector2i(115, 100), false)
	game.twilight.update(.016)
	assert(not game.twilight.visible)
	assert(game._portrait_climate() == "winter")
	game.minutes = 710
	var noon: Color = game._light_color()
	game.minutes = 1430
	assert(game._light_color() != noon, "The station still has day and night")
	print("PASS  ", checked, " local light samples. Returning home restores station winter.")
	game.queue_free()
	for i in 5:
		await process_frame
	quit(0)

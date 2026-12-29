extends "res://tests/coop/session.gd"

const BEDS = {
	"agri": Vector2i(58, 32), "springfarm": Vector2i(16, 33),
	"east": Vector2i(159, 39), "tidelight": Vector2i(89, 20),
	"timber": Vector2i(62, 26), "upperlake": Vector2i(66, 43),
}


func atlas(view):
	var dry = view.art_tilled.get_image()
	var wet = view.art_wet.get_image()
	for image in [dry, wet]:
		check(image.get_size() == Vector2i(96, 384), "four complete sets of joins")
	for v in 4:
		var lip := 0.0
		var hollow := 0.0
		var damp := 0.0
		var unbroken := true
		for joins in 16:
			var rect = view._soil_piece(joins, v)
			var start = Vector2i(rect.position)
			for dir in 4:
				var d: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][dir]
				var edge = start + Vector2i(12, 12) + d * 11
				if d.x < 0 or d.y < 0:
					edge += d
				if joins & (1 << dir):
					unbroken = (
						unbroken and dry.get_pixelv(edge).a == 1.0 and wet.get_pixelv(edge).a == 1.0
					)
			for x in range(5, 19):
				for y in [4, 16]:
					var at = start + Vector2i(x, y)
					lip += dry.get_pixelv(at).get_luminance()
					hollow += dry.get_pixelv(at + Vector2i(0, 3)).get_luminance()
					damp += wet.get_pixelv(at).get_luminance()
		check(unbroken, "full coverage between joined cells")
		check(lip > hollow * 1.2 and damp < lip * .86, "raised dry banks and distinct watering")
		check(dry.get_pixelv(Vector2i(0, v * 96)).a == 0.0, "outer corners reveal the real soil")


func use(at: Vector2i, task: String, item: String):
	world.player.position = world._feet(at + Vector2i.DOWN)
	world.player.scene_face(1)
	world.swing_cd = 0
	check(world.farm_target() == at and world.farmable(at), "tool on soil")
	world._farm_use(task, item)


func plant(area: String):
	var origin: Vector2i = BEDS[area]
	var here = origin + Vector2i(0 if host else 1, 0)
	world._go_to(area, here + Vector2i.DOWN, false)
	var view = world.farm_views[area]
	var ground = world.plots_in(area)
	atlas(view)
	await barrier(area)
	for y in 2:
		use(here + Vector2i.DOWN * y, "hoe", "hoe")
	await until(
		func():
			return (
				ground.has(origin)
				and ground.has(origin + Vector2i.ONE)
				and ground.has(origin + Vector2i.RIGHT)
				and ground.has(origin + Vector2i.DOWN)
			),
		"shared hoe row",
		8.
	)
	check(
		view._joins(origin, false) == 6 and view._joins(origin + Vector2i.ONE, false) == 9,
		"two players make one bed"
	)
	check(view._joins(here, true) == 0, "dry before watering")
	await barrier(area + "dug")
	world.can_water = 4
	use(here, "water", "watering_can")
	world._give("moon_wheat_seeds", 2)
	for y in 2:
		use(here + Vector2i.DOWN * y, "plant", "moon_wheat_seeds")
	await until(
		func(): return view._joins(origin, true) == 2 and view.crop_sprites.size() >= 4,
		"shared watering and planting",
		8.
	)
	check(
		(
			view._joins(origin + Vector2i.RIGHT, true) == 8
			and view._joins(origin + Vector2i.ONE, true) == 1
		),
		"wet furrow joins only watered tiles"
	)
	check(world.can_water == 3, "one tile watered by each player")
	for x in 2:
		for y in 2:
			var at = origin + Vector2i(x, y)
			check(
				ground[at].crop == "moon_wheat" and view.crop_sprites.has(at), "sprout above furrow"
			)
			check((ground[at].watered == world.day) == (y == 0), "watering state matches")
	await barrier(area + "sown")


func run():
	await connect_both()
	if host:
		world.wellspring.open_gate(world)
	await until(func(): return world.story_flags.get("spring_farm_open", false), "gate open")
	for k in BEDS:
		await plant(k)
	var today = world.day
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day == today + 1, "daybreak")
	else:
		await scene_changed
		game()
	await until(func(): return world.link.together(), "back together")
	for k in BEDS:
		var view = world.farm_views[k]
		for x in 2:
			for y in 2:
				var at = BEDS[k] + Vector2i(x, y)
				check(view.plots[at].age == 1 - y, "only watered crops grow")
				check(
					view._joins(at, true) == 0 and view._joins(at, false) != 0,
					"tilled row stays, water clears"
				)
	await finish()

extends "res://tests/story_fixture.gd"
const SITE := Vector2i(100, 95)


func reload_station():
	var file = g.save_path
	check(g._save_game() == OK, "save world")
	g.queue_free()
	await process_frame
	g = load("res://main.tscn").instantiate()
	g.save_path = file
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.player.set_process(false)
	g.creator.open = false
	g.title.open = false


func run():
	await start()
	g._go_to("main", SITE + Vector2i.DOWN * 5, false)
	for kind in ["furnace", "synth", "keg", "jar", "dry"]:
		var recipes = g.Stock.table(kind)
		for id in recipes:
			var recipe = recipes[id]
			var old = {"kind": kind, "ready": g.clock_now() + 3, "makes": recipe.makes}
			var ingredients = g.Stock.contents(old, g.clock_now())
			check(ingredients == g.Stock.recipe_inputs(id, recipe), "legacy " + recipe.makes)
			check(
				g.Stock.contents(old, old.ready) == {str(recipe.makes): 1}, "output " + recipe.makes
			)
	for kind in ["hive", "vat"]:
		var job = {
			"kind": kind, "makes": "honey" if kind == "hive" else "bio_plankton", "ready": 4, "n": 3
		}
		check(g.Stock.contents(job, 3).is_empty(), "no free output " + kind)
		check(g.Stock.contents(job, 4) == {str(job.makes): 3}, "ready stack " + kind)
	var rug = g.place_piece("berry_rug", SITE)
	var key = g.place_piece("arc_smelter", SITE)
	var right = SITE + Vector2i.RIGHT
	g.machines[key] = {
		"area": "main",
		"pos": g._feet(SITE),
		"ready": g.clock_now() + 50,
		"makes": "steel_bar",
		"kind": "furnace"
	}
	g.resident_bump("main", right)
	check(g.placed_nodes.has(rug) and not g.placed_nodes.has(key), "rug stays, furnace drops")
	check(not g.solid_at(g._feet(SITE)) and not g.solid_at(g._feet(right)), "both tiles released")
	var expected = g.spills.goods.duplicate(true)
	check(expected.size() == 3 and g.machines.is_empty(), "all job parts")
	var k = g.place_piece("storage_chest", SITE)
	g.chests[k] = {"ration": 3, "star_tomato_gold": 5}
	var figure = g.residents[0]
	figure.scene_begin()
	figure.scene_place("main", SITE + Vector2i.LEFT * 2, 3)
	figure.scene_walk_to(SITE + Vector2i.RIGHT * 3)
	figure.scene_step(3.)
	check(not g.placed_nodes.has(k), "scripted walk unblocked")
	figure.scene_end()
	expected = g.spills.goods.duplicate(true)
	check(expected.size() == 6, "second pile without erasing first")
	await reload_station()
	check(expected == g.spills.goods, "same day save restores both piles")
	check(g.harvest_drops.snapshot().is_empty(), "no private copy")
	g._go_to("main", SITE, false)
	var ids = {
		"ration": 3,
		"star_tomato_gold": 5,
		"storage_chest": 1,
		"arc_smelter": 1,
		"iron_bar": 2,
		"carbon": 1
	}
	var before = g.items.duplicate()
	g.spills.tick(g, 1., false)
	check(g.spills.goods.size() == 6, "wait while in menu")
	for i in 90:
		g.spills.tick(g, 1. / 60, true)
	for item in ids:
		check(g._own(item) == int(before.get(item, 0)) + ids[item], "one stack " + item)
	check(g.spills.goods.is_empty(), "no unclaimed stacks")
	await reload_station()
	check(g.spills.goods.is_empty(), "no second payout on reload")
	g._go_to("main", SITE + Vector2i.DOWN * 3, false)
	var desk = g.place_piece("custodian_sovereign", SITE)
	g.resident_bump("main", SITE)
	check(
		g._decor_entry(desk).get("fallen", false) and not g.solid_at(g._feet(SITE)),
		"irreplaceable statue tips over"
	)
	print("Spilled goods ", checks, " checks, ", failures, " failures")
	await finish()

extends SceneTree
# Silver and gold food (10 Dec): crops, fruit, fish and dishes come in three qualities, worth and restoring more,
# and anything that wants the plain item takes any quality, plainest first.
#   godot --headless --script res://tests/quality_test.gd

const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const GiftData = preload("res://scripts/gift_data.gd")
const HotelScript = preload("res://scripts/hotel.gd")

var failures: Array[String] = []
var file := ""


func _initialize() -> void:
	test.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func test() -> void:
	for id in ["star_tomato", "sun_fig", "cave_trout", "mess_hall_stew"]:
		check(ItemData.ITEMS.has(id + "_silver") and ItemData.ITEMS.has(id + "_gold"), "%s comes in silver and gold" % id)
		check(ShopData.value(id + "_gold") > ShopData.value(id + "_silver") and ShopData.value(id + "_silver") > ShopData.value(id), "Gold %s is worth most" % id)
	check(ShopData.value("star_tomato_gold") == int(round(ShopData.value("star_tomato") * 1.5)), "Gold is worth half as much again")
	check(int(ItemData.ITEMS["star_tomato_gold"]["energy"]) > int(ItemData.ITEMS["star_tomato"]["energy"]), "Gold gives more energy")
	check(not ItemData.ITEMS.has("iron_ore_gold"), "Ore doesn't come in qualities")
	check(ItemData.base_of("star_tomato_gold") == "star_tomato" and ItemData.quality("star_tomato_silver") == 1, "A gold tomato is a tomato")
	check(ShopData.pays("Jasper", "star_tomato_gold") == ShopData.value("star_tomato_gold"), "Jasper buys gold tomatoes at their worth")
	check(not ShopData.fish_order().is_empty() and ItemData.quality(str(ShopData.fish_order()[0])) == 0, "Recipes take plain fish first")
	var taste_gold: String = GiftData.taste("Jasper", "star_tomato_gold", ItemData.ITEMS)
	check(taste_gold == GiftData.taste("Jasper", "star_tomato", ItemData.ITEMS), "A gold tomato tastes like a tomato (%s)" % taste_gold)

	file = "user://quality_%d.cfg" % Time.get_ticks_usec()
	var s = preload("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.creator.open = false
	s.creator.visible = false
	s.welcomed = true
	s.me.sleeping = false

	s._give("star_tomato", 1)
	s._give("star_tomato_gold", 2)
	check(s._count("star_tomato") == 3 and s._own("star_tomato") == 1, "Any quality counts for the plain item")
	check(s.slots.has("star_tomato") and s.slots.has("star_tomato_gold"), "Plain and gold sit in their own slots")
	s._give("star_tomato", -2)
	check(s._own("star_tomato") == 0 and s._own("star_tomato_gold") == 1, "The plain one goes first")
	check(not s.slots.has("star_tomato"), "Its slot empties")
	check(s.ship_category("star_tomato_gold") == "Farming", "Gold crops ship as Farming")

	# cooking: the dish is the average quality of what went in
	for id in ["crater_potato_gold", "star_tomato_gold", "moon_wheat_gold"]:
		s._give(id, 1)
	if not s.shops.known_recipes.has("mess_hall_stew"):
		s.shops.known_recipes.append("mess_hall_stew")
	s._give("star_tomato_gold", -1)       # back to one gold tomato
	s._give("star_tomato_gold", 1)
	s.shops._cook("mess_hall_stew", 1)
	check(s._own("mess_hall_stew_gold") == 1, "Gold ingredients make a gold stew")
	s._give("crater_potato", 1)
	s._give("star_tomato_gold", 1)
	s._give("moon_wheat", 1)
	s.shops._cook("mess_hall_stew", 1)
	check(s._own("mess_hall_stew_silver") == 1, "One gold and two plain average out to silver")

	# harvests roll quality: a level-10 farmer gets some gold
	var golds := 0
	for i in 400:
		if s.roll_quality(10) == 2:
			golds += 1
	check(golds > 40 and golds < 130, "About a fifth gold at level 10 (%d of 400)" % golds)
	var plain := 0
	for i in 400:
		if s.roll_quality(0) == 0:
			plain += 1
	check(plain > 370, "Mostly plain at level 0 (%d of 400)" % plain)

	# the hotel pantry takes ready-made dishes of any quality
	var pantry := {"mess_hall_stew_gold": 2}
	check(HotelScript.lunches_in(pantry, "mess_hall_stew") == 2, "Gold stews in the pantry count as lunches")

	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("QUALITY QA: values, energy, pooling, cooking, rolls, pantry, gifts; ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

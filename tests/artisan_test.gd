extends SceneTree
# The fermenting barrel and the preserve jars (10 Dec): crafted at the hub, set down, loaded with fruit or a
# vegetable, and ready days later with something worth more than what went in.
#   godot --headless --script res://tests/artisan_test.gd

const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")

var failures: Array[String] = []
var file := ""


func _initialize() -> void:
	test.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func place(s, item: String) -> String:
	s._give(item, 1)
	for y in range(50, 70):
		for x in range(40, 70):
			if s.place_blocked(item, Vector2i(x, y)) == "":
				return s.place_piece(item, Vector2i(x, y))
	return ""


func hold(s, item: String) -> void:
	s.slots[s.selected] = item


func test() -> void:
	for table in [ItemData.FERMENTER, ItemData.PRESERVER]:
		for input in table:
			var out: String = str(table[input]["makes"])
			check(ItemData.ITEMS.has(out), "%s is an item" % out)
			check(ShopData.value(out) > ShopData.value(input), "%s is worth more than %s" % [out, input])
			check(ItemData.artisan_good(out), "%s counts as an artisan good" % out)
	for id in ["fermenting_barrel", "preserve_jars"]:
		var found := false
		for r in ItemData.RECIPES:
			found = found or str(r["makes"]) == id
		check(found, "%s can be crafted" % id)

	file = "user://artisan_%d.cfg" % Time.get_ticks_usec()
	var s = preload("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.creator.open = false
	s.creator.visible = false
	s.welcomed = true
	s.me.sleeping = false
	s._go_to("agri", Vector2i(55, 57), false)

	var keg := place(s, "fermenting_barrel")
	var jar := place(s, "preserve_jars")
	check(keg != "" and jar != "", "Both can be set down in the Agri complex")
	var keg_t: Dictionary = s.placed_nodes[keg]["thing"]
	var jar_t: Dictionary = s.placed_nodes[jar]["thing"]

	s._give("sun_fig", 1)
	hold(s, "sun_fig")
	s._use_placed(keg_t)
	check(s.machines.has(keg) and str(s.machines[keg]["makes"]) == "sun_fig_wine", "Sun-figs go in for wine")
	check(s._count("sun_fig") == 0, "The fig is used up")
	s._give("dust_carrot", 1)
	hold(s, "dust_carrot")
	s._use_placed(jar_t)
	check(s.machines.has(jar) and str(s.machines[jar]["makes"]) == "pickled_dust_carrot", "Carrots go in for pickles")

	s._use_placed(jar_t)
	check(s._count("pickled_dust_carrot") == 0, "Nothing before it's ready")
	s.day += 2
	s._use_placed(jar_t)
	check(s._count("pickled_dust_carrot") == 1, "Pickles after two days")
	s._use_placed(keg_t)
	check(s._count("sun_fig_wine") == 0, "Wine isn't ready in two days")
	s.day += 3
	s._use_placed(keg_t)
	check(s._count("sun_fig_wine") == 1, "Wine after five days")
	check(s.ship_category("sun_fig_wine") == "Farming", "Wine counts as Farming at the end of the day")
	check(ShopData.pays("Rusk", "sun_fig_wine") == ShopData.value("sun_fig_wine"), "Rusk buys wine")
	check(ShopData.pays("Jasper", "pickled_dust_carrot") == ShopData.value("pickled_dust_carrot"), "Jasper buys pickles")

	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("ARTISAN QA: barrel, jars, values, buyers; ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

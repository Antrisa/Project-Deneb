extends SceneTree
# The crafting and obtainability pass (10 Dec, Zachary: "recipes not in game - non obtainable furnature - gems usage
# in musem and in ring crafting"). Checks that every decoration can be got without the debug kit, that every recipe
# names real items, that a crafted ring works when worn, that gems and minerals go in the museum's Mineralogy cases
# and Tar'Besh thanks you for them, that a finished Custodian leaves its statue, and the new shop unlock rules.
#   godot --headless --script res://tests/crafting_gaps_test.gd

const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const MailData = preload("res://scripts/mail_data.gd")
const MapData = preload("res://scripts/map_data.gd")
const CustodianData = preload("res://scripts/custodian_data.gd")

var failures: Array[String] = []
var file := ""


func _initialize() -> void:
	test.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func game():
	var s = preload("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.creator.open = false
	s.creator.visible = false
	s.welcomed = true
	s.me.sleeping = false
	return s


func finish_game(s) -> void:
	s.process_mode = Node.PROCESS_MODE_DISABLED
	for stream in s.find_children("*", "AudioStreamPlayer", true, false):
		stream.stop()
	s.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


# Every item some source hands out, apart from the debug kit.
func sources() -> Dictionary:
	var out := {}
	for r in ItemData.RECIPES:
		out[str(r["makes"])] = "recipe"
	for who in ShopData.STOCK:
		for entry in ShopData.STOCK[who]:
			out[str(entry[0])] = "shop"
	for id in MailData.LETTERS:
		for item in MailData.LETTERS[id].get("gift", {}):
			out[str(item)] = "letter"
	for cid in CustodianData.ORDER:
		out["custodian_" + str(cid)] = "custodian"
	return out


func data_checks() -> void:
	var got: Dictionary = sources()
	var missing: Array = []
	for id in ItemData.ITEMS:
		if bool(ItemData.ITEMS[id].get("decor", false)) and not got.has(id):
			missing.append(id)
	check(missing.is_empty(), "Every decoration has a source: missing %s" % str(missing))
	for r in ItemData.RECIPES:
		check(ItemData.ITEMS.has(str(r["makes"])), "Recipe makes a real item: %s" % str(r["makes"]))
		for need in r["needs"]:
			check(ItemData.ITEMS.has(str(need)), "Recipe %s needs a real item: %s" % [str(r["makes"]), str(need)])
	for who in ShopData.STOCK:
		for entry in ShopData.STOCK[who]:
			var id: String = str(entry[0])
			check(id.begins_with("recipe:") or id.begins_with("plan:") or ItemData.ITEMS.has(id), "%s sells a real item: %s" % [who, id])
	for m in ItemData.MINERALS:
		check(ItemData.ITEMS.has(m), "Mineral is an item: %s" % m)
		check(ResourceLoader.exists("res://art/museum/%s.png" % ItemData.museum_picture(m)), "Mineral has a case picture: %s" % m)
	var free := 0
	for slot in MapData.MUSEUM_SLOTS:
		if str(slot[4]) == "":
			free += 1
	check(free >= ItemData.museum_pieces().size(), "The museum has a case for every relic and mineral (%d cases, %d pieces)" % [free, ItemData.museum_pieces().size()])
	var rings := 0
	for id in ItemData.ITEMS:
		if str(ItemData.ITEMS[id].get("wear", "")) == "ring":
			rings += 1
			check(ShopData.WEAR.has(id), "Ring is wearable: %s" % id)
	check(rings >= 19, "The crafted rings are in (%d rings)" % rings)
	for gem in ItemData.MINERALS:
		var used := false
		for r in ItemData.RECIPES:
			if (r["needs"] as Dictionary).has(gem):
				used = true
		check(used or gem == "quartz", "Gem or mineral %s is used in a recipe" % gem)


func test() -> void:
	file = "user://crafting_gaps_%d.cfg" % Time.get_ticks_usec()
	data_checks()
	var s = await game()
	# a ring, crafted at a Manufacturing Hub and worn
	s._go_to("agri", Vector2i(55, 57), false)
	s.place_piece("manufacturing_hub", Vector2i(54, 56))
	var idx: int = ItemData.RECIPES.find_custom(func(r): return r.makes == "garnet_ring")
	check(idx >= 0, "There is a garnet ring recipe.")
	s._give("crater_garnet", 1)
	s._give("gold_bar", 1)
	check(s.nearby_stations().has("Manufacturing Hub"), "Standing by the hub.")
	check(s.craft(idx) and s._count("garnet_ring") == 1, "The garnet ring is crafted at the hub.")
	var hp_before: int = s._max_hp()
	var def_before: int = s.shops.defence()
	s._give("basalt_ring", 1)
	s.shops.set_wearing({"ring1": "garnet_ring", "ring2": "basalt_ring"})
	check(s._max_hp() == hp_before + 1, "The garnet ring adds a heart (%d -> %d)." % [hp_before, s._max_hp()])
	check(s.shops.defence() == def_before + 2, "The basalt ring adds two defence.")
	check(s._count("garnet_ring") == 0, "A worn ring leaves the bag.")
	s.shops.set_wearing({"ring1": "tranquil_ring"})
	check(s._count("garnet_ring") == 1 and s._max_hp() == hp_before, "Taking the ring off puts it back and the heart goes.")
	# gems in the museum, and Tar'Besh's first mineral letter
	s._go_to("museum", Vector2i(46, 21), false)
	var mineral_slots: Array = []
	for i in MapData.MUSEUM_SLOTS.size():
		if str(MapData.MUSEUM_SLOTS[i][2]) == "Mineralogy":
			mineral_slots.append(i)
	check(mineral_slots.size() == 8, "Eight Mineralogy cases.")
	var five: Array = ItemData.MINERALS.slice(0, 5)
	for k in five.size():
		s._give(str(five[k]), 1)
		s.museum_place(str(five[k]), int(mineral_slots[k]))
	check(s.museum_has(str(five[0])) and s._count(str(five[0])) == 0, "A mineral goes into a case.")
	check(s.museum_thanked.has("m5"), "Five minerals: Tar'Besh's thanks.")
	var at: Array = MapData.MUSEUM_SLOTS[int(mineral_slots[0])]
	var case_sprite = s.museum_cases.get("%d:%d" % [int(at[0]), int(at[1])])
	check(case_sprite != null and case_sprite.get_node_or_null("Exhibit") != null, "The mineral shows in its case.")
	check(not s.museum_thanked.has(5), "Minerals don't count toward the relic thanks.")
	# a Custodian finished: its statue
	for b in CustodianData.CUSTODIANS["sovereign"]["bundles"]:
		var key: String = s.bundle_key("sovereign", str(b["id"]))
		if not s.bundles_done.has(key):
			s.bundles_done.append(key)
	var given: Array = s._custodian_statues()
	check(given.has("sovereign") and s._count("custodian_sovereign") == 1, "The Sovereign leaves its statue.")
	check(s._custodian_statues().is_empty(), "Only once.")
	# shop unlocks
	check(not s.shops.unlocked("fest_landing_day"), "The moon banner waits for Landing Day.")
	s.story_flags["fest_landing_day"] = true
	check(s.shops.unlocked("fest_landing_day"), "After Landing Day, Bram sells the moon banner.")
	s.events_seen.erase("refugee_night")
	check(not s.shops.unlocked("seen:refugee_night"), "The lantern waits for Refugee Night.")
	s.events_seen.append("refugee_night")
	check(s.shops.unlocked("seen:refugee_night"), "After Refugee Night, Bram sells the lantern.")
	# saved and loaded: the minerals stay in their cases
	s._save_game()
	await finish_game(s)
	var again = await game()
	check(again.museum_has(str(five[0])), "Minerals in the cases survive a save and reload.")
	await finish_game(again)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("CRAFTING GAPS QA: decor sources, recipes, rings, Mineralogy cases, statues, shop unlocks, reload; ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

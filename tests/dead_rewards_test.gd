extends SceneTree
# The dead rewards and items pass (11 Dec): the Spaceport kiosks the Chancellor's bundle lights, Sesska's clothes
# (a bonus each, and the Outfit slot drawn on you), the dehydrator, silver and gold crops in the artisan machines,
# and Rusk's two drinks that waited on "later".
#   godot --headless --script res://tests/dead_rewards_test.gd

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


func tab_ids(tabs: Array, name: String) -> Array:
	for t in tabs:
		if str(t[0]) == name:
			return (t[1] as Array).map(func(r): return str(r[0]))
	return []


func test() -> void:
	# --- data
	for input in ItemData.DEHYDRATOR:
		var out: String = str(ItemData.DEHYDRATOR[input]["makes"])
		check(ItemData.ITEMS.has(out), "%s is an item" % out)
		check(ShopData.value(out) > ShopData.value(input) * 5, "%s is worth more than the five that go in" % out)
		check(ItemData.artisan_good(out), "%s counts as an artisan good" % out)
		check(ShopData.pays("Jasper", out) == ShopData.value(out), "Jasper buys %s" % out)
	var found := false
	for r in ItemData.RECIPES:
		found = found or str(r["makes"]) == "dehydrator"
	check(found, "The dehydrator can be crafted")
	for id in ["knit_cap", "woven_scarf", "work_shirt", "woven_shawl", "station_coat", "silk_coat"]:
		check(not ShopData.RING_EFFECTS.get(id, {}).is_empty(), "%s does something" % id)
	for entry in ShopData.KIOSK_TRAVEL + ShopData.KIOSK_CRATE:
		check(ItemData.ITEMS.has(str(entry[0])), "The kiosks sell a real item: %s" % str(entry[0]))
	for entry in ShopData.STOCK["Rusk"]:
		check(str(entry[2]) != "later", "Rusk's %s isn't hidden for good" % str(entry[0]))

	file = "user://dead_rewards_%d.cfg" % Time.get_ticks_usec()
	var s = preload("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.creator.open = false
	s.creator.visible = false
	# This is an existing farmer using the wardrobe. A first-time look would
	# start the prologue during this test and quit halfway through the fade.
	s.creator.first_time = false
	s.welcomed = true
	s.me.sleeping = false

	# --- the kiosks
	var kiosks: Array = s.things.filter(func(t): return str(t.get("name", "")) in [s.KIOSK_SHUT, s.KIOSK_OPEN])
	check(kiosks.size() >= 4, "The Spaceport has its kiosks (%d)" % kiosks.size())
	check(kiosks.all(func(t): return str(t["name"]) == s.KIOSK_SHUT), "They're shut before the bundle")
	check(not s.hotel.station_fun().any(func(p): return str(p[0]) == "The Spaceport kiosks" and bool(p[2])), "Guests can't use them yet")
	s._custodian_fix("kiosks")
	check(kiosks.all(func(t): return str(t["name"]) == s.KIOSK_OPEN), "The bundle lights them")
	check(s.hotel.station_fun().any(func(p): return str(p[0]) == "The Spaceport kiosks" and bool(p[2])), "Hotel guests enjoy them")
	var a: Array = s.shops.kiosk_crate(10)
	var b: Array = s.shops.kiosk_crate(10)
	var c: Array = s.shops.kiosk_crate(11)
	check(a.size() == ShopData.KIOSK_DAILY, "A crate of %d a day" % ShopData.KIOSK_DAILY)
	check(a == b, "The same crate all day")
	check(a != c, "A new crate the next day")
	check(not a.any(func(e): return str(e[2]) == "everlight"), "No Everlight goods before you've been")
	s.events_seen.append("tidelight_arrival")
	var everlight := false
	for d in range(1, 40):
		everlight = everlight or s.shops.kiosk_crate(d).any(func(e): return str(e[2]) == "everlight")
	check(everlight, "Everlight goods once you've been")
	s.credits = 5000
	s._go_to("west", Vector2i(30, 30), false)
	s.shops.open("Kiosk")
	await process_frame
	check(s.shops.shop == "Kiosk", "A kiosk opens its shop")
	s.shops.on_action("buy1/ration")
	check(s._count("ration") >= 1, "You can buy from it")
	s.shops.shop = ""

	# --- Rusk's drinks
	check(not s.shops.unlocked("garden_dome"), "No cordial before the garden dome")
	s.story_flags["east_dome"] = true
	check(s.shops.unlocked("garden_dome"), "The cordial once the garden dome is back")

	# --- clothes
	s.appearance = s.maker.defaults()
	var chosen_top: int = int(s.appearance["tops"])
	var energy0: int = s._max_energy()
	s._give("station_coat", 1)
	s.shops.set_wearing({"outfit": "station_coat"})
	s.refresh_worn_look()
	check(s._max_energy() == energy0 + 25, "The station coat lengthens the energy bar")
	var worn: Dictionary = s.shown_look(s.worn_look())
	check(int(worn["tops"]) == 6 and str(worn["topColor"]) == "#3f6fb3", "The coat is drawn on you")
	check(int(s.appearance["tops"]) == chosen_top, "Your chosen top is kept underneath")
	s.shops.set_wearing({})
	check(int(s.shown_look(s.worn_look())["tops"]) == chosen_top, "Taking it off shows your own top again")

	var personal: Dictionary = s.maker.defaults(1)
	personal.merge({"hair": 9, "tops": 5, "bottoms": 4, "hairColor": "#152735", "topColor": "#b7892e"}, true)
	s.set_appearance(personal)
	var chosen: Dictionary = s.appearance.duplicate()
	var walk: PackedByteArray = s.player._sprite.texture.get_image().get_data()
	var action: PackedByteArray = s.player._action_body.texture.get_image().get_data()
	for item in ShopData.OUTFIT_LOOK:
		var fit: Array = ShopData.OUTFIT_LOOK[item]
		s._give(item, 1)
		s.shops.set_wearing({"outfit": item})
		s.refresh_worn_look()
		var expected := chosen.duplicate()
		expected.merge({"tops": int(fit[0]), "topColor": str(fit[1])}, true)
		check(s.shown_look(s.worn_look()) == expected, item + " only overrides the top and its dye")
		check(s.player._sprite.texture.get_image().get_data() == s.maker.sheet(expected).get_image().get_data(), item + " walk")
		check(s.player._action_body.texture.get_image().get_data() == s.maker.action_sheet(expected).get_image().get_data(), item + " actions")
		s._save_game()
		var cfg := ConfigFile.new()
		check(cfg.load(file) == OK and s.maker.tidy(cfg.get_value("game", "appearance", {})) == chosen, item + " preserves the saved look")
		s.shops.set_wearing({})
		s.refresh_worn_look()
		check(s.player._sprite.texture.get_image().get_data() == walk, item + " restores the chosen walk")
		check(s.player._action_body.texture.get_image().get_data() == action, item + " restores the chosen actions")
	check(not s.cutscene.running, "Changing outfits cannot start a cutscene")

	# --- the dehydrator, and silver crops in the machines
	s._go_to("agri", Vector2i(55, 57), false)
	var dry := place(s, "dehydrator")
	check(dry != "", "The dehydrator can be set down")
	var dry_t: Dictionary = s.placed_nodes[dry]["thing"]
	s._give("moon_peach", 3)
	s._give("moon_peach_gold", 2)
	hold(s, "moon_peach_gold")
	s._use_placed(dry_t)
	check(s.machines.has(dry) and str(s.machines[dry]["makes"]) == "dried_moon_peach", "Five peaches, gold ones too, go in")
	check(s._count("moon_peach") == 0, "All five are used")
	s._use_placed(dry_t)
	check(s._count("dried_moon_peach") == 0, "Not dried yet")
	s.day += 1
	s._use_placed(dry_t)
	check(s._count("dried_moon_peach") == 1, "Dried by the next morning")
	var keg := place(s, "fermenting_barrel")
	var keg_t: Dictionary = s.placed_nodes[keg]["thing"]
	s._give("sun_fig_silver", 1)
	hold(s, "sun_fig_silver")
	s._use_placed(keg_t)
	check(s.machines.has(keg) and str(s.machines[keg]["makes"]) == "sun_fig_wine", "A silver sun-fig goes in the barrel")

	# Joining creates the host's avatar before any later wardrobe changes
	# can refresh it. Capture that first pair of sheets in an offline load.
	s.shops.set_wearing({"outfit": "station_coat"})
	s.refresh_worn_look()
	var host = s.me
	var host_walk: PackedByteArray = s.player._sprite.texture.get_image().get_data()
	var host_actions: PackedByteArray = s.player._action_body.texture.get_image().get_data()
	check(host_walk != walk and host_actions != action, "The station coat is equipped before joining")
	s.link.take_guest_seat()
	check(host.avatar._sprite.texture.get_image().get_data() == host_walk, "A new guest sees the host's equipped coat")
	check(host.avatar._action_body.texture.get_image().get_data() == host_actions, "A new guest sees the coat during actions")
	check(not s.shops.wearing.has("outfit"), "The guest keeps their own outfit slot")

	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("DEAD REWARDS QA: kiosks, clothes, dehydrator, quality in machines, Rusk's drinks; ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

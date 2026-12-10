extends SceneTree
# The heart-event perks that do nothing yet (10 Dec, Zachary: "lets work on them 11. do what you can"). Checks the
# ones built: Zaas's Deep-Sea Sonar Lure, Quill's Xeno-Salve, Jasper's Parisian Bistro Menu, Ix'ali's Aegis, and the
# siblings' bees (Wildflower Honey, the Honey-Lavender Brioche, the Starlight Soufflé).
#   godot --headless --script res://tests/perk_effects_test.gd

const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const PerkData = preload("res://scripts/perk_data.gd")
const HotelScript = preload("res://scripts/hotel.gd")
const BridgeScript = preload("res://scripts/datapad_bridge.gd")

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


func deep_share(s, n: int) -> float:
	var f = s.fishing
	f.water = "lake"
	f.deep = true
	f.bait_used = []
	var deep := 0
	for i in n:
		var fish: String = f._pick_fish()
		if fish in ["lantern_eel", "abyssal_king_crab", "ancient_coelacanth"]:
			deep += 1
	return float(deep) / n


func test() -> void:
	file = "user://perk_effects_%d.cfg" % Time.get_ticks_usec()
	for id in ["deep_sea_sonar_lure", "xeno_salve", "parisian_bistro_menu", "star_knight_aegis", "wildflower_honey",
			"honey_lavender_brioche", "starlight_souffle", "green_thumb", "chitin_piercer_traps", "junior_scout_reports", "library_lore_compendium"]:
		check(bool(PerkData.PERKS[id]["works"]), "%s is marked working" % id)
	for id in ["xeno_salve", "aegis_helm", "aegis_plate", "aegis_greaves", "baguette", "pain_au_chocolat", "madeleines",
			"salade_nicoise", "vichyssoise", "tarte_tatin", "honey", "honey_lavender_brioche", "starlight_souffle", "bee_hive"]:
		check(ItemData.ITEMS.has(id), "%s is an item" % id)
		check(ShopData.VALUE.has(id), "%s has a value" % id)
	var s = await game()
	# the Sonar Lure: deep fish more often
	seed(7)
	var before: float = deep_share(s, 3000)
	s.story_flags["perk_deep_sea_sonar_lure"] = true
	seed(7)
	var after: float = deep_share(s, 3000)
	check(after > before * 1.8, "The sonar lure brings the deep fish up more often (%.3f -> %.3f)" % [before, after])
	# the Xeno-Salve: learned from Quill, made anywhere, every heart and all your energy
	var idx: int = ItemData.RECIPES.find_custom(func(r): return r.makes == "xeno_salve")
	check(idx >= 0, "There is a Xeno-Salve recipe")
	s._give("medpack", 1)
	s._give("chitin", 2)
	s._give("quartz", 1)
	check(not s.craft(idx), "The salve can't be made before Quill's 4")
	s.story_flags["perk_xeno_salve"] = true
	check(s.craft(idx) and s._count("xeno_salve") == 1, "The salve is made once learned")
	s.hp = 1
	s.energy = 1
	s._eat("xeno_salve")
	check(s.hp == s._max_hp() and s.energy == s._max_energy(), "The salve restores every heart and all energy")
	# the shops: Jasper's bistro dishes and Ix'ali's Aegis wait for the perks
	check(not s.shops.unlocked("perk:parisian_bistro_menu"), "No bistro menu before Jasper's 6")
	check(not s.shops.unlocked("perk:star_knight_aegis"), "No Aegis before Ix'ali's 6")
	s.story_flags["perk_parisian_bistro_menu"] = true
	s.story_flags["perk_star_knight_aegis"] = true
	check(s.shops.unlocked("perk:parisian_bistro_menu") and s.shops.unlocked("perk:star_knight_aegis"), "The perks open the shops' new stock")
	var sold := {}
	for who in ["Jasper", "Ix'ali"]:
		for e in ShopData.STOCK[who]:
			sold[str(e[0])] = str(e[2])
	for id in ["tarte_tatin", "baguette", "aegis_plate", "aegis_helm", "aegis_greaves"]:
		check(str(sold.get(id, "")).begins_with("perk:"), "%s is sold behind its perk" % id)
		check(int(ShopData.VALUE[id]) < int(ShopData.STOCK["Jasper" if not id.begins_with("aegis") else "Ix'ali"].filter(func(e): return e[0] == id)[0][1]), "%s costs more than it sells for" % id)
	var def_before: int = s.shops.defence()
	s._give("aegis_helm", 1)
	s._give("aegis_plate", 1)
	s._give("aegis_greaves", 1)
	s.shops.set_wearing({"head": "aegis_helm", "armor": "aegis_plate", "boots": "aegis_greaves"})
	check(s.shops.defence() - def_before == 8, "The full Aegis gives 8 defence (got %d)" % (s.shops.defence() - def_before))
	# the bees: the perk sends two hives by letter and teaches the hive plans; a hive makes honey every 3 days
	check(HotelScript.lunch_score("starlight_souffle") > HotelScript.lunch_score("space_bourguignon"), "The soufflé beats the bourguignon at lunch")
	s.story_flags["perk_wildflower_honey"] = true
	s.story_flags["perk_honey_lavender_brioche"] = true
	s.story_flags["perk_starlight_souffle"] = true
	s._perk_unlocks()
	check(s.mail_due.has("siblings_hives"), "The hives' letter is on its way")
	check(s.shops.known_recipes.has("honey_lavender_brioche") and s.shops.known_recipes.has("starlight_souffle"), "The honey dishes are known")
	s._go_to("east", Vector2i(30, 30), false)
	s._give("bee_hive", 1)
	var t0 := Vector2i(-1, -1)
	var why := "no open tile found"
	for y in range(5, 60):
		for x in range(5, 80):
			if s.place_blocked("bee_hive", Vector2i(x, y)) == "":
				t0 = Vector2i(x, y)
				why = ""
				break
		if why == "":
			break
	print("hive in the garden dome: ", "ok" if why == "" else why)
	var key := ""
	if why == "":
		key = s.place_piece("bee_hive", t0)
		s._hive_start(key, "east", s.placed_nodes[key]["thing"]["pos"])
	else:
		s._go_to("agri", Vector2i(55, 57), false)
		key = s.place_piece("bee_hive", Vector2i(52, 56))
		s._hive_start(key, "agri", s.placed_nodes[key]["thing"]["pos"])
	check(s.machines.has(key) and str(s.machines[key]["makes"]) == "honey", "A set-down hive starts making honey (%s)" % why)
	var at: Vector2 = s.placed_nodes[key]["thing"]["pos"]
	var honey0: int = s._count("honey")
	s._hive_use(key, "east", at)
	check(s._count("honey") == honey0, "No honey before it's ready")
	s.day += 3
	s.minutes = 6 * 60 + 1
	s._hive_use(key, "east", at)
	check(s._count("honey") == honey0 + 1, "Honey after three days")
	# Green Thumb: a day sooner, and crops ship for more
	var pay0: int = s.ship_each("star_tomato")
	var tile := Vector2i(999, 999)
	s.farm[tile] = {"crop": "star_tomato", "age": 0, "watered": s.day}
	s.story_flags["perk_green_thumb"] = true
	s._grow_crops()
	check(int(s.farm[tile]["age"]) == 2, "Green Thumb: the first watered night counts twice")
	s.farm[tile]["watered"] = s.day
	s._grow_crops()
	check(int(s.farm[tile]["age"]) == 3, "Green Thumb: later nights count once")
	s.farm.erase(tile)
	check(s.ship_each("star_tomato") > pay0, "Green Thumb: crops ship for more (%d -> %d)" % [pay0, s.ship_each("star_tomato")])
	# Chitin-Piercer Traps: shelled creatures, and the morning catch once the caverns are open
	check(s._shelled("bug") and not s._shelled("gloamhound"), "Bugs have shells; gloamhounds don't")
	s.story_flags["perk_chitin_piercer_traps"] = true
	s.caverns_open = false
	check(s._trap_catch() == "", "No catch before the caverns open")
	s.caverns_open = true
	var shells0: int = s._count("chitin")
	check(s._trap_catch() != "" and s._count("chitin") > shells0, "The traps catch bug shells overnight")
	# Junior Scout Reports: a rich vein is a rare find, a copper one isn't, and a cut-out one goes off the report
	var area: String = s.current_area
	var before_n: int = BridgeScript.scout_finds(s, area).size()
	s._add_node("gold_ore", area, Vector2i(2, 2), 1, false)
	s._add_node("copper_ore", area, Vector2i(3, 2), 1, false)
	check(BridgeScript.scout_finds(s, area).size() == before_n + 1, "The scouts mark the gold vein, not the copper")
	s.ore_nodes[s.ore_nodes.size() - 2]["hits"] = 0
	check(BridgeScript.scout_finds(s, area).size() == before_n, "A cut-out vein leaves the report")
	# the Grand Hotel Inspection: notice the Monday before, three days of marks, a verdict the Monday after
	var h = s.hotel
	h.stage = 1
	h.first_guests_day = 5
	s.day = 40
	h.new_day()
	check(h.inspection_day >= 5 + HotelScript.INSPECTION_AFTER and (h.inspection_day - 1) % 7 == 4, "The inspection is a year on, on a Friday (day %d)" % h.inspection_day)
	h._inspect_say = []
	s.day = h.inspection_day - 4
	h.new_day()
	check(not h._inspect_say.is_empty(), "S.A.R.A. hears he's coming on the Monday before")
	h._inspect_say = []
	h.rating = 4.0
	h.guests_served = 80
	for d in 3:
		s.day = h.inspection_day + d
		check(h.inspecting(), "He's staying on day %d" % s.day)
		h.guests = [{"room": "x", "score": 3.4, "mood": "Happy"}]
		h.lunch_dish = "starlight_souffle"
		h.lunch_today = {"dish": "starlight_souffle", "served": 1, "short": 0}
		h._inspector_day()
	check(h.inspection_mark() >= HotelScript.INSPECTION_PASS, "With the soufflé his mark passes (%.2f)" % h.inspection_mark())
	var pay_before: int = h.base_pay()
	var money0: int = int(s.credits)
	s.day = h.inspection_day + 3
	h.new_day()
	check(h.accredited and int(s.credits) > money0 and h.base_pay() > pay_before, "Accredited: a purse and better pay")
	# and without the soufflé, the same stay falls short; he comes back a year on
	var h2 = HotelScript.new()
	h2.world = s
	h2.rating = 4.0
	h2.inspector_days = [3.4, 3.4, 3.4]
	check(h2.inspection_mark() < HotelScript.INSPECTION_PASS, "Without the soufflé the same stay doesn't pass (%.2f)" % h2.inspection_mark())
	h2.free()
	# Junior Scout Reports: extra caches on cavern floors, with the caverns' own finds
	s.story_flags["perk_junior_scout_reports"] = true
	var with_cache := 0
	for n in range(2, 14):
		s._enter_cavern(n)
		for t in s.things:
			if str(t.get("kind", "")) == "ore" and str(t.get("area", "")) == s.current_area and t.has("node") \
					and int(t["node"]) < s.ore_nodes.size() and str(s.ore_nodes[int(t["node"])]["item"]) == "sun_cache":
				with_cache += 1
				break
	check(with_cache >= 1, "The scouts' caches turn up on some cavern floors (%d of 12)" % with_cache)
	var bag0: int = 0
	for id in s.items:
		bag0 += int(s.items[id])
	s._cache_finds(Vector2(100, 100))
	var bag1: int = 0
	for id in s.items:
		bag1 += int(s.items[id])
	check(bag1 > bag0, "A cavern cache gives its finds")
	# the lore codexes: one of the place's kind at a time, Owen's letters at six and twelve, the Lore page
	var CodexData = load("res://scripts/codex_data.gd")
	check(CodexData.ORDER.size() == CodexData.CODEXES.size(), "Every codex is in the order")
	s.codexes_found = []
	var got_ids: Array = []
	for i in 6:
		var id: String = s._codex_chance("cavern", 1.0, Vector2(10, 10))
		if id != "":
			got_ids.append(id)
	check(got_ids.size() == 3 and s._codex_chance("cavern", 1.0, Vector2.ZERO) == "", "The caverns' three codexes, each once")
	for id in CodexData.ORDER:
		s._codex_found(id)
	check(s.mail_due.has("owen_codex_half") and s.mail_due.has("owen_codex_all") and s._flag("codexes_complete"), "Owen writes at six and at twelve")
	s.story_flags["perk_library_lore_compendium"] = true
	s.datapad.open_page("Lore")
	await process_frame
	check(str(s.datapad.pad.page) == "Lore", "The Lore page opens (on %s)" % str(s.datapad.pad.page))
	check(s.datapad.pad.lore_log.size() == CodexData.ORDER.size() and bool(s.datapad.pad.lore_open), "The Lore page lists every codex")
	s._save_game()
	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PERK EFFECTS QA: sonar lure, xeno-salve, bistro menu, aegis, bees, green thumb, traps, scouts, caches, inspection, codexes; ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

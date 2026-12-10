extends SceneTree
# The heart-event perks that do nothing yet (10 Dec, Zachary: "lets work on them 11. do what you can"). Checks the
# four built now: Zaas's Deep-Sea Sonar Lure, Quill's Xeno-Salve, Jasper's Parisian Bistro Menu, Ix'ali's Aegis.
#   godot --headless --script res://tests/perk_effects_test.gd

const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const PerkData = preload("res://scripts/perk_data.gd")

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
	for id in ["deep_sea_sonar_lure", "xeno_salve", "parisian_bistro_menu", "star_knight_aegis"]:
		check(bool(PerkData.PERKS[id]["works"]), "%s is marked working" % id)
	for id in ["xeno_salve", "aegis_helm", "aegis_plate", "aegis_greaves", "baguette", "pain_au_chocolat", "madeleines",
			"salade_nicoise", "vichyssoise", "tarte_tatin"]:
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
	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PERK EFFECTS QA: sonar lure, xeno-salve, bistro menu, aegis; ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)

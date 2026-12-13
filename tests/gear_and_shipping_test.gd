extends SceneTree
# Exercise both ways to equip, the visible action layers, and the harvest
# reward across a real save. No existing profile is read or overwritten.

const Items := preload("res://scripts/item_data.gd")
const Store := preload("res://scripts/shop_data.gd")

var file := "user://gear_market_%d.cfg" % Time.get_ticks_usec()
var failures: Array[String] = []
var game
var pad


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)


func start() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = file
	root.add_child(game)
	await process_frame
	game.title.open = false
	game.creator.open = false
	game.creator.first_time = false
	game.welcomed = true
	game.me.sleeping = false
	pad = game.datapad.pad


func close() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.queue_free()
	for frame in 4:
		await process_frame


func appearance() -> Array:
	return [game.player.front_sheet().get_image().get_data(),
			game.player._action_body.texture.get_image().get_data()]


func dress(pieces: Dictionary) -> void:
	game.datapad._on_equipment_changed(pieces)
	check(pad.equipment == pieces and game.shops.wearing == pieces, "Equipped pieces " + str(pieces))
	check(pad.extra_textures.equipped_player.atlas == game.player.front_sheet(), "Updated portrait")
	check(pad.player_stats.energy == game._max_energy() and game.max_energy == game._max_energy(), "Current energy limit")
	check(pad.player_stats.defence == game.shops.defence(), "Displayed defence")


func shopping() -> void:
	var shop = game.shops
	game.credits = 5000
	for who in ["Sesska", "Ix'ali"]:
		shop.open(who)
		if who == "Sesska":
			var old_money: int = game.credits
			for locked in ["silk_coat", "straw_hat"]:
				shop.on_action("buy1/" + locked)
				check(game.credits == old_money and game._own(locked) == 0, locked + " locked")
			game.story_flags["sesska_cavern_silk"] = true
			shop.refresh()
		for entry in Store.STOCK[who]:
			var id := str(entry[0])
			if not Store.WEAR.has(id) or id.begins_with("aegis_") or id == "straw_hat":
				continue
			var old_money: int = game.credits
			check(shop._buy_rows(who).any(func(row): return row[0] == id), "Available from " + who + " " + id)
			shop.on_action("buy1/" + id)
			check(game._own(id) == 1 and game.credits == old_money - int(entry[1]), "Buy one " + id)
	pad.show_page("Inventory")
	game.datapad.sync(false)


func equipment() -> void:
	var chosen: Dictionary = game.appearance.duplicate()
	var normal := appearance()
	var energy0: int = game._max_energy()
	var wear := {}
	for id in Store.WEAR:
		var slot := str(Store.WEAR[id][0])
		if slot == "ring" or id == "straw_hat":
			continue
		if game._own(id) == 0:
			game._give(id, 1)
		dress({slot: id})
		var equipped := appearance()
		check(equipped[0] != normal[0] and equipped[1] != normal[1], "Walk and actions show " + id)
		check(game._own(id) == 0 and game.appearance == chosen, "Separate bag and base look " + id)
		for effect in Store.RING_EFFECTS.get(id, {}):
			check(is_equal_approx(game.ring_bonus(effect), float(Store.RING_EFFECTS[id][effect])), id + " bonus " + effect)
		dress({})
		check(game._own(id) == 1 and appearance() == normal, "Remove " + id)
	for id in ["hard_hat", "padded_vest", "work_boots"]:
		pad.item_selection = id
		pad._activate("wear")
		wear[Store.WEAR[id][0]] = id
		check(game.shops.wearing == wear and game._own(id) == 0, "Equip selected " + id)
	var armoured := appearance()
	check(pad.player_stats.defence == 4, "4 defence")
	pad._activate("armour_visibility")
	check(appearance() == normal and game.shops.defence() == 4 and pad.armour_hidden, "Only the visuals are hidden")
	pad._activate("armour_visibility")
	check(appearance() == armoured, "Restored armour")
	wear.hat = "woven_scarf"
	dress(wear)
	check(game.worn_look().get("worn_head") == "hard_hat", "Scarf fits around helmet")
	wear.hat = "knit_cap"
	wear.outfit = "station_coat"
	dress(wear)
	check(not game.worn_look().has("worn_head"), "Hat replaces helmet visually")
	check(game._max_energy() == energy0 + 40 and game.shops.defence() == 4, "Clothes and armour stack")
	game.energy = game._max_energy()
	pad._activate("gear/hat")
	pad._activate("modal/remove")
	check(game._own("knit_cap") == 1 and game.energy == energy0 + 25, "Unequip and cap energy")
	pad._activate("gear/hat")
	pad._activate("modal/wear/knit_cap")
	check(game.energy == energy0 + 25 and game.max_energy == energy0 + 40, "Re-equipping cannot heal")
	dress({})


func shipping() -> void:
	var crop := "crater_potato"
	var gold := Items.with_quality(crop, 2)
	var silver := Items.with_quality(crop, 1)
	game.shops.open("Jasper")
	game._give(crop, 105)
	game._give(gold, 2)
	game._give(silver, 2)
	var before: int = game.credits
	game.shops.on_action("sellall/" + crop)
	check(game.credits == before + 105 * Store.pays("Jasper", crop), "Counter price and count")
	check(game.crops_shipped() == 0 and game._own("straw_hat") == 0, "No counter sales count")
	check(game._own(gold) == 2 and game._own(silver) == 2, "Selling plain leaves premium produce")
	game._give(crop, 95)
	game.ship_slot(game.slots.find(crop))
	check(game.shipping == {crop: 95} and game._own(gold) == 2 and game._own(silver) == 2, "Exact crate grade")
	game.unship_last()
	game._collect_shipping()
	check(game.crops_shipped() == 0 and game._own(crop) == 95, "Withdrawal never counts")
	for other in ["resin", "flour", "pickled_crater_potato", "moon_peach_wine"]:
		game._give(other, 4)
	dress({"armor": "aegis_plate"})
	game._ship_all()
	check(not game.shipping.has("aegis_plate"), "Worn armour stays out of the crate")
	var value: int = game._shipping_value()
	check(game.shipping.get(gold) == 2 and game.shipping.get(silver) == 2, "Ship all keeps grades")
	before = game.credits
	game._collect_shipping()
	check(game.credits == before + value and game.crops_shipped() == 99, "Only raw crops count")
	check(not game.shops.unlocked("straw_hat") and game._own("straw_hat") == 0, "99 crops")
	game._give("moon_peach", 1)
	game._ship("moon_peach", 400)
	check(game.shipping.get("moon_peach") == 1 and game.crops_shipped() == 99, "Pending until paid")
	game._save_game()
	await close()
	await start()
	check(game.crops_shipped() == 99 and game.shipping.get("moon_peach") == 1, "Outstanding shipment survives")
	game._collect_shipping()
	game.datapad.show_recap(1, [], 0, game.credits, 0)
	check(pad.recap_straw_hat, "Day summary keeps the earned hat visible")
	game.datapad.close_recap()
	game._collect_shipping()
	check(game.crops_shipped() == 100 and game._own("straw_hat") == 1, "One hat on the hundredth crop")
	game.shops.open("Sesska")
	check(game.shops._price("straw_hat") > 0, "Sesska has replacements")
	pad.show_page("Inventory")
	dress({"hat": "straw_hat", "boots": "sunstride_boots", "armor": "aegis_plate"})
	pad._activate("armour_visibility")
	var last := appearance()
	game._save_game()
	await close()
	await start()
	check(game.armour_hidden() and game.shops.defence() == 6 and appearance() == last, "Cosmetics and armour reload")
	check(game.shops.wearing.get("hat") == "straw_hat" and game._own("straw_hat") == 0, "No duplicate on reload")
	check(game.crops_shipped() == 100 and game.appearance.hair == 11, "Hairstyle and total reload")
	var host = game.me
	game.link.take_guest_seat()
	game._check_straw_hat()
	check(not game.armour_hidden() and game._own("straw_hat") == 1, "Co-op shares the milestone and keeps personal settings")
	check(host.avatar._sprite.texture.get_image().get_data() == last[0], "Guest sees host's hat")


func run() -> void:
	await start()
	var look: Dictionary = game.maker.defaults(1)
	look.hair = 11
	game.set_appearance(look)
	shopping()
	equipment()
	await shipping()
	await close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Equipment, outfits, visibility, quality grades, shipping, saves and co-op. Failures ", failures.size())
	quit(0 if failures.is_empty() else 1)

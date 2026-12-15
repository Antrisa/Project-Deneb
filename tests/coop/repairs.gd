extends "res://tests/coop/session.gd"
## S.A.R.A. shares one budget and a set of construction orders. Each
## buyer brings their own materials, even if both live in one flat.

const FLATS := ["aptPlayer", "aptCoop"]
const SUPPLIES := ["hardwood", "steel_bar", "glass_pane"]


func stock(expected: Array, label: String):
	for i in SUPPLIES.size():
		var item: String = SUPPLIES[i]
		check(world._own(item) == expected[i], label + " " + item)
		check(world.slots.has(item) == (expected[i] > 0), label + " slot " + item)


func click_order(id: String):
	var page = world.repair_view
	page.open_at(id)
	check(world.can_pay_repair(id), "can order " + id)
	page._click("pay", Vector2.ZERO, MOUSE_BUTTON_LEFT)
	var balance: int = world.credits
	page._click("pay", Vector2.ZERO, MOUSE_BUTTON_LEFT)
	check(world.credits == balance, "second click is free")
	if not host:
		check(world.link._outstanding == 1, "one pending order")


func simultaneous(id: String, key: String):
	# Hold incoming packets until both clicks have been sent. All game
	# data still uses the actual connection, regardless of frame rates.
	multiplayer_poll = false
	await barrier(key + "Visit")
	click_order(id)
	world.link._send_changes()
	await barrier(key + "Paid")
	multiplayer_poll = true
	await until(func(): return world.link._outstanding == 0, key + " settled")
	await barrier(key + "Received")
	check(not world.repair_view.message.is_empty(), key + " receipt")
	world.repair_view.close()


func sleep_to_morning():
	var today: int = world.day
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day == today + 1, "both slept")
	else:
		await scene_changed
		game()
	await until(func(): return world.link.together() and world.datapad.pad.page == "Recap", "morning")
	check(world.day == today + 1, "one new day")
	check(world.current_area == world.flat_key(world.my_flat()), "awake in current layout")
	world.datapad.pad.show_page("HUD")
	await barrier("Next" + str(today))


func run():
	await connect_both()
	if host:
		world.credits = 30000
		world.leviathan_slain = true
		world.link._send_changes()
	await until(func(): return world.credits == 30000 and world.leviathan_slain, "ready")
	for i in SUPPLIES.size():
		world._give(SUPPLIES[i], [70, 30, 10][i] - world._own(SUPPLIES[i]))
	stock([70, 30, 10], "before")
	await simultaneous("home_master", "Beds")
	await until(func(): return world.credits == 10000, "two orders paid")
	for base in FLATS:
		check(world._flat_building(base) == 1, base + " master bedroom on order")
	check(world.home_work_days("home_master") == 3, "three days to finish")
	check(world.repair_state("home_child") == "locked", "no second room yet")
	stock([30, 20, 6], "one bedroom")
	if host:
		var saved := ConfigFile.new()
		check(saved.load(world.save_path) == OK, "saved on payment")
		check(saved.get_value("game", "credits") == 10000, "both payments saved")
		check(saved.get_value("home", "works") == world.flat_works, "both orders saved")
		var guest: Dictionary = saved.get_value("coop", "players")[world.players[other_id].uuid]
		for i in SUPPLIES.size():
			check(guest.items[SUPPLIES[i]] == [30, 20, 6][i], "guest inventory saved " + SUPPLIES[i])
	await simultaneous("ponds", "Water")
	check(world.station_due.count("ponds") == 1, "one pond repair")
	check(world.credits == 8000, "one shared pond invoice")
	check(world.ledger[world.repair_account("home_master")] == -10000, "my own room on ledger")
	check(world.ledger.get(world.repair_account("ponds"), 0) == (-2000 if host else 0), "one payer")
	for night in 3:
		await sleep_to_morning()
		check(world.repair_state("ponds") == "open", "springs open")
		check(world.credits == 8000, "balance on reload")
		check(world.home_work_days("home_master") == 2 - night, "days remaining")
		stock([30, 20, 6], "next day")
		for base in FLATS:
			check(world.flat_level(base) == (1 if night == 2 else 0), base + " finished on schedule")
			check((world.flat_key(base) != base) == (night == 2), base + " uses the right floor")

	# A different purchase has just used most of the money. The guest's
	# order must fail cleanly even if their page still shows enough.
	if host:
		world.credits = 60000
		world.link._send_changes()
	await until(func(): return world.credits == 60000, "second budget")
	multiplayer_poll = false
	await barrier("OldQuote")
	if host:
		world._money(-50000, "Test expense")
		world.link._send_changes()
	else:
		click_order("home_child")
	await barrier("OldQuoteSent")
	multiplayer_poll = true
	await until(func(): return world.link._outstanding == 0 and world.credits == 10000, "refund")
	stock([30, 20, 6], "short of money")
	check(world._flat_building("aptCoop") == 0, "no unpaid work")
	world.repair_view.close()
	await barrier("Reconciled")

	# Order the same job on a shared home. There is enough for two.
	if host:
		world._money(50000, "Test expense")
		world.coop_bond[world._bond_key(other_id)] = {"flat": "aptPlayer", "pair": true}
		world.link._send_changes()
	await until(func(): return world.bond_flat() == "aptPlayer" and world.credits == 60000, "sharing")
	await simultaneous("home_child", "Shared")
	check(world._flat_building("aptPlayer") == 2 and world._flat_building("aptCoop") == 0, "shared job")
	check(world.credits == 30000, "one bill for shared home")
	stock([0, 0, 0] if host else [30, 20, 6], "shared job")
	await barrier("Settled")
	if host:
		world.coop_bond.clear()
		world.link._send_changes()
	await until(func(): return world.bond_flat() == "", "back to separate homes")
	await barrier("LightsOut")
	if not host:
		click_order("home_child")
		world.repair_view.close()
	await sleep_to_morning()
	check(world.credits == 0 and world.home_work_days("home_child") == 2, "last order before sleep")
	stock([0, 0, 0], "final inventory")
	for base in FLATS:
		check(world._flat_building(base) == 2, base + " job saved")
	if OS.is_debug_build():
		if not host:
			world._debug_flat_works()
		await until(func(): return world.flat_works.aptCoop.done == world.day + 1, "guest room shortcut")
		check(world.flat_works.aptPlayer.done == world.day + 2, "host room on original schedule")
		await barrier("Shortcut")
	await finish()

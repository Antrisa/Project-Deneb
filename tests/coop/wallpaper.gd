extends "res://tests/coop/session.gd"
## Run both people's renovations inside the same 250 ms sync interval.
## Move through the actual inventory path and inspect both shader materials.

const Style = preload("res://scripts/home_style_data.gd")


func roll(item: String):
	world.selected = world.slots.find(item)
	check(world._selected_use() == "paper" and world._own(item) > 0, "in hand " + item)
	world._use_tool()


func version(flat: String, room: String, id: int):
	for name in world.area_nodes:
		if world.flat_base(name) != flat:
			continue
		var sprite = world.area_nodes[name].paper
		var idx := Style.ROOM_KINDS.find(room) + 1
		var sheet = sprite.material.get_shader_parameter("room%d" % idx)
		check(sheet == float(id), "%s room %s paper %d" % [name, room, id])
		if id >= 0:
			check(sprite.visible, name + " displays paper")


func matches(flat: String, room: String, id: int) -> bool:
	var rooms: Dictionary = world.home_paper.get(flat, {})
	if id < 0:
		return not rooms.has(room)
	return rooms.get(room) == Style.PAPERS[id]


func run():
	await connect_both()
	var flat := "aptPlayer" if host else "aptCoop"
	var partner := "aptCoop" if host else "aptPlayer"
	world._go_to(flat, Vector2i(14, 17), false)
	for paper in Style.PAPERS:
		world._give(paper, 3)
	check(world.my_flat() == flat and world._paper_room() == "o", "in my living room")
	await barrier("FirstRoll")
	roll(Style.PAPERS[0 if host else 1])
	world.link._send_changes()
	await barrier("FirstChanged")
	await until(func(): return matches("aptPlayer", "o", 0) and matches("aptCoop", "o", 1), "both homes")
	await until(func(): return world.link._outstanding == 0, "both rolls paid")
	for test in [["aptPlayer", 0], ["aptCoop", 1]]:
		check(matches(test[0], "o", test[1]), "both rolls kept in " + test[0] + " " + str(world.home_paper))
		version(test[0], "o", test[1])
	await barrier("BothFirst")
	world._go_to(partner, Vector2i(14, 17), false)
	roll(Style.PAPERS[2])
	check(world._own(Style.PAPERS[2]) == 3, "cannot replace the other player's walls")
	check(matches(partner, "o", 1 if host else 0), "other player's paper intact")
	var mine := 0 if host else 1
	check(world._own(Style.PAPERS[mine]) == 2, "charged for my own paper only")
	world._go_to(flat, Vector2i(14, 17), false)
	await barrier("Swap")
	roll(Style.PAPERS[2])
	await until(func(): return matches("aptPlayer", "o", 2) and matches("aptCoop", "o", 2), "both swaps")
	await until(func(): return world.link._outstanding == 0, "rolls returned")
	check(world._own(Style.PAPERS[2]) == 2 and world._own(Style.PAPERS[mine]) == 3, "swap returns the old paper")
	version(flat, "o", 2)
	version(partner, "o", 2)
	await barrier("Strip")
	roll(Style.PAPERS[2])
	await until(func(): return matches("aptPlayer", "o", -1) and matches("aptCoop", "o", -1), "both down")
	await until(func(): return world.link._outstanding == 0, "both sheets returned")
	check(world._own(Style.PAPERS[2]) == 3, "no rolls lost on removal")
	version(flat, "o", -1)
	version(partner, "o", -1)

	await barrier("HomeTogether")
	if host:
		world.coop_bond[world._bond_key(other_id)] = {"flat": "aptPlayer", "pair": true}
	await until(func(): return world.bond_flat() == "aptPlayer", "sharing a flat")
	world._go_to("aptPlayer", Vector2i(14, 17) if host else Vector2i(10, 6), false)
	check(world._paper_room() == ("o" if host else "h"), "different rooms in our shared flat")
	await barrier("SameFlat")
	roll(Style.PAPERS[0 if host else 3])
	await until(func(): return matches("aptPlayer", "o", 0) and matches("aptPlayer", "h", 3), "shared rooms")
	await until(func(): return world.link._outstanding == 0, "first rooms done")
	version("aptPlayer", "o", 0)
	version("aptPlayer", "h", 3)
	# The host just changed the wall. Issue the guest request with the
	# earlier view of it, as if the player was one round trip away.
	await barrier("SameWall")
	if host:
		roll(Style.PAPERS[1])
		check(world._own(Style.PAPERS[0]) == 3, "host got the first roll back")
	await barrier("NewRoll")
	if not host:
		world._give(Style.PAPERS[2], -1)
		world.link.request_paper("aptPlayer", "o", Style.PAPERS[0], Style.PAPERS[2])
		await until(func(): return world.link._outstanding == 0, "race refunded")
		check(world._own(Style.PAPERS[2]) == 3 and world._own(Style.PAPERS[0]) == 3, "no loss and no double refund")
	await barrier("Resolved")
	await until(func(): return matches("aptPlayer", "o", 1), "latest valid wall")
	version("aptPlayer", "o", 1)
	version("aptPlayer", "h", 3)
	# Settle the guest's last swap before saving the bag for tomorrow.
	await barrier("Bed")
	var today: int = world.day
	world.datapad.pad.show_page("HUD")
	world._go_to("aptPlayer", Vector2i(10, 6), false)
	if not host:
		roll(Style.PAPERS[2])
		check(world.link._outstanding == 1, "one guest swap to settle at bedtime")
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day > today, "next morning")
	else:
		await scene_changed
		game()
	await until(func(): return world.link.together() and world.datapad.pad.page == "Recap", "after load")
	for id in 4:
		var used := (id == 1 if host else id == 2)
		check(world._own(Style.PAPERS[id]) == (2 if used else 3), "morning inventory " + Style.PAPERS[id])
	check(matches("aptPlayer", "o", 1) and matches("aptPlayer", "h", 2), "last edit saved")
	version("aptPlayer", "o", 1)
	version("aptPlayer", "h", 2)
	await finish()

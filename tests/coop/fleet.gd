extends "res://tests/coop/session.gd"

const Ships = preload("res://scripts/ship_data.gd")


func run():
	await connect_both()
	var b = world.battle
	# Advance only the chosen crew and drones. Leave network updates on the regular clock.
	b.set_process(false)
	for leg in 2:
		var fighter = host == (leg == 0)
		var other = "covered_fighter" if leg == 0 else "seedship_hymn"
		var mine = "starter" if fighter else other
		var theirs = other if fighter else "starter"
		var spec = Ships.ship_def(mine)
		world.active_ship = mine
		world.ship_weapons = spec.weapons.duplicate()
		var encounter = {"coop": true, "enemy": "terran_patrol_rabble", "seed": 306 + leg,
			"player_ship": mine, "player_def": spec, "crew": [], "drones": ["repair_drone"]}
		if leg == 0:
			encounter.crew.append({"name": "Freya", "kind": "freya", "room": "weapons"})
		await barrier("setup%d" % leg)
		b.start(encounter, Callable(), spec.hull)
		await until(func(): return b.partner_ship.has("rooms"), "received partner ship")
		var expected = Ships.build(Ships.ship_def(theirs))
		check(b.coop and b.coop_host == host, "battle roles")
		check(b.partner_ship.rooms == expected.rooms and b.partner_ship.doors == expected.doors, "identical room and door coordinates")
		check(b.partner_tex.interior.get_size() == expected.size * expected.art_scale, "partner deck scale")
		check(b.partner_tex.frame.get_size() == b.partner_tex.interior.get_size(), "partner deck frame")
		check(b.foe.art.ends_with("hull_rabble.png"), "pirate paint")
		b.my_crew[0].target = "engines"
		if fighter:
			b.sys.shields.damage = 1
			b.send_drone("shields")
		for step in 2000:
			b._move_person(b.my_crew[0], b.me_ship, "me", 1.0 / 60.0, true)
			if fighter:
				b._move_drone(1.0 / 60.0)
		check(b.my_crew[0].room == "engines", "pilot reached engines")
		if fighter:
			check(b.drone_room == "shields" and b.sys.shields.damage == 0, "drone reached wing and repaired shields")
		b.me_ship.door_list[0].open = true
		await barrier("moved%d" % leg)
		# Keep both peers transmitting even after the first packet arrives.
		var limit := Time.get_ticks_msec() + 1600
		while Time.get_ticks_msec() < limit:
			b._coop_frame(root.get_process_delta_time())
			await process_frame
		check(b.partner.get("crew", []).size() > 0 and b.partner.crew[0].room == "engines", "received partner pilot")
		if leg == 0:
			var post = b._room(b.partner_ship.rooms, "weapons")
			check(b.partner.crew.size() == 2 and b.partner.crew[1].cell == post.console.desk and b.partner.crew[1].pos == b._station_spot(post, b.partner_ship), "received partner gunner at wall console")
		check(b.partner_ship.door_list[0].open, "received partner door")
		if not fighter:
			check(b.partner.get("drone_room","") == "shields" and b.partner.sys.shields.damage == 0, "received repair state")
		check(b.partner_in and world.link.together(), "link stayed up")
		await barrier("received%d" % leg)
		b.close()
		await barrier("closed%d" % leg)
	# Swap operator roles so both directions carry attack drones and boarders.
	for leg in 2:
		var boarding = host == (leg == 0)
		var attack = "laser_drone" if leg == 0 else "ion_drone"
		var payload = "boarding_drone" if boarding else attack
		world.active_ship = "starter"
		world.ship_weapons = Ships.STARTER.weapons.duplicate()
		world.drone_parts = 3
		await barrier("launch%d" % leg)
		b.start({"coop": true, "enemy": "rabble_cutter", "seed": 480 + leg, "player_ship": "starter",
			"player_def": Ships.STARTER, "crew": [], "drones": [payload]}, Callable(), Ships.STARTER.hull)
		await until(func(): return b.partner_ship.has("rooms"), "both fighters ready")
		b._launch_drone(0)
		if boarding:
			check(b.drone_aim == 0, "waiting for a boarding target")
			b._launch_boarder(0, "weapons")
		for step in 100:
			b._move_pods(1.0 / 60.0)
			b._drones_tick(1.0 / 60.0)
		check(world.drone_parts == 2, "one part spent on launch")
		var limit := Time.get_ticks_msec() + 1600
		while Time.get_ticks_msec() < limit:
			b._coop_frame(root.get_process_delta_time())
			await process_frame
		if boarding:
			var drones = b.partner.get("cdrones", [])
			check(drones.size() == 1 and drones[0][3] == attack, "partner orbit " + attack)
		else:
			var crew = b.partner.get("crew", [])
			check(crew.size() == 2 and crew[1].get("drone", false) and crew[1].ship == "foe" and crew[1].room == "weapons", "partner drone boarded weapons")
		check(b.partner_in and world.link.together(), "linked after launch")
		await barrier("landed%d" % leg)
		b.close()
		await barrier("ended%d" % leg)
	await finish()

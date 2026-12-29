extends "res://tests/coop/session.gd"


func run():
	await connect_both()
	var other = world.players[other_id]
	world._go_to("aptPlayer", Vector2i(7 if host else 9, 7), false)
	await until(func(): return other.area == world.current_area, "both in apartment")
	other.avatar.set_process(false)
	var pad = world.datapad.pad
	for id in ["sword", "precursor_sword", "spear", "precursor_spear"]:
		var amount = world._blade_damage(id)
		check(
			pad.catalog[id][3].begins_with("%d base damage." % amount),
			"actual inventory value " + id
		)
	for n in 2:
		var local = host == (n == 0)
		var figure = world.player if local else other.avatar
		var before = world.energy
		var soil = world.farm.duplicate(true)
		await barrier("hoe" + str(n))
		if local:
			world.swing_cd = 0
			world._farm_use("hoe", "hoe")
			check(world.swing_cd > 0, "cooldown on hard ground")
		await until(func(): return figure._held_time > 0, "both see hoe", 5.0)
		check(figure._held_kind == "hoe" and figure._held.visible, "hoe plays on hard ground")
		check(world.farm == soil and world.energy == before, "no phantom plot or energy cost")
		figure._process(.6)
		await barrier("pour" + str(n))
		if local:
			world.swing_cd = 0
			world.can_water = 3
			world._farm_use("water", "watering_can")
			check(world.can_water == 3, "practice pour keeps the water")
		await until(func(): return figure._held_time > 0, "both see watering can", 5.0)
		check(figure._held_kind == "water" and figure._held.visible, "pour on hard ground")
		check(world.farm == soil and world.energy == before, "no phantom watering")
		figure._process(.6)
		for d in 4:
			for id in ["sword", "precursor_sword", "spear", "precursor_spear"]:
				var tag = "%s%d%d" % [id, n, d]
				await barrier("start" + tag)
				if local:
					figure.scene_face(d)
					figure.swing(id)
				await until(func(): return figure._attack_time > 0, "both see " + tag, 5.0)
				check(not figure._slash.visible, "no streak during windup")
				figure._process(.13)
				var forward: Vector2 = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT][d]
				var streak = figure._slash
				check(
					streak.visible and streak.flip_h == id.ends_with("sword"), "outward edge " + tag
				)
				check(
					forward.dot(streak.transform.x.normalized()) > .999,
					"streak follows body " + tag
				)
				check(
					(streak.position - figure._weapon.position).dot(forward) > 0,
					"beyond hand " + tag
				)
				figure._process(.18)
				check(not streak.visible, "streak cleared " + tag)
	await finish()

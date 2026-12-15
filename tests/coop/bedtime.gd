extends "res://tests/coop/session.gd"


func approach(flat):
	var t = Vector2i(3 if flat == "aptPlayer" else 22, 6)
	if not host:
		t.x += 1
	world._go_to(flat, t, false)
	world.bed_prompted = false
	world.player.frozen = false
	Input.action_press("move_up")
	for frame in 23:
		world.player._move_player(.02)
		world._check_bed()
		if world.dialogue.active:
			break
	Input.action_release("move_up")
	check(
		world.dialogue.active and world.dialogue._options.has("Sleep"),
		"walk into " + flat + " from below, prompt under blanket"
	)
	check(
		world.player._dir == 0 and world._is_own_bed(world._player_tile()),
		"tucked in above the foot"
	)


func run():
	await connect_both()
	for round_id in 4:
		var first = host == (round_id % 2 == 0)
		var place = [
			"aptPlayer",
			"aptCoop",
			"aptCoop" if host else "aptPlayer",
			"aptPlayer" if host else "aptCoop"
		][round_id]
		var day = int(world.day)
		var phase = str(day)
		world.datapad.pad.show_page("HUD")
		approach(place)
		if round_id == 0:
			world.dialogue.cancel()
			world._check_bed()
			check(
				not world.dialogue.active and not world.me.sleeping, "cancel once and stay in bed"
			)
			world.player.position.y += 32
			world._check_bed()
			check(not world.bed_prompted, "walk out clears prompt")
			approach(place)
		await barrier("offer" + phase)
		if first:
			world.dialogue._pick(0)
			check(world.me.sleeping, "first in bed is waiting")
		else:
			world.dialogue.cancel()
			world.player.position.y += 33
			world._check_bed()
		await barrier("one" + phase)
		if host and not first:
			await until(func(): return world.players[other_id].sleeping, "guest accepted")
		await create_timer(.45).timeout
		if host:
			world._end_day()
		check(
			world.day == day and world.datapad.pad.page != "Recap", "one awake prevents both recaps"
		)
		check(world.me.sleeping == first, "sleep belongs to a single player")
		await barrier("held" + phase)
		if not first:
			approach(place)
			await barrier("settled" + phase)
			world.dialogue._pick(0)
		else:
			await barrier("settled" + phase)
		if host:
			await until(func(): return world.day == day + 1, "both slept")
		else:
			await scene_changed
			game()
		await until(
			func(): return world.link.together() and world.datapad.pad.page == "Recap",
			"both saw recap"
		)
		check(world.day == day + 1 and not world.me.sleeping, "one morning per pair")
		check(
			world.current_area == place and world._is_own_bed(world._player_tile()),
			"woke in " + place
		)
		check(world.bed_prompted and world.dialogue.active == false, "no sleep loop")
		world.datapad.pad.show_page("HUD")
		await barrier("recap" + phase)
		if round_id <= 1:
			await until(func(): return world.players[other_id].area == place, "same flat")
			await create_timer(.28).timeout
			check(
				abs(world.player.position.x - world.players[other_id].pos.x) > 11,
				"separate pillows"
			)
		await barrier("next" + phase)
	# Stay up as guest and let the clock reach curfew. The host went to bed.
	if host:
		approach("aptCoop")
		world.dialogue._pick(0)
	await barrier("curfew")
	if host:
		world.minutes = world.DAY_END
		world._pass_out()
		check(
			world.current_area == "aptCoop" and world.energy == world.MAX_ENERGY,
			"sleeping host stayed at partner'world bunk"
		)
	else:
		await scene_changed
		game()
		check(world.current_area == "aptCoop", "awake guest rescued at home")
	await until(func(): return world.link.together(), "curfew rejoin")
	await finish()

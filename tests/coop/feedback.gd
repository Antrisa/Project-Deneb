extends "res://tests/coop/session.gd"

const Defeat = preload("res://scripts/defeat_effect.gd")


func effects() -> int:
	var n := 0
	for fx in world.top_fx.get_children():
		if fx is Defeat:
			n += 1
	return n


func hear(key: String) -> bool:
	var players = world.sounds.get(key, [])
	if players is AudioStreamPlayer:
		return players.playing
	for sound in players:
		if sound.playing:
			return true
	return false


func walk():
	world.player.frozen = false
	Input.action_press("move_right")
	for _frame in 30:
		world.player._move_player(0.02)
		await create_timer(.02).timeout
	Input.action_release("move_right")
	world.player._move_player(0.02)


func wheel(pad, index: int):
	var key = InputEventKey.new()
	key.keycode = KEY_V
	key.pressed = true
	pad._input(key)
	check(pad.page == "Emotes", "V opened the wheel")
	pad._activate("emote/%d" % index)
	check(pad.page == "HUD", "selection closed wheel")


func fight(en, local: bool, tag: String):
	var item: String = en.drop_item()
	var before: int = world._own(item)
	var cry: String = en.voice_name("die")
	if cry.is_empty():
		cry = "enemy_die"
	world.player.position = en.position + Vector2(0, 16)
	await barrier("facing" + tag)
	if local:
		en.hurt(en.hp, Vector2.ZERO)
	await until(func(): return not en.alive, "defeat " + tag, 5.0)
	check(effects() == 1 and hear(cry), "one puff and sound " + tag)
	check(world._own(item) == before + (1 if local else 0), "only local kill awarded loot " + tag)
	world.partner_hit_enemy(world.enemy_id(en), 1, Vector2.ZERO)
	check(effects() == 1, "no duplicate effect on late hit")
	await create_timer(.5).timeout
	check(effects() == 0, "puff removed")
	await barrier("gone" + tag)


func run():
	await connect_both()
	world._go_to("aptPlayer", Vector2i(6, 7), false)
	var other = world.players[other_id]
	await until(func(): return other.area == world.current_area, "both in room")
	var pad = world.datapad.pad
	pad.show_page("HUD")
	pad.visible = true
	for n in 2:
		var active := host == (n == 0)
		world._place_others(.1)
		world.last_take.erase("step_base")
		await barrier("steps" + str(n))
		if active:
			await walk()
		else:
			for frame in 60:
				world._place_others(.016)
				if hear("step_base"):
					break
				await create_timer(.016).timeout
		check(
			world.last_take.has("step_base") and (active or hear("step_base")),
			"audible step " + str(n)
		)
		await barrier("heard" + str(n))
		await create_timer(.3).timeout
		for idx in pad.EMOTES.size():
			var id = "emote_" + pad.EMOTES[idx]
			check(world.sounds.has(id), "clip exists " + id)
			await barrier("wheel%d_%d" % [n, idx])
			if active:
				wheel(pad, idx)
			await until(func(): return hear(id), "emote reached this game " + id, 4.0)
			check(hear(id), "sounded " + id)
			await barrier("received%d_%d" % [n, idx])
	if host:
		world._go_to("aptCoop", Vector2i(6, 7), false)
	await until(func(): return other.area != world.current_area, "apart")
	await create_timer(.75).timeout
	world.last_take.erase("step_base")
	await barrier("quiet")
	await walk()
	world._place_others(.02)
	world.last_take.erase("step_base")
	for frame in 30:
		world._place_others(.016)
		await create_timer(.016).timeout
	check(not world.last_take.has("step_base"), "no distant steps")
	await barrier("mine")
	world._go_to("tunnels", Vector2i(5, 5), false)
	await until(func(): return other.area == "tunnels", "both in tunnels")
	var alive = world.enemies.filter(func(en): return en.area == "tunnels" and en.alive)
	for n in 2:
		await fight(alive[n], host == (n == 0), "tunnels%d" % n)
	if host:
		world._enter_cavern(3)
	else:
		await until(
			func(): return not world.link.partner_floor(3).is_empty(), "host's replicated floor"
		)
		world._enter_cavern(3)
	await until(
		func(): return other.remote_cav == 3 and other.area == world.current_area,
		"both on cavern 3"
	)
	check(world.cav_enemies.size() >= 2, "two cavern creatures")
	for n in 2:
		await fight(world.cav_enemies[n], host == (n == 1), "cavern%d" % n)
	check(world._floor_rec().dead.size() == 2, "two cavern deaths recorded once")
	await finish()

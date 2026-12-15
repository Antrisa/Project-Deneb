extends "res://tests/coop/session.gd"

# The banquet is a friendship scene. Friends may reach and read it at different times.
const FEAST := "siblings_10"


func enter():
	world._check_heart_events()
	check(world.cutscene.running and world.cutscene.event_id == FEAST, "evening with Jasper and Evarra")
	await until(func(): return world.dialogue.active, "first line")
	var cast: Dictionary = world.cutscene._actors
	var expected: Array = world.HeartEvents.EVENTS[FEAST].cast
	var occupied := {world.player_tile(): true}
	for guest in expected:
		var person = cast.get(guest[0])
		check(person != null and person.visible and not occupied.has(person.tile), "place for " + guest[0])
		occupied[person.tile] = true
	check(world.cutscene._world_sprites.keys() == ["supper"], "table set before Evarra arrives")
	world._place_others(0.1)
	check(not world.players[other_id].avatar.visible, "no extra player walks through the cast")


func serve():
	var touched := false
	var start := Time.get_ticks_msec()
	while world.cutscene.running and Time.get_ticks_msec() - start < 30000:
		if world.dialogue.active:
			if not touched and world.cutscene._world_sprites.has("starflower"):
				touched = true
				var cake: Sprite2D = world.cutscene._world_sprites.starflower
				check(cake.is_visible_in_tree() and cake.hframes == 4, "Evarra served the cake")
			world.dialogue.advance()
			world.dialogue.advance()
		await process_frame
	check(touched and not world.cutscene.running and world.events_seen.has(FEAST), "finished the banquet")
	check(world.cutscene._world_sprites.is_empty() and world.player._cam.offset == Vector2.ZERO, "plaza restored")
	check(world._flag("perk_family_table") and world._flag("perk_starlight_souffle")
		and world._flag("keepsake_family_photo"), "personal perk, recipe and photo")
	check(world._flag("perk_wildflower_honey") == host, "both players keep their own honey progress")


func run():
	await connect_both()
	world.artie_found_day = 1
	world.ana_found_day = 1
	world.minutes = 1100
	world.day = 65
	for i in 121:
		if world.BridgeScript.season_date(world.day)[0] in ["Autumn", "Winter"] and not world._festival_setting_up():
			break
		world.day += 1
	for id in world.HeartEvents.ORDER:
		if id == FEAST:
			break
		world.events_seen.append(id)
	for who in ["Jasper", "Evarra"]:
		world.persons[who].friendship = world.FRIEND_PER_HEART * 8
	if host:
		world.story_flags["perk_wildflower_honey"] = true
	world._go_to("main", Vector2i(113 if host else 117, 105), false)
	world._snap_residents()
	var partner = world.players[other_id]
	await until(func(): return partner.area == "main", "both in the plaza")
	await barrier("Plaza")
	if host:
		await enter()
	else:
		await until(func(): return partner.in_scene, "host started a private scene")
		world._place_others(0.1)
		check(not partner.avatar.visible and world.cutscene._world_sprites.is_empty(), "guest still in the ordinary plaza")
		await enter()
	await barrier("Opening")
	# The guest lingers on the first line until the host is back in the plaza.
	if host:
		await until(func(): return partner.in_scene, "guest arrived at supper")
		await serve()
		world._place_others(0.1)
		check(partner.in_scene and not partner.avatar.visible, "guest still reading")
	else:
		await until(func(): return not partner.in_scene and world._flag("siblings_feast"), "host finished")
		check(not world._flag("perk_family_table") and not world.events_seen.has(FEAST), "guest keeps their place")
		check(world.cutscene._world_sprites.keys() == ["supper"], "guest's own table still in place")
		await serve()
	await barrier("Home")
	await until(func(): return not partner.in_scene, "both finished")
	world._place_others(0.1)
	check(partner.avatar.visible, "partner returns after both scenes")
	await finish()

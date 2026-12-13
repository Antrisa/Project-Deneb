extends SceneTree
# Play both directions of the West Terminal scene. Watch for sliding,
# walking in place, stale animations and sprites left behind at the fade.
const PARTY := ["captain", "family", "pair", "elder"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for menu in [game.title, game.creator]:
		menu.open = false
		menu.visible = false
	game.welcomed = true
	game.events_seen.append("station_history")
	game.day = 20
	game.me.sleeping = false
	game._go_to("west", Vector2i(34, 40), false)
	await process_frame
	var cut = game.cutscene
	for scene in ["refugee_night", "refugee_morning"]:
		if game.ui.recap_open:
			game.datapad.close_recap()
		var played := {}
		var stopped := {}
		var started := Time.get_ticks_msec()
		cut.play(scene)
		assert(cut.running and cut.event_id == scene)
		while cut.running and Time.get_ticks_msec() - started < 120000:
			for id in cut._walking_sprites:
				var actor: Sprite2D = cut._world_sprites[id]
				assert(actor.hframes == 5 and actor.texture.get_height() == 48)
				if actor.frame == 0:
					stopped[id] = true
				else:
					assert(actor.frame > 0 and actor.frame <= 4)
					assert(game.player._cam.offset.x <= -76.0, "The airlock and party should fit on screen")
					if not played.has(id):
						played[id] = {}
					played[id][actor.frame] = true
			if game.dialogue.active:
				game.dialogue.advance()
				game.dialogue.advance()
			await process_frame
		assert(not cut.running and cut._world_sprites.is_empty() and cut._walking_sprites.is_empty())
		assert(game.player._cam.offset == Vector2.ZERO)
		for id in PARTY:
			assert(played.has(id) and played[id].size() == 4, scene + " needs all four steps for " + id)
			assert(stopped.has(id), scene + " needs a standing pose for " + id)
		for resident in game.residents:
			assert(not resident.in_scene, resident.who + " still in " + scene)
		print(scene, " finished with four moving parties, standing poses and a clean exit.")
	quit()

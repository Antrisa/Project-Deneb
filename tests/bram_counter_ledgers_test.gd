extends SceneTree

const THURSDAY := "res://art/lunar/bram_closed_thursday.png"
const SUNDAY := "res://art/lunar/bram_closed_sunday.png"
const AWAY := "res://art/lunar/bram_dining_ledgers_away.png"
const READER := "res://art/lunar/bram_dining_ledgers.png"
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)

func point_at(s, pos: Vector2, click: bool = false):
	var viewport: Viewport = s.get_viewport()
	var before := viewport.canvas_transform
	var shift := before
	shift.origin += before.basis_xform(s.get_global_mouse_position() - pos)
	viewport.canvas_transform = shift
	var result = s._thing_under_mouse()
	if click: s._interact_clicked()
	viewport.canvas_transform = before
	return result

func close_dialogue(s) -> void:
	for i in 20:
		if not s.dialogue.active: break
		s.dialogue.advance()

func check_hours(s) -> void:
	s._go_to("main", Vector2i(140,90), false)
	s._event_area = "main"
	var card: Sprite2D = s.bram_hours_card
	var counter: Sprite2D = card.get_parent()
	check(counter.texture.resource_path == "res://art/lunar/market_counter.png", "The hours card is a child of the supply counter.")
	check(s.bram_market_target.kind == "market" and s.bram_market_target.name == "Bram's supply counter", "The card uses the original market interaction.")
	check(card.position == counter.offset + Vector2(19,11), "The card's base is on the wooden worktop.")
	check(s._in_reach(s.bram_market_target), "The market can be read from the customer side.")
	var original_count: int = s.things.size()
	for test in [[3,720,""],[4,360,THURSDAY],[4,1559,THURSDAY],[5,361,""],[7,719.9,""],[7,720,SUNDAY],[7,1559,SUNDAY],[8,420,""],[11,660,THURSDAY],[14,740,SUNDAY]]:
		s.day = test[0]
		s.minutes = test[1]
		s._sync_bram_hours_card()
		var shown := "" if card.texture == null else card.texture.resource_path
		check(shown == str(test[2]), "Correct card on day %s at %s" % [test[0],test[1]])
		if shown == "": continue
		for pos in [Vector2(2.5,8.5),Vector2(14.5,8.5),Vector2(28.5,11.5)]:
			check(point_at(s,card.to_global(pos)) == s.bram_market_target, "Visible lettering and fold use the existing counter.")
		point_at(s,card.to_global(Vector2(14.5,8.5)), true)
		var lines := " ".join(s.dialogue._lines)
		check(s.dialogue.active and ("Only a fool closes on a Wednesday." in lines if shown == THURSDAY else "BACK MONDAY AT SEVEN." in lines),
				"Clicking the card reads the correct full notice.")
		close_dialogue(s)
	s.day = 7
	s.minutes = 719.999
	s._sync_bram_hours_card()
	await process_frame
	await process_frame
	check(s.minutes >= 720 and card.texture != null and card.texture.resource_path == SUNDAY, "A running clock puts out the Sunday card as it crosses noon.")
	check(s.things.size() == original_count, "No collision or interaction node is added when the day changes.")
	var entrance = s.portals.get(s._portal_key("main",Vector2i(143,83)))
	check(entrance != null, "Bram's original entrance is present.")
	if entrance != null:
		var portal = point_at(s,entrance.to_global(Vector2(0,-12)))
		check(portal != null and portal.kind == "portal" and portal.entry[3] == "bram", "The shop door opens through its original hit area.")
		for t in [Vector2i(143,83),Vector2i(143,84)]:
			check(not s._solid_in("main",t), "Bram's entrance and approach remain walkable.")
	s._go_to("aptB",Vector2i(14,20),false)
	s._event_area = "aptB"
	check(not card.is_visible_in_tree(), "The market card stays with its own counter after travel.")

func play_long_column(s, choice: int) -> void:
	s.events_seen.erase("bram_6")
	s.story_flags.erase("bram_told")
	s.story_flags.erase("bram_long_column")
	s.persons.Bram.friendship = 700
	s.day = 4
	s.minutes = 22 * 60
	s._go_to("aptB",Vector2i(16,30),false)
	s._event_area = "aptB"
	s._check_heart_events()
	check(s.cutscene.running and s.cutscene.event_id == "bram_6", "The regular Thursday six-heart trigger plays the scene.")
	var table := s.actors.get_node("BramDiningTable") as Sprite2D
	var original_children := table.get_children()
	var opening := false
	var turned := false
	var chose := false
	for i in 7000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			if line.begins_with("Bram's flat.") or line.begins_with("He turns the biggest ledger"):
				var books: Sprite2D = s.cutscene._world_sprites.get("dining_ledgers")
				var returning := line.begins_with("He turns")
				if returning: turned = true
				else: opening = true
				check(books != null and books.get_parent() == table, "Both positions of the ledger are on Bram's actual dining table.")
				if books != null:
					check(books.texture.resource_path == (READER if returning else AWAY), "The written pages turn with Bram's dialogue.")
					check(books.position == table.offset + Vector2(6,8) and books.scale == Vector2.ONE and books.z_index == 0, "The ledger inherits the tabletop scale and sorting.")
					var top := Rect2(table.offset + Vector2(2,8),Vector2(40,13))
					check(top.encloses(books.transform * books.get_rect()), "All four corners of the ledger fit on the tabletop.")
					var screen := books.get_global_transform_with_canvas() * books.get_rect()
					check(s.get_viewport_rect().encloses(screen), "The books are in the story camera.")
					if s.dialogue._pad != null:
						check(not screen.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top)), "The dialogue leaves the ledger visible.")
					if returning and s.player._emote != null:
						var bubble: Sprite2D = s.player._emote.bubble
						if bubble.is_visible_in_tree():
							check(not screen.intersects(bubble.get_global_transform_with_canvas() * bubble.get_rect()), "The player's emote leaves the ledger visible.")
			if s.dialogue._choosing():
				chose = true
				s.dialogue._option_at = choice
			s.dialogue.advance()
		await process_frame
	check(opening and turned and chose and not s.cutscene.running, "Played the whole ledger scene for choice " + str(choice))
	check(s._flag("bram_long_column") and s.events_seen.has("bram_6") and s._flag("bram_told") == (choice == 0), "All three answers keep their existing story outcomes.")
	check(table.get_children() == original_children and s.cutscene._world_sprites.is_empty(), "The ordinary dining table is restored after the event.")

func run() -> void:
	var s = preload("res://main.tscn").instantiate()
	s.save_path = "user://bram_hours_qa_%d.cfg" % Time.get_ticks_usec()
	root.add_child(s)
	await process_frame
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	for id in ["station_history","bram_2","bram_4"]:
		s.events_seen.append(id)
	await check_hours(s)
	Engine.time_scale = 2.0
	for choice in 3:
		await play_long_column(s,choice)
	s.day = 7
	s.minutes = 750
	s._go_to("main",Vector2i(140,90),false)
	s._save_game()
	var restored = preload("res://main.tscn").instantiate()
	restored.save_path = s.save_path
	s.queue_free()
	await process_frame
	root.add_child(restored)
	await process_frame
	check(restored.day == 7 and restored.minutes < 720 and restored.bram_hours_card.texture == null, "Loading the Sunday save at the game's morning start puts the card away.")
	check(restored._flag("bram_long_column") and restored.cutscene._world_sprites.is_empty(), "A completed event restores its flag and a clear dining table.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(restored.save_path))
	restored.queue_free()
	for i in 15: await process_frame
	print("BRAM COUNTER AND LEDGERS QA: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

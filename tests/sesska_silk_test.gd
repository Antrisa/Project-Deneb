extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)

func clear_view(s, sprite: Sprite2D, message: String) -> void:
	var rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
	check(s.get_viewport_rect().encloses(rect), message + " is inside the camera.")
	if s.dialogue._pad != null:
		check(not rect.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top)), message + " is clear of the dialogue box.")

func verify_mounts(s) -> void:
	var silk = s.sesska_silk
	var loom: Sprite2D = silk.cloth.get_parent()
	check(loom.texture.resource_path.ends_with("anim/front_weaver_1.png") and loom.hframes == 8, "The cloth uses the original eight-frame promenade loom.")
	check(loom.texture.get_size() == Vector2(72 * 8,48), "Loom is two tiles high so it clears the window.")
	check(silk.cloth.position == loom.offset + Vector2(11,19) and silk.cloth.texture.get_size() == Vector2(48,20), "The cloth is fitted between the beater and roller.")
	var wall: Array = s.MapData.AREAS.tunnels.floor
	for name in ["RoofWeb","CreviceWeb"]:
		var web: Sprite2D = silk.get_node(name)
		var img := web.texture.get_image()
		for x in img.get_width():
			if img.get_pixel(x,0).a < 0.5: continue
			var point := web.position + Vector2(img.get_width()-1-x if web.flip_h else x,0)
			check(wall[int(point.y)/24][int(point.x)/24] in "W#", "The upper silk anchors meet the actual cave rock.")
	var crevice: Sprite2D = silk.get_node("CreviceWeb")
	var low_anchor := crevice.position + Vector2(31,15)
	check(crevice.texture.get_image().get_pixel(31,15).a == 1 and wall[int(low_anchor.y)/24][int(low_anchor.x)/24] in "W#", "The wedge web's lower anchor meets the sloping rock.")
	for child in silk.get_children():
		check(not (child is CollisionObject2D or child is Control), "Silk introduces no gameplay obstacle or mouse target.")

func play_event(s, cave: bool, choice: int) -> void:
	var id := "sesska_6" if cave else "sesska_4"
	var flag := "sesska_cavern_silk" if cave else "sesska_landing_pattern"
	s.events_seen.erase(id)
	s.story_flags.erase(flag)
	s.persons.Sesska.friendship = 650
	s.day = 2
	s.minutes = 1230 if cave else 840
	s._go_to("tunnels" if cave else "main", Vector2i(46,9) if cave else Vector2i(128,74), false)
	s._event_area = s.current_area
	var silk = s.sesska_silk
	silk.refresh(s)
	if cave:
		check(not silk.is_visible_in_tree(), "The roof reveal waits for the six-heart event.")
	else:
		check(not silk.cloth.is_visible_in_tree(), "The loom starts with its ordinary fabric.")
	s._check_heart_events()
	check(s.cutscene.running and s.cutscene.event_id == id, "The usual area, hour and heart checks launch " + id)
	var opening := false
	var reveal := false
	var choice_seen := false
	var left_offended := false
	var reached_roof := false
	var fixed: Vector2 = silk.spiders[0].position
	var lengths := {}
	var poses := {}
	for i in 10000:
		if not s.cutscene.running: break
		if cave and silk.is_visible_in_tree():
			poses[silk.visitor.frame] = true
			lengths[silk.visitor.position.y] = true
			check(silk.visitor_thread.get_point_position(0) == silk.VISITOR_KNOT and silk.visitor_thread.get_point_position(1) == silk.visitor.position, "Silk stays attached at both ends throughout travel.")
			check(silk.spiders[0].position == fixed, "The other spiders stay on their own web.")
			check(not s.cutscene._fx.has("fireflies"), "The North Cave uses its own glow-spiders.")
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			if line.begins_with("The promenade outside"):
				opening = true
				check(not silk.cloth.visible, "The new pattern waits until Sesska has woven it.")
			if line.begins_with("By the time the corridor lights dim"):
				reveal = true
				check(silk.cloth.is_visible_in_tree(), "The finished pattern appears with its reveal.")
				clear_view(s, silk.cloth, "The cloth when Pip sees it")
			if line.begins_with("The North Cave, after dark"):
				opening = true
				check(silk.is_visible_in_tree() and silk.visitor.position == silk.VISITOR_HOME, "The scene begins with the spiders hanging from the cave roof.")
				clear_view(s, silk.get_node("RoofWeb"), "The silk on the cave roof")
				clear_view(s, silk.get_node("CreviceWeb"), "The silk by the diagonal rock face")
			if line.begins_with("One of the lights drops"):
				reveal = true
				var face: Vector2 = silk.to_local(s.player.global_position) + Vector2(12,-42)
				check(silk.visitor.position.distance_to(face) < 1.0, "The curious spider stops next to the player's face.")
				clear_view(s,silk.visitor,"The visiting spider")
			if line.begins_with("The spider leaves, offended"):
				left_offended = true
				check(silk.visitor.position == silk.VISITOR_HOME, "The offended spider leaves when the narration says so.")
			if line.begins_with("Enough for one coat"):
				reached_roof = true
				check(silk.visitor.position == silk.VISITOR_HOME, "The visitor is back on its thread by the last line.")
			if s.dialogue._choosing():
				choice_seen = true
				s.dialogue._option_at = choice
			s.dialogue.advance()
		await process_frame
	check(not s.cutscene.running and opening and reveal and choice_seen and s.events_seen.has(id) and s._flag(flag), id + " completes for answer " + str(choice))
	var rewards := [60,30,-20] if cave else [60,60,0]
	check(int(s.persons.Sesska.friendship) == 650 + int(rewards[choice]), "The authored friendship effect is preserved in " + id)
	if cave:
		check(reached_roof and left_offended == (choice == 2), "The spider follows the selected branch.")
		check(poses.size() == 3 and lengths.size() >= 10, "The light pulses and the spider travels through intermediate heights.")
		check(s.shops.unlocked("sesska_silk"), "Completing the cave event unlocks the Cavern-silk coat.")

func run() -> void:
	var s = preload("res://main.tscn").instantiate()
	s.save_path = "user://sesska_silk_qa_%d.cfg" % Time.get_ticks_usec()
	root.add_child(s)
	await process_frame
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	s.events_seen.append("station_history")
	s.events_seen.append("sesska_2")
	verify_mounts(s)
	Engine.time_scale = 2
	for choice in 3:
		await play_event(s,false,choice)
	for choice in 3:
		await play_event(s,true,choice)
	s._go_to("main",Vector2i(127,72),false)
	s._event_area="main"
	s.sesska_silk.refresh(s)
	check(not s.sesska_silk.is_visible_in_tree() and s.sesska_silk.cloth.is_visible_in_tree(), "The new cloth persists on the promenade while the spiders stay in their cave.")
	s._go_to("tunnels",Vector2i(48,8),false)
	s._event_area="tunnels"
	for state in [[360.0,false],[1139.0,false],[1140.0,true],[1439.0,true],[1500.0,true]]:
		s.minutes = state[0]
		s.sesska_silk.refresh(s)
		check(s.sesska_silk.is_visible_in_tree() == state[1], "The discovered colony follows the cave's day and night hours.")
	s._save_game()
	var saved = preload("res://main.tscn").instantiate()
	saved.save_path = s.save_path
	s.queue_free()
	await process_frame
	root.add_child(saved)
	await process_frame
	check(saved.sesska_silk.cloth.visible and saved.shops.unlocked("sesska_silk"), "The completed pattern and coat survive a reload.")
	saved.minutes = 1200
	saved._go_to("tunnels",Vector2i(48,8),false)
	saved.sesska_silk.refresh(saved)
	check(saved.sesska_silk.is_visible_in_tree() and saved.sesska_silk.visitor.position == saved.sesska_silk.VISITOR_HOME, "An existing completed save restores the night colony at rest.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved.save_path))
	saved.queue_free()
	for i in 20: await process_frame
	print("SESSKA SILK QA: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

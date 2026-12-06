extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func pointed(s, where: Vector2, click: bool = false):
	var viewport: Viewport = s.get_viewport()
	var before := viewport.canvas_transform
	var shift := before
	shift.origin += before.basis_xform(s.get_global_mouse_position() - where)
	viewport.canvas_transform = shift
	var target = s._thing_under_mouse()
	if click:
		s._interact_clicked()
	viewport.canvas_transform = before
	return target

func sign_target(s, area: String) -> Dictionary:
	return s.rusk_wall_signs.targets[area]

func face_on_wall(face: Sprite2D, wall: Image, ceiling: int, floor_y: int, label: String) -> void:
	var img := face.texture.get_image()
	var painted := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a < 0.9: continue
			var at := Vector2i((face.to_global(Vector2(x, y)) * 1.5).round())
			check(at.y >= ceiling and at.y < floor_y - 2 and wall.get_pixelv(at).a > 0.99, label + " at " + str(at))
			painted += 1
	check(painted > 10, label + " has painted pixels")

func screen_clear(s, face: Sprite2D, label: String) -> void:
	var rect := face.get_global_transform_with_canvas() * face.get_rect()
	check(s.get_viewport_rect().encloses(rect), label + " is wholly inside the camera " + str(rect))
	if s.dialogue.active and s.dialogue._pad != null:
		var box: Rect2 = s.dialogue._pad.talk_canvas_rect(s.dialogue._top)
		check(not box.intersects(rect), label + " can be seen above or below the dialogue " + str([rect, box]))

func click_face(s, location: String, expected: String, can_read: bool = true) -> void:
	var t: Dictionary = sign_target(s, location)
	check(t.size() > 0 and t.name == expected, location + " correct title")
	if t.is_empty() or not t.has("click_rect"):
		check(false, location + " missing screen rectangle")
		return
	var face: Rect2 = t.click_rect
	for x: float in [face.position.x + 2, face.get_center().x, face.end.x - 2]:
		var hit = pointed(s, Vector2(x, face.get_center().y))
		check(hit == t, location + " painted face can be selected at " + str(x))
	if can_read:
		check(s._in_reach(t), location + " sign in range from facing spot")
		pointed(s, face.get_center(), true)
		check(s.dialogue.active, location + " sign opens text")
		if s.dialogue.active:
			var caption := str(s.dialogue._lines)
			check("Rusk painted" in caption if expected == "The Night Watch" else "mug" in caption.to_lower() or "door" in caption.to_lower(), caption)
			s.dialogue.advance()
			s.dialogue.advance()

func check_entrance(s, door: Node2D) -> void:
	check(not s.rusk_wall_signs.mounts.has("main") and not s.rusk_wall_signs.targets.has("main"), "The outdoor sign and reading spot are gone.")
	check(s.area_nodes.main.get_node_or_null("TavernWallSign") == null, "The old wall panel has been removed.")
	check(door.get_node_or_null("TavernBracket") == null, "The old sign bracket is gone from the portal.")
	for item in s.things:
		if item.area == "main":
			check(item.name != s.rusk_wall_signs.TITLE and item.name != s.rusk_wall_signs.MUG_TITLE, "No invisible outdoor plaque or mug target.")
			check(not (item.kind == "sign" and item.name == "Rusk's bar"), "No duplicate wayfinding prompt.")
	for point in [Vector2(1400,1672), Vector2(1432,1720), Vector2(1480,1784)]:
		check(s.rusk_wall_signs.at_point("main", point).is_empty(), "Old sign locations have no active reader.")
	for fraction: float in [0.0, 0.5, 1.0]:
		door.opening = fraction
		for x: float in [-7.8, 0.0, 7.8]:
			for y: float in [-31.8, -24.0, -16.0, -8.0, -0.2]:
				var target = pointed(s, door.to_global(Vector2(x, y)))
				check(target != null and target.kind == "portal" and target.key == s._portal_key("main", Vector2i(87,107)), "the entire frame selects the tavern at door opening " + str(fraction))
	for y in range(106,109):
		for x in range(87,92):
			check(not s._solid_in("main", Vector2i(x,y)), "all 15 tiles of the approach have clear floor")
	for x in range(87,90):
		s.player.position = s._feet(Vector2i(x,107))
		var nearest = s._nearest_thing()
		check(nearest != null and nearest.kind == "portal" and nearest.entry[3] == "bar", "the entrance path offers the door action")
	door.opening = 0.0
	s.player.position = s._feet(Vector2i(87,104))

func wait_for_travel(s) -> void:
	for frame in 800:
		if not s.travelling: break
		await process_frame

func play_branch(s, choice: int) -> void:
	s.story_flags.erase("vzzket_sentinels")
	s.story_flags.erase("rusk_sign_unveiled")
	s.rusk_wall_signs.refresh(s, true)
	s.events_seen.erase("nightwatch_8")
	s.cutscene.play("nightwatch_8")
	var frame := 0
	var witnessed := false
	var covered := false
	var chosen := false
	while s.cutscene.running and frame < 12000:
		frame += 1
		if s.dialogue.active:
			var sentence: String = str(s.dialogue._lines[s.dialogue._index])
			if sentence.contains("sack-wrapped"):
				covered = true
				check(not s.rusk_wall_signs.boards.bar.visible, "mug hangs until Rusk removes the sack")
			if sentence.contains("He pulls the sack"):
				await process_frame
				witnessed = true
				var face: Rect2 = sign_target(s, "bar").click_rect
				check(s.rusk_wall_signs.boards.bar.is_visible_in_tree(), "sign appears at the spoken reveal")
				screen_clear(s, s.rusk_wall_signs.boards.bar, "Named sign during the reveal")
				for name in ["Rusk", "Vzz'ket"]:
					var actor = s.cutscene._actors[name]
					var feet: Vector2 = actor.global_position
					check(not face.intersects(Rect2(feet - Vector2(8,32), Vector2(16,32))), name + " is clear of lettering")
				check(s._player_tile() == Vector2i(20,17), "the player watches from the front of the counter")
			if s.dialogue._choosing():
				s.dialogue._option_at = choice
				chosen = true
			s.dialogue.advance()
		await process_frame
	check(chosen and not s.cutscene.running, "completed scene choice " + str(choice))
	check(covered == (choice == 0) and witnessed == (choice == 0), "scene stages only the bar choice")
	check(s.story_flags.get("vzzket_sentinels", false), "both endings unlock the name")
	await process_frame
	check(s.rusk_wall_signs.named and s.events_seen.has("nightwatch_8"), "sign unlock and event persist")

func check_cask(s) -> void:
	var cask: Sprite2D = s.rusk_wall_signs.cask
	check(is_instance_valid(cask) and not cask.visible, "The cask is hidden before Rusk’s eight-heart event.")
	if not is_instance_valid(cask):
		return
	check(cask.texture.get_size() == Vector2(24,48), "The cask uses a single tile-wide native canvas.")
	var support: Sprite2D = cask.get_parent()
	check(support.texture.resource_path.contains("front_bar_1"), "The cask sits on the taps workbench.")
	var footprint := cask.global_transform * Rect2(1,20,22,28)
	var bench := support.global_transform * support.get_rect()
	check(bench.encloses(footprint), "All of the cask fits inside the original bench footprint.")
	check(not s._rusk_cask_talk(), "Wine making is locked before The First Page.")
	s.cutscene.play("rusk_8")
	for frame in 8000:
		if not s.cutscene.running: break
		if s.dialogue.active: s.dialogue.advance()
		await process_frame
	await process_frame
	check(s._flag("rusk_first_page") and s.events_seen.has("rusk_8"), "The First Page reached its original story flag.")
	s._go_to("bar", Vector2i(20,13), false)
	await process_frame
	check(cask.is_visible_in_tree(), "After The First Page the cask is visible behind the counter.")
	s._give("nebula_grape", 5)
	check(s._rusk_cask_talk() and s.dialogue.active, "Rusk offers to ferment the grapes.")
	for i in 12:
		if not s.dialogue.active: break
		s.dialogue.advance()
	check(s.rusk_cask.get("bottles", 0) == 1 and s.rusk_cask.get("ready", -1) == s.day + 3, "Five grapes make one bottle in three days.")
	check(not s._rusk_cask_talk(), "Wine cannot be collected early.")

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	s.save_path = "user://rusk_story_signs_test_%d.cfg" % Time.get_ticks_usec()
	root.add_child(s)
	await process_frame
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	s.events_seen.append("station_history")
	s.story_flags.erase("rusk_sign_unveiled")
	s.story_flags.erase("vzzket_sentinels")
	s.rusk_wall_signs.refresh(s, true)
	Engine.time_scale = 4
	s._go_to("bar", Vector2i(19,16), false)
	await process_frame
	var indoor: Sprite2D = s.rusk_wall_signs.boards.bar
	var mug: Sprite2D = s.rusk_wall_signs.mugs.bar
	check(not indoor.visible and mug.is_visible_in_tree(), "only hanging mug shows before reveal")
	var walls := preload("res://art/lunar/walls_bar.png").get_image()
	check(indoor.get_parent().get_parent() == s.area_nodes.bar, "Rusk's sign belongs to the room wall")
	check(s.rusk_wall_signs.ilsa_mount.get_parent() == s.area_nodes.bar, "Ilsa's wall mounting is independent of furniture")
	for part in s.rusk_wall_signs.mounts.bar.get_children():
		face_on_wall(part, walls, 192, 240, "counter mounting and both faces")
	for part in s.rusk_wall_signs.ilsa_mount.get_children():
		face_on_wall(part, walls, 24, 72, "bedroom north wall and both hooks")
	var door = s.portals[s._portal_key("main", Vector2i(87,107))]
	check(s.rusk_wall_signs.mug_frames.size() == 4, "brass mug keeps four native glint frames")
	for x in range(91, 94):
		check(not s._solid_in("main", Vector2i(x,111)), "old promenade post floor is free")
		check(s._solid_in("main", Vector2i(x,112)), "neighboring table collision preserved")
	check(not s._solid_in("main", Vector2i(88,104)), "old duplicate sidewalk sign is cleared")
	check(sign_target(s, "bar").pos == Vector2(312,248), "counter interaction spot")
	for i in 3:
		check(not s._solid_in("bar",Vector2i(14+i,29)), "old entrance post tile is clear")
	click_face(s, "bar", "Rusk's mug sign")
	check(pointed(s, Vector2(312,248)) != sign_target(s,"bar"), "sign does not mask counter clicks")
	s.player.position = s._feet(Vector2i(19,6))
	check(not s._in_reach(sign_target(s,"bar")), "bedroom is outside reading distance")
	s._go_to("main", Vector2i(87,104), false)
	await process_frame
	check_entrance(s, door)
	s.player.position = s._feet(Vector2i(89,107))
	s._interact_nearest()
	await wait_for_travel(s)
	check(s.current_area == "bar" and not s.travelling, "keyboard entry works before the naming ceremony")
	await play_branch(s, 0)
	s._go_to("bar", Vector2i(19,13), false)
	await process_frame
	screen_clear(s, indoor, "Nameplate from the serving aisle")
	click_face(s, "bar", "The Night Watch")
	s._go_to("main", Vector2i(87,104), false)
	await process_frame
	check(not indoor.is_visible_in_tree(), "The counter sign stays inside the tavern.")
	check_entrance(s, door)
	s.player.position = s._feet(Vector2i(89,107))
	pointed(s, door.to_global(Vector2(0, -16)), true)
	await wait_for_travel(s)
	check(s.current_area == "bar" and not s.travelling, "clicking the exterior doorway enters the tavern")
	var exit_door = s.portals[s._portal_key("bar", Vector2i(20,31))]
	pointed(s, exit_door.to_global(Vector2(0, -9)), true)
	await wait_for_travel(s)
	check(s.current_area == "main" and not s.travelling, "the interior door leads back to the promenade")
	await play_branch(s, 1)
	check(s.player._cam.offset == Vector2.ZERO, "normal camera restored after the reveal")
	s._go_to("bar", Vector2i(23,8), false)
	s._event_area = "bar"
	await process_frame
	check(not s.rusk_wall_signs.ilsa_mount.visible and not s._usable(s.rusk_wall_signs.ilsa_target), "Ilsa's sign must stay in the chest before The Sea Chest.")
	var seen_hanging := false
	s.cutscene.play("rusk_6")
	for frame in 8000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			if str(s.dialogue._lines[s.dialogue._index]).contains("on the north wall"):
				await process_frame
				check(s.rusk_wall_signs.ilsa_board.is_visible_in_tree(), "Ilsa's sign is on the wall at its spoken reveal")
				screen_clear(s, s.rusk_wall_signs.ilsa_board, "Ilsa's sign during the cutscene")
				seen_hanging = true
			s.dialogue.advance()
		await process_frame
	await process_frame
	check(seen_hanging and s._flag("rusk_sea_chest") and s.events_seen.has("rusk_6") and not s.cutscene.running, "The Sea Chest completes at the wall.")
	check(not s._solid_in("bar", Vector2i(24,3)), "reachable floor below Ilsa's sign")
	s.player.position = s.rusk_wall_signs.ilsa_target.pos + Vector2(0,4)
	var label_at: Vector2 = s.rusk_wall_signs.ilsa_board.to_global(Vector2(24,12))
	check(pointed(s, label_at, true) == s.rusk_wall_signs.ilsa_target and s.dialogue.active, "Clicking the wall lettering opens its text.")
	check(s.dialogue._speaker_name == s.rusk_wall_signs.ilsa_target.name, "The keepsake opens its own text.")
	s.dialogue._close()
	s.story_flags.erase("rusk_sea_chest")
	s.events_seen.erase("rusk_6")
	s.rusk_wall_signs.refresh(s, true)
	s.cutscene.play("rusk_6")
	var second_sea_choice := false
	for frame in 8000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			if s.dialogue._choosing():
				s.dialogue._option_at = 1
				second_sea_choice = true
			s.dialogue.advance()
		await process_frame
	await process_frame
	check(second_sea_choice and s._flag("rusk_sea_chest") and s.rusk_wall_signs.ilsa_mount.visible, "Both Sea Chest choices hang Ilsa's sign")
	s._go_to("main", Vector2i(89,107), false)
	check(not s.rusk_wall_signs.ilsa_board.is_visible_in_tree() and not s._usable(s.rusk_wall_signs.ilsa_target), "The keepsake stays in the bedroom.")
	await check_cask(s)
	s._go_to("main", Vector2i(89,107), false)
	check(not s.rusk_wall_signs.cask.is_visible_in_tree(), "The cask stays indoors.")
	s.story_flags.erase("rusk_sign_unveiled")
	s._save_game()
	var old_save = load("res://main.tscn").instantiate()
	old_save.save_path = s.save_path
	s.queue_free()
	await process_frame
	for i in 20: await process_frame
	root.add_child(old_save)
	await process_frame
	check(old_save.rusk_wall_signs.named and old_save.rusk_wall_signs.boards.bar.visible, "older completion-only save keeps the indoor nameplate")
	check(old_save.rusk_wall_signs.ilsa_mount.visible and old_save._flag("rusk_sea_chest"), "An old sea-chest save also restores Ilsa's keepsake.")
	old_save._go_to("bar", Vector2i(20,13), false)
	check(old_save.rusk_wall_signs.cask.is_visible_in_tree(), "Loading a completed Rusk story restores the cask.")
	check(old_save.rusk_cask.get("bottles", 0) == 1, "Fermentation survives reloading.")
	old_save.day += 3
	var wine_before: int = old_save._count("nebula_wine")
	check(old_save._rusk_cask_talk(), "Rusk offers the finished wine on the due date.")
	check(old_save.rusk_cask.is_empty() and old_save._count("nebula_wine") == wine_before + 1, "Wine is collected exactly once.")
	old_save.dialogue._close()
	check(not old_save._rusk_cask_talk(), "An empty cask cannot pay out a second time.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_save.save_path))
	old_save.queue_free()
	for i in 30: await process_frame
	print("RUSK STORY SIGNS QA: ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)

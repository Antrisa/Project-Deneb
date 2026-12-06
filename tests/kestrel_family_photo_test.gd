extends SceneTree

const EVENT := "family_4"
const SHELF := "res://art/lunar/family_bookshelf.png"
const PHOTO := "res://art/portrait_kestrel.png"
const FRAME := Rect2(18,25,16,16)
var failures: Array[String] = []
var save_file: String

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)

func map_to(s,area: String,tile: Vector2i) -> void:
	s._go_to(area,tile,false)
	s._event_area = s.current_area

func find_shelf(s) -> Sprite2D:
	var found: Sprite2D
	var count := 0
	for entry in s.area_sprites:
		var node = entry[0]
		if node is Sprite2D and node.texture != null and node.texture.resource_path == SHELF:
			found = node
			count += 1
			verify(entry[1] == "aptDoc", "The Kestrel photograph appears in the family flat.")
	verify(count == 1, "Exactly one shelf displays the photograph.")
	return found

func photo_rect(shelf: Sprite2D) -> Rect2:
	return Rect2(shelf.offset + FRAME.position, FRAME.size)

func click_frame(s,shelf: Sprite2D) -> void:
	# Click the painted pixels in the middle bay using the usual world interaction.
	var at := shelf.to_global(photo_rect(shelf).get_center())
	var viewport: Viewport = s.get_viewport()
	var old := viewport.canvas_transform
	var shifted := old
	shifted.origin += old.basis_xform(s.get_global_mouse_position()-at)
	viewport.canvas_transform = shifted
	var target = s._thing_under_mouse()
	verify(target != null and target.get("name","") == "Family bookshelf" and s._in_reach(target), "The visible frame is on the existing, reachable bookshelf target.")
	s._interact_clicked()
	viewport.canvas_transform = old

func inspect(s,shelf: Sprite2D) -> void:
	map_to(s,"aptDoc",Vector2i(30,14))
	s.player.scene_face(1)
	var points: int = s.persons.Pip.friendship
	var earlier := bool(s._flag("family_dinner"))
	click_frame(s,shelf)
	verify(s.dialogue.active and "medical texts for Maren" in " ".join(s.dialogue._lines), "Looking at the bookshelf keeps its original description.")
	verify(s.dialogue._portrait_tex == null and s.dialogue._options.has("Look at the photo"), "The player can choose to look at the picture.")
	s.dialogue.cancel()
	verify(not s.dialogue.active, "Closing the bookshelf leaves the photograph alone.")
	click_frame(s,shelf)
	if s.dialogue.active: s.dialogue._pick(0)
	verify(s.dialogue.active and s.dialogue._portrait_tex != null and s.dialogue._portrait_tex.resource_path == PHOTO, "Inspecting opens the Kestrel photograph.")
	verify("Ines" in " ".join(s.dialogue._lines) and "Tam" in " ".join(s.dialogue._lines), "The inspection identifies Pip's parents.")
	for i in 5:
		if not s.dialogue.active: break
		s.dialogue.advance()
	verify(not s.dialogue.active and earlier == bool(s._flag("family_dinner")) and points == int(s.persons.Pip.friendship), "Inspecting the picture gives no story progress or friendship.")

func dinner(s,shelf: Sprite2D,accept: bool) -> void:
	s.events_seen.erase(EVENT)
	s.story_flags.erase("family_dinner")
	for who in ["Maren","Owen","Pip"]:
		s.persons[who].friendship = 425
	s.day = 7
	s.minutes = 1165
	map_to(s,"aptDoc",Vector2i(17,21))
	s._check_heart_events()
	verify(s.cutscene.running and s.cutscene.event_id == EVENT, "The normal Sunday evening visit starts the dinner.")
	var chose := false
	var closeup := false
	var pip_line := false
	var deferred := false
	for tick in 6500:
		if not s.cutscene.running: break
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			var picture: Texture2D = s.dialogue._portrait_tex
			if picture != null and picture.resource_path == PHOTO:
				verify(accept and line.begins_with("A small photo in a big frame"), "The picture appears on the accepted invitation at the original narration.")
				if not closeup:
					var pip = s.cutscene._actors.get("Pip")
					verify(pip != null and pip.tile == Vector2i(30,14) and s.player_tile() == Vector2i(29,15), "Pip and the player reach the correct shelf.")
					var screen := shelf.get_global_transform_with_canvas()*photo_rect(shelf)
					verify(shelf.is_visible_in_tree() and s.get_viewport_rect().encloses(screen), "The shelf is visible in the story camera.")
					if s.dialogue._pad != null:
						verify(not screen.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top)), "The close-up leaves the little frame in view.")
					verify(s.cutscene._fade.color.a < 0.01, "The photo is seen after the fade.")
				closeup = true
			if "That's on the Kestrel" in line:
				pip_line = true
				verify(picture != null and picture.resource_path.contains("portrait_pip"), "Pip's own face returns when he talks about the nebula.")
			if line.begins_with("After dinner, Pip has forgotten"):
				deferred = true
				verify(s.player_tile() == Vector2i(7,19), "Declining the invitation leaves the player at the dinner table.")
			if s.dialogue._choosing():
				chose = true
				s.dialogue._option_at = 0 if accept else 1
			s.dialogue.advance()
		await process_frame
	verify(chose and closeup == accept and pip_line == accept and deferred != accept and not s.cutscene.running, "The whole dinner plays for the selected answer.")
	verify(s._flag("family_dinner") and s.events_seen.has(EVENT), "Either answer finishes the family dinner.")
	for who in ["Maren","Owen","Pip"]:
		verify(s.persons[who].friendship == 425 + (60 if accept else 0), "The original dinner friendship award is preserved for " + who)

func setup(s) -> void:
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	s.me.sleeping = false
	for id in ["station_history","maren_2","maren_4","owen_2","owen_4","pip_2","pip_4"]:
		if not s.events_seen.has(id): s.events_seen.append(id)

func close_game(s) -> void:
	s.process_mode = Node.PROCESS_MODE_DISABLED
	for stream in s.find_children("*","AudioStreamPlayer",true,false): stream.stop()
	s.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)

func run() -> void:
	var s=preload("res://main.tscn").instantiate()
	save_file = "user://kestrel_photo_%d.cfg" % Time.get_ticks_usec()
	s.save_path = save_file
	root.add_child(s)
	await process_frame
	setup(s)
	var shelf := find_shelf(s)
	if not shelf:
		quit(1)
		return
	map_to(s,"aptDoc",Vector2i(30,14))
	verify(shelf.get_rect().size == Vector2(42,66) and shelf.scale.is_equal_approx(Vector2.ONE*s.ART), "The family bookcase uses its native dimensions and world scale.")
	verify(s.MapData.AREA_PROPS["aptDoc"].has(["family_bookshelf",30,12,2,2,"Family bookshelf"]), "The built-in shelf uses its original two-by-two footprint.")
	verify(not s.find_path("aptDoc",Vector2i(7,19),[Vector2i(30,14)]).is_empty(), "The family table and the front of the bookcase stay connected.")
	var ev: Dictionary = s.cutscene.scene_def(EVENT)
	s.day=7
	s.minutes=1165
	for who in ["Maren","Owen","Pip"]: s.persons[who].friendship=425
	s.persons.Owen.friendship=395
	verify(not s._event_ready(ev), "All three relatives still need four hearts.")
	s.persons.Owen.friendship=425
	s.day=6
	verify(not s._event_ready(ev), "Sunday dinner keeps its weekday gate.")
	s.day=7
	s.minutes=1245
	verify(not s._event_ready(ev), "The dinner window closes at 20:45.")
	await inspect(s,shelf)
	Engine.time_scale=2.0
	for accepted in [true,false]:
		await dinner(s,shelf,accepted)
		await inspect(s,shelf)
	map_to(s,"aptPlayer",Vector2i(7,7))
	verify(not shelf.is_visible_in_tree(), "The photograph stays at the family home when the player travels.")
	s._save_game()
	await close_game(s)
	var saved=preload("res://main.tscn").instantiate()
	saved.save_path=save_file
	root.add_child(saved)
	await process_frame
	setup(saved)
	verify(saved._flag("family_dinner") and saved.events_seen.has(EVENT), "Dinner progress survives a save and reload.")
	var again := find_shelf(saved)
	if again: await inspect(saved,again)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	await close_game(saved)
	print("KESTREL FAMILY PHOTO QA: two dinner choices, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

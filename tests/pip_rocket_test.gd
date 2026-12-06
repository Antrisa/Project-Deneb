extends SceneTree

const ID := "toy_rocket"
const EVENT := "pip_8"
const LEGACY_POSE := "res://art/pip_rocket_gift.png"
const NATIVE_POSE := "res://art/pip/present_rocket.png"
const DISPLAY := "res://art/lunar/pip_toy_rocket.png"
const DETAIL := "res://art/portrait_pip_rocket_detail.png"
const SPOT := Vector2i(6,6)
var failures: Array[String] = []
var saves: String

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)

func travel(s, area: String, tile: Vector2i) -> void:
	s._go_to(area,tile,false)
	s._event_area = s.current_area

func play_gift(s, answer: int) -> void:
	s.events_seen.erase(EVENT)
	s.story_flags.erase("pip_rocket")
	s.persons.Pip.friendship = 800
	s.day = 6 if answer != 1 else 7
	s.minutes = 541
	s.me.sleeping = false
	travel(s,"agri",Vector2i(59,57))
	s._check_heart_events()
	check(s.cutscene.running and s.cutscene.event_id == EVENT, "Pip's eight-heart weekend visit triggers at the front door.")
	var initial: int = s._count(ID)
	var phases := {}
	for i in 4500:
		if not s.cutscene.running: break
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			var pip: Sprite2D = s.cutscene._actors.get("Pip")
			var native := pip != null and pip.has_method("track_for")
			var pose_path := NATIVE_POSE if native else LEGACY_POSE
			if line.begins_with("Your front door") and pip:
				phases.start = true
				check(pip.texture.resource_path != pose_path, "Pip keeps the surprise out of sight at the start.")
			if line.begins_with("A toy rocketship") and not phases.has("gift") and pip:
				phases.gift = true
				var looking_left: bool = (pip.vframes == 4 and pip.frame_coords.y == 2) if native else (pip.vframes == 1 and pip.flip_h)
				check(pip.texture.resource_path == pose_path and pip.hframes == 4 and looking_left, "Pip holds his four-frame rocket pose facing the player.")
				var rect := pip.get_global_transform_with_canvas() * pip.get_rect()
				check(s.get_viewport_rect().encloses(rect), "The handoff is in view.")
				if s.dialogue._pad:
					check(not rect.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top)), "Pip's handoff clears the dialogue box.")
				check(s._count(ID) == initial, "The toy is still in Pip's hands before the gift.")
				var frames := {}
				for f in 90:
					frames[pip.frame] = true
					await process_frame
				check(frames.size() == 4,"All four handoff frames play during the narration.")
			if "It's for your room" in line and pip:
				phases.received = true
				check(s._count(ID) == initial + 1 and s.slots.has(ID) and pip.texture.resource_path != pose_path, "The gift reaches the inventory once and Pip lowers his hands.")
			if s.dialogue._choosing():
				phases.choice = true
				s.dialogue._option_at = answer
			s.dialogue.advance()
		await process_frame
	check(phases.size() == 4 and s._flag("pip_rocket") and s.events_seen.has(EVENT), "The entire scene completes for reply " + str(answer))
	check(s.persons.Pip.friendship == (780 if answer == 2 else 800), "Pip's original friendship outcome is preserved.")
	check(s._count(ID) == initial + 1, "Exactly one reward for reply " + str(answer))

func point_action(s, at: Vector2, place: bool) -> void:
	var vp: Viewport = s.get_viewport()
	var previous := vp.canvas_transform
	var shifted := previous
	shifted.origin += previous.basis_xform(s.get_global_mouse_position()-at)
	vp.canvas_transform = shifted
	if place: s._use_tool()
	else: s._interact_clicked()
	vp.canvas_transform = previous

func use_at(s,spot: Vector2i) -> void:
	s.selected = s.slots.find(ID)
	check(s.selected >= 0 and s._selected_use() == "build", "The existing rocket ID works from the hotbar.")
	if s.selected >= 0:
		point_action(s,Vector2(spot)*16.0+Vector2(8,8),true)

func drop(s,area: String,spot: Vector2i) -> String:
	travel(s,area,spot+Vector2i.DOWN)
	s.player.scene_face(1)
	var before: int = s._count(ID)
	check(s.place_blocked(ID,spot) == "", "The test location is a clear floor tile in " + area)
	use_at(s,spot)
	var key: String = s._placed_at(spot)
	check(key != "" and s._count(ID) == before-1, "Hotbar placement consumes one toy in " + area)
	if key != "":
		var info: Dictionary = s.placed_nodes[key]
		var prop: Sprite2D = info.sprite
		check(prop.texture.resource_path == DISPLAY and prop.texture.get_size() == Vector2(24,36), "The placed keepsake uses its dedicated 24-by-36 art.")
		check(prop.scale.is_equal_approx(Vector2.ONE*s.ART) and prop.position.y == (spot.y+1)*16 and info.tiles == [spot], "The wooden base stands at the floor edge of its single tile.")
		check(prop.is_visible_in_tree() and s.solid_at(Vector2(spot)*16+Vector2(8,8)), "Placed rocket is present and occupies one tile.")
	return key

func inspect_and_recover(s,key: String) -> void:
	if key.is_empty() or not s.placed_nodes.has(key): return
	var info: Dictionary = s.placed_nodes[key]
	var pos: Vector2 = info.thing.pos
	var before: int = s._count(ID)
	point_action(s,pos,false)
	check(s.dialogue.active and "CHECKED TWICE" in " ".join(s.dialogue._lines), "Right-click reads Pip's inscription.")
	check(s.dialogue._portrait_tex != null and s.dialogue._portrait_tex.resource_path == DETAIL, "The item's inspection shows its hand-lettered close-up.")
	s.dialogue.cancel()
	check(s.placed_nodes.has(key) and s._count(ID) == before, "Closing inspection leaves the rocket on its stand.")
	point_action(s,pos,false)
	if s.dialogue.active: s.dialogue._pick(0)
	check(not s.placed_nodes.has(key) and s._count(ID) == before+1, "Picking it up returns a single item to the pack.")
	check(not s.solid_at(pos), "The display tile is free again after pickup.")

func close_game(s) -> void:
	# Allow the audio mixer to release active streams during accelerated headless playback.
	s.process_mode = Node.PROCESS_MODE_DISABLED
	for player in s.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	s.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)

func ready_game(s) -> void:
	s.creator.open=false
	s.creator.visible=false
	s.title.open=false
	s.welcomed=true
	s.me.sleeping=false
	s.events_seen.append("station_history")

func run() -> void:
	var game = preload("res://main.tscn").instantiate()
	saves = "user://pip_rocket_%d.cfg" % Time.get_ticks_usec()
	game.save_path = saves
	root.add_child(game)
	await process_frame
	ready_game(game)
	game.events_seen.append_array(["pip_2","pip_4"])
	var ev: Dictionary = game.cutscene.scene_def(EVENT)
	game.day=6
	game.minutes=540
	game.persons.Pip.friendship=800
	check(not game._event_ready(ev),"Pip's previous six-heart scene is required.")
	game.events_seen.append("pip_6")
	game.day=3
	check(not game._event_ready(ev),"The weekday gate remains.")
	game.day=6
	game.persons.Pip.friendship=700
	check(not game._event_ready(ev),"Pip still needs eight hearts.")
	Engine.time_scale=2.0
	for a in 3: await play_gift(game,a)
	var icon: Image = load("res://art/items/toy_rocket.png").get_image()
	var cell: Image = game.items_tex.get_image().get_region(Rect2i(122*24,0,24,24))
	icon.convert(Image.FORMAT_RGBA8)
	cell.convert(Image.FORMAT_RGBA8)
	check(game._item_icon(ID) == 122 and cell.get_data() == icon.get_data(), "Inventory slot 122 matches Pip's native icon.")
	var count: int = game._count(ID)
	travel(game,"aptPlayer",Vector2i(14,22))
	use_at(game,Vector2i(14,23))
	check(game._count(ID) == count and game._placed_at(Vector2i(14,23)).is_empty(), "The apartment front door and approach stay clear.")
	travel(game,"aptCoop",SPOT+Vector2i.DOWN)
	use_at(game,SPOT)
	check(game._count(ID) == count and game._placed_at(SPOT).is_empty(), "A visit to another player's private flat does not place your keepsake.")
	# The existing Agri and hotel placements remain available after the change to the home rule.
	for venue in [["agri",Vector2i(58,61)],["hotel",Vector2i(24,20)]]:
		var outside_key := drop(game,venue[0],venue[1])
		if not outside_key.is_empty():
			game._pick_up(outside_key)
	var key := drop(game,"aptPlayer",SPOT)
	inspect_and_recover(game,key)
	key = drop(game,"aptPlayer",SPOT)
	game.flat_works["aptPlayer"] = {"level":1}
	game._refresh_flats()
	var enlarged: String = game.flat_key("aptPlayer")
	key = game._placed_at(SPOT)
	check(enlarged == game.current_area and enlarged != "aptPlayer" and key.begins_with(enlarged), "The displayed rocket follows the apartment expansion.")
	inspect_and_recover(game,key)
	key = drop(game,enlarged,SPOT)
	game._save_game()
	await close_game(game)
	var restored = preload("res://main.tscn").instantiate()
	restored.save_path = saves
	root.add_child(restored)
	await process_frame
	ready_game(restored)
	travel(restored,restored.flat_key("aptPlayer"),SPOT+Vector2i.DOWN)
	key=restored._placed_at(SPOT)
	check(restored._flag("pip_rocket") and restored.events_seen.has(EVENT) and not key.is_empty(), "The reward, seen event and placed furniture survive a reload.")
	var quantity: int = restored._count(ID)
	inspect_and_recover(restored,key)
	check(restored._count(ID) == quantity+1,"The reloaded keepsake can be picked up.")
	var furnishings: Array = restored.MapData.SPOUSE_ROOMS["Freya"]
	check(furnishings.any(func(p): return p[0]=="toy_rocket" and "fighter" in str(p[5])), "Freya's room still uses its own stock display.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves))
	await close_game(restored)
	print("PIP ROCKET QA: 3 replies, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

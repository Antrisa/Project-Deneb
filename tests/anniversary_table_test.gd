extends SceneTree

const EVENT := "forty_6"
const ASSETS := "res://art/lunar/anniversary/"
var failures: Array[String] = []
var runs := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)

func view_ok(game, sprite: Sprite2D, cue: String) -> void:
	var rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
	check(sprite.is_visible_in_tree() and game.get_viewport_rect().encloses(rect), cue + " is in the camera.")
	check(game.cutscene._fade.color.a < 0.01, cue + " is shown after the fade.")
	if game.dialogue._pad != null:
		check(not rect.intersects(game.dialogue._pad.talk_canvas_rect(game.dialogue._top)), cue + " clears the dialogue box.")

func mounted(sprite: Sprite2D, furniture: Sprite2D, file: String, at: Vector2) -> bool:
	return sprite != null and sprite.get_parent() == furniture and sprite.texture.resource_path == ASSETS + file and sprite.position == furniture.offset + at and sprite.scale == Vector2.ONE and sprite.z_index == 0

func play_anniversary(s, hotel: bool, help: int, toast: int) -> void:
	var area := "hotel" if hotel else "mess"
	var table := s.actors.get_node("AnniversaryHotelTable" if hotel else "AnniversaryMessTable") as Sprite2D
	var bench := s.actors.get_node("AnniversaryWorkbench") as Sprite2D
	var ordinary_table := table.get_children()
	var ordinary_bench := bench.get_children()
	s.events_seen.erase(EVENT)
	s.story_flags.erase("forty_anniversary")
	s.mail_due.erase("forty_years")
	s.artie_found_day = 1 if hotel else -1
	s.day = 3
	s.minutes = 600
	s.persons.Tikka.friendship = 620
	s.persons.Sesska.friendship = 620
	s._go_to("eng", Vector2i(57,12), false)
	s._event_area = "eng"
	s._check_heart_events()
	check(s.cutscene.event_id == EVENT and s.cutscene.running, "The ordinary six-heart trigger starts the anniversary.")
	var saw := {}
	var choices := 0
	var frames: Dictionary = {}
	for tick in 6000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			var box := s.cutscene._world_sprites.get("anniversary_box") as Sprite2D
			var setting := s.cutscene._world_sprites.get("anniversary_setting") as Sprite2D
			if line.begins_with("Engineering, mid-morning.") and not saw.has("bench"):
				saw.bench = true
				check(mounted(box, bench, "music_box.png", Vector2(17,13)), "The unfinished music box sits on Tikka's engineering bench.")
				if box: view_ok(s, box, "The bench music box")
			if line.begins_with("One table has a cloth") and not saw.has("table"):
				saw.table = true
				check(s.current_area == area and int(s.minutes) == 1140, "The evening reveal is in the correct room nine hours later.")
				check(mounted(setting, table, area + "_table.png", Vector2(0,-6)), "The anniversary setting sits on the room's own table.")
				check(box == null and bench.get_children() == ordinary_bench, "The morning box leaves with the scene change.")
				if setting:
					check(setting.hframes == 4, "The anniversary candles have four frames.")
					view_ok(s, setting, area + " table introduction")
			if line.begins_with("The music box plays") and not saw.has("song"):
				saw.song = true
				var at := Vector2(7,-1) if hotel else Vector2(12,1)
				check(mounted(box, table, "music_box_playing.png", at), "The playing box sits on the dinner table at the sound cue.")
				if box and setting:
					view_ok(s, box, area + " music box")
					view_ok(s, setting, area + " dinner setting")
					check(box.get_index() > setting.get_index(), "The music box is drawn on top of the cloth.")
					var candle_frames := {}
					# wait by time, not frame count: headless frames come faster than 60 a second,
					# and the 3 fps candles need over a second to show all four frames
					var t0 := Time.get_ticks_msec()
					while Time.get_ticks_msec() - t0 < 3000 and (candle_frames.size() < 4 or frames.size() < 4):
						frames[box.frame] = true
						candle_frames[setting.frame] = true
						await process_frame
					check(candle_frames.size() == 4 and frames.size() == 4, "Both the candles and the mechanism animate during dialogue.")
			if line.begins_with("They dance badly"):
				saw.dance = true
				check(box != null and setting != null, "The couple's gifts remain through the dance.")
			if s.dialogue._choosing():
				s.dialogue._option_at = help if choices == 0 else toast
				choices += 1
			s.dialogue.advance()
		await process_frame
	await process_frame
	check(saw.size() == 4 and choices == 2 and not s.cutscene.running, "Played the whole " + area + " anniversary.")
	check(s.events_seen.has(EVENT) and s._flag("forty_anniversary"), "The anniversary completes and sets its flag.")
	check(s.mail_due.get("forty_years", -1) == s.day + 1, "The couple's letter is due the next day.")
	check(int(s.persons.Tikka.friendship) == 620 + (60 if help == 0 else 0) + (60 if toast == 0 else 0), "Both Tikka choices keep their friendship effects.")
	check(int(s.persons.Sesska.friendship) == 620 + (60 if toast == 0 else -20), "The toast keeps Sesska's friendship effect.")
	check(table.get_children() == ordinary_table and bench.get_children() == ordinary_bench and s.cutscene._world_sprites.is_empty(), "The ordinary table and bench return after the dance.")
	runs += 1

func run() -> void:
	var s = preload("res://main.tscn").instantiate()
	s.save_path = "user://anniversary_table_%d.cfg" % Time.get_ticks_usec()
	root.add_child(s)
	await process_frame
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	var event: Dictionary = s.cutscene.scene_def(EVENT)
	for id in ["station_history", "forty_2", "tikka_2", "tikka_4", "tikka_6", "sesska_2", "sesska_4", "sesska_6"]:
		if not s.events_seen.has(id): s.events_seen.append(id)
	s.day = 3
	s.minutes = 600
	s.persons.Tikka.friendship = 620
	s.persons.Sesska.friendship = 620
	s.events_seen.erase("forty_4")
	check(not s._event_ready(event), "The previous joint event is still required.")
	s.events_seen.append("forty_4")
	s.persons.Sesska.friendship = 595
	check(not s._event_ready(event), "Both partners still need six hearts.")
	s.persons.Sesska.friendship = 620
	s.day = 7
	check(not s._event_ready(event), "The anniversary still starts on a weekday.")
	Engine.time_scale = 2.0
	for hotel in [false, true]:
		for help in 2:
			for toast in 2:
				await play_anniversary(s,hotel,help,toast)
	s._save_game()
	var saved = preload("res://main.tscn").instantiate()
	saved.save_path = s.save_path
	s.queue_free()
	await process_frame
	root.add_child(saved)
	await process_frame
	check(saved._flag("forty_anniversary") and saved.events_seen.has(EVENT) and saved.mail_due.has("forty_years"), "The completed anniversary and its letter survive reloading.")
	check(saved.cutscene._world_sprites.is_empty(), "Loading the save leaves the event furniture clear.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved.save_path))
	saved.queue_free()
	for i in 15: await process_frame
	print("ANNIVERSARY TABLE QA: ",runs," performances, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

extends SceneTree

const EVENTS := preload("res://scripts/heart_events.gd")
const MAP := preload("res://scripts/map_data.gd")
const SHIP := "tobbin_6"
const TOMATO := "merrow_4"
const TREE := "moogli_6"
var errors: Array[String] = []
var saves: String
var game


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not errors.has(label):
		errors.append(label)
		push_error(label)


func boot() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = saves
	root.add_child(game)
	await process_frame
	game.creator.open = false
	game.creator.visible = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false


func travel(area: String, tile: Vector2i) -> void:
	game._go_to(area, tile, false)
	game._event_area = area


func close_game() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for audio in game.find_children("*", "AudioStreamPlayer", true, false):
		audio.stop()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


func portrait(path: String) -> bool:
	var t: Texture2D = game.dialogue._portrait_tex
	return t != null and t.resource_path == "res://art/" + path


func check_belly_interaction() -> void:
	travel("aptMoog", Vector2i(17,8))
	for t in game.things:
		if t.area == "aptMoog" and t.name == "Nub's toy chest":
			var viewport: Viewport = game.get_viewport()
			var old := viewport.canvas_transform
			var shifted := old
			shifted.origin += old.basis_xform(game.get_global_mouse_position() - t.pos)
			viewport.canvas_transform = shifted
			game._interact_clicked()
			viewport.canvas_transform = old
			check(game.dialogue.active and portrait("portrait_offcut.png") and "toy hammer" in " ".join(game.dialogue._lines), "Nub's chest opens the carved underside and keeps its original description")
			game.dialogue.cancel()
			check(game.moogli_art.chest_ship.is_visible_in_tree(), "Inspecting the ship leaves it on the lid")
			return
	check(false, "The toy chest retains its map inspection target")


func play_scene(id: String, choice: int, dome: bool) -> void:
	var art = game.moogli_art
	var flag_name: String = {SHIP:"tobbin_starship", TOMATO:"merrow_tomatoes", TREE:"moogli_first_tree"}[id]
	var letter: String = {SHIP:"", TOMATO:"merrow_seeds", TREE:"moogli_tree"}[id]
	game.story_flags.erase(flag_name)
	game.story_flags["east_dome"] = dome
	game.mail_due.erase(letter)
	game.events_seen.erase(id)
	for who in ["Tobbin", "Merrow", "Nub"]:
		game.persons[who].friendship = 650
	game.day = 7 if id == TREE else 3
	game.minutes = 600 if id == TREE else (1200 if id == SHIP else 900)
	var ev: Dictionary = game._event_place(game.cutscene.scene_def(id))
	travel(ev.area, Vector2i(ev.player[0],ev.player[1]))
	check(game._event_ready(ev), "The event is eligible in its normal place and time: " + id)
	check(not game._flag(flag_name), "The reward flag starts clear: " + id)
	if id == SHIP:
		check(not art.bench_ship.visible and not art.chest_ship.visible, "The toy is hidden before the carving")
	elif id == TOMATO:
		check(not art.drum.visible and not game._solid_in("east", art.DRUM_TILE), "The undiscovered drum leaves its tile open")
	else:
		check(not art.tub_tree.visible and not art.dome_tree.visible, "Tree starts in neither bed")
	game._check_heart_events()
	check(game.cutscene.running and game.cutscene.event_id == id, "The natural trigger starts " + id)
	var beats := {}
	var labels: Array
	match id:
		SHIP: labels = ["bench","secret","belly","chest","choice"]
		TOMATO: labels = ["drum","water","choice"]
		_: labels = ["hands","soil","choice"]
	for i in 6000:
		if not game.cutscene.running: break
		if game.dialogue.active:
			var d = game.dialogue
			var line: String = d._lines[d._index]
			if line.begins_with("It's a starship."):
				beats.bench = true
				var tobbin: Sprite2D = game.cutscene._actor("Tobbin")
				var bench: Sprite2D = art.bench_ship.get_parent()
				check(tobbin.tile == Vector2i(31,22) and not (bench.global_transform*bench.get_rect()).has_point(tobbin.global_position-Vector2(0,16)), "Tobbin is visible at the working end of the bench")
				check(art.bench_ship.is_visible_in_tree() and not art.chest_ship.visible, "Carving appears on the workbench only")
			elif line.begins_with("Daaad?"):
				beats.secret = true
				check(not art.bench_ship.visible and not art.chest_ship.visible, "Tobbin hides the present when Nub comes in")
			elif line.begins_with("He blows off the dust"):
				beats.belly = true
				check(art.bench_ship.visible and portrait("portrait_offcut.png"), "Both carved lines can be seen as Tobbin finishes")
			elif line.begins_with("Nub is asleep"):
				beats.chest = true
				check(art.chest_ship.is_visible_in_tree() and not art.bench_ship.visible and not game._flag(flag_name), "Tobbin sets the toy on the chest before the event completes")
			elif line.begins_with("Tucked in the corner"):
				beats.drum = true
				check(art.drum.is_visible_in_tree() and portrait("portrait_star-tomatoes.png"), "The drum and its three-plant detail appear at the reveal")
				check(game.solid_at(Vector2(art.DRUM_TILE)*16+Vector2(8,8)), "The drum occupies its own tile by the last scrubber")
				check(not game._solid_in("east", Vector2i(105,67)), "The aisle beside the drum is open")
			elif line.begins_with("She gives each plant"):
				beats.water = true
				check(game.cutscene._actor("Merrow").tile == Vector2i(106,68), "Merrow waters from the tile beside the barrel")
				check(art.drum.visible and not game._flag(flag_name),"All three plants stay in place while Merrow waters")
			elif line.begins_with("In her cupped hands"):
				beats.hands = true
				check(portrait("portrait_bluebark.png"), "The two leaves and dusty-blue stem can be examined during the handoff")
				var merrow: Sprite2D = game.cutscene._actor("Merrow")
				var native: bool = merrow.has_method("track_for")
				var held_art := "res://art/merrow/seedling.png" if native else "res://art/moogli_bluebark_hands.png"
				check(merrow.texture.resource_path == held_art and merrow.hframes == 4 and merrow.vframes == (4 if native else 1), "Merrow holds the two-leaf seedling in her four-frame pose")
				check(not art.tub_tree.visible and not art.dome_tree.visible, "The soil is empty while Merrow holds the seedling")
			elif line.begins_with("The first tree from") or line.begins_with("In the tub for now"):
				beats.soil = true
				check(art.tub_tree.is_visible_in_tree() == (not dome) and art.dome_tree.is_visible_in_tree() == dome and not game._flag(flag_name), "Planting shows one sapling in this version of the scene")
			if d._choosing():
				beats.choice = true
				d._option_at = choice
			d.advance()
		await process_frame
	check(not game.cutscene.running and beats.has_all(labels), "All beats finish for %s reply %d, dome=%s" % [id,choice+1,dome])
	check(art.phase.is_empty() and game._flag(flag_name) and game.events_seen.has(id), "Completion persists the original story state: " + id)
	var expected: int = [60,30,-20][choice]
	check(game.persons[ev.who].friendship == 650 + expected, "The original friendship outcome is retained for %s reply %d" % [id,choice+1])
	if id == TREE:
		var extra: int = [30,15,0][choice]
		check(game.persons.Tobbin.friendship == 650+extra and game.persons.Nub.friendship == 650+extra, "The family's secondary friendship changes are retained")
	if letter != "":
		check(game.mail_due.get(letter,-1) == game.day+1, "Original next-day letter scheduled: " + letter)
	if id == SHIP: check_belly_interaction()
	print("PLAYED ",id," reply ",choice+1," dome ",dome," stages ",beats.keys())


func run() -> void:
	saves = "user://family_props_%d.cfg" % Time.get_ticks_usec()
	await boot()
	game.events_seen.append_array(EVENTS.ORDER)
	if not game.events_seen.has("station_history"): game.events_seen.append("station_history")
	var art = game.moogli_art
	check(MAP.AREAS.east.floor[art.GARDEN_TILE.y][art.GARDEN_TILE.x] == "s", "The garden planting is in grass clear of the paved walk")
	check(art.bench_ship != null and art.chest_ship != null and art.drum != null and art.tub_tree != null and art.dome_tree != null, "All five display locations are bound")
	if not errors.is_empty():
		await close_game()
		quit(1)
		return
	Engine.time_scale = 2.0
	for id in [SHIP,TOMATO]:
		for choice in 3: await play_scene(id,choice,true)
	for has_dome in [true,false]:
		for choice in 3: await play_scene(TREE,choice,has_dome)
	await process_frame
	check(art.tub_tree.is_visible_in_tree() and not art.dome_tree.visible, "The tub keeps the sapling after a flat planting")
	game._save_game()
	await close_game()
	await boot()
	travel("aptMoog",Vector2i(19,23))
	art = game.moogli_art
	check(art.chest_ship.is_visible_in_tree() and art.tub_tree.is_visible_in_tree(), "The toy and tree both survive a flat save reload")
	game._custodian_fix("blast")
	await process_frame
	check(game._flag("east_dome") and not art.tub_tree.visible, "Repairing the dome empties the tub on this visit")
	travel("east",Vector2i(120,47))
	check(art.dome_tree.is_visible_in_tree() and art.drum.is_visible_in_tree(), "The transplanted tree and the discovered drum are in the East Complex")
	game._save_game()
	await close_game()
	await boot()
	travel("east",Vector2i(120,47))
	check(game.moogli_art.dome_tree.is_visible_in_tree() and game.moogli_art.drum.is_visible_in_tree(), "The garden tree and tomatoes survive another reload")
	travel("aptMoog",Vector2i(17,8))
	check(not game.moogli_art.tub_tree.visible and not game.moogli_art.dome_tree.visible, "No second tree appears in the flat after transplant")
	check_belly_interaction()
	await close_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves))
	print("MOOGLI FAMILY PROPS QA: 12 scene playthroughs, original rewards, inspection, transplant and 2 reloads; ",errors.size()," failures")
	quit(0 if errors.is_empty() else 1)

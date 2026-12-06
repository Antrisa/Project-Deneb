extends SceneTree

const HEARTS := preload("res://scripts/heart_events.gd")
const TIMES := {"guard_4": [6, 610], "saffi_2": [2, 545], "kit_6": [3, 930],
		"kit_4": [2, 1180], "saffi_8": [7, 775]}
const FLAGS := {"guard_4": "guard_model_ship", "saffi_2": "saffi_basket", "kit_6": "kit_security",
		"kit_4": "kit_beacon", "saffi_8": "saffi_potluck"}
const GIFTS := ["moon_wheat_bread", "star_tomato_soup", "crater_potato_seeds"]
var game
var save_name: String
var failures: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)


func boot() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = save_name
	root.add_child(game)
	await process_frame
	game.creator.open = false
	game.creator.visible = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false


func close_game() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for sound in game.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


func travel(area: String, t: Vector2i) -> void:
	game._go_to(area, t, false)
	game._event_area = area


func detail() -> String:
	var face: Texture2D = game.dialogue._portrait_tex
	return face.resource_path if face != null else ""


func picture(label: String) -> bool:
	return detail() == "res://art/portrait_%s.png" % label and game.dialogue._portrait_tex.get_size() == Vector2(128,128)


func look_at(label: String, expected: String) -> void:
	var hits: Array = game.things.filter(func(t): return t.area == "aptSec" and t.name == label)
	check(hits.size() == 1, "One reachable Look target for " + label)
	if hits.size() != 1: return
	var at: Vector2 = hits[0].pos
	var tile := Vector2i((at/16.0).floor()) + Vector2i.DOWN
	travel("aptSec", tile)
	check(not game.solid_at(Vector2(tile)*16 + Vector2(8,8)), "Walkable approach to " + label)
	var sprite: Sprite2D = game.family_props.chart if label == "Kit's sky chart" else game.family_props.on_shelf
	var point := sprite.to_global(sprite.get_rect().get_center())
	if label == "Family bookshelf" and not sprite.visible:
		point = sprite.get_parent().to_global(sprite.get_parent().get_rect().get_center())
	var viewport: Viewport = game.get_viewport()
	var original := viewport.canvas_transform
	var shifted := original
	shifted.origin += original.basis_xform(game.get_global_mouse_position() - point)
	viewport.canvas_transform = shifted
	var target = game._thing_under_mouse()
	check(target != null and target.name == label and game._in_reach(target), "Right-click reaches the drawn surface of " + label)
	game._interact_clicked()
	viewport.canvas_transform = original
	check(game.dialogue.active and (picture(expected) if expected != "" else detail().is_empty()), "Inspection of " + label + " shows " + expected)
	if game.dialogue.active: game.dialogue.cancel()


func dress_area() -> void:
	var props = game.family_props
	var art: Sprite2D = game.cutscene._world_sprites.get("potluck_tables")
	check(art != null and art.texture.get_size() == Vector2(64,32) and art.z_index == 0, "The two tables use one 64-by-32 world sprite on the ordinary depth layer")
	if art == null: return
	check(props.chair != null and props.chair.texture.resource_path.ends_with("/chair_s.png"), "The place beside Rusk faces front")
	check(props.potluck_seat().dir == 0 and game.seat_for("main", props.SEAT) == props.potluck_seat(), "The temporary seat uses the game's sitting anchor")
	for x in range(112,115):
		var tile := Vector2i(x,102)
		check(game.solid_at(Vector2(tile)*16 + Vector2(8,8)) and not game._npc_walkable("main",tile,{}), "The buffet blocks feet and paths at " + str(tile))
	for end in [Vector2i(114,99),Vector2i(116,99),props.SEAT]:
		var path: Array = game.find_path("main",Vector2i(115,104),[end])
		check(not path.is_empty() and path.back() == end, "Clear route to the board, calendar and dining place " + str(end))
		for p in path: check(not props.blocks("main",p), "Guests walk around the food")


func scene(id: String, reply: int) -> void:
	var ev: Dictionary = HEARTS.EVENTS[id]
	var props = game.family_props
	game.events_seen.clear()
	game.events_seen.append_array(HEARTS.ORDER)
	game.events_seen.erase(id)
	if not game.events_seen.has("station_history"): game.events_seen.append("station_history")
	game.story_flags.erase(FLAGS[id])
	if id == "kit_4":
		game.story_flags.erase("kit_chart_logged")
		game.mail_due.erase("kit_coordinates")
	if id == "saffi_8": game.story_flags.erase("perk_well_fed")
	for who in ["Garrick","Saffi","Kit"]: game.persons[who].friendship = int(ev.hearts)*100
	game.day = TIMES[id][0]
	game.minutes = TIMES[id][1]
	var origin := Vector2i(ev.player[0], ev.player[1])
	travel(ev.area,origin)
	var before: Array = []
	for item in GIFTS: before.append(game._count(item))
	game._check_heart_events()
	check(game.cutscene.running and game.cutscene.event_id == id, "Normal heart-event trigger starts " + id)
	var beats := {}
	var chosen := false
	for frame in 6000:
		if not game.cutscene.running: break
		if game.dialogue.active:
			var d = game.dialogue
			var line: String = d._lines[d._index]
			if d._choosing():
				d._option_at = reply
				chosen = true
			var mark := ""
			if line.begins_with("Saturday at Garrick"):
				mark = "building"
				check(game.cutscene._actors.Kit.tile == Vector2i(8,18) and game.cutscene._actors.Garrick.tile == Vector2i(7,18), "Both builders stand at the same table")
				check(props.on_table.is_visible_in_tree() and not props.on_shelf.visible, "The family builds exactly one model on its table")
			elif line.begins_with("It takes until lunch"):
				mark = "model"
				check(picture("model") and props.on_table.visible, "The finished model appears in the apartment and close-up")
			elif line.begins_with("Someone is coming up"):
				mark = "carry"
				var actor = game.cutscene._actors.Saffi
				check("carry_basket" in actor.texture.resource_path, "Saffi carries the basket on the approach")
			elif line.begins_with("Bread, still warm"):
				mark = "basket"
				var actor = game.cutscene._actors.Saffi
				check(picture("basket") and "offer_basket" in actor.texture.resource_path, "Saffi offers the basket in her hands with the inventory close-up")
				check(actor.tile == Vector2i(59,59) and game.player_tile() == Vector2i(59,57), "The doorway stays clear during the gift")
			elif line.begins_with("The Shuttle Bay. A small fox"):
				mark = "poster"
				var actor = game.cutscene._actors.Kit
				check("poster" in actor.texture.resource_path and picture("poster"), "Kit holds the wanted poster in the shuttle bay")
			elif line.contains("WANTED: the Chernobog"):
				mark = "wanted"
				check("poster" in game.cutscene._actors.Kit.texture.resource_path, "The poster stays in Kit's hands for his reading")
			elif line.begins_with("Kit's room."):
				mark = "chart"
				check(props.chart.is_visible_in_tree() and props.chart.texture == props.CHART, "The unmarked chart is fixed inside the existing telescope-room frame")
			elif line.begins_with("Kit writes it on"):
				mark = "log"
				props.refresh(game)
				check(reply == 0 and picture("logbook") and props.chart.texture == props.LOGGED, "Only the logging choice writes the exact signal on Kit's sky chart")
			elif line.begins_with("Sunday by the fountain"):
				mark = "potluck"
				check(picture("potluck") and props.potluck, "The potluck is set up before the reveal")
				if not beats.has(mark): dress_area()
			elif line.begins_with("You sit. A plate"):
				mark = "sit"
				check(game.cutscene._actors.Rusk.tile == props.SEAT + Vector2i.LEFT, "The player has the place immediately beside Rusk")
				check(reply == 0 and game.player.sitting and game.player._dir == 0, "The player actually sits facing front beside Rusk")
			if mark != "" and not beats.has(mark):
				beats[mark] = true
			d.advance()
		await process_frame
	check(chosen and not game.cutscene.running and game.events_seen.has(id) and game._flag(FLAGS[id]), "The reply and existing completion flag are preserved for " + id)
	var need: Array = {"guard_4":["building","model"], "saffi_2":["carry","basket"], "kit_6":["poster","wanted"], "kit_4":["chart"], "saffi_8":["potluck"]}[id]
	check(beats.has_all(need), "All prop beats played in " + id)
	if id == "saffi_2":
		for n in GIFTS.size():
			check(game._count(GIFTS[n]) == before[n] + [1,1,5][n], "Saffi gives exactly the scripted amount of "+GIFTS[n])
	if id == "kit_4":
		check(beats.has("log") == (reply == 0) and game._flag("kit_chart_logged") == (reply == 0), "Writing the log is specific to its reply")
		check(game.mail_due.has("kit_coordinates") or game.mail_days.has("kit_coordinates"), "The original beacon coordinates are still mailed")
	if id == "saffi_8":
		check(beats.has("sit") == (reply == 0) and game._flag("perk_well_fed"), "Every potluck reply grants Well Fed")
		check(not game.player.sitting and not props.potluck and props.chair == null and game.cutscene._world_sprites.is_empty(), "Potluck seat and both tables clear under the fade")
		var tile := Vector2i(113,102)
		check(game.seat_for("main",props.SEAT).is_empty() and not game.solid_at(Vector2(tile)*16+Vector2(8,8)), "The plaza floor reopens after supper")
	if id == "guard_4":
		check(not props.on_table.visible and props.on_shelf.is_visible_in_tree(), "The finished model moves to the bookshelf")
	print("FAMILY SCENE ", id, " reply ",reply+1," ",beats.keys())


func run() -> void:
	save_name = "user://family_props_test_%d.cfg" % Time.get_ticks_usec()
	await boot()
	travel("aptSec",Vector2i(17,23))
	check(not game.family_props.on_table.visible and not game.family_props.on_shelf.visible, "The ship does not predate the family event")
	look_at("Family bookshelf","")
	look_at("Kit's sky chart","skychart")
	for id in TIMES:
		for reply in [1,2,0]: await scene(id,reply)
	game._save_game()
	await close_game()
	await boot()
	travel("aptSec",Vector2i(30,15))
	check(game.family_props.on_shelf.is_visible_in_tree() and game.family_props.chart.texture == game.family_props.LOGGED, "Completed family model and written chart survive save and reload")
	look_at("Family bookshelf","model")
	look_at("Kit's sky chart","logbook")
	travel("main",Vector2i(115,104))
	check(not game.family_props.on_shelf.is_visible_in_tree() and not game.family_props.potluck, "Apartment art and event furniture stay in their own scenes")
	await close_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_name))
	print("FAMILY PROP QA: 15 outcomes, shelf and chart inspections, fountain paths, front-facing seat, rewards and reload. Failures: ",failures.size())
	quit(0 if failures.is_empty() else 1)

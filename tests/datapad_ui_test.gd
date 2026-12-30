extends SceneTree
# The datapad is drawn into a SubViewport. Its hit list, not the focus
# owner of the outer viewport, drives mouse, keyboard and D-pad navigation.

var game
var pad
var filename := "user://datapad_ui_%d.cfg" % Time.get_ticks_usec()
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func center(id: String) -> Vector2:
	for hit in pad.hits:
		if hit[0] == id:
			return pad._layout * Rect2(hit[1], hit[2], hit[3], hit[4]).get_center()
	check(false, "Missing " + id + " on " + str(pad.page))
	return Vector2(-1, -1)


func mouse(id: String, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = pad.get_global_transform_with_canvas() * center(id)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	pad._pointer(event)


func click(id: String) -> void:
	mouse(id, true)
	# A press can open a different screen before the release.
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	pad._pointer(event)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	pad._input(event)


func step_to(direction: Key, id: String) -> void:
	var start: String = pad._focus_id
	key(direction)
	check(pad._focus_id == id, "From %s expected %s, got %s" % [start, id, pad._focus_id])


func check_targets() -> void:
	var seen := {}
	for hit in pad.hits:
		var id: String = hit[0]
		check(not seen.has(id), str(pad.page) + " duplicate focus stop " + id)
		seen[id] = true
		check(pad._at(center(id)) == id, str(pad.page) + " blocked target " + id)
	if pad.page != "HUD":
		check(seen.has(pad._focus_id), str(pad.page) + " missing focus")


func text_rect(value: String) -> Rect2:
	for draw in pad.commands:
		if draw[0] == "t" and draw[3] == value:
			return Rect2(draw[1], draw[2], pad._width(value, draw[4]), 15)
	check(false, "Missing text " + value)
	return Rect2()


func check_hud() -> void:
	game._go_to("main", Vector2i(102, 70), false)
	game.repair_stage = 2
	game.shops.drink = "spacer_fizz"
	game.shops.drink_left = 84.0
	game.datapad.sync(false)
	check(pad.zone_caption == "Library", "Library path belongs to the library")
	check(not game.hud_zone.visible and not game.hud_goal.visible, "No duplicate map labels")
	pad.set_vitals(5, 180, 12, 540)
	pad.notify_player("Saved")
	var zone := text_rect("Library")
	var drink := text_rect("Spacer fizz")
	check(drink.position.y >= zone.end.y, "Drink clears the location")
	check(not text_rect("Ship repairs").intersects(text_rect("2/3")), "Repair count fits")
	check(not text_rect("Low energy").intersects(text_rect("12/540")), "Low energy and its value fit")
	check(text_rect("Saved").end.y < text_rect("Watering can").position.y, "Notice clears the tool")
	game.player.position = game._feet(Vector2i(102, 76))
	game.datapad.sync(false)
	check(pad.zone_caption == "Flower garden", "The garden still has its own name")
	game.dialogue.active = true
	game.datapad.sync(true)
	check(pad.hud_hidden and pad.hits.is_empty() and pad.commands.is_empty(), "No HUD behind dialogue")
	game.dialogue.active = false
	game.shops.drink = ""
	game.datapad.sync(false)
	check(not pad.hud_hidden, "HUD returns after dialogue")
	pad._toast_seconds = 0.0
	pad._toast = ""


func check_back() -> void:
	pad.control_scheme = "Pad"
	pad.show_page("Pause")
	check(pad._focus_id == "resume", "Pause starts on Resume")
	key(KEY_DOWN)
	check(pad._focus_id == "settings", "D-pad reaches Settings")
	key(KEY_ENTER)
	check(pad.page == "System", "Settings opens")
	click("controlspage")
	click("controls/Keys")
	check(pad._controls_view == "Keys" and pad.control_scheme == "Pad", "Guide does not change the input device")
	check_targets()
	key(KEY_ESCAPE)
	check(pad.page == "System" and pad._focus_id == "controlspage", "Return to All controls")
	key(KEY_ESCAPE)
	check(pad.page == "Pause" and pad._focus_id == "settings", "Return to Settings")
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(pad._focus_id == "modal/cancel", "Cancel is the safe default")
	check_targets()
	for h in pad.hits:
		check(str(h[0]).begins_with("modal/"), "Confirmation traps input")
	key(KEY_ESCAPE)
	check(pad.page == "Pause" and pad._focus_id == "title", "Cancel restores Return to title")
	key(KEY_ESCAPE)
	check(pad.page == "HUD", "One more Back resumes play")


func check_pack() -> void:
	pad.show_page("Inventory")
	check_targets()
	step_to(KEY_RIGHT, "filter/Tools")
	step_to(KEY_RIGHT, "filter/Supplies")
	step_to(KEY_LEFT, "filter/Tools")
	step_to(KEY_DOWN, "bagslot/1")
	step_to(KEY_LEFT, "bagslot/0")
	for i in range(1, 8):
		step_to(KEY_RIGHT, "bagslot/" + str(i))
	step_to(KEY_RIGHT, "gear/armor")
	step_to(KEY_UP, "gear/head")
	step_to(KEY_RIGHT, "gear/hat")
	step_to(KEY_DOWN, "gear/outfit")
	step_to(KEY_DOWN, "gear/ring1")
	step_to(KEY_RIGHT, "gear/ring2")
	for tool in ["hoe", "watering_can", "axe", "fishing_rod", "laser", "blaster"]:
		check(pad.catalog[tool][1] == "Tools" and pad.catalog[tool][2] != "Mineral", "Correct tool group for " + tool)
	check(pad.catalog.moon_wheat_seeds[1] == "Supplies", "Seeds in Supplies")
	check(pad.catalog.quartz[2] == "Mineral", "Quartz stays a mineral")
	mouse("bagslot/0", true)
	mouse("bagslot/1", false)
	check(game.slots[0] == "watering_can" and game.slots[1] == "hoe", "Drag swaps slots")
	pad._focus_id = "bagslot/0"
	pad._pointer_active = false
	key(KEY_ENTER)
	key(KEY_RIGHT)
	check(pad._held == 0 and pad._focus_id == "bagslot/1", "Controller carries the tool")
	check(game.slots[0] == "watering_can", "Moving focus did not commit the swap")
	key(KEY_ENTER)
	check(game.slots[0] == "hoe" and game.slots[1] == "watering_can", "Controller swaps back")
	click("gear/head")
	check_targets()
	key(KEY_ESCAPE)
	check(pad._focus_id == "gear/head", "Return to the original gear slot")


func check_skills() -> void:
	game.skill_xp = {"farming": 2150, "mining": 15000}
	game.skill_perks = {"mining": ["prospector"]}
	pad.show_page("Skills")
	check_targets()
	for row in 5:
		for level in range(1, 11):
			var id := "skillpip/%d:%d" % [row, level]
			check(pad._at(center(id)) == id, "Level under row " + id)
	step_to(KEY_DOWN, "skillrow/1")
	step_to(KEY_UP, "skillrow/0")
	step_to(KEY_RIGHT, "skillpip/0:1")
	step_to(KEY_DOWN, "skillpip/1:1")
	step_to(KEY_UP, "skillpip/0:1")
	for level in range(2, 11):
		step_to(KEY_RIGHT, "skillpip/0:" + str(level))
	step_to(KEY_RIGHT, "perkoffer/farming")
	key(KEY_ENTER)
	check(pad.page == "Perk" and pad._focus_id == "back", "Open a choice without picking it")
	check_targets()
	key(KEY_ESCAPE)
	check(pad.page == "Skills" and pad._focus_id == "perkoffer/farming", "Restore pending choice")
	check(game.pending_perk_for("farming") == ["farming", 5], "Deferred perk stays available")
	click("perkoffer/farming")
	click("perkpick/gardener")
	check(game.skill_perks.farming == ["gardener"], "Pick a level 5 perk")
	check(pad.page == "Perk", "Another choice is ready")
	click("perkpick/smith")
	check(game.skill_perks.mining == ["prospector", "smith"], "Pick a level 10 perk")
	check(pad.page == "Skills", "Return to the skill list")


func check_map() -> void:
	for who in game.persons:
		game.persons[who].met = true
	pad.show_page("Crew")
	step_to(KEY_RIGHT, "crewrow/8")
	step_to(KEY_LEFT, "crewrow/0")
	pad.show_page("Map")
	check_targets()
	step_to(KEY_UP, "map_layer/0")
	step_to(KEY_RIGHT, "map_layer/1")
	step_to(KEY_LEFT, "map_layer/0")
	step_to(KEY_DOWN, "directory/0")
	check(pad.sector_marks.size() > 16, "Full concourse directory")
	check(text_rect("Manufacturing hub").end.x <= 695, "Complete place name")
	click("mark/17")
	check(pad._focus_exists("directory/17"), "Selecting a pin turns to its directory page")
	click("mark_pages/prev")
	check(pad._focus_exists("directory/8"), "Previous page of places")
	step_to(KEY_RIGHT, "mark_pages/next")
	step_to(KEY_LEFT, "mark_pages/prev")
	# A crowd on one doorway, two hotel guests with the same name and a
	# scout marker. These are separate targets with stable world positions.
	var at: Vector2 = pad.sector_marks[4][0]
	pad.sector_people = [[at, "Ooma"], [at, "Stu"], [at, "Ari", "guest"], [at, "Ari", "guest"]]
	pad.sector_forage = [[at, "Rare vein", "rare"]]
	pad.sector_you = at
	pad.refresh()
	check_targets()
	click("map_layer/1")
	click("directory/1")
	key(KEY_LEFT)
	check(pad._focus_id == "person/1", "Reach a crowded resident pin")
	key(KEY_RIGHT)
	check(pad._focus_id == "directory/1", "Return to the same resident")
	check(pad.sector_people[1][0] == at, "Only the badges have moved")
	click("map_layer/2")
	check_targets()
	pad.show_page("HUD")


func check_live_directory() -> void:
	# A player can arrive, leave or pick something up while their partner
	# reads the map. Move a selected guest across the page boundary.
	pad.show_page("Map")
	var panel = pad.sector_panel
	var at := Vector2(40, 80)
	var people := []
	for name in ["Ana", "Ooma", "Stu", "Job", "Bram", "Pip", "Jasper"]:
		people.append([at, name])
	people.append([at, "Ari (guest)", "guest", 3])
	people.append([at, "Ari (guest)", "guest", 4])
	var finds := [[at, "Geode", "rare"], [at + Vector2.RIGHT, "Geode", "rare"]]
	panel.update_live(pad, people, finds)
	pad.refresh()
	click("map_layer/1")
	step_to(KEY_RIGHT, "map_layer/2")
	step_to(KEY_LEFT, "map_layer/1")
	click("mark_pages/next")
	click("directory/8")
	check(panel.sheet == 1 and panel.selected == "person/8", "Second Ari is on page two")
	var moved := people.slice(1)
	moved[7] = [at + Vector2.DOWN, "Ari (guest)", "guest", 4]
	panel.update_live(pad, moved, finds)
	pad.refresh()
	check(panel.layer == 1 and panel.sheet == 0, "Follow the guest across pages")
	check(panel.selected == "person/7" and pad._focus_id == "directory/7", "Same guest after moving")
	key(KEY_LEFT)
	check(pad._focus_id == "person/7", "Left finds the new pin")
	panel.update_live(pad, people, finds)
	pad.refresh()
	check(pad._focus_id == "person/8" and panel.sheet == 1, "Pin and visible directory move together")
	panel.update_live(pad, moved.slice(0, 7), finds)
	pad.refresh()
	check(panel.selected == "" and pad._focus_id == "map_layer/1", "Clear a departed guest")
	click("map_layer/2")
	click("directory/1")
	panel.update_live(pad, [], finds.slice(1))
	pad.refresh()
	check(panel.layer == 2 and panel.selected == "forage/0", "Follow the same geode")
	check(pad._focus_id == "directory/0", "Still focused on the remaining site")
	panel.update_live(pad, [], [])
	pad.refresh()
	check(panel.selected == "" and panel.layer == 0, "Last site collected")
	check(not pad._focus_exists("map_layer/2") and pad._focus_exists(pad._focus_id), "Focus survives losing Finds")
	pad.show_page("HUD")


func check_floor(n: int) -> void:
	seed(7331 + n)
	game._enter_cavern(n)
	game.datapad.sync(false)
	pad.show_page("Map")
	var glare: bool = n > game.SUN_BASE
	var up := "The waystone" if glare else "Ladder up"
	var down := "The way on" if glare else "Shaft down"
	var floor_text := "Leg %d" % (n - game.SUN_BASE) if glare else "Floor %d" % n
	check(pad.zone_caption.contains(floor_text) and pad.sector_title.contains(floor_text), "Correct level on map and HUD")
	check(pad.sector_marks.any(func(m): return m[1] == up), "Known exit " + up)
	check(not pad.sector_marks.any(func(m): return m[1] == down), "No undiscovered route")
	pad.show_page("HUD")
	for rock in game.things:
		if rock.area == game.cav_key and rock.kind == "ore" and game.ore_nodes[rock.node].item == "stone":
			game.cav_rocks_left = 1
			game._mine(rock)
			break
	pad.show_page("Map")
	check(game.cav_shaft and pad.sector_marks.any(func(m): return m[1] == down), "New route on cached map")
	check_targets()
	pad.show_page("HUD")
	game._clear_cavern()


func check_donations() -> void:
	for donation in [game.museum_view, game.aquarium_view]:
		donation.open = true
		game.datapad.sync(true)
		check(pad.hud_hidden and pad.commands.is_empty() and pad.hits.is_empty(), "No HUD under the donation strips")
		donation.open = false
		game.datapad.sync(false)
		check(not pad.hud_hidden and not pad.hits.is_empty(), "Hotbar returns after the donation")
	game.garden_busy = true
	game.datapad.sync(true)
	check(not pad.hud_hidden and not pad.hits.is_empty(), "Keep the water gauge visible while refilling")
	game.garden_busy = false
	game.datapad.sync(false)


func check_shop() -> void:
	var shop = game.ship_store
	game.augments = ["salvage_arm", "nano_patch"]
	shop.open_store(game.ShipData.STORES["ooma"], Callable())
	for mode in 2:
		shop._click("mode/" + str(mode), Vector2.ZERO, MOUSE_BUTTON_LEFT)
		shop.screen.redraw()
		var words: Array = []
		for cmd in shop.screen.cmds:
			if cmd[0] == "t":
				words.append(str(cmd[3]).to_lower())
		check(words.has("nano-patch swarm"), "Full name in the ship store")
		if mode == 1:
			check(words.has("bram's salvage arm"), "Full name on the sell side")
	shop.close()


func check_builder() -> void:
	game._go_to("hotel", Vector2i(37, 28), false)
	var builder = game.hotel_builder
	for id in builder.HotelScript.FURNITURE:
		var recipe: Dictionary = builder._recipe(id)
		if recipe.has("learn"):
			game.story_flags[recipe.learn] = true
	builder.start()
	var pieces: Array = builder._pieces()
	check(pieces.size() == builder.HotelScript.FURNITURE.size(), "Every hotel recipe is unlocked")
	var seen: Array = []
	var screen = builder.screen
	var pages := ceili(pieces.size() / float(builder.PALETTE_SIZE))
	for page in pages:
		screen.redraw()
		check(builder._palette_page(pieces) == page, "Page follows the selected piece")
		for hit in screen.hits:
			var id: String = hit[0]
			if not id.begins_with("piece:"):
				continue
			var box: Rect2 = hit[1]
			check(screen.hit_at(box.get_center()) == id, "Clickable " + id)
			var item := id.trim_prefix("piece:")
			var title := ""
			for cmd in screen.cmds:
				if cmd[0] != "t" or cmd[4] != "label" or not box.has_point(Vector2(cmd[1], cmd[2])):
					continue
				check(cmd[1] + screen.width(cmd[3], cmd[4]) <= box.end.x - 1, "Label fits " + item)
				title += str(cmd[3])
			check(title.replace(" ", "") == builder._name(item).replace(" ", ""), "Complete name for " + item)
			seen.append(item)
		if page + 1 < pages:
			builder._click("palette/next", Vector2.ZERO, MOUSE_BUTTON_LEFT)
	check(seen == pieces, "Each piece appears once, in selection order")
	builder._click("palette/prev", Vector2.ZERO, MOUSE_BUTTON_LEFT)
	check(builder._palette_page(pieces) == pages - 2, "Previous builder page")
	builder.piece = pieces.back()
	builder._cycle(1)
	check(builder.piece == pieces[0], "Shoulder and Tab wrap to the first page")
	builder._toggle_blueprint()
	check(builder._pieces() == ["hotel_wall", "hotel_door"], "Only offer pieces that can be planned")
	builder._cycle(-1)
	check(builder.piece == "hotel_door", "Cycle stays in the plan")
	builder._toggle_blueprint()
	check(builder._pieces() == pieces, "Return to the complete list")
	builder.close()


func run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = filename
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.title.open = false
	game.creator.open = false
	game.creator.first_time = false
	game.welcomed = true
	game.me.sleeping = false
	pad = game.datapad.pad
	var tools := ["hoe", "watering_can", "laser"]
	for k in tools.size():
		game._give(tools[k], 1)
		game.slots[k] = tools[k]
	game.selected = 1
	pad.show_page("HUD")
	check_hud()
	check_back()
	check_pack()
	check_skills()
	check_map()
	check_live_directory()
	game.selected = 2
	check_floor(6)
	check_floor(101)
	check_donations()
	check_shop()
	check_builder()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.queue_free()
	for i in 5:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	print("Datapad UI: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

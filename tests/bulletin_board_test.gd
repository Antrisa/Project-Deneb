extends SceneTree
# The notice boards (docs/BULLETIN_BOARD.md): two years of weekly draws at four points in the story, then one note of
# each kind played through, saving, the keys on the board, and the co-op tallies.
# With a window and SHOTS=<folder> it saves pictures of the board as well.
const Data = preload("res://scripts/board_data.gd")
const Board = preload("res://scripts/bulletin_board.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const ItemData = preload("res://scripts/item_data.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Bridge = preload("res://scripts/datapad_bridge.gd")

var game
var bad := 0
var shots := OS.get_environment("SHOTS")


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.night_events.enabled = false     # no surprises in a count of days
	game.save_path = "user://bulletin_board_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	root.add_child(game)
	await process_frame
	for menu in [game.title, game.creator]:
		menu.open = false
		menu.visible = false
	game.welcomed = true
	game.me.sleeping = false
	check(game.board.ids("town").size() == 7, "a new game starts with seven notes, got %d" % game.board.ids("town").size())
	check(game.board.ids("village").is_empty(), "no Everlight notes before Everlight")
	_data()
	_weeks()
	await _play()
	print("bulletin board: ", "all good" if bad == 0 else "%d failed" % bad)
	quit(1 if bad else 0)


func _data() -> void:
	for id in Data.QUESTS:
		var q: Dictionary = Data.QUESTS[id]
		check(game.persons.has(q["who"]) and game.persons.has(q.get("to", q["who"])), id + ": who")
		check(Board.SORT_MOST.has(q["sort"]) and Board.FRIEND.has(q["kind"]), id + ": sort and kind")
		check(q.has("there") if q["kind"] == "errand" else q.has("thanks"), id + ": something to say")
		for item in q.get("needs", {}).keys() + q.get("gift", {}).keys():
			check(item == ShopData.ANY_FISH or ItemData.ITEMS.has(item), id + ": no such item " + item)
		for foe in q.get("foes", []):
			check(Enemy.KINDS.has(foe), id + ": no such creature " + foe)
		for words in [q["title"], q["text"], q.get("thanks", ""), q.get("there", "")]:
			for c in str(words):
				check(c.unicode_at(0) < 127, id + ": plain ASCII only")
		check(game.board.pay(id) >= 30, id + ": pay")
		var s = game.board_view.screen               # it all has to fit on the paper (scripts/board_view.gd)
		var big: bool = q["kind"] == "order"
		var lines: int = s.wrap_lines(q["title"], 160 if big else 132, "strong").size()
		check(lines <= 2, id + ": title too long")
		check(s.width(q["title"], "mid") <= 298, id + ": title too wide close up")
		check(s.wrap_lines(q["text"], 296, "body").size() <= 4, id + ": note too long close up")
		if big:
			var tall: int = 98 + lines * 16 + q["needs"].size() * 32 + 6 + s.wrap_lines(q["text"], 160, "label").size() * 13
			check(tall <= 288, id + ": too much for the big sheet, %d" % tall)


# Which notes come up as the story opens, a hundred weeks at each point.
func _weeks() -> void:
	var seen := {}
	for stage in ["new", "caverns", "everlight", "late"]:
		if stage != "new":
			game.caverns_open = true
			game.cav_deepest = 12
			game.story_flags["fishing_taught"] = true
			game.artie_found_day = 1
			game.ana_found_day = 1
			game.shops.known_recipes = ["moon_wheat_bread", "crater_potato_mash", "mess_hall_stew", "star_tomato_soup"]
		if stage in ["everlight", "late"]:
			game.events_seen.append("tidelight_arrival")
		if stage == "late":
			game.cav_deepest = 45
			game.story_flags["spring_farm_open"] = true
			game.shops.known_recipes += ["station_breakfast", "grilled_fish", "smoked_trout"]
		var fewest := {"town": 99, "village": 99}
		for week in range(1, 101):
			game.day = week * 7 + 1
			var before: Array = game.board.ids("town")
			game.board.ensure()
			for which in Board.BOARDS:
				var all: Array = game.board.ids(which)
				fewest[which] = mini(fewest[which], all.size())
				var who := {}
				for id in all:
					seen[id] = true
					check(game.board.available(id), "%s week %d: %s can't be done" % [stage, week, id])
					check(not who.has(Data.QUESTS[id]["who"]), "%s week %d: %s posted twice" % [stage, week, Data.QUESTS[id]["who"]])
					who[Data.QUESTS[id]["who"]] = true
					if str(Bridge.season_date(game.day)[0]) == "Winter" and stage != "late":
						for item in Data.QUESTS[id].get("needs", {}):
							for crop in game.CROPS:
								if game.CROPS[crop]["item"] == item and game.CROPS[crop].has("seasons") and not item in Board.EVERLIGHT:
									check(false, "winter week %d asks for %s" % [week, item])
			if stage == "late":
				check(before != game.board.ids("town"), "week %d is the same as the week before" % week)
		print(stage, ": fewest notes in a week ", fewest)
		check(fewest["town"] == 7, stage + ": the station board should be full")
		if stage in ["everlight", "late"]:
			check(fewest["village"] == 5, stage + ": the village board should be full")
	var never := Data.QUESTS.keys().filter(func(id): return not seen.has(id))
	print("notes seen: %d of %d, never: %s" % [seen.size(), Data.QUESTS.size(), never])
	check(never.is_empty(), "every note should come up sometime")


func _put_up(town: Array, village: Array = []) -> void:
	game.board_quests = {"week": Board.week_of(game.day), "town": town, "village": village, "past": []}
	game.board_state = {}
	game.board_seen = {}


func _talk_out() -> void:
	for i in 40:
		if not game.dialogue.active:
			return
		game.dialogue.advance()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	if shots != "":
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name])


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	game.board_view.handle_input(ev)


func _play() -> void:
	for who in game.persons:
		game.persons[who]["met"] = true
		game.persons[who]["friendship"] = 0
	game.items = {}
	_put_up(["jasper_onions", "freya_bracket", "errand_overdue", "hunt_bats", "nub_carp", "saffi_bread", "order_copper"],
		["el_trout", "el_steps", "el_errand_mast", "el_hunt_crawlers", "el_order_lamps"])
	var b = game.board
	# This visit is for the board. The first visit to the concourse would start a cutscene.
	game.events_seen.append("station_history")
	game._go_to("main", Vector2i(114, 100), false)
	check(b.unread("town"), "the flag shows before you look")
	await _shot("board_in_world")
	# the keys: along the top row, across to the big order, back, and down
	game.board_view.start("town")
	check(not b.unread("town") and game.board_view.notes().back() == "order_copper", "the big order is last")
	for step in [["move_right", 1], ["move_right", 2], ["move_right", 6], ["move_left", 2], ["move_down", 5], ["move_down", 5],
			["move_right", 6], ["move_left", 2], ["move_up", 2], ["move_left", 1], ["move_left", 0], ["move_left", 0]]:
		_press(step[0])
		check(game.board_view.pick == step[1], "%s should reach note %d, at %d" % [step[0], step[1], game.board_view.pick])
	await _shot("board_new")
	_press("interact")
	check(game.board_view.reading == "jasper_onions", "Enter reads the note")
	await _shot("note_request")
	_press("interact")
	check(b.state("jasper_onions") == "taken" and game.board_view.reading == "", "Enter again takes it")
	game.board_view._read(6)
	await _shot("note_order")
	_press("cancel")
	check(game.board_view.open and b.state("order_copper") == "", "backing out leaves it up")
	_press("cancel")
	check(not game.board_view.open, "and out again closes the board")
	# a request: only what's asked, only once, and never as a gift
	check(not b.talk("Freya"), "nothing to hand over for a note you haven't taken")
	game._give("void_onion", 2)
	game._give("void_onion_gold", 2)
	check(b.wants("Jasper", "void_onion_gold") and not b.wants("Freya", "void_onion"), "wanted things aren't gifts")
	var money: int = game.credits
	check(b.talk("Jasper") and game._count("void_onion") == 1 and game._own("void_onion_gold") == 1, "takes three, plain ones first")
	check(game.credits == money + b.pay("jasper_onions") and int(game.persons["Jasper"]["friendship"]) == 60, "pays, and he likes you for it")
	_talk_out()
	check(not b.talk("Jasper"), "only once")
	# an errand
	b.take("errand_overdue")
	check(b.talk("Freya") and b.state("errand_overdue") == "done", "an errand ends with whoever it's to")
	check(int(game.persons["Freya"]["friendship"]) == 40 and int(game.persons["Owen"]["friendship"]) == 40, "both of them like you for it")
	_talk_out()
	# a hunt
	b.take("hunt_bats")
	for i in 3:
		b.creature_beaten("echo_bat")
	b.creature_beaten("lizard")
	check(b.beaten("hunt_bats") == 3 and not b.talk("Job"), "three of four, and lizards don't count")
	b.creature_beaten("echo_bat")
	check(b.talk("Job") and b.state("hunt_bats") == "done", "four does it")
	_talk_out()
	# any fish
	b.take("nub_carp")
	game._give("moon_carp_silver", 1)
	check(b.talk("Nub") and game._own("moon_carp_silver") == 0, "any fish will do")
	_talk_out()
	# the big order: some now, some later, some from the other player
	b.take("order_copper")
	game._give("copper_bar", 4)
	check(b.talk("Tikka") and game._count("copper_bar") == 4, "an order asks before it takes")
	b._kept["order_copper"] = game.day
	_talk_out()
	check(not b.talk("Tikka"), "'not yet' lasts the day")
	b._kept.clear()
	b.hand_over("order_copper")
	_talk_out()
	check(b.given("order_copper", "copper_bar") == 4 and b.state("order_copper") == "taken", "part of it is handed in")
	game.board_state["g/order_copper/copper_bar/99"] = 2
	game._give("iron_bar", 3)
	b.take("saffi_bread")
	print("under the clock: ", game._objective())
	for entry in b.journal():
		print("journal: ", entry)
	game.board_view.start("town")
	await _shot("board_midweek")
	game.board_view._read(6)
	await _shot("note_order_part")
	game.board_view.close()
	# saved and loaded
	game._save_game()
	var kept: Dictionary = game.board_state.duplicate(true)
	game.board_state = {}
	game.board_quests = {}
	game._load_game()
	b.ensure()
	check(kept == game.board_state and b.ids("town").size() == 7, "the board is the same after loading: %s, then %s %s" % [kept, game.board_state, game.board_quests])
	game.items = {"iron_bar": 5, "copper_bar": 1}
	b.hand_over("order_copper")
	check(b.state("order_copper") == "done" and game._count("iron_bar") == 1 and game._count("copper_bar") == 1, "takes no more than the rest")
	check(game._count("circuit_board") == 1, "the order's gift")
	_talk_out()
	game.board_view.start("village")
	await _shot("board_village")
	game.board_view.close()
	# next Monday
	var week := Board.week_of(game.day)
	while Board.week_of(game.day) == week:
		game._next_day()
	check(int(game.board_quests["week"]) == week + 1 and game.board_state.is_empty() and b.unread("town"), "Monday brings new notes")
	check(b.ids("town").all(func(id): return not ["freya_bracket", "saffi_bread"].has(id)), "and not last week's")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))

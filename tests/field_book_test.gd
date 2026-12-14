extends "res://tests/story_fixture.gd"
## Godot --headless -s tests/field_book_test.gd
## Regular and catch-up play, both sets of field choices and the accessible book.

const Data = preload("res://scripts/custodian_data.gd")
const Book = preload("res://scripts/field_book.gd")
const Pages = preload("res://scripts/field_pages.gd")
var book
var pad
var notes := []


func see_sign(cid: String) -> void:
	context = cid
	var sign: Dictionary = book.signs[cid]
	var t: Dictionary = sign.prop
	var tile := Vector2i(t.pos) / 16 + Vector2i.DOWN
	g._go_to(t.area, tile, false)
	g.datapad.sync(false)
	check(not g.blocked[t.area].has(tile), "floor below bookmark")
	check(sign.clip.is_visible_in_tree(), "visible marker")
	for other in book.signs:
		if other != cid:
			check(not book.signs[other].clip.visible, "left a stray marker in " + other)
	check(Book.ready(g, cid), "eligible")
	var near = g._nearest_thing()
	check(near != null and near.get("field_clip", "") == cid, "interact from south")
	var center: Vector2 = sign.clip.to_global(sign.clip.get_rect().get_center())
	var mouse = g._thing_at(center)
	check(mouse != null and mouse.get("field_clip", "") == cid, "mouse can hit the bookmark")
	check(g._usable(t), "usable")


func exercise_start() -> void:
	context = "Before meeting Tar'Besh"
	check(book.signs.size() == 8, "all mounted")
	g.events_seen.erase("custodians_wake")
	g.custodians_found = ["sovereign", "chancellor", "forgemaster"]
	for row in Book.summary(g).leaves:
		check(row.status == "hidden" and not row.has("title") and not row.has("place"), "secret discovery")
	check(Book.journal(g).is_empty(), "no premature job")
	g.events_seen.append("custodians_wake")
	g.bundles_due.append("sovereign/soil")
	check(not Book.ready(g, "sovereign"), "delivery alone is too early")
	check(Book.journal(g).is_empty(), "wait for first morning")
	g._custodian_rewards()
	g._deliver_mail()
	g._custodian_rewards()
	g._deliver_mail()
	check(g.mail_waiting.count("tarbesh_book") == 1, "one invitation")
	check(Book.journal(g)[3].place == "Agri Complex", "first location")
	check(Book.summary(g).leaves[1].status == "waiting", "another known Custodian is waiting")
	see_sign("sovereign")
	var prop = book.signs.sovereign.prop
	g.day = 20
	book.tick(g, .11)
	check(not book.signs.sovereign.clip.visible and Book.summary(g).busy, "festival setup")
	check(not book.use(g, prop) and prop.hint != "Translate", "ordinary use stays available during setup")
	g.cav_lift = 25
	g.custodians_found.append("harbinger")
	g.soundings.at_desk(g)
	check(not g.cutscene.running and g.dialogue.active, "desk leaves Job at the festival")
	await read()
	g.custodians_found.erase("harbinger")
	g.fest_state = "on"
	book.tick(g, .11)
	check(not book.signs.sovereign.clip.visible and not book.use(g, prop), "festival in progress")
	g.fest_state = "done"
	book.tick(g, .11)
	check(book.signs.sovereign.clip.visible and prop.hint == "Translate", "restore after festival")
	g.day = 19
	g.fest_state = ""
	book.tick(g, .11)
	g.datapad.sync(false)
	pad.show_page("Journal")
	var found := false
	for i in pad.jobs.size():
		if pad.jobs[i][0] == "The field book":
			pad.job_index = i
			pad.refresh()
			found = true
	check(found, "present in Quests")
	check(can_focus(pad, "book/journal"), "reach book in journal")
	push_pad(pad, JOY_BUTTON_A)
	check(pad.page == "Field book" and pad.notebook.leaf == 0, "journal points to available entry")
	check(not can_focus(pad, "play_note"), "locked notes silent")
	push_pad(pad, JOY_BUTTON_B)
	check(pad.page == "Journal" and pad.jobs[pad.job_index][0] == "The field book", "return to tracked entry")
	pad.show_page("HUD")


func station() -> void:
	g.custodians_found = Data.ORDER.duplicate()
	g.events_seen.append_array(["warden_found", "shepherd_found", "harbinger_found", "violet_static"])
	for cid in Data.ORDER:
		for bundle in Data.CUSTODIANS[cid].bundles:
			var key: String = cid + "/" + bundle.id
			if not g.bundles_done.has(key):
				g.bundles_done.append(key)
				g._custodian_fix(bundle.fixes)
	g.cav_lift = 40
	check(Book.ready(g, "harbinger") and Book.ready(g, "shepherd"), "late signs")
	g.story_flags.erase("storm_ends")
	g.story_flags.erase("blast")
	check(not Book.ready(g, "harbinger") and not Book.ready(g, "shepherd"), "no sign across a closed route")
	g.story_flags["storm_ends"] = true
	g.story_flags["blast"] = true
	g._custodian_rewards()
	check(not Book.ready(g, "log") and not Book.ready(g, "window"), "no early coda")
	check(Book.read_count(g) == 0, "nothing translated by repairs")
	for cid in Data.ORDER:
		check(Book.ready(g, cid), "old save backfills " + cid)


func make_choices(which: int) -> void:
	var order: Array = Data.ORDER.duplicate()
	if which == 1:
		order.reverse()
	var count := 0
	for cid in order:
		see_sign(cid)
		g._interact_nearest()
		check(g.cutscene.running, "translation started")
		await read([which])
		count += 1
		check(Book.read_count(g) == count, "one new page")
		check(g.events_seen.count(Book.scene(cid)) == 1 and not Book.ready(g, cid), "translated only once")
		var flag: String = Pages.PAGES[cid].versions[which].flag
		check(g._flag(flag) and g.own_flags().has(flag), "the reading belongs to this character")
		check(not g._flag(Pages.PAGES[cid].versions[1 - which].flag), "single reading")
		check(
			not book.use(g, book.signs[cid].prop) and not book.signs[cid].clip.visible, "object is free again"
		)
		var leaf: Dictionary = Book.summary(g).leaves[Data.ORDER.find(cid)]
		check(
			(
				leaf.version == which
				and leaf.status == "written"
				and leaf.word == Pages.PAGES[cid].versions[which].word
			),
			"matching illustration and answer"
		)
	check(g._flag("field_translated"), "end scene knows about pages")


func ending(catch_up: bool, answer: int, news: int) -> void:
	context = "Recording" if catch_up else "First vision"
	if catch_up:
		check(Book.ready(g, "log"), "recording open")
		see_sign("log")
		g._interact_nearest()
		await read([1])
		check(Book.ready(g, "log") and not g._vision_due(), "can leave and return")
		g._interact_nearest()
		await read([0, answer, news])
	else:
		g._go_to("sanctum", Vector2i(24, 11), false)
		check(g._vision_due(), "the main quest is ready, with or without a book")
		g._process(.016)
		check(g.cutscene.running, "walk-in plays vision")
		await read([answer, news])
	check(g.events_seen.count("the_vision") == 1, "one personal ending")
	check(g._flag("vision_seen") and not g._vision_due() and not Book.ready(g, "log"), "no second vision")
	check(g._flag(["field_find", "field_truth", "field_name"][answer]), "answer to young one")
	check(g._flag(["field_public", "field_private"][news]), "decision to tell")
	check(not g._flag(["field_public", "field_private"][1 - news]), "one decision")


func light(which: int) -> void:
	check(Book.journal(g)[3].place == "Concourse" and not Book.journal(g)[2], "guide to window")
	see_sign("window")
	g._interact_nearest()
	await read([which])
	check(g.events_seen.has(Book.WINDOW) and Book.journal(g)[2], "book complete")
	check(g._flag("field_porch") == (which == 0) and g._flag("field_turns") == (which == 1), "sky chosen")
	check(
		book.window.answering and book.window.porch == (which == 0) and not book.window.sounding,
		"finished sky"
	)
	check(book.signs.window.prop.hint == "Say hello", "postgame hint")
	g._interact_nearest()
	check(book.window.sounding and not g.cutscene.running, "simple repeat")
	g._interact_nearest()
	g._go_to("agri", Vector2i(51, 39), false)
	await create_timer(1.35).timeout
	check(not book.window.sounding and book.window.note == -1, "leaving stops the greeting")
	var expected: Array = Book.summary(g).leaves
	g.events_seen.erase(Book.WINDOW)
	g.story_flags.erase("field_porch")
	g._load_game()
	g._go_to("main", Vector2i(32, 74), false)
	check(
		book.window.answering and book.window.porch == (which == 0) and Book.summary(g).leaves == expected,
		"story autosave, art, and sky survive reload"
	)
	g._interact_nearest()
	await create_timer(8.0).timeout
	check(
		(
			book.window.answering
			and not book.window.sounding
			and book.window.returning
			and book.window.note == -1
		),
		"full return phrase"
	)


func controls(which: int) -> void:
	context = "Field book controls"
	g.events_seen.append("sounding_reply")
	g.story_flags["field_pocket_copy"] = which == 0
	g.datapad.sync(false)
	g._open_relics("forgemaster")
	check(can_focus(pad, "book/relic"), "reach from Relics")
	push_pad(pad, JOY_BUTTON_A)
	check(pad.page == "Field book" and pad.notebook.leaf == 2, "tab matches selected crystal")
	var leaves: Array = pad.notebook.info.leaves
	check(leaves.size() == 8 and leaves[7].id == "pen", "extra trace")
	for i in leaves.size():
		var leaf: Dictionary = leaves[i]
		context = leaf.id + " controls"
		check(can_focus(pad, "leaf/" + str(i)), "page tab")
		push_pad(pad, JOY_BUTTON_A)
		check(pad.notebook.leaf == i and leaf.version == which, "turn")
		for title in [leaf.title, leaf.word]:
			check(pad._width(title, "mid") <= 256, "heading fits " + title)
		for paragraph in [leaf.text, leaf.aside]:
			check(pad._wrap_lines(paragraph, 256, "label").size() <= 4, "note fits " + paragraph)
		check(pad._wrap_lines(leaf.reading, 256, "body").size() <= 4, "translation fits " + leaf.reading)
		notes.clear()
		check(can_focus(pad, "play_note"), "music button")
		push_pad(pad, JOY_BUTTON_A)
		for frame in 42:
			pad.notebook.tick(pad, .1)
		check(notes == leaf.sound and pad.notebook.beat == -1, "all notes " + str(notes))
		notes.clear()
		pad._activate("play_note")
		pad._activate("play_note")
		check(notes.size() == 1 and pad.notebook.beat == -1, "stop playback")
	push_pad(pad, JOY_BUTTON_B)
	check(pad.page == "Relics" and pad.relic_index == 2, "back to same crystal")
	pad._activate("relicbundle/1")
	check(pad.relic_detail == 1, "open shopping list")
	check(can_focus(pad, "book/relic"), "book from detail")
	push_pad(pad, JOY_BUTTON_A)
	push_pad(pad, JOY_BUTTON_B)
	check(pad.page == "Relics" and pad.relic_detail == 1, "back to same bundle")
	pad.show_page("HUD")
	g.events_seen.erase("sounding_reply")


func combinations() -> void:
	context = "Mixed readings"
	var unique := {}
	var old: Dictionary = g.story_flags.duplicate()
	for mask in 64:
		for i in Data.ORDER.size():
			var versions: Array = Pages.PAGES[Data.ORDER[i]].versions
			var chosen: int = (mask >> i) & 1
			g.story_flags.erase(versions[1 - chosen].flag)
			g.story_flags[versions[chosen].flag] = true
		var music: Array = Book.pitches(g)
		var pages: Array = Book.summary(g).leaves
		check(not unique.has(music), "distinct greeting " + str(mask))
		unique[music] = true
		check(pages[6].sound == music, "coda matches the player's six readings")
		for i in Data.ORDER.size():
			var selected: int = (mask >> i) & 1
			check(
				(
					pages[i].sound == [music[i]]
					and pages[i].version == selected
					and music[i] == (Book.OTHER[i] if selected else Book.BASE[i])
				),
				"individual note " + str(i)
			)
	g.story_flags = old


func run() -> void:
	Engine.time_scale = 6.0
	await start()
	book = g.field_book
	pad = g.datapad.pad
	pad.field_note.connect(func(pitch: float): notes.append(pitch))
	g.day = 19
	g.minutes = 820
	g.events_seen.append("tidelight_arrival")
	g.me.sleeping = false
	await exercise_start()
	station()
	g._save_game()
	var baseline := ConfigFile.new()
	check(baseline.load(g.save_path) == OK, "baseline")
	for variant in 3:
		context = "Run " + str(variant)
		check(baseline.save(g.save_path) == OK, "restore test fixture")
		g._load_game()
		g.minutes = 820
		g.me.sleeping = false
		if variant == 0:
			g.story_flags["field_voice_glass"] = true
			await make_choices(0)
			await ending(false, 2, 0)
			await light(0)
			controls(0)
			combinations()
		elif variant == 1:
			g.story_flags["vision_seen"] = true
			check(Book.journal(g)[3].place != "Concourse", "pages not skipped for catch-up")
			await make_choices(1)
			check(Book.journal(g)[3].place == "Precursor Sanctum", "route to missed vision")
			await ending(true, 1, 1)
			await light(1)
			controls(1)
		else:
			await ending(false, 0, 1)
			check(not Book.ready(g, "window") and Book.read_count(g) == 0, "book optional")
			check(Book.ready(g, "sovereign"), "finish the book after the story")
	print(
		(
			"Field book: %d checks, %d failures, two full readings, unmarked ending and 64 tunes"
			% [checks, failures]
		)
	)
	await finish()

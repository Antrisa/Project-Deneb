extends RefCounted
## The Archivist and Tar'Besh record what the Custodians mean at the places
## they helped mend. Each book stays with its own farmer in a shared world.

const Pages = preload("res://scripts/field_pages.gd")
const Data = preload("res://scripts/custodian_data.gd")
const CLIPS := preload("res://art/story/field_clips.png")
const WINDOW := "translation_window"
const VIEW := "Panoramic lunar window"
const LOG := "Measurement log"
const BASE := [0.75, 0.84, 0.94, 1.12, 1.26, 1.5]
const OTHER := [0.84, 0.94, 1.12, 1.26, 1.5, 1.68]

var signs := {}
var window
var seconds := 0.0
var lit := 0
var paused := false
var last_minute := -1
var last_state := ""


static func scene(cid: String) -> String:
	return "translation_" + cid


static func read_count(world) -> int:
	var count := 0
	for cid in Data.ORDER:
		if world.events_seen.has(scene(cid)):
			count += 1
	return count


static func ready(world, cid: String) -> bool:
	# Quietly catch up a station that finished these jobs on an earlier build.
	# The first three have a useful clue after any one of their repairs.
	if not world.events_seen.has("custodians_wake"):
		return false
	if world.events_seen.has(scene(cid)):
		return false
	if cid == "window":
		return world._flag("vision_seen") and world.events_seen.has("the_vision") and read_count(world) == 6
	if cid == "log":
		# A partner can have seen the ending alone. The record remains
		# available to the other farmer, without rerunning everyone's ending.
		if not world._flag("vision_seen") or world.events_seen.has("the_vision"):
			return false
		for custodian in Data.ORDER:
			if not world.custodian_complete(custodian):
				return false
		return true
	if not world.custodians_found.has(cid):
		return false
	if cid == "harbinger":
		return world._sea_open() and world.custodian_complete(cid)
	if cid == "shepherd":
		return world._flag("storm_ends")
	for bundle in Data.CUSTODIANS[cid].bundles:
		if world.bundles_done.has(cid + "/" + str(bundle.id)):
			return true
	return false


static func pitches(world) -> Array:
	var tune := []
	for i in Data.ORDER.size():
		var choices: Array = Pages.PAGES[Data.ORDER[i]].versions
		tune.append(OTHER[i] if world._flag(choices[1].flag) else BASE[i])
	return tune


static func journal(world) -> Array:
	if not world.events_seen.has("custodians_wake") or world.bundles_done.is_empty():
		return []
	var info := {"giver": "Tar'Besh", "place": "Precursor Sanctum", "field": true}
	var count := read_count(world)
	var lined := "%d of 6 signs translated. Look for the little enamel bookmarks." % count
	var at := []
	for cid in Data.ORDER:
		if ready(world, cid):
			var p: Dictionary = Pages.PAGES[cid]
			at.append(p.place)
	if not at.is_empty():
		info.place = at[0]
		return [
			"The field book",
			[lined, "Look in the " + at[0] + ".", "Open the field book to see each location."],
			false,
			info
		]
	if ready(world, "log"):
		return [
			"The field book",
			[
				"The station has heard the young one. The measurement log in the Sanctum has a copy of the vision.",
				"Listen at the log near the south wall."
			],
			false,
			info
		]
	if world.events_seen.has(WINDOW):
		info.place = "Concourse"
		return [
			"One more light",
			[
				"Six signs, seven lights. The last page catches the colour of the sky.",
				"Say hello again at the window in the west observatory on the Concourse."
			],
			true,
			info
		]
	if ready(world, "window"):
		info.place = "Concourse"
		return [
			"One more light",
			[
				"A last sheet of paper has stuck to the back cover.",
				"Meet Tar'Besh at the window in the west observatory on the Concourse."
			],
			false,
			info
		]
	if count == 6:
		return [
			"The field book",
			[
				"The six signs are in the book.",
				"Complete the Custodians' repairs and hear the vision in the Sanctum."
			],
			false,
			info
		]
	return [
		"The field book",
		[lined, "Keep helping the Custodians. New entries appear after repairs."],
		false,
		info
	]


func _mount(world, cid: String, t: Dictionary, idx: int, off: Array) -> void:
	var clip := Sprite2D.new()
	clip.texture = CLIPS
	clip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip.hframes = 8
	clip.vframes = 3
	clip.frame = idx
	clip.scale = Vector2.ONE * world.ART
	clip.position = t.pos + Vector2(0, 9)
	clip.offset = Vector2(off[0], off[1]) - Vector2(0, 9 / world.ART)
	clip.visible = false
	world.actors.add_child(clip)
	t["field_clip"] = cid
	signs[cid] = {"prop": t, "clip": clip, "hint": t.hint, "index": idx}


func setup(world) -> void:
	var by_area := {}
	for cid in Data.ORDER:
		by_area[Pages.PAGES[cid].area] = cid
	for t in world.things:
		if t.area == "main" and t.name == VIEW:
			_mount(world, "window", t, 6, [-12, -34])
		elif t.area == "sanctum" and t.name == LOG:
			_mount(world, "log", t, 6, [-11, -35])
		elif by_area.has(t.area):
			var cid: String = by_area[t.area]
			var p: Dictionary = Pages.PAGES[cid]
			if t.name == p.object and Vector2i(t.pos) / 16 == Vector2i(p.tile[0], p.tile[1]):
				_mount(world, cid, t, Data.ORDER.find(cid), p.anchor)
	refresh(world)


func refresh(world) -> void:
	paused = world.fest_state == "on" or world._festival_setting_up()
	for cid in signs:
		var sign: Dictionary = signs[cid]
		var on := not paused and ready(world, cid)
		sign.clip.visible = on and sign.prop.area == world.current_area
		sign.prop.hint = sign.hint
		if on:
			sign.prop.hint = "Translate"
			if cid == "window":
				sign.prop.hint = "One more light"
			if cid == "log":
				sign.prop.hint = "Hear the vision"
		elif cid == "window" and world.events_seen.has(WINDOW):
			sign.prop.hint = "Say hello"
	if world.datapad != null and world.datapad.pad != null and world.datapad.pad.page == "Field book":
		world.datapad.pad.notebook.info = summary(world)
		world.datapad.pad.refresh()
	if is_instance_valid(window) and not window.sounding:
		window.restore(world.events_seen.has(WINDOW), world._flag("field_porch"))


func tick(world, delta: float) -> void:
	var minute: int = world.day * 1440 + int(world.minutes)
	if minute != last_minute or last_state != world.fest_state:
		last_minute = minute
		last_state = world.fest_state
		if paused != (world.fest_state == "on" or world._festival_setting_up()):
			refresh(world)
	seconds = fmod(seconds + delta, 3.6)
	var now := 2 if seconds < .1 else (1 if seconds < .38 else 0)
	if now != lit:
		lit = now
		for sign in signs.values():
			sign.clip.frame = int(sign.index) + 8 * lit


func at_point(world, point: Vector2) -> Dictionary:
	for sign in signs.values():
		if sign.clip.visible and world._on_picture(sign.clip, point):
			return sign.prop
	return {}


func use(world, t: Dictionary) -> bool:
	var cid: String = t.get("field_clip", "")
	if cid == "" or world.cutscene.running:
		return false
	if cid == "window" and world.events_seen.has(WINDOW):
		if not window.sounding:
			window.play(world, pitches(world), "exchange")
		return true
	if not ready(world, cid) or world.fest_state == "on" or world._festival_setting_up():
		return false
	if cid == "log":
		world._say_choice(
			"Measurement log",
			["There is a recording here for you. Hear the six Custodians together?"],
			["Hear the vision", "Leave it for later"],
			_listen.bind(world),
			"",
			1
		)
	else:
		world.cutscene.play(scene(cid))
	return true


func _listen(which: int, world) -> void:
	if which == 0 and ready(world, "log"):
		world.cutscene.play("the_vision")


static func summary(world) -> Dictionary:
	# Keep locked rows free of names, art and places until the discovery.
	var result := {
		"written": read_count(world),
		"busy": world.fest_state == "on" or world._festival_setting_up(),
		"leaves": []
	}
	var leaves: Array = result.leaves
	var tones := pitches(world)
	for index in Data.ORDER.size():
		var cid: String = Data.ORDER[index]
		var p: Dictionary = Pages.PAGES[cid]
		var known: bool = world.custodians_found.has(cid) and world.events_seen.has("custodians_wake")
		var written: bool = world.events_seen.has(scene(cid))
		var row := {"id": cid, "icon": index, "status": "hidden"}
		if written:
			var selection: int = int(world._flag(p.versions[1].flag))
			var v: Dictionary = p.versions[selection]
			row.merge(
				{
					"place": p.place,
					"title": p.title,
					"text": p.entry,
					"word": v.word,
					"reading": v.answer,
					"aside": p.postscript,
					"version": selection,
					"sound": [tones[index]]
				}
			)
			row.status = "written"
		elif known:
			row.status = "ready" if ready(world, cid) else "waiting"
			row.title = Data.CUSTODIANS[cid].name.get_slice(" of ", 0)
			if row.status == "ready":
				row.place = p.place
				row.text = p.find
			else:
				row.text = "Finish a repair for this Custodian. Check the page again in the morning."
				if cid == "harbinger":
					row.text = "Finish all three repairs for the Harbinger. Return after the blast."
				if cid == "shepherd":
					row.text = "Carry the lullaby into the Great Storm. Come back when the sky clears."
		leaves.append(row)
	if result.written == 6 or world.events_seen.has(WINDOW):
		var end := {"id": "window", "icon": 6, "title": "One more light", "status": "waiting"}
		if world.events_seen.has(WINDOW):
			var lamp: bool = world._flag("field_porch")
			end.status = "written"
			end.place = "West observatory"
			end.text = "I held the last page up to the glass. The seventh pinprick was just big enough to let the sky through."
			end.word = "A light at home" if lamp else "Your turn"
			end.reading = (
				"There is a little square of amber in the sky, just the colour of the light outside my front door."
				if lamp
				else "Six notes. It came in late on the second. It left a space for me at the end."
			)
			end.aside = "I have made an entry for the little one. I have left the space for a name empty."
			end.sound = tones
			end.version = int(not lamp)
		elif ready(world, "window"):
			end.status = "ready"
			end.place = "Concourse"
			end.text = "Take all six signs to the west observatory on the Concourse. Look through the window above the telescope."
		elif ready(world, "log"):
			end.status = "ready"
			end.place = "Precursor Sanctum"
			end.text = "The old measurement log against the south wall of the Sanctum has a recording for you."
		else:
			end.text = "Restore all six Custodians. Walk into the Precursor Sanctum to hear them together."
		leaves.append(end)
	if world.events_seen.has("sounding_reply"):
		var mine: bool = world._flag("field_pocket_copy")
		(
			leaves
			. append(
				{
					"id": "pen",
					"status": "written",
					"icon": 7,
					"version": int(not mine),
					"place": "Mine",
					"title": "The fourth pen",
					"text":
					"Job's two pens traced the same wave. The second hesitated as though it had to catch its breath.",
					"word": "In my pocket" if mine else "The night copy",
					"reading":
					(
						"I pressed the original between these pages. You can feel every change in the line with your thumb."
						if mine
						else "I copied this from the chart above the mugs in the Engineering break room. The crew added their own waves."
					),
					"aside":
					"I can hear it in my head when I look at the paper. Slow, quick. Slow, quick. A very odd sensation.",
					"sound": [1.124, .75, 1.263, 1.684, .945, 1.5, .842]
				}
			)
		)
	return result

extends SceneTree
## Walk every branch of the event data, including choices skipped by F12.
## Then exercise each cue on the real resident, with and without a chair.
const Heart = preload("res://scripts/heart_events.gd")
const Sources = [
	Heart.EVENTS, Heart.SCENES, preload("res://scripts/precursor_scenes.gd").SCENES,
	preload("res://scripts/story_scenes.gd").SCENES, preload("res://scripts/holiday_scenes.gd").SCENES
]
const Gestures := {
	"Tobbin": ["show_plans"], "Tikka": ["repair_quote", "signoff"],
	"Tar'Besh": ["invite_donation", "offer_crest"],
	"Vzz'ket": ["show_choices", "lend_spear", "lend_sword", "cavern_map", "unbolt_gate"],
	"Zaas": ["present_rod"]
}
const MARK := Vector2i(97, 71)
var station
var cues := {}
var requests := 0
var definitions := 0
var displays := 0
var wardrobes := {}
var failures := 0
var seat: Array


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		if failures <= 25:
			push_error(detail)


func remember(who: String, cue: String) -> void:
	if not cue.is_empty():
		requests += 1
		if not cues.has(who):
			cues[who] = {}
		cues[who][cue] = true


func scan(value) -> void:
	if value is Dictionary:
		for c in value.get("cast", []):
			if c.size() > 4:
				remember(c[0], c[4])
		for item in value.values():
			scan(item)
	elif value is Array:
		if value.size() >= 3 and value[0] is String and value[0] == "pose":
			remember(value[1], value[2])
		for item in value:
			scan(item)


func inspect_actor(r, expected: String, label: String) -> void:
	var m = r.station_motion
	var detail: String = r.who + " / " + label + " / " + expected
	check(m.visible and r.visible and m.texture != null, detail + " not drawn")
	if m.texture == null:
		return
	check(m.action == expected, detail + " became " + m.action)
	check(m.global_scale.is_equal_approx(Vector2.ONE), detail + " wrong scale")
	check(r.self_modulate.a == 0.0 and r.activity_pose.self_modulate.a == 0.0, detail + " original body showing")
	check(not m._conversation() or r._conversation_sprite.self_modulate.a == 0, detail + " conversation overlay showing")
	check(r._sit_sprite == null or r._sit_sprite.self_modulate.a == 0, detail + " duplicate seated body")
	check(m.seated == (not r._sit_seat.is_empty()), detail + " wrong seat")
	check(m.direction == (int(r._sit_seat.dir) if m.seated else r._dir), detail + " wrong facing")
	check(m.texture.resource_path in ["res://art/station_motion/%s.png" % m.outfit, "res://art/scene_motion/%s.png" % m.outfit], detail + " wrong model")
	check(Rect2(Vector2.ZERO, m.texture.get_size()).encloses(m.region_rect), detail + " outside atlas")
	displays += 1


func pose_checks(r, on_seat: bool) -> void:
	var m = r.station_motion
	station.current_area = seat[0] if on_seat else "main"
	r.scene_begin()
	r.scene_place(station.current_area, seat[1] if on_seat else MARK, 0)
	check(m.seated == on_seat, r.who + " did not take their place")
	check(m._timings != null, r.who + " has no story timings")
	for cue in cues.get(r.who, {}):
		var accepted: bool = r.scene_pose(cue)
		check(accepted, r.who + " cannot pose " + cue)
		if not accepted:
			continue
		var move: String = cue.get_slice(" ", 0)
		if cue == "gift bluebark":
			move = "bluebark"
		elif move == "try_uniform":
			move = "fitting"
		for face in 4:
			r.scene_face(face)
			r.scene_tick(0.24)
			m.present(0.24)
			var expected: String = m.resolve_cue(move)
			check(not expected.is_empty(), r.who + " unresolved " + cue)
			inspect_actor(r, expected, cue)
	if not on_seat:
		r.scene_pose("gift d")
		r.scene_tick(6.4)
		m.present()
		check(m.action == "gift" and m.key == 3 and m._duration > 0.0, r.who + " repeated gift")
	r.scene_end()
	check(m.visible and r.self_modulate.a == 0.0, r.who + " lost model on exit")


func carry_checks(r) -> void:
	var m = r.station_motion
	station.current_area = "main"
	for item in m._story.walking:
		r.scene_begin()
		r.scene_place("main", MARK, 3)
		var cue: String = "race_start" if item == "race_run" else item
		check(r.scene_pose(cue), r.who + " cannot carry " + item)
		m.present()
		r.scene_walk_to(MARK + Vector2i(3, 0))
		var beats := {}
		for tick in 110:
			var arrived: bool = r.scene_step(1.0 / 60.0)
			m.present(1.0 / 60.0)
			if arrived:
				break
			inspect_actor(r, item + "_walk", "walking")
			beats[int(m.region_rect.position.x / m.Data.CELL.x) % 4] = true
		check(beats.size() == 4 and r._scene_path.is_empty(), r.who + " incomplete stride carrying " + item)
		inspect_actor(r, cue, "arrived")
		r.scene_end()


# A costume change must select the matching story sheet, including after
# the model has already loaded a different sheet for this resident.
func wardrobe_checks(r) -> void:
	var m = r.station_motion
	var saved: Texture2D = r._walk_tex
	station.current_area = "main"
	r.scene_begin()
	r.scene_place("main", MARK, 0)
	r.scene_pose("gift d")
	var base: String = r.who.to_lower().replace("'", "")
	for path in m.Data.CAST:
		var look: String = m.Data.CAST[path].id
		if look != base and not look.begins_with(base + "_"):
			continue
		r._walk_tex = load(path)
		m.present()
		inspect_actor(r, "gift", look)
		check(m.outfit == look and m.texture.resource_path == "res://art/scene_motion/%s.png" % look, r.who + " stale outfit " + look)
		wardrobes[look] = true
	r._walk_tex = saved
	r.scene_end()


func dialogue_checks(r, on_seat: bool) -> void:
	var m = r.station_motion
	var area: String = seat[0] if on_seat else "main"
	var mark: Vector2i = seat[1] if on_seat else MARK
	station.current_area = area
	r.schedule = [[0, area, mark.x, mark.y, 26, "d", "idle", -1]]
	r.snap(0.0)
	station.player.position = r.position + Vector2(0, 16)
	station.speaking_face = r.who
	station.dialogue.active = true
	m.present(0.18)
	inspect_actor(r, "talk", "greeting")
	check(m.seated == on_seat, r.who + " stood up during conversation")
	for action in Gestures.get(r.who, []):
		if r.who == "Zaas":
			r.present_fishing_lesson()
		else:
			r.present_dialogue_gesture(action)
		inspect_actor(r, action, "opening gesture")
		for page in 5:
			station.dialogue._index = page
			r._process(0.32)
			m.present(0.32)
			var target: String = "cast_line" if r.who == "Zaas" and page in [2, 3] else action
			inspect_actor(r, target, "page " + str(page))
		station.dialogue._index = 0
	station.speaking_face = ""
	station.dialogue.active = false
	if m._conversation():
		r._process(0.1)
	m.present(0.1)
	check(not m._conversation() and m.visible and r.self_modulate.a == 0.0, r.who + " failed to resume")
	r._unsettle()


func run() -> void:
	station = load("res://main.tscn").instantiate()
	station.save_path = "user://scene_motion_%d.cfg" % Time.get_ticks_usec()
	root.add_child(station)
	await process_frame
	station.set_process(false)
	station.player.set_process(false)
	station.dialogue.active = false
	for r in station.residents:
		r._unsettle()
		r.away = false
		r.station_motion.set_process(false)
		for entry in r.schedule:
			var t := Vector2i(entry[2], entry[3])
			if station.seat_for(entry[1], t).get("kind", "") == "chair_n":
				seat = [entry[1], t]
	assert(not seat.is_empty())
	for source in Sources:
		definitions += source.size()
		scan(source)
	for who in station.PAIRED_RESIDENTS:
		station.partner = who
		scan(station.wedding_scene())
		station.partner = ""
		station.spouse = who
		for place in station.SpouseData.DATES:
			station.date_pick = place
			scan(station.date_scene())
		station.spouse = ""
	for who in cues:
		check(station._resident_named(who) != null, "Missing resident " + who)
	for r in station.residents:
		pose_checks(r, false)
		pose_checks(r, true)
		carry_checks(r)
		wardrobe_checks(r)
		dialogue_checks(r, false)
		dialogue_checks(r, true)
		r.visible = false
	check(wardrobes.size() == preload("res://scripts/station_motion_data.gd").SCENES.size(), "Unseen story outfits")
	print("Story outfits exercised: ", wardrobes.size())
	print("Scene motion: %d definitions plus dates and weddings, %d requests, %d residents, %d rendered poses, %d failures." % [definitions, requests, station.residents.size(), displays, failures])
	station.queue_free()
	await process_frame
	quit(1 if failures else 0)

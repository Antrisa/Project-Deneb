extends SceneTree
# Exercise the actual resident controllers, path finder, guest planner,
# wardrobe lookup, seat registrations and click masks in the main scene.
const Maps = preload("res://scripts/map_data.gd")
const Data = preload("res://scripts/station_motion_data.gd")
const Directions := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]
var station
var errors := 0
var looks := {}
var actions := {}
var actor_ids := {}
var tiles_checked := {}
var paths := {}
var steps := 0
var stops := 0
var seats := 0
var clips := {}
var images := {}
var min_clearance := 100.0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		if errors < 22:
			push_error(message)


func image_at(m) -> Image:
	if not images.has(m.texture):
		images[m.texture] = m.texture.get_image()
	return images[m.texture]


func check_pose(r) -> void:
	var m = r.station_motion
	check(m.visible and m.texture != null, r.who + " missing daily pose " + r._walk_tex.resource_path)
	if not m.visible or m.texture == null:
		return
	var rect := Rect2i(m.region_rect)
	var info: Dictionary = Data.CAST[r._walk_tex.resource_path]
	check(rect.size == Vector2i(Data.CELL) and Rect2i(Vector2i.ZERO, m.texture.get_size()).encloses(rect), r.who + " region")
	check(m.global_scale.is_equal_approx(Vector2.ONE) and m.self_modulate.a == 1.0, r.who + " pixel scale")
	check(r.self_modulate.a == 0.0 and r.activity_pose.self_modulate.a == 0.0, r.who + " double exposure")
	check(m.seated == (not r._sit_seat.is_empty()), r.who + " seat state")
	var origin: Vector2 = r.position.round()
	var pivot := Vector2(12, 36)
	if r._settled and not m.seated:
		var work_offset: Vector2 = m.WORK_OFFSETS.get([r.who, r.area, r.tile], Vector2.ZERO)
		check(work_offset.abs().x <= 6.0 and work_offset.abs().y <= 8.0, r.who + " offset beyond tile")
		origin += work_offset
	if m.action in ["sleep", "bedroll_watch"]:
		var slot = station.bed_slot(r.area, r.tile, Data.SCENES[m.outfit].eye, 1.0)
		if slot != null:
			origin = slot.round()
	if m.action in ["dance", "jumping_jacks"]:
		origin.y -= [0, 1, 2, 1, 0, 0][m.key]
	if m.seated:
		origin = r._sit_seat.hip.round()
		pivot.y = int(info.hip) + Data.PAD
		check(m.direction == r._sit_seat.dir and r._sit_sprite.self_modulate.a == 0.0, r.who + " seat facing")
	check(m.to_global(m.offset + pivot).is_equal_approx(origin), r.who + " anchor")
	var bounds: Rect2i = image_at(m).get_region(rect).get_used_rect()
	check(bounds.size.x >= 6 and bounds.size.y >= 10, r.who + " empty frame " + m.action)
	if m.seated and r._sit_seat.kind == "chair_n":
		var raw: Dictionary = station.seat_for(r.area, r.tile)
		var top: float = raw.hip.y - station.SEATS.chair_n[1][0].y * station.ART
		var clearance: float = top - m.to_global(m.offset + Vector2(bounds.position)).y
		min_clearance = minf(min_clearance, clearance)
		check(clearance >= 15 * station.ART, "%s hidden by %s at %s (%s px)" % [r.who, r.area, r.tile, clearance])
	looks[m.outfit] = true
	actions[m.action] = true


func daily(r, entries: Array) -> void:
	var original: Array = r.schedule
	for e in entries:
		var token := str([r.who, e])
		if tiles_checked.has(token):
			continue
		tiles_checked[token] = true
		station.current_area = e[1]
		r.schedule = [e]
		r.snap(e[0])
		r._idle_time = 0.0
		var m = r.station_motion
		var special: bool = r._act == "sleep" or r._act_row in [r.DANCE_ROW, r.JUMP_ROW]
		for t in [0.0, 0.41, 1.26, 2.05, 4.11, 7.51, 11.17]:
			r._idle_time = t
			r._idle(0.01)
			m.present()
			var clip: String = m._daily_clip() if not special else ""
			if special or clip in ["sleep", "bedroll_watch"]:
				var expected: String = "sleep" if r._act == "sleep" else "dance" if r._act_row == r.DANCE_ROW else "jumping_jacks" if r._act_row == r.JUMP_ROW else clip
				check(m.visible and m.action == expected, r.who + " missing " + expected + " during " + m.action)
			check_pose(r)
			if not clip.is_empty() and not clip.begins_with("npc_"):
				clips[clip] = m.action
			if e[6] == "eat":
				var meal := "campfire" if r._row_label(r._act_row).begins_with("campfire ") else "eat"
				check(m.action == meal, r.who + " meal became " + m.action)
		if not r._sit_seat.is_empty():
			seats += 1
		stops += 1
		r._unsettle()
		check_counter(r, e)
	r.schedule = original


func check_counter(r, entry: Array) -> void:
	var target := Vector2i(entry[2], entry[3])
	var m = r.station_motion
	if not m.WORK_OFFSETS.has([r.who, entry[1], target]):
		return
	var place: String = entry[1]
	var start := target
	for axis in Directions:
		if station._npc_walkable(place, target + axis, {}) and not station.warps[place].has(target + axis):
			start = target + axis
			break
	check(start != target, r.who + " approach")
	station.player.position = Vector2(-500, -500)
	r.visible = true
	r._target_area = place
	r.tile = start
	r.position = r._spot(start)
	r._target_tile = target
	r._path = [target]
	m.reset_walk()
	var foot: Vector2 = r.position
	for leg in 2:
		for i in 16:
			r._move(1.0 / 48.0)
			m.present()
			var now: Vector2 = m.to_global(m.offset + Vector2(12, 36))
			check(now.distance_to(foot) < 2.3, r.who + " jumped at counter")
			foot = now
			check(r._shadow.global_position.is_equal_approx(foot + Vector2.UP), r.who + " shadow lost")
		if leg == 0:
			r._move(1.0 / 48.0)
			r._idle(0.02)
			m.present()
			check(r._settled and foot.is_equal_approx(m.to_global(m.offset + Vector2(12, 36))), r.who + " snapped on arrival")
			r._target_tile = start
			r._unsettle()
			r._path = [start]
	check(foot.is_equal_approx(r._spot(start)), r.who + " offset persisted")
	r._unsettle()



func runway(place: String, face: int) -> Array:
	var tag := place + str(face)
	if paths.has(tag):
		return paths[tag]
	var rows: Array = Maps.AREAS[place].floor
	for y in range(2, rows.size() - 1):
		for x in range(2, rows[y].length() - 1):
			var start := Vector2i(x, y)
			var ok := true
			for i in 5:
				var at: Vector2i = start + Directions[face] * i
				if not station._npc_walkable(place, at, {}) or station.warps[place].has(at) or station.blocked[place].has(at):
					ok = false
					break
			if ok:
				paths[tag] = [start, start + Directions[face] * 4]
				return paths[tag]
	return []


func check_rates(r, ends: Array, face: int, stride: int) -> void:
	var m = r.station_motion
	var info: Dictionary = Data.CAST[r._walk_tex.resource_path]
	var cells := int(info.cells[int(face >= 2)])
	check(info.step[0] == info.step[1], r.who + " changed pace at a corner")
	check(stride == 24 or stride == int(r.WalkCycle.STRIDE), r.who + " mismatched station pace")
	if r.who == "Pip":
		check(stride == int(r.WalkCycle.STRIDE), "Pip should stay in step with the player")
	var origin: Vector2 = r._spot(ends[0])
	var axis := Vector2(Directions[face])
	r._path = [ends[1]]
	r._dir = face
	for hz in [30, 60, 144]:
		r.position = origin
		r.tile = ends[0]
		m.reset_walk()
		var previous := 0
		var contacts := 0
		var columns := {}
		for i in range(1, hz + 1):
			var distance: float = i * 48.0 / hz
			r.position = origin + axis * distance
			var pixel := roundi(distance)
			var sound: bool = m.advance(48.0 / hz)
			m.present()
			check(m.key == pixel % stride, "%s slipped at %d Hz" % [r.who, hz])
			var column := int(m.region_rect.position.x / Data.CELL.x)
			var beat := (pixel % stride) / (stride / 4)
			check(column == [0, ceili(cells * 0.5), cells, ceili(cells * 1.5)][beat], "%s wrong pose %d at %d Hz" % [r.who, beat, hz])
			columns[column] = true
			check(sound == (pixel / stride != previous / stride), "%s sound missed contact at %d Hz" % [r.who, hz])
			if sound:
				contacts += 1
			previous = pixel
			steps += 1
		check(contacts == 48 / stride, r.who + " sound cadence")
		check(columns.size() == 4, r.who + " did not show four distinct poses")
	r._path.clear()



func walk_route(r, place: String) -> void:
	var m = r.station_motion
	station.current_area = place
	r._unsettle()
	r.visible = true
	r.area = place
	r._target_area = place
	r._entry = 0
	var lane: Vector2 = r._lane
	r._lane = Vector2.ZERO
	for face in 4:
		var ends := runway(place, face)
		assert(ends.size() == 2, "no test aisle in " + place)
		r.tile = ends[0]
		r.position = r._spot(r.tile)
		r._target_tile = ends[1]
		m.reset_walk()
		r._plan()
		check(r._path.size() == 4, r.who + " path")
		var seen := {}
		var stride := 0
		for i in 76:
			# 48 px/s at 60 Hz exercises fractional positions and frame repeats.
			r._move(1.0 / 60.0)
			m.present()
			check(m.visible and m.action == "walk" and m.direction == face, r.who + " gait " + str(face))
			if not m.visible:
				break
			stride = 2 * int(Data.CAST[r._walk_tex.resource_path].step[int(face >= 2)])
			var delta: Vector2 = (r.position.round() - r._spot(ends[0])).abs()
			check(m.key == int(delta.x + delta.y) % stride, r.who + " foot slipped at " + str(i))
			if not seen.has(m.key):
				check_pose(r)
				seen[m.key] = true
			steps += 1
		check(seen.size() == stride, r.who + " missing gait key")
		var old_key: int = m.key
		m.present(0.6)
		check(m.key == old_key, r.who + " walked while paused")
		r._path.clear()
		check_rates(r, ends, face, stride)
	r._lane = lane
	m.present()
	var stop: Vector2 = r.position
	station.player.position = stop + Vector2(17, 0)
	station.speaking_face = str(r.thing.name) + ", Human guest" if r.thing.kind == "guest" else r.who
	station.dialogue.active = true
	m.present(0.6)
	check(m.action == "talk" and m.direction == 3, r.who + " talk turn")
	check_pose(r)
	var center: Vector2 = m.to_global(m.offset + Vector2(12.5, 20.5))
	check(station._on_picture(m, center), r.who + " talk click")
	station.dialogue.active = false
	station.speaking_face = ""
	m.present()
	var before: String = m.outfit
	r.scene_begin()
	r.scene_place(place, r.tile, 0)
	check(m.visible and r.self_modulate.a == 0 and m.outfit == before, r.who + " scene handover")
	check_pose(r)
	r.scene_end()
	check(m.visible and m.outfit == before and r.self_modulate.a == 0, r.who + " scene return")
	actor_ids[r.who] = true
	r.visible = false
	m.release()

func run() -> void:
	station = load("res://main.tscn").instantiate()
	station.save_path = "user://station_motion_%d.cfg" % Time.get_ticks_usec()
	root.add_child(station)
	await process_frame
	station.set_process(false)
	station.player.set_process(false)
	station.day = 5
	station.minutes = 360.0
	station.dialogue.active = false
	for r in station.residents:
		r.away = false
		r._unsettle()
	for i in range(1, 11):
		station.hotel.guests.append({"room": "demo%d" % i, "look": i, "name": "Visitor %d" % i})
	station.hotel.people.refresh()
	var visitors: Array = station.hotel.people.walkers
	check(visitors.size() == 10, "missing guests")
	var cast: Array = station.residents.duplicate()
	for visitor in visitors:
		cast.append(visitor.r)
	for i in cast.size():
		var r = cast[i]
		check(r.station_motion != null, r.who + " controller")
		r.station_motion.set_process(false)
		if r.thing.kind == "guest":
			daily(r, r.schedule)
		else:
			daily(r, Maps.SCHEDULES[r.who])
			daily(r, Maps.SCHEDULES_ALT.get(r.who, []))
			for variant in Maps.SCHEDULE_DAYS.get(r.who, []):
				daily(r, variant[1])
		walk_route(r, "hotel" if r.thing.kind == "guest" else ["main", "bar", "mess", "library", "bay", "medbay", "west", "agri"][i % 8])
	# Run every clothing resource through the same live node, including the
	# less common seasonal, flight and uniform variants.
	var model = cast[0]
	var original: Texture2D = model._walk_tex
	model.visible = true
	for path in Data.CAST:
		model._walk_tex = load(path)
		model.station_motion.present()
		check(model.station_motion.outfit == Data.CAST[path].id, "costume " + path)
		check_pose(model)
	model._walk_tex = original
	check(actor_ids.size() == 44 and looks.size() == Data.CAST.size(), "cast size")
	for move in ["idle","talk","eat","drink","walk","read","cook","weld","ledger","luggage","sweep","toy","chess","weave","valve","garden","pour","treat"]:
		check(actions.has(move), "unseen action " + move)
	print("Scheduled clips exercised: ", clips.size())
	print("Daily motion: %d actors, %d looks, %d travel samples in %d aisles, %d stops (%d seated), %d actions, %.1f px min chair clearance, %d failures." % [actor_ids.size(), looks.size(), steps, paths.size(), stops, seats, actions.size(), min_clearance, errors])
	station.queue_free()
	await process_frame
	quit(1 if errors else 0)

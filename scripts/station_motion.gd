extends Sprite2D
## Visible daily pose. The resident still owns the schedule, scene tracks,
## collision tile, footstep sounds, chair sort order, emotes and shadow.
const Data = preload("res://scripts/station_motion_data.gd")
const AXES := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

# The actor's logical tile and sort pivot stay fixed. Fit the visible pose to
# the actual gaps under awnings and above desk rails, only while at that stop.
const WORK_OFFSETS := {
	["Bram", "main", Vector2i(139, 87)]: Vector2(0, 8),
	["Bram", "main", Vector2i(140, 87)]: Vector2(1, 8),
	["Stu", "hotel", Vector2i(60, 33)]: Vector2(-5, -7),
	["Rusk", "bar", Vector2i(20, 14)]: Vector2(0, -8),
	["Moro", "tidelight", Vector2i(52, 47)]: Vector2(-3, -3),
	["Tikka", "fab", Vector2i(8, 5)]: Vector2(0, -5),
	["Tobbin", "aptMoog", Vector2i(29, 23)]: Vector2(0, -8),
	["Tobbin", "east", Vector2i(127, 33)]: Vector2(0, -5),
	["Quill", "medbay", Vector2i(4, 7)]: Vector2(0, -3),
	["Sesska", "weaver", Vector2i(7, 6)]: Vector2(0, -4),
	["Merrow", "main", Vector2i(110, 80)]: Vector2(3, 0),
	["Zaas", "upperlake", Vector2i(52, 34)]: Vector2(5, 0),
}

var resident
var outfit := ""
var action := ""
var direction := 0
var key := 0
var seated := false
var _info: Dictionary = {}
var _walk_path := ""
var _pixels := 0
var _last_position := Vector2i.ZERO
var _last_area := ""
var _last_dir := -1
var _shadow_origin := Vector2.ZERO
var _start_shift := Vector2.ZERO
var _start_pixel := Vector2.ZERO
var _talk_time := 0.0
var _tempo := 1.0


func setup(actor) -> void:
	resident = actor
	_shadow_origin = actor._shadow.position
	name = "StationMotion"
	centered = false
	region_enabled = true
	region_filter_clip_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 50 # after the station clock and any special activity layers
	_tempo = 0.93 + float(posmod(hash(actor.who), 15)) * 0.01
	hide()
	reset_walk()


func reset_walk() -> void:
	_pixels = 0
	_last_dir = -1
	_last_area = resident.area
	_start_pixel = resident._spot(resident.tile)
	_start_shift = _stop_offset(resident.area, resident.tile) if resident._settled else Vector2.ZERO
	_last_position = Vector2i(_start_pixel + _start_shift)


func _stop_offset(place: String, tile: Vector2i) -> Vector2:
	return WORK_OFFSETS.get([resident.who, place, tile], Vector2.ZERO)


func _placement() -> Vector2:
	if resident._settled:
		return _stop_offset(resident.area, resident.tile)
	# Walk into the workstation over the last tile, and away over the first.
	# Measure the resulting visible movement, including a slower final stride.
	var shift := Vector2.ZERO
	if _start_shift != Vector2.ZERO and resident.area == _last_area:
		var progress: float = resident.position.distance_to(_start_pixel) / 16.0
		shift = _start_shift * maxf(0.0, 1.0 - progress)
	if resident.area == resident._target_area and resident._path.size() <= 1:
		var end: Vector2 = resident._spot(resident._target_tile)
		var remaining: float = resident.position.distance_to(end) / 16.0
		shift += _stop_offset(resident.area, resident._target_tile) * maxf(0.0, 1.0 - remaining)
	return shift.round()


func advance(travel: float) -> bool:
	# Follow the same integer grid as the displayed shoes. At a corner or
	# lift, carry only the path length actually walked into the new facing.
	var face: int = resident._dir
	if resident.area != _last_area or (_start_shift != Vector2.ZERO and resident.position.distance_to(_start_pixel) >= 16.0):
		_start_shift = Vector2.ZERO
	var point := Vector2i(resident.position.round() + _placement())
	var movement: Vector2i = (point - _last_position) * AXES[face]
	var delta_pixels := movement.x + movement.y
	if resident.area != _last_area or (_last_dir >= 0 and face != _last_dir) or delta_pixels < 0 or delta_pixels > ceili(travel * 1.5) + 1:
		delta_pixels = roundi(travel)
	var before := _pixels
	_pixels += delta_pixels
	_last_position = point
	_last_area = resident.area
	_last_dir = face
	# Keep the existing quiet cadence of one sound per pair of steps.
	# Shorter legs land sooner. A turn does not start a fresh stride.
	var stride := 2 * int(_info.step[int(face >= 2)]) if not _info.is_empty() else int(resident.WalkCycle.STRIDE)
	return before / stride != _pixels / stride


func _choose_outfit() -> bool:
	var path: String = resident._walk_tex.resource_path
	if path != _walk_path:
		_walk_path = path
		_info = Data.CAST.get(path, {})
		outfit = str(_info.get("id", ""))
		texture = load("res://art/station_motion/%s.png" % outfit) if outfit != "" else null
	return texture != null


func _daily_clip() -> String:
	# Bespoke controllers can alternate several clips at the same stop
	# (e.g. a chef preparing, plating and serving). Read their chosen clip.
	var source: Texture2D = resident._sit_sprite.texture if seated else resident.texture
	if source is AtlasTexture:
		source = source.atlas
	if source == null or source == resident._walk_tex or source == resident._act_tex:
		return ""
	return source.resource_path.get_file().get_basename().trim_prefix("seated_")


func _activity(clip: String) -> String:
	var label: String = resident._row_label(resident._act_row).get_slice(" ", 0)
	if label.is_empty():
		label = resident._act
	if outfit == "jasper" and clip == "chop":
		clip = "cut"
	elif outfit == "job" and clip == "drill":
		clip = "borer"
	for token in [clip, label, resident._act]:
		var move: String = Data.ALIAS.get(token, token)
		if move == "work":
			move = _info.primary
		if move in _info.actions:
			return move
	return "idle"


static func frame_at(move: String, elapsed: float) -> int:
	var beats: Array = Data.TIMES.get(move, Data.TIMES.default)
	var total := 0
	for beat in beats:
		total += int(beat[1])
	var now := posmod(floori(elapsed * 1000.0), total)
	for beat in beats:
		now -= int(beat[1])
		if now < 0:
			return int(beat[0])
	return 0


func _talking() -> bool:
	var world = resident.world
	if world.dialogue == null or not world.dialogue.active:
		return false
	var speaker: String = world.speaking_face
	if speaker != resident.who and not (resident.thing.get("kind") == "guest" and speaker.begins_with(str(resident.thing.name) + ", ")):
		return false
	return resident.position.distance_to(world.player.position) < 64.0


func _face_listener() -> int:
	var to_listener: Vector2 = resident.world.player.position - resident.position
	if absf(to_listener.x) > absf(to_listener.y):
		return 2 if to_listener.x < 0.0 else 3
	return 1 if to_listener.y < 0.0 else 0


func _uses_own_art() -> bool:
	if resident.in_scene or resident.away or not resident.visible:
		return true
	if resident._settled and (resident._act == "sleep" or resident._act_row in [resident.DANCE_ROW, resident.JUMP_ROW]):
		return true
	if "_derby_playing" in resident and resident._derby_playing:
		return true
	if "_geode_time" in resident and resident._geode_time >= 0.0:
		return true
	return "_conversation_sprite" in resident and is_instance_valid(resident._conversation_sprite)


func release() -> void:
	if not visible:
		return
	hide()
	_talk_time = 0.0
	# These are self-only tints. Do not fade the actor's bubble or shadow.
	var talking: bool = "_conversation_sprite" in resident and is_instance_valid(resident._conversation_sprite)
	var sitting: bool = not resident._sit_seat.is_empty()
	resident.self_modulate.a = 0.0 if sitting or talking else 1.0
	if resident._sit_sprite != null:
		resident._sit_sprite.self_modulate.a = 0.0 if sitting and talking else 1.0
	resident.activity_pose.self_modulate.a = 1.0
	resident._shadow.position = _shadow_origin


func _process(delta: float) -> void:
	present(delta)


func present(delta := 0.0) -> void:
	if _uses_own_art() or not _choose_outfit():
		release()
		return
	seated = not resident._sit_seat.is_empty()
	direction = int(resident._sit_seat.dir) if seated else int(resident._dir)
	var clip := _daily_clip() if resident._settled else ""
	if clip in ["sleep", "bedroll_watch", "crack_geode", "derby_fish", "jumping_jacks", "dance"]:
		release()
		return
	var anchor: Vector2 = resident.position.round()
	var row := 0
	var column := 0
	if not resident._settled and not resident._path.is_empty() and resident._give_way <= 0.0 and not _talking():
		_talk_time = 0.0
		var axis := int(direction >= 2)
		var stride := 2 * int(_info.step[axis])
		var carrying: bool = _info.first == 8 and resident._hauling
		action = "luggage_walk" if carrying else "walk"
		key = _pixels % stride
		row = direction + (4 if carrying else 0)
		# Match the pilot's contact, pass, contact, pass. The atlas samples
		# the boot arc more densely than these four full-body poses.
		var beat := key * 4 / stride
		column = roundi(beat * int(_info.cells[axis]) * 0.5)
	else:
		var elapsed: float = resident._idle_time * _tempo
		if _talking():
			_talk_time += delta
			action = "talk"
			elapsed = _talk_time
			if not seated:
				direction = _face_listener()
		else:
			_talk_time = 0.0
			action = _activity(clip) if resident._settled else "idle"
			if not resident._settled:
				elapsed = 0.0
		key = frame_at(action, elapsed)
		row = int(_info.first) + 2 * _info.actions.find(action) + int(seated)
		column = direction * 6 + key
	if seated:
		anchor = resident._sit_seat.hip.round()
	offset = Vector2(-Data.CELL.x / 2, -Data.PAD - (int(_info.hip) if seated else 32))
	if not seated:
		anchor += _placement()
	position = (anchor - resident.position) / resident.scale
	resident._shadow.position = _shadow_origin + (Vector2.ZERO if seated else position)
	scale = Vector2.ONE / resident.scale
	region_rect = Rect2(Vector2(column, row) * Data.CELL, Data.CELL)
	resident.self_modulate.a = 0.0
	resident.activity_pose.self_modulate.a = 0.0
	if resident._sit_sprite != null:
		resident._sit_sprite.self_modulate.a = 0.0
	show()

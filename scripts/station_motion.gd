extends Sprite2D
## Visible daily and story poses. The resident still owns the schedule, scene tracks,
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
	if resident.in_scene:
		return Vector2.ZERO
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
	var stride := _stride(face)
	return before / stride != _pixels / stride


func _stride(face: int) -> int:
	if resident.in_scene and "_racing" in resident and resident._racing:
		return int(resident.RACE_STRIDE)
	if _info.is_empty():
		return int(resident.WalkCycle.STRIDE)
	return 2 * int(_info.step[int(face >= 2)])


# Only the body is replaced. The live resident still drives event timing,
# paths, seats, calendar outfits, collision, emotes and the ground shadow.
var _daily_sheet: Texture2D
var _scene_sheet: Texture2D
var _story: Dictionary
var _scene_idle := 0.0
var _timings: SpriteFrames
var _timed_track := &""
var _duration := 0.0
var holding_lantern := false

const STORY_TEMPOS := {
	"laugh": [180, 105, 125, 130, 145, 320],
	"jump": [80, 75, 110, 90, 95, 175],
	"exercise": [145, 90, 115, 140, 105, 135],
	"dive": [180, 110, 130, 120, 180, 270],
	"dance": [185, 165, 180, 185, 165, 180],
	"sleep": [1250, 830, 980, 910, 530, 1220],
	"salute": [100, 90, 110, 620, 115, 165],
	"offer": [200, 150, 180, 870, 130, 345],
	"show": [350, 140, 280, 720, 120, 310],
	"lift": [260, 150, 180, 670, 110, 300],
	"work": [360, 170, 150, 240, 130, 260],
	"write": [470, 205, 180, 210, 120, 290],
	"ring": [210, 120, 135, 240, 165, 230],
	"wave": [170, 130, 210, 215, 110, 320],
	"hold": [980, 490, 720, 500, 110, 610],
}


func _load_story() -> Texture2D:
	if _scene_sheet == null and not _story.is_empty():
		_scene_sheet = load("res://art/scene_motion/%s.png" % outfit)
	return _scene_sheet


# Preserve the duration and loop flag of one-shot cues without displaying
# their old frames. For instance, a gift stays offered until the next line.
func _time_track() -> void:
	var track := StringName(action + "_" + "dulr"[direction])
	if _conversation():
		track = resident._conversation_track
	if _timed_track == track:
		return
	_timed_track = track
	_duration = 0.0
	if _timings == null or not _timings.has_animation(track) or _timings.get_animation_loop(track):
		return
	for k in _timings.get_frame_count(track):
		_duration += _timings.get_frame_duration(track, k)
	_duration /= _timings.get_animation_speed(track)


func _story_frame(style: String, elapsed: float) -> int:
	_time_track()
	if _duration > 0.0:
		var progress := elapsed / _duration
		if style == "hat":
			return mini(5, floori(progress * 6.0))
		if style in ["offer", "show", "lift", "lower", "open", "hide", "bless", "point", "salute"] or action == "badge":
			return mini(3, floori(progress * 5.0))
		return 0 if progress >= 1.0 else floori(progress * 6.0)
	if not STORY_TEMPOS.has(style):
		return frame_at(style, elapsed)
	var lengths: Array = STORY_TEMPOS[style]
	var total := 0
	for length in lengths:
		total += int(length)
	var ms := floori(elapsed * 1000.0)
	if style in ["jump", "dive"] and ms >= total:
		return 0
	ms = posmod(ms, total)
	for i in lengths.size():
		ms -= int(lengths[i])
		if ms < 0:
			return i
	return 0


func _choose_outfit() -> bool:
	var path: String = resident._walk_tex.resource_path
	# Kit's costume and race are actions on his regular rig.
	if path in ["res://art/kit/cap_motion.png", "res://art/kit/run_motion.png"]:
		path = "res://art/kit/walk_motion.png"
	if path != _walk_path:
		_walk_path = path
		_info = Data.CAST.get(path, {})
		outfit = str(_info.get("id", ""))
		_daily_sheet = load("res://art/station_motion/%s.png" % outfit) if outfit != "" else null
		_story = Data.SCENES.get(outfit, {})
		_scene_sheet = null
		_timed_track = &""
		_timings = resident.scene_timings()
	return _daily_sheet != null


func _has_pose(cue: String) -> bool:
	return not _story.is_empty() and _story.poses.has(cue)


func resolve_cue(cue: String) -> String:
	# A few costume and chair tracks are named differently by the controller.
	match cue:
		"seated_quote": cue = "repair_quote"
		"seated_doze": cue = "doze_drone"
		"try_uniform": cue = "fitting"
	if _has_pose(cue):
		return cue
	cue = cue.trim_prefix("seated_")
	if _has_pose(cue):
		return cue
	if cue == "work":
		return _info.primary
	var resolved: String = Data.ALIAS.get(cue, cue)
	if resolved in _info.actions:
		return resolved
	return ""


func _carry() -> String:
	if "_carried_action" in resident:
		return resident._carried_action
	if "_cap_on" in resident:
		if resident._racing:
			return "race_run"
		if resident._cap_on:
			return "cap_wait"
	return ""


func _conversation() -> bool:
	return "_conversation_sprite" in resident and is_instance_valid(resident._conversation_sprite)


func _special(clip: String) -> String:
	if "_geode_time" in resident and resident._geode_time >= 0.0:
		return "crack_geode"
	if resident._settled:
		if clip in ["sleep", "bedroll_watch"]:
			return clip
		if resident._act == "sleep":
			return "sleep"
		if resident._act_row == resident.DANCE_ROW:
			return "dance"
		if resident._act_row == resident.JUMP_ROW:
			return "jumping_jacks"
		if clip in ["crack_geode", "derby_fish"]:
			return clip
	return ""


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


func _in_cast() -> bool:
	if not resident.in_scene:
		return false
	var director = resident.world.get("cutscene")
	return director != null and director.running and director._actors.get(resident.who) == resident


func _talking() -> bool:
	var world = resident.world
	if world.dialogue == null or not world.dialogue.active:
		return false
	var speaker: String = world.speaking_face
	if speaker != resident.who and not (resident.thing.get("kind") == "guest" and speaker.begins_with(str(resident.thing.name) + ", ")):
		return false
	# Scripted exchanges can run across the room or the whole plaza.
	if _in_cast():
		return true
	var listener = world.get("player")
	return is_instance_valid(listener) and resident.position.distance_to(listener.position) < 64.0


func _face_listener() -> int:
	var to_listener: Vector2 = resident.world.player.position - resident.position
	if absf(to_listener.x) > absf(to_listener.y):
		return 2 if to_listener.x < 0.0 else 3
	return 1 if to_listener.y < 0.0 else 0


func _mask_body() -> void:
	# Keep the controller's logical track for story beats and seating. Tint
	# only its own drawing so emotes, shadows and children remain visible.
	resident.self_modulate.a = 0.0
	resident.activity_pose.self_modulate.a = 0.0
	if resident._sit_sprite != null:
		resident._sit_sprite.self_modulate.a = 0.0
	if _conversation():
		resident._conversation_sprite.self_modulate.a = 0.0


func release() -> void:
	if not visible:
		return
	hide()
	_talk_time = 0.0
	_scene_idle = 0.0
	resident._shadow.position = _shadow_origin


func _process(delta: float) -> void:
	present(delta)


func _walking_cell() -> Vector2i:
	_talk_time = 0.0
	var axis := int(direction >= 2)
	var stride := _stride(direction)
	var carried := _carry() if resident.in_scene else ""
	key = _pixels % stride
	var beat := key * 4 / stride
	if not carried.is_empty() and _story.walking.has(carried):
		action = carried + "_walk"
		texture = _load_story()
		return Vector2i(direction * 4 + beat, _story.walking[carried])
	var hauling: bool = not resident.in_scene and _info.first == 8 and resident._hauling
	action = "luggage_walk" if hauling else "walk"
	texture = _daily_sheet
	return Vector2i(roundi(beat * int(_info.cells[axis]) * 0.5), direction + (4 if hauling else 0))


func _still_cell(delta: float, talking: bool) -> Vector2i:
	var clip := _daily_clip() if resident._settled else ""
	var elapsed: float = resident._idle_time * _tempo
	var cue: String = resident.scene_action() if resident.in_scene else _special(clip)
	if not resident.in_scene and resident._settled and cue == "dance" and resident.vframes == 4:
		direction = resident.frame_coords.y
	if resident.in_scene:
		_scene_idle += delta
		if cue.is_empty() and "_cap_on" in resident:
			if resident._racing:
				cue = "race_start"
			elif resident._cap_on:
				cue = "cap_wait"
		elapsed = resident._scene_time if not cue.is_empty() else _scene_idle
	if "_derby_playing" in resident and resident._derby_playing:
		cue = "derby_fish"
		elapsed = resident._derby_time
	if cue == "crack_geode" and not resident.in_scene:
		elapsed = maxf(0.0, resident._geode_time)
	if _conversation():
		var track := str(resident._conversation_track)
		cue = track.left(-2)
		elapsed = resident._conversation_time
		if not seated:
			direction = "dulr".find(track.right(1))
	if holding_lantern:
		if cue == "sad":
			cue = "lantern_sad"
		elif cue == "talk" or talking:
			cue = "lantern_talk"
		else:
			cue = "lantern"
	if talking:
		_talk_time += delta
	else:
		_talk_time = 0.0
	action = resolve_cue(cue)
	if action.is_empty() or (action == "idle" and talking):
		if talking:
			action = "talk"
			elapsed = _talk_time
			if not seated and not _in_cast():
				direction = _face_listener()
		elif resident._settled and not resident.in_scene:
			action = _activity(clip)
		else:
			action = "idle"
			if not resident.in_scene:
				elapsed = 0.0
	if _has_pose(action):
		var row: int = _story.poses[action]
		key = _story_frame(_story.tempo[row / 2], elapsed)
		texture = _load_story()
		return Vector2i(direction * 6 + key, row + int(seated))
	texture = _daily_sheet
	key = frame_at(action, elapsed)
	return Vector2i(direction * 6 + key, int(_info.first) + 2 * _info.actions.find(action) + int(seated))


func present(delta := 0.0) -> void:
	if not resident.visible or (resident.away and not resident.in_scene) or not _choose_outfit():
		release()
		return
	seated = not resident._sit_seat.is_empty()
	direction = int(resident._sit_seat.dir) if seated else int(resident._dir)
	var talking := _talking()
	var walking: bool = not resident._scene_path.is_empty() if resident.in_scene else (
		not resident._settled and not resident._path.is_empty() and resident._give_way <= 0.0 and not talking and not _conversation())
	var cell := _walking_cell() if walking else _still_cell(delta, talking)
	var anchor: Vector2 = resident.position.round() + _placement()
	if seated:
		anchor = resident._sit_seat.hip.round()
	elif action in ["sleep", "bedroll_watch"]:
		var pillow = resident.world.bed_slot(resident.area, resident.tile, _story.eye, 1.0)
		if pillow != null:
			anchor = pillow.round()
	offset = Vector2(-Data.CELL.x / 2, -Data.PAD - (int(_info.hip) if seated else 32))
	if not seated:
		# Lift the body alone. The shadow and the collision point stay put.
		if action in ["jump", "cap_jump", "dive_in"]:
			offset.y -= [0, 2, 5, 6, 3, 1][key]
		elif action in ["jumping_jacks", "dance", "anniversary_dance"]:
			offset.y -= [0, 1, 2, 1, 0, 0][key]
	position = (anchor - resident.position) / resident.scale
	resident._shadow.position = _shadow_origin + (Vector2.ZERO if seated else position)
	scale = Vector2.ONE / resident.scale
	region_rect = Rect2(Vector2(cell) * Data.CELL, Data.CELL)
	_mask_body()
	show()


func lantern_hand() -> Vector2:
	var pin: Array = _story.pins[action][direction * 6 + key]
	return to_global(offset + Vector2(Data.PAD + pin[0] + 0.5, Data.PAD + pin[1] + 0.5))


func paired_frame(facing: int, beat: int) -> AtlasTexture:
	if not _choose_outfit() or not _has_pose("kiss"):
		return null
	var frame_tex := AtlasTexture.new()
	frame_tex.atlas = _load_story()
	var column: int = facing * 6 + [0, 1, 2, 3, 4, 3, 1, 5][beat]
	frame_tex.region = Rect2(Vector2(column, _story.poses.kiss) * Data.CELL, Data.CELL)
	return frame_tex

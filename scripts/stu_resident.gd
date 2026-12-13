extends "res://scripts/resident.gd"

const COMPASS := ["d", "u", "l", "r"]
const ARTWORK: SpriteFrames = preload("res://art/stu/stu_animations.tres")
const DUTY_ART: SpriteFrames = preload("res://art/stu/uniform/stu_animations.tres")
const DUTY_WALK: Texture2D = preload("res://art/npc_stu_uniform.png")
const DUTY_ACT: Texture2D = preload("res://art/npc_stu_uniform_act.png")
const DUTY_EVENT: Texture2D = preload("res://art/npc_stu_uniform_event.png")
const DRIFTER_WALK: Texture2D = preload("res://art/npc_stu.png")
const DRIFTER_ACT: Texture2D = preload("res://art/npc_stu_act.png")
const DRIFTER_EVENT: Texture2D = preload("res://art/npc_stu_event.png")
const KISS_CONTACT := [Vector2(9, 7), Vector2(-9, -7), Vector2(-19, 1), Vector2(19, 1)]
const SLEEP_EYE_ROW := 11
const SEAT_HIP_ROW := 35
const SEATED := {
	"two_cocoas": "sofa_cocoas",
	"offer_cocoa": "sofa_offer",
	"sip_cocoa": "sofa_sip",
	"bashful": "sofa_blush",
	"sofa_sad": "sofa_sad",
	"watch_freighters": "seated_watch",
	"people_watch": "seated_watch",
	"sofa_cocoas": "sofa_cocoas",
	"sofa_offer": "sofa_offer",
	"sofa_sip": "sofa_sip",
	"sofa_blush": "sofa_blush",
	"seated_watch": "seated_watch",
	"stand": "sit",
	"walk": "sit",
	"idle": "sit",
	"sit": "sit",
	"bench": "bench",
	"eat": "seated_eat",
	"drink": "seated_drink",
	"read": "seated_read",
	"talk": "seated_talk",
	"rest": "seated_rest",
	"wave": "seated_wave",
	"seated_eat": "seated_eat",
	"seated_drink": "seated_drink",
	"seated_read": "seated_read",
	"seated_talk": "seated_talk",
	"seated_rest": "seated_rest",
	"seated_wave": "seated_wave",
}
const CARRY_GAITS := {"hold_luggage": "luggage_walk"}
const AUTHORED_ACTIVITIES := ["bell", "luggage", "sweep", "watch_freighters", "people_watch", "eat", "read", "hold_luggage", "hold_duffel", "greet_guests"]
var _uniform := false
var _fitting_scene := false
var _hauling := false
var _carried_action := ""
var _scene_track: StringName = &""
var _chair_track: StringName = &""

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

func animation_frames() -> SpriteFrames:
	return DUTY_ART if _uniform else ARTWORK

func kiss_contact(facing: int) -> Vector2:
	return KISS_CONTACT[clampi(facing, 0, 3)]

func _wear(duty: bool) -> void:
	var walking: Texture2D = DUTY_WALK if duty else DRIFTER_WALK
	var was_walking := texture == _walk_tex
	_uniform = duty
	_walk_tex = walking
	_act_tex = DUTY_ACT if duty else DRIFTER_ACT
	_event_tex = DUTY_EVENT if duty else DRIFTER_EVENT
	if was_walking and texture != walking:
		texture = walking

func _on_duty(place: String, spot: Vector2i) -> bool:
	if _fitting_scene:
		return true
	if not ("story_flags" in world and bool(world.story_flags.get("stu_uniform", false))):
		return false
	if place == "hotel" or (_hauling and not in_scene):
		return true
	if place != "west" or _entry < 0 or _entry >= schedule.size():
		return false
	var entry: Array = schedule[_entry]
	return entry[1] == "west" and entry[6] == "work" and (not in_scene or spot == Vector2i(31, 38))

func scene_begin() -> void:
	_fitting_scene = false
	_hauling = false
	super.scene_begin()

func scene_place(place: String, spot: Vector2i, facing: int) -> void:
	_wear(_on_duty(place, spot))
	super.scene_place(place, spot, facing)

func scene_end() -> void:
	_fitting_scene = false
	_wear(_on_duty(area, tile))
	super.scene_end()

func _is_luggage_stop(entry: Array) -> bool:
	return entry.size() > 7 and entry[6] == "work" and _row_label(int(entry[7])).begins_with("luggage ")

func _unsettle() -> void:
	_hauling = false
	if _settled and not in_scene and _entry >= 0 and _entry < schedule.size():
		_hauling = _act == "work" and _row_label(_act_row).begins_with("luggage ") and _is_luggage_stop(schedule[_entry])
	super._unsettle()

func _move(delta: float) -> void:
	if _settled:
		return
	_wear(_on_duty(area, tile))
	if texture != _walk_tex:
		super._scene_stand(false)
	var had_path := not _path.is_empty()
	super._move(delta)
	# Distance wraps to zero on contact. Keep the suitcase in that frame too.
	if _hauling and had_path and not _settled:
		var track := track_for("luggage_walk", _dir)
		_show_drawing(animation_frames().get_frame_texture(track, WalkCycle.phase(_walk_distance)) as AtlasTexture, _dir)

func clip_seconds(track: StringName) -> float:
	var length := 0.0
	for index in animation_frames().get_frame_count(track):
		length += animation_frames().get_frame_duration(track, index)
	return length / animation_frames().get_animation_speed(track)

func key_at(track: StringName, elapsed: float) -> int:
	if animation_frames().get_animation_loop(track):
		elapsed = fposmod(elapsed, clip_seconds(track))
	var remaining := maxf(0.0, elapsed) * animation_frames().get_animation_speed(track)
	var count := animation_frames().get_frame_count(track)
	for index in count:
		remaining -= animation_frames().get_frame_duration(track, index)
		if remaining < -0.000001:
			return index
	return count - 1

func drawing_at(track: StringName, elapsed: float) -> AtlasTexture:
	return animation_frames().get_frame_texture(track, key_at(track, elapsed)) as AtlasTexture

static func source_column(drawing: AtlasTexture) -> int:
	return roundi(drawing.region.position.x / drawing.region.size.x)

func _settle() -> void:
	_hauling = false
	_wear(_on_duty(area, tile))
	super._settle()
	if _act == "sleep":
		var pillow = world.bed_slot(area,tile,SLEEP_EYE_ROW,_base_scale)
		if pillow != null:
			position = pillow
			_sync_thing()
	# The hands, tools and dishes are part of these drawings.
	if activity_pose != null:
		var label := _row_label(_act_row).get_slice(" ", 0)
		var authored := _act in AUTHORED_ACTIVITIES or scheduled_pose(label) in AUTHORED_ACTIVITIES
		activity_pose.set_process(not authored)
		if authored:
			activity_pose.visible = false

func _display(track: StringName, facing: int, elapsed: float) -> void:
	_show_drawing(drawing_at(track, elapsed), facing)

func _show_drawing(drawing: AtlasTexture, facing: int) -> void:
	if texture != drawing.atlas:
		frame = 0
		hframes = roundi(drawing.atlas.get_width() / drawing.region.size.x)
		vframes = 4
		texture = drawing.atlas
		offset = Vector2(-drawing.region.size.x / 2.0, -drawing.region.size.y)
	scale = Vector2.ONE * _base_scale
	self_modulate.a = 1.0
	rotation = 0.0
	flip_h = false
	frame_coords = Vector2i(source_column(drawing), facing)


func scheduled_pose(action: String) -> String:
	if action == "rest":
		if area == "west" and tile == Vector2i(31, 38):
			return "watch_freighters"
		if area == "main" and tile == Vector2i(120, 99):
			return "people_watch"
	if action == "luggage" and area == "west":
		if _act == "idle":
			return "hold_duffel"
		if _entry >= 0 and _entry < schedule.size() and int(schedule[_entry][0]) == 900:
			return "greet_guests"
	return action

func _idle(delta: float) -> void:
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW,JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ",0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle","eat","read","observe","luggage","bell","sweep","rest"]:
		action = _act
	var track := track_for(scheduled_pose(action),_facing)
	if action != "" and animation_frames().has_animation(track):
		_idle_time += delta
		_display(track,_facing,_idle_time)
		return
	super._idle(delta)

func _dance() -> void:
	var facing := _facing
	var bar := int(_idle_time / 2.0) % 4
	if bar == 2:
		facing = 0
	elif bar == 3:
		facing = [0,2,1,3][int(_idle_time * 2.0) % 4]
	_display(track_for("dance", facing), facing, _idle_time)

func _jump() -> void:
	_display(track_for("jumping_jacks", _facing), _facing, _idle_time)

func _seat_art(action: String) -> void:
	var facing := int(_sit_seat["dir"])
	_chair_track = track_for(action, facing)
	_sit_frames.clear()
	for key in animation_frames().get_frame_count(_chair_track):
		_sit_frames.append(animation_frames().get_frame_texture(_chair_track, key))
	var hip_x := 17 if facing == 2 else 18
	var seat_hip: Vector2 = _sit_seat["hip"]
	_sit_sprite.position = ((seat_hip - position) / _base_scale - Vector2(hip_x, SEAT_HIP_ROW)).round()
	_sit_sprite.texture = _sit_frames[0]

func _sit_if_seat(tex: Texture2D, row: int, rows: int, label: String) -> void:
	super._sit_if_seat(tex, row, rows, label)
	if _sit_seat.is_empty():
		return
	var action := label.get_slice(" ", 0)
	if tex != null and tex == _act_tex:
		action = scheduled_pose(action)
	if action == "":
		action = "sit"
	if SEATED.has(action):
		_seat_art(SEATED[action])

func _sit_animate(t: float) -> void:
	if _chair_track == &"":
		super._sit_animate(t)
	else:
		self_modulate.a = 0.0
		_sit_sprite.texture = _sit_frames[key_at(_chair_track, t)]

func _sit_up() -> void:
	_chair_track = &""
	super._sit_up()

func _scene_stand(sit_ok: bool = true) -> void:
	_carried_action = ""
	_scene_track = &""
	super._scene_stand(sit_ok)

func scene_walk_to(destination: Vector2i) -> void:
	var held := str(_scene_track).left(-2) if _scene_track != &"" else _carried_action
	super.scene_walk_to(destination)
	if CARRY_GAITS.has(held):
		_carried_action = held

func scene_step(delta: float) -> bool:
	var held := _carried_action
	if held != "":
		# The route samples the station walking atlas before we draw the carried item.
		super._scene_stand(false)
	var arrived := super.scene_step(delta)
	if held != "":
		if arrived:
			scene_pose(held)
		else:
			var track := track_for(CARRY_GAITS[held], _dir)
			var key := WalkCycle.phase(_walk_distance)
			_show_drawing(animation_frames().get_frame_texture(track, key) as AtlasTexture, _dir)
	elif arrived and _sit_seat.is_empty():
		frame_coords = Vector2i(_dir, 0)
	return arrived

func scene_pose(pose: String) -> bool:
	if pose.is_empty():
		return super.scene_pose(pose)
	var parts := pose.split(" ", false)
	if parts.size() < 1 or parts.size() > 2:
		return false
	var action := str(parts[0])
	var facing := _dir if parts.size() == 1 else COMPASS.find(parts[1])
	if action == "try_uniform" and facing >= 0:
		_fitting_scene = true
		_wear(true)
		action = "fitting"
	if facing < 0 or not animation_frames().has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat: Dictionary = {} if action in ["kiss", "celebrate_bell", "fitting"] else _seat_here()
	if not seat.is_empty():
		facing = int(seat["dir"])
	_dir = facing
	_scene_track = track_for(action, facing)
	var first := animation_frames().get_frame_texture(_scene_track, 0) as AtlasTexture
	_scene_pose_tex = first.atlas
	_scene_pose_row = facing
	_scene_pose_rows = 4
	_scene_time = 0.0
	if seat.is_empty():
		_display(_scene_track, facing, 0.0)
	elif SEATED.has(action):
		_sit_if_seat(null, 0, 1, action)
	else:
		# Keep the game's seat occlusion and folded lower body for incidental gestures.
		super._sit_if_seat(first.atlas, facing, 4, "")
	return true

func scene_tick(delta: float) -> void:
	if _scene_track == &"":
		super.scene_tick(delta)
		return
	_scene_time += delta
	if _sit_seat.is_empty():
		_display(_scene_track, _dir, _scene_time)
	elif _chair_track != &"":
		_sit_animate(_scene_time)
	else:
		_sit_sprite.texture = _sit_frames[source_column(drawing_at(_scene_track, _scene_time))]

func scene_face(facing: int) -> void:
	if _scene_track == &"" or not _sit_seat.is_empty():
		super.scene_face(facing)
	elif facing != _dir:
		var elapsed := _scene_time
		scene_pose(str(_scene_track).left(-2) + " " + str(COMPASS[facing]))
		scene_tick(elapsed)

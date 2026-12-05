extends "res://scripts/resident.gd"

const COMPASS := ["d", "u", "l", "r"]
const ARTWORK: SpriteFrames = preload("res://art/saffi/saffi_animations.tres")
const SLEEP_EYE_ROW := 16
const SEAT_HIP_ROW := 35
const SEATED := {
	"browse": "seated_browse",
	"watch": "seated_watch",
	"signup": "seated_signup",
	"stir_soup": "seated_stir",
	"serve_plate": "seated_serve",
	"seated_browse": "seated_browse",
	"seated_watch": "seated_watch",
	"seated_signup": "seated_signup",
	"seated_stir": "seated_stir",
	"seated_serve": "seated_serve",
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
const CARRY_GAITS := {"carry_basket": "basket_walk", "carry_broth": "broth_walk"}
const AUTHORED_ACTIVITIES := ["sweep", "browse", "watch", "stir_soup", "serve_plate", "observe", "read"]
var _carried_action := ""
var _scene_track: StringName = &""
var _chair_track: StringName = &""

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

func clip_seconds(track: StringName) -> float:
	var length := 0.0
	for index in ARTWORK.get_frame_count(track):
		length += ARTWORK.get_frame_duration(track, index)
	return length / ARTWORK.get_animation_speed(track)

func key_at(track: StringName, elapsed: float) -> int:
	if ARTWORK.get_animation_loop(track):
		elapsed = fposmod(elapsed, clip_seconds(track))
	var remaining := maxf(0.0, elapsed) * ARTWORK.get_animation_speed(track)
	var count := ARTWORK.get_frame_count(track)
	for index in count:
		remaining -= ARTWORK.get_frame_duration(track, index)
		if remaining < -0.000001:
			return index
	return count - 1

func drawing_at(track: StringName, elapsed: float) -> AtlasTexture:
	return ARTWORK.get_frame_texture(track, key_at(track, elapsed)) as AtlasTexture

static func source_column(drawing: AtlasTexture) -> int:
	return roundi(drawing.region.position.x / drawing.region.size.x)

func _settle() -> void:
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
	if action == "rest" and area == "common" and tile == Vector2i(16, 14):
		return "stir_soup"
	if action == "watch":
		if area == "aptSec" and tile == Vector2i(5, 15):
			return "stir_soup"
		if area == "main" and tile == Vector2i(115, 100):
			return "serve_plate"
	return action

func _idle(delta: float) -> void:
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW,JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ",0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle","eat","read","observe","browse","watch","sweep","rest"]:
		action = _act
	var track := track_for(scheduled_pose(action),_facing)
	if action != "" and ARTWORK.has_animation(track):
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
	for key in ARTWORK.get_frame_count(_chair_track):
		_sit_frames.append(ARTWORK.get_frame_texture(_chair_track, key))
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
			_show_drawing(ARTWORK.get_frame_texture(track, key) as AtlasTexture, _dir)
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
	if facing < 0 or not ARTWORK.has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat := _seat_here()
	if not seat.is_empty():
		facing = int(seat["dir"])
	_dir = facing
	_scene_track = track_for(action, facing)
	var first := ARTWORK.get_frame_texture(_scene_track, 0) as AtlasTexture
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

extends "res://scripts/resident.gd"

const Motions: SpriteFrames = preload("res://art/freya/freya_animations.tres")
const COMPASS := ["d", "u", "l", "r"]
var _freya_action := ""
var _freya_track := &""
var _freya_chair := false
var _freya_key := -1

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

func animation_frames() -> SpriteFrames:
	return Motions

func sleeping_eye_row() -> int:
	return 18

static func key_at(track: StringName, elapsed: float, frames: SpriteFrames = Motions) -> int:
	var length := 0.0
	var count := frames.get_frame_count(track)
	for i in count:
		length += frames.get_frame_duration(track, i)
	var time := maxf(0.0, elapsed) * frames.get_animation_speed(track)
	if frames.get_animation_loop(track):
		time = fmod(time, length)
	for i in count:
		time -= frames.get_frame_duration(track, i)
		if time < -0.000001:
			return i
	return count - 1

func _settle() -> void:
	super._settle()
	if _act == "sleep":
		# Place the first closed-eyelid key on the pillow.
		var pillow = world.bed_slot(area, tile, sleeping_eye_row(), _base_scale)
		if pillow != null:
			position = pillow
			_sync_thing()

func _idle(delta: float) -> void:
	if _sit_seat.is_empty():
		var action := _row_label(_act_row).get_slice(" ", 0)
		if _act == "sleep":
			action = "sleep"
		elif _act_row == -1 and _act == "idle":
			action = "idle"
		if action != "" and animation_frames().has_animation(track_for(action, _facing)):
			_idle_time += delta
			_schedule_motion(action, _facing)
			return
	super._idle(delta)

func _scene_stand(sit_ok: bool = true) -> void:
	_freya_action = ""
	_freya_track = &""
	_freya_chair = false
	_freya_key = -1
	super._scene_stand(sit_ok)

func scene_pose(pose: String) -> bool:
	if pose == "":
		return super.scene_pose(pose)
	var words := pose.split(" ", false)
	if words.is_empty() or words.size() > 2:
		return false
	var action := str(words[0])
	var facing := _dir if words.size() == 1 else COMPASS.find(words[1])
	if facing < 0 or not animation_frames().has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat := _seat_here()
	if not seat.is_empty() and action != "kiss":
		facing = int(seat["dir"])
		if action in ["stand", "walk"]:
			action = "sit"
	_freya_track = track_for(action, facing)
	_freya_action = action
	_freya_chair = not seat.is_empty() and action != "kiss"
	_dir = facing
	var first := animation_frames().get_frame_texture(_freya_track, 0) as AtlasTexture
	var frames := animation_frames().get_frame_count(_freya_track)
	_scene_pose_tex = first.atlas
	_scene_pose_row = facing
	_scene_pose_rows = 4
	_scene_time = 0.0
	if _freya_chair:
		# The normal seat code registers world coordinates, shadows and occlusion.
		# Already-seated artwork has painted knees and uses its registered hip directly.
		_sit_if_seat(null, 0, 1, "")
		_sit_frames.clear()
		var hip := _hip()
		var authored := action in ["sit", "bench"]
		if authored:
			hip += 3
		var hip_x := 0.0
		for k in frames:
			var cell := animation_frames().get_frame_texture(_freya_track, k) as AtlasTexture
			var frame_image := _image_of(cell.atlas).get_region(Rect2i(cell.region))
			if authored:
				if k == 0:
					hip_x = _middle_x(frame_image, hip)
				_sit_frames.append(cell)
			else:
				var folded: Array = _fold(frame_image, facing, hip)
				if k == 0:
					hip_x = float(folded[1])
				_sit_frames.append(ImageTexture.create_from_image(folded[0]))
		var world_hip: Vector2 = seat["hip"]
		_sit_sprite.position = ((world_hip - position) / _base_scale - Vector2(hip_x, hip)).round()
	else:
		frame = 0
		texture = first.atlas
		hframes = frames
		vframes = 4
		flip_h = false
		rotation = 0
		scale = Vector2.ONE * _base_scale
		offset = Vector2(-first.region.size.x / 2.0, -first.region.size.y)
	_show_key(0)
	return true

func _show_key(key: int) -> void:
	if key == _freya_key:
		return
	_freya_key = key
	if _freya_chair:
		_sit_sprite.texture = _sit_frames[key]
	else:
		frame_coords = Vector2i(key, _dir)

func scene_tick(delta: float) -> void:
	if _freya_action == "":
		super.scene_tick(delta)
		return
	_scene_time += delta
	_show_key(key_at(_freya_track, _scene_time, animation_frames()))

func scene_face(facing: int) -> void:
	if _freya_action == "" or _freya_chair:
		super.scene_face(facing)
		return
	if facing != _dir:
		var elapsed := _scene_time
		scene_pose(_freya_action + " " + str(COMPASS[facing]))
		scene_tick(elapsed)

func _jump() -> void:
	_schedule_motion("jumping_jacks", _facing)

func _dance() -> void:
	# Keep the original partner turns on each fourth bar.
	var facing := _facing
	var bar := int(_idle_time / 2.0) % 4
	if bar == 2:
		facing = 0
	elif bar == 3:
		facing = [0, 2, 1, 3][int(_idle_time * 2.0) % 4]
	_schedule_motion("dance", facing)

func _schedule_motion(action: String, facing: int, elapsed: float = -1.0) -> void:
	var track := track_for(action, facing)
	var first := animation_frames().get_frame_texture(track, 0) as AtlasTexture
	frame = 0
	hframes = animation_frames().get_frame_count(track)
	vframes = 4
	texture = first.atlas
	rotation = 0.0
	flip_h = false
	scale = Vector2.ONE * _base_scale
	offset = Vector2(-first.region.size.x / 2.0, -48)
	frame_coords = Vector2i(key_at(track, _idle_time if elapsed < 0.0 else elapsed, animation_frames()), facing)

extends "res://scripts/resident.gd"

const Artwork: SpriteFrames = preload("res://art/evarra/evarra_animations.tres")
const EventSheet: Texture2D = preload("res://art/npc_evarra_event.png")
const COMPASS := ["d", "u", "l", "r"]
const BAKING := ["mix", "knead"]
const KISS_CONTACT := [Vector2(9,7), Vector2(-9,-7), Vector2(-18,0), Vector2(18,0)]
const SEATED := {"stand":"sit", "walk":"sit", "idle":"sit", "sit":"sit", "bench":"bench", "eat":"seated_eat", "rest":"seated_rest", "seated_eat":"seated_eat", "seated_rest":"seated_rest"}
const SLEEP_EYE_ROW := 21
const SEAT_HIP_ROW := 35

var _scene_track: StringName = &""
var _chair_track: StringName = &""
var _baking_ends: Array[float] = []

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

static func clip_seconds(track: StringName) -> float:
	var length := 0.0
	for index in Artwork.get_frame_count(track):
		length += Artwork.get_frame_duration(track, index)
	return length / Artwork.get_animation_speed(track)

static func key_at(track: StringName, elapsed: float) -> int:
	if Artwork.get_animation_loop(track):
		elapsed = fposmod(elapsed, clip_seconds(track))
	var remaining := maxf(0.0, elapsed) * Artwork.get_animation_speed(track)
	var count := Artwork.get_frame_count(track)
	for index in count:
		remaining -= Artwork.get_frame_duration(track, index)
		if remaining < -0.000001:
			return index
	return count - 1

func animation_frames() -> SpriteFrames:
	return Artwork

func kiss_contact(facing: int) -> Vector2:
	return KISS_CONTACT[clampi(facing,0,3)]

func _load_event_tex() -> void:
	_event_tex = EventSheet

func _display(track: StringName, facing: int, elapsed: float) -> void:
	var first := Artwork.get_frame_texture(track, 0) as AtlasTexture
	if texture != first.atlas:
		frame = 0
		hframes = Artwork.get_frame_count(track)
		vframes = 4
		texture = first.atlas
		offset = Vector2(-first.region.size.x / 2.0, -first.region.size.y)
	scale = Vector2.ONE * _base_scale
	self_modulate.a = 1.0
	rotation = 0.0
	flip_h = false
	frame_coords = Vector2i(key_at(track, elapsed), facing)

func _bake(elapsed: float) -> void:
	if _baking_ends.is_empty():
		var end := 0.0
		for job in BAKING:
			end += clip_seconds(track_for(job, 0))
			_baking_ends.append(end)
	var t := fposmod(elapsed, _baking_ends.back())
	var start := 0.0
	for i in BAKING.size():
		if t < _baking_ends[i]:
			_display(track_for(BAKING[i], _facing), _facing, t - start)
			return
		start = _baking_ends[i]

func _settle() -> void:
	super._settle()
	if _act == "sleep":
		var pillow = world.bed_slot(area, tile, SLEEP_EYE_ROW, _base_scale)
		if pillow != null:
			position = pillow
			_sync_thing()

func _idle(delta: float) -> void:
	# The stock hobby renderer would also paint its garden overlay on this same frame.
	var native_garden := _act == "garden" and _row_label(_act_row).begins_with("garden ")
	if activity_pose != null:
		if native_garden:
			activity_pose.set_process(false)
			activity_pose.hide()
		elif not activity_pose.is_processing():
			activity_pose.set_process(true)
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW, JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ", 0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle", "eat"]:
		action = _act
	if action == "mix" and area in ["mess","common"] and _act in ["idle","work"]:
		_idle_time += delta
		_bake(_idle_time)
		return
	var track := track_for(action, _facing)
	if action != "" and Artwork.has_animation(track):
		_idle_time += delta
		_display(track, _facing, _idle_time)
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
	for key in Artwork.get_frame_count(_chair_track):
		_sit_frames.append(Artwork.get_frame_texture(_chair_track, key))
	var hip_x := 17 if facing == 2 else 18
	var seat_hip: Vector2 = _sit_seat["hip"]
	_sit_sprite.position = ((seat_hip - position) / _base_scale - Vector2(hip_x, SEAT_HIP_ROW)).round()
	_sit_sprite.texture = _sit_frames[0]

func _sit_if_seat(tex: Texture2D, row: int, rows: int, label: String) -> void:
	super._sit_if_seat(tex, row, rows, label)
	if _sit_seat.is_empty():
		return
	var action := label.get_slice(" ", 0)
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
	_scene_track = &""
	super._scene_stand(sit_ok)

func scene_pose(pose: String) -> bool:
	if pose.is_empty():
		return super.scene_pose(pose)
	var parts := pose.split(" ", false)
	if parts.size() < 1 or parts.size() > 2:
		return false
	var action := str(parts[0])
	var facing := _dir if parts.size() == 1 else COMPASS.find(parts[1])
	if facing < 0 or not Artwork.has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat := _seat_here()
	if action == "kiss":
		seat = {}
	elif not seat.is_empty():
		facing = int(seat["dir"])
	_dir = facing
	_scene_track = track_for(action, facing)
	var first := Artwork.get_frame_texture(_scene_track, 0) as AtlasTexture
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
		_sit_sprite.texture = _sit_frames[key_at(_scene_track, _scene_time)]

func scene_face(facing: int) -> void:
	if _scene_track == &"" or not _sit_seat.is_empty():
		super.scene_face(facing)
	elif facing != _dir:
		var elapsed := _scene_time
		scene_pose(str(_scene_track).left(-2) + " " + str(COMPASS[facing]))
		scene_tick(elapsed)

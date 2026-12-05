extends "res://scripts/resident.gd"

const Artwork: SpriteFrames = preload("res://art/kit/kit_animations.tres")
const EventSheet: Texture2D = preload("res://art/npc_kit_event.png")
const StockWalkSheet: Texture2D = preload("res://art/npc_kit.png")
const WalkSheet: Texture2D = preload("res://art/kit/walk_motion.png")
const RunSheet: Texture2D = preload("res://art/kit/run_motion.png")
const CapSheet: Texture2D = preload("res://art/kit/cap_motion.png")
const COMPASS := ["d", "u", "l", "r"]
const SEATED := {"stand": "sit", "walk": "sit", "cap_walk": "sit", "run": "sit", "idle": "sit", "sit": "sit", "bench": "bench", "eat": "seated_eat", "seated_eat": "seated_eat", "drink": "seated_drink", "seated_drink": "seated_drink", "rest": "seated_rest", "seated_rest": "seated_rest", "study": "seated_study", "seated_study": "seated_study", "toy": "seated_toy", "seated_toy": "seated_toy", "read": "seated_read", "seated_read": "seated_read", "hologame": "seated_hologame", "seated_hologame": "seated_hologame", "model_ship": "seated_model_ship", "seated_model_ship": "seated_model_ship"}
const SLEEP_EYE_ROW := 25
const SEAT_HIP_ROW := 36
const WALK_STRIDE := WalkCycle.STRIDE
const RACE_STRIDE := 20.0

var _racing := false
var _cap_on := false
var _stride_distance := 0.0
var _everyday_walk: Texture2D = WalkSheet
var _scene_track: StringName = &""
var _chair_track: StringName = &""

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

func _load_event_tex() -> void:
	_event_tex = EventSheet

func setup(main, person_name: String, tex: Texture2D, entries: Array, entry_thing: Dictionary, activity_tex: Texture2D = null) -> void:
	_everyday_walk = WalkSheet if tex == StockWalkSheet else tex
	super.setup(main, person_name, _everyday_walk, entries, entry_thing, activity_tex)

func _use_walk(sheet: Texture2D) -> void:
	_walk_tex = sheet
	_walk_rows = WalkCycle.rows(sheet)

func _uses_ordered_stride() -> bool:
	return _walk_rows == 9 or _walk_tex == WalkSheet or _walk_tex == CapSheet

func _advance_stride(distance: float, stride: float) -> void:
	_stride_distance = fposmod(_stride_distance + distance, stride)
	var key := floori(_stride_distance * (_walk_rows - 1) / stride)
	frame_coords = Vector2i(_dir, 1 + key)

func _unsettle() -> void:
	_stride_distance = 0.0
	super._unsettle()

func _move(delta: float) -> void:
	var following_path := not _settled and not _path.is_empty()
	var before := position
	var old_area := area
	var old_distance := _walk_distance
	super._move(delta)
	if following_path and _uses_ordered_stride() and texture == _walk_tex:
		# The base mover knows how far it walked to the warp before changing maps.
		var moved := before.distance_to(position) if area == old_area else fposmod(_walk_distance-old_distance,WalkCycle.STRIDE)
		if moved > 0.0:
			_advance_stride(moved, WALK_STRIDE)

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

# Kit uses the original schedule to pick his toy and his Saturday patrol with Garrick.
func _scheduled_action(label: String) -> String:
	if label == "play" and area == "west" and tile == Vector2i(20,41):
		return "check_seal"
	if label == "toy" and area == "aptSec" and tile == Vector2i(10,7):
		return "model_ship"
	return label

func _settle() -> void:
	super._settle()
	# Stock draws a second actor over a hologame station. Kit has his own controller, paws and projection.
	if activity_pose != null:
		activity_pose.set_process(_act != "hologame")
		if _act == "hologame":
			activity_pose.visible = false
	if _act == "sleep":
		var pillow = world.bed_slot(area, tile, SLEEP_EYE_ROW, _base_scale)
		if pillow != null:
			position = pillow
			_sync_thing()

func _idle(delta: float) -> void:
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW, JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ", 0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle", "eat"]:
		action = _act
	action = _scheduled_action(action)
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
	if tex == _act_tex and tex != null and not in_scene:
		action = _scheduled_action(action)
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

func scene_begin() -> void:
	_cap_on = false
	_racing = false
	_use_walk(_everyday_walk)
	super.scene_begin()

func scene_end() -> void:
	_cap_on = false
	_racing = false
	_use_walk(_everyday_walk)
	super.scene_end()

func scene_step(delta: float) -> bool:
	var before := position
	var arrived := super.scene_step(delta)
	var distance := minf(position.distance_to(before), SPEED * delta)
	if distance > 0.0 and _uses_ordered_stride():
		_advance_stride(distance, RACE_STRIDE if _racing else WALK_STRIDE)
	if arrived and _sit_seat.is_empty():
		frame_coords = Vector2i(_dir,0)
	return arrived

func scene_pose(pose: String) -> bool:
	if pose == "race_start":
		_racing = true
		_stride_distance = 0.0
		_use_walk(RunSheet)
		_scene_stand(false)
		return true
	if _racing:
		_racing = false
		_use_walk(_everyday_walk)
	if pose.get_slice(" ",0) in ["cap_wait","officer_salute","stamp","badge","cap_jump"]:
		_cap_on = true
		_use_walk(CapSheet)
	if pose.is_empty():
		if not _cap_on:
			return super.scene_pose(pose)
		pose = "cap_wait"
	var parts := pose.split(" ", false)
	if parts.size() < 1 or parts.size() > 2:
		return false
	var action := str(parts[0])
	var facing := _dir if parts.size() == 1 else COMPASS.find(parts[1])
	if facing < 0 or not Artwork.has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat := _seat_here()
	if not seat.is_empty():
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

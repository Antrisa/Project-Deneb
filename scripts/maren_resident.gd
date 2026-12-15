extends "res://scripts/resident.gd"

const COMPASS := ["d", "u", "l", "r"]
const PEOPLE = preload("res://scripts/npc_data.gd")
const OUTFITS := ["clinic", "weekend", "winter"]
const WARDROBE := [preload("res://art/maren/clinic/maren_animations.tres"), preload("res://art/maren/weekend/maren_animations.tres"), preload("res://art/maren/winter/maren_animations.tres")]
const WALKS := [preload("res://art/maren/clinic/walk_motion.png"), preload("res://art/maren/weekend/walk_motion.png"), preload("res://art/maren/winter/walk_motion.png")]
const LEGACY := [preload("res://art/npc_maren.png"), preload("res://art/npc_maren_weekend.png"), preload("res://art/npc_maren_winter.png")]
const EVENTS := [preload("res://art/npc_maren_event.png"), preload("res://art/npc_maren_weekend_event.png"), preload("res://art/npc_maren_winter_event.png")]
const ACTIVITIES := [preload("res://art/npc_maren_act.png"), preload("res://art/npc_maren_weekend_act.png"), preload("res://art/npc_maren_winter_act.png")]
const SEATED := {"stand": "sit", "walk": "sit", "idle": "sit", "sit": "sit", "bench": "bench", "eat": "seated_eat", "seated_eat": "seated_eat", "drink": "seated_drink", "seated_drink": "seated_drink", "rest": "seated_rest", "seated_rest": "seated_rest", "read": "seated_read", "seated_read": "seated_read", "chart": "seated_chart", "seated_chart": "seated_chart", "hot_tea": "seated_hot_tea", "seated_hot_tea": "seated_hot_tea", "talk": "seated_talk", "seated_talk": "seated_talk", "treat": "seated_treat", "seated_treat": "seated_treat", "scan": "seated_scan", "seated_scan": "seated_scan", "medkit": "seated_medkit", "seated_medkit": "seated_medkit", "pour_tea": "seated_pour_tea", "seated_pour_tea": "seated_pour_tea"}

const SLEEP_EYE_ROW := 24
const SEAT_HIP_ROW := 33
var _outfit := 0
var _calendar_outfit := false
var _scene_track: StringName = &""
var _chair_track: StringName = &""
var artwork: SpriteFrames = WARDROBE[0]

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

func clip_seconds(track: StringName) -> float:
	var length := 0.0
	for index in artwork.get_frame_count(track):
		length += artwork.get_frame_duration(track, index)
	return length / artwork.get_animation_speed(track)

func key_at(track: StringName, elapsed: float) -> int:
	if artwork.get_animation_loop(track):
		elapsed = fposmod(elapsed, clip_seconds(track))
	var remaining := maxf(0.0, elapsed) * artwork.get_animation_speed(track)
	var count := artwork.get_frame_count(track)
	for index in count:
		remaining -= artwork.get_frame_duration(track, index)
		if remaining < -0.000001:
			return index
	return count - 1

func drawing_at(track: StringName, elapsed: float) -> AtlasTexture:
	return artwork.get_frame_texture(track, key_at(track, elapsed)) as AtlasTexture

static func source_column(drawing: AtlasTexture) -> int:
	return roundi(drawing.region.position.x / drawing.region.size.x)

func _load_event_tex() -> void:
	_event_tex = EVENTS[_outfit]

func setup(main, person_name: String, tex: Texture2D, entries: Array, entry_thing: Dictionary, activity_tex: Texture2D = null) -> void:
	var index := LEGACY.find(tex)
	if index < 0:
		index = WALKS.find(tex)
	_calendar_outfit = index == 0
	_outfit = maxi(index,0)
	artwork = WARDROBE[_outfit]
	super.setup(main, person_name, LEGACY[_outfit] if index >= 0 else tex, entries, entry_thing, activity_tex)
	_load_event_tex()

func outfit_portrait() -> Texture2D:
	if _outfit == 1:
		return preload("res://art/portrait_maren_weekend.png")
	if _outfit == 0 and area == "medbay":
		return preload("res://art/portrait_maren.png")
	return null

func _dress_for(destination: String) -> void:
	if not _calendar_outfit or not ("day" in world):
		return
	var next := 0
	if destination != "medbay":
		var winter: bool = world.has_method("portrait_path") and "/winter/" in str(world.portrait_path("maren"))
		var weekday := posmod(int(world.day)-1,7)
		next = 2 if winter else (1 if PEOPLE.DAYS_OFF["Maren"].has(weekday) else 0)
	if next == _outfit:
		return
	var was_walking := texture == _walk_tex
	_outfit = next
	artwork = WARDROBE[next]
	_walk_tex = LEGACY[next]
	if was_walking:
		texture = _walk_tex
	_act_tex = ACTIVITIES[next]
	_walk_rows = WalkCycle.rows(_walk_tex)
	_load_event_tex()

func _settle() -> void:
	_dress_for(area)
	super._settle()
	if _act == "sleep":
		var pillow = world.bed_slot(area,tile,SLEEP_EYE_ROW,_base_scale)
		if pillow != null:
			position = pillow
			_sync_thing()
	# The resident's own hands and objects supply the medical and reading gestures.
	if activity_pose != null:
		activity_pose.set_process(_act != "read")
		if _act == "read":
			activity_pose.visible = false

func scene_place(area_name: String, t: Vector2i, dir: int) -> void:
	_dress_for(area_name)
	super.scene_place(area_name,t,dir)

func _display(track: StringName, facing: int, elapsed: float) -> void:
	var drawing := drawing_at(track, elapsed)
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


func _daily_pose(action: String) -> String:
	if action == "rest" and area == "library":
		return "read"
	if action == "rest" and area == "common" and tile == Vector2i(14,13):
		return "hot_tea"
	if action == "treat" and area == "medbay":
		return ["scan","chart","medkit"][floori(_idle_time/5.0)%3]
	return action

func _idle(delta: float) -> void:
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW,JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ",0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle","eat","read"]:
		action = _act
	action = _daily_pose(action)
	var track := track_for(action,_facing)
	if action != "" and artwork.has_animation(track):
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
	for key in artwork.get_frame_count(_chair_track):
		_sit_frames.append(artwork.get_frame_texture(_chair_track, key))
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
		action = _daily_pose(action)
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

func scene_step(delta: float) -> bool:
	var arrived := super.scene_step(delta)
	if arrived and _sit_seat.is_empty():
		frame_coords = Vector2i(_dir,0)
	return arrived

func scene_pose(pose: String) -> bool:
	if pose.is_empty():
		return super.scene_pose(pose)
	var parts := pose.split(" ", false)
	if parts.size() < 1 or parts.size() > 2:
		return false
	var action := str(parts[0])
	var facing := _dir if parts.size() == 1 else COMPASS.find(parts[1])
	if facing < 0 or not artwork.has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat := _seat_here()
	if not seat.is_empty():
		facing = int(seat["dir"])
	_dir = facing
	_scene_track = track_for(action, facing)
	var first := artwork.get_frame_texture(_scene_track, 0) as AtlasTexture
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

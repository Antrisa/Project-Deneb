extends "res://scripts/resident.gd"

const COMPASS := ["d", "u", "l", "r"]
const Calendar = preload("res://scripts/datapad_bridge.gd")
const ARTWORK: SpriteFrames = preload("res://art/tobbin/tobbin_animations.tres")
const WARDROBE := [preload("res://art/tobbin/tobbin_animations.tres"), preload("res://art/tobbin/summer/tobbin_animations.tres"), preload("res://art/tobbin/winter/tobbin_animations.tres")]
const WALKS := [preload("res://art/npc_tobbin.png"), preload("res://art/npc_tobbin_summer.png"), preload("res://art/npc_tobbin_winter.png")]
const ACTIVITIES := [preload("res://art/npc_tobbin_act.png"), preload("res://art/npc_tobbin_summer_act.png"), preload("res://art/npc_tobbin_winter_act.png")]
const EVENTS := [preload("res://art/npc_tobbin_event.png"), preload("res://art/npc_tobbin_summer_event.png"), preload("res://art/npc_tobbin_winter_event.png")]
const SLEEP_EYE_ROW := 14
const SEAT_HIP_ROW := 34
const SEATED := {
	"stand": "sit",
	"walk": "sit",
	"idle": "sit",
	"sit": "sit",
	"bench": "bench",
	"talk": "seated_talk",
	"seated_talk": "seated_talk",
	"eat": "seated_eat",
	"seated_eat": "seated_eat",
	"drink": "seated_drink",
	"seated_drink": "seated_drink",
	"read": "seated_read",
	"seated_read": "seated_read",
	"rest": "seated_rest",
	"seated_rest": "seated_rest",
	"wave": "seated_wave",
	"seated_wave": "seated_wave",
	"sketch": "seated_sketch",
	"seated_sketch": "seated_sketch",
	"carve_ship": "seated_carve_ship",
	"seated_carve_ship": "seated_carve_ship",
	"build": "seated_build",
	"seated_build": "seated_build",
	"show_plans": "seated_show_plans",
	"seated_show_plans": "seated_show_plans",
	"home_bench": "seated_home_bench",
	"seated_home_bench": "seated_home_bench",
	"garden_sketch": "seated_garden_sketch",
	"seated_garden_sketch": "seated_garden_sketch",
	"inscribe_ship": "seated_inscribe_ship",
	"seated_inscribe_ship": "seated_inscribe_ship",
	"hide_ship": "seated_hide_ship",
	"seated_hide_ship": "seated_hide_ship",
	"hold_ship": "seated_hold_ship",
	"seated_hold_ship": "seated_hold_ship",
	"hold_picnic": "seated_hold_picnic",
	"seated_hold_picnic": "seated_hold_picnic"
}
const CARRY_GAITS := {"hold_ship": "ship_walk", "hold_branch": "branch_walk", "hold_towel": "towel_walk", "carry_cots": "cot_walk", "hold_picnic": "picnic_walk"}
const AUTHORED_ACTIVITIES := ["build","sketch","eat","rest","read","observe","home_bench","garden_sketch","measure_rail"]
var _outfit := 0
var _calendar_outfit := true
var _wardrobe_day := -1
var _carried_action := ""
var _scene_track: StringName = &""
var _chair_track: StringName = &""

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

func animation_frames() -> SpriteFrames:
	return WARDROBE[_outfit]

func setup(main, person_name: String, tex: Texture2D, entries: Array, entry_thing: Dictionary, activity_tex: Texture2D = null) -> void:
	var initial := WALKS.find(tex)
	_calendar_outfit = initial <= 0
	_outfit = maxi(0, initial)
	super.setup(main, person_name, tex, entries, entry_thing, activity_tex)
	_dress_for_day()

func _dress_for_day() -> void:
	if not _calendar_outfit or world == null or not ("day" in world) or _wardrobe_day == int(world.day):
		return
	_wardrobe_day = int(world.day)
	var season: String = str(Calendar.season_date(_wardrobe_day)[0])
	var outfit := 1 if season == "Summer" else 2 if season == "Winter" else 0
	if outfit == _outfit:
		return
	var was_walking := texture == _walk_tex
	_outfit = outfit
	_walk_tex = WALKS[outfit]
	_act_tex = ACTIVITIES[outfit]
	_event_tex = EVENTS[outfit]
	if was_walking:
		texture = _walk_tex
	if _chair_track != &"" and not _sit_seat.is_empty():
		_seat_art(str(_chair_track).left(-2))
	elif _scene_track != &"":
		var drawing := drawing_at(_scene_track, _scene_time)
		_scene_pose_tex = drawing.atlas
		_show_drawing(drawing, _dir)

func _load_event_tex() -> void:
	_event_tex = EVENTS[_outfit]

func snap(minutes: float) -> void:
	_dress_for_day()
	super.snap(minutes)

func tick(delta: float, minutes: float) -> void:
	_dress_for_day()
	super.tick(delta, minutes)

func scene_place(place: String, spot: Vector2i, facing: int) -> void:
	_dress_for_day()
	super.scene_place(place, spot, facing)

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
	_dress_for_day()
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
	if action == "build" and area == "aptMoog":
		return "home_bench"
	if action == "sketch" and area in ["main","east"]:
		return "garden_sketch"
	return action

func _idle(delta: float) -> void:
	if is_instance_valid(_conversation_sprite):
		return
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW,JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ",0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle","eat","read","observe","build","sketch","rest"]:
		action = _act
	var scheduled := scheduled_pose(action)
	if scheduled == "build" and area == "main" and fposmod(_idle_time, 11.0) >= 7.0:
		scheduled = "measure_rail"
	var track := track_for(scheduled,_facing)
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
	_clear_conversation_pose()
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
	_dress_for_day()
	if pose.is_empty():
		return super.scene_pose(pose)
	var parts := pose.split(" ", false)
	if parts.size() < 1 or parts.size() > 2:
		return false
	var action := str(parts[0])
	var facing := _dir if parts.size() == 1 else COMPASS.find(parts[1])
	if facing < 0 or not animation_frames().has_animation(track_for(action, facing)):
		return super.scene_pose(pose)
	_scene_stand(false)
	var seat: Dictionary = _seat_here() if SEATED.has(action) else {}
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

var _conversation_sprite: Sprite2D
var _conversation_base: Sprite2D
var _conversation_alpha := 1.0
var _conversation_track: StringName = &""
var _conversation_time := 0.0
var _conversation_had_extra := false

func _ready() -> void:
	set_process(false)

func present_dialogue_gesture(action: String) -> void:
	if in_scene or not visible or _act == "sleep" or action != "show_plans":
		return
	_clear_conversation_pose()
	var seated := not _sit_seat.is_empty()
	var facing := int(_sit_seat["dir"]) if seated else _dir
	var track := track_for(str(SEATED[action]) if seated else action, facing)
	_conversation_track = track
	_conversation_base = _sit_sprite if seated else self
	_conversation_alpha = _conversation_base.self_modulate.a
	_conversation_had_extra = activity_pose != null and activity_pose.visible
	if _conversation_had_extra:
		activity_pose.hide()
	_conversation_base.self_modulate.a = 0.0
	_conversation_sprite = Sprite2D.new()
	_conversation_sprite.centered = false
	_conversation_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_conversation_sprite.position = Vector2.ZERO if seated else Vector2(-18,-48)
	_conversation_base.add_child(_conversation_sprite)
	_conversation_sprite.texture = drawing_at(track, 0.0)
	_conversation_time = 0.0
	if station_motion != null:
		station_motion.present()
	set_process(true)

func _process(delta: float) -> void:
	if not is_instance_valid(_conversation_sprite):
		set_process(false)
		return
	if in_scene or not visible or area != world.current_area or world.dialogue == null or not world.dialogue.active or world.speaking_face != who:
		_clear_conversation_pose()
		return
	_conversation_time += delta
	_conversation_sprite.texture = drawing_at(_conversation_track, _conversation_time)

func _clear_conversation_pose() -> void:
	if not is_instance_valid(_conversation_sprite):
		return
	_conversation_sprite.hide()
	_conversation_sprite.queue_free()
	_conversation_sprite = null
	if is_instance_valid(_conversation_base):
		_conversation_base.self_modulate.a = _conversation_alpha
	if _conversation_had_extra and activity_pose != null:
		activity_pose.show()
	_conversation_base = null
	_conversation_track = &""
	set_process(false)

func _move(delta: float) -> void:
	if is_instance_valid(_conversation_sprite):
		_clear_conversation_pose()
	super._move(delta)

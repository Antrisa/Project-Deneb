extends "res://scripts/resident.gd"

const COMPASS := ["d", "u", "l", "r"]
const Calendar = preload("res://scripts/datapad_bridge.gd")
const ARTWORK: SpriteFrames = preload("res://art/wren/wren_animations.tres")
const WARDROBE := [preload("res://art/wren/wren_animations.tres"), preload("res://art/wren/summer/wren_animations.tres"), preload("res://art/wren/winter/wren_animations.tres")]
const WALKS := [preload("res://art/npc_wren.png"), preload("res://art/npc_wren_summer.png"), preload("res://art/npc_wren_winter.png")]
const ACTIVITIES := [preload("res://art/npc_wren_act.png"), preload("res://art/npc_wren_summer_act.png"), preload("res://art/npc_wren_winter_act.png")]
const EVENTS := [preload("res://art/npc_wren_event.png"), preload("res://art/npc_wren_summer_event.png"), preload("res://art/npc_wren_winter_event.png")]
const KISS_CONTACT := [Vector2(9, 7), Vector2(-9, -7), Vector2(-20, 0), Vector2(20, 0)]
const SLEEP_EYE_ROW := 14
const SEAT_HIP_ROW := 35
const SEATED := {
	"stand": "sit",
	"walk": "sit",
	"idle": "sit",
	"sit": "sit",
	"bench": "bench",
	"talk": "seated_talk",
	"seated_talk": "seated_talk",
	"wave": "seated_wave",
	"seated_wave": "seated_wave",
	"read": "seated_read",
	"seated_read": "seated_read",
	"rest": "seated_rest",
	"seated_rest": "seated_rest",
	"eat": "seated_eat",
	"seated_eat": "seated_eat",
	"drink": "seated_drink",
	"seated_drink": "seated_drink",
	"bashful": "seated_bashful",
	"seated_bashful": "seated_bashful",
	"sketch": "seated_sketch",
	"seated_sketch": "seated_sketch",
	"draw_shore": "seated_draw_shore",
	"seated_draw_shore": "seated_draw_shore",
	"trace_blank": "seated_trace_blank",
	"seated_trace_blank": "seated_trace_blank",
	"show_shore": "seated_show_shore",
	"seated_show_shore": "seated_show_shore",
	"show_old_trail": "seated_show_old_trail",
	"seated_show_old_trail": "seated_show_old_trail",
	"lap_map": "seated_lap_map",
	"seated_lap_map": "seated_lap_map",
	"share_sunset": "seated_share_sunset",
	"seated_share_sunset": "seated_share_sunset",
	"quiet_date": "seated_quiet_date",
	"seated_quiet_date": "seated_quiet_date",
	"station_survey": "seated_station_survey",
	"seated_station_survey": "seated_station_survey",
	"corridor_survey": "seated_corridor_survey",
	"seated_corridor_survey": "seated_corridor_survey",
	"window_survey": "seated_window_survey",
	"seated_window_survey": "seated_window_survey",
	"fish": "seated_fish",
	"seated_fish": "seated_fish",
	"offer_framed_map": "seated_offer_framed_map",
	"seated_offer_framed_map": "seated_offer_framed_map"
}
const CARRY_GAITS := {"hold_map": "map_walk", "hold_pack": "trail_walk", "hold_frame": "frame_walk"}
const AUTHORED_ACTIVITIES := ["sketch","eat","sleep","read","rest","observe","idle","fish","village_survey","draw_falls","flower_survey","trail_notes","station_survey","corridor_survey","window_survey","check_case","watch_water"]
var _outfit := 0
var _calendar_outfit := true
var _wardrobe_day := -1
var _at_derby := false
var _derby_playing := false
var _derby_time := 0.0
var _carried_action := ""
var _scene_track: StringName = &""
var _chair_track: StringName = &""

static func track_for(action: String, facing: int) -> StringName:
	return StringName(action + "_" + str(COMPASS[clampi(facing, 0, 3)]))

func animation_frames() -> SpriteFrames:
	return WARDROBE[_outfit]

func kiss_contact(facing: int) -> Vector2:
	return KISS_CONTACT[clampi(facing, 0, 3)]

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

func _ready() -> void:
	set_process(false)

func scene_place(place: String, spot: Vector2i, facing: int) -> void:
	_dress_for_day()
	super.scene_place(place, spot, facing)
	_at_derby = place == "tidelight" and spot == Vector2i(51,52) and "fest_state" in world and world.fest_state == "on"
	_derby_playing = false
	_derby_time = 0.0
	set_process(_at_derby)

func scene_end() -> void:
	_at_derby = false
	_derby_playing = false
	set_process(false)
	super.scene_end()

func _process(delta: float) -> void:
	if not _at_derby or not in_scene or world.fest_state != "on":
		set_process(false)
		return
	if not visible or (world.cutscene != null and world.cutscene.running):
		return
	if not world.derby_on or world.derby_done:
		if _derby_playing:
			_scene_stand(false)
			_derby_playing = false
		return
	_derby_playing = true
	_derby_time += delta
	_display(track_for("derby_fish", _dir), _dir, _derby_time)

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
	if action == "sketch":
		match area:
			"tidelight":
				return "village_survey" if tile == Vector2i(42,64) else "draw_falls"
			"upperlake": return "flower_survey"
			"timber": return "trail_notes"
			"main":
				return "corridor_survey" if tile == Vector2i(140,60) else "station_survey"
			"lounge": return "window_survey"
	if action == "idle":
		if area == "el_wren" or area == "aptPlayer":
			return "check_case"
		if area == "tidelight" and tile == Vector2i(58,74):
			return "watch_water"
	return action

func _idle(delta: float) -> void:
	if not _sit_seat.is_empty() or _act_row in [DANCE_ROW,JUMP_ROW]:
		super._idle(delta)
		return
	var action := _row_label(_act_row).get_slice(" ",0)
	if _act == "sleep":
		action = "sleep"
	elif _act_row == -1 and _act in ["idle","eat","read","observe","sketch","fish","rest"]:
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

extends "res://scripts/freya_resident.gd"

const STATION_FRAMES: SpriteFrames = preload("res://art/ana/ana_animations.tres")
const FLIGHT_FRAMES: SpriteFrames = preload("res://art/ana_chernog/ana_animations.tres")
const STATION_WALK: Texture2D = preload("res://art/npc_ana.png")
const FLIGHT_WALK: Texture2D = preload("res://art/npc_ana_chernog.png")
const STATION_ACT: Texture2D = preload("res://art/npc_ana_act.png")
const FLIGHT_ACT: Texture2D = preload("res://art/npc_ana_chernog_act.png")
const STATION_EVENT: Texture2D = preload("res://art/npc_ana_event.png")
const FLIGHT_EVENT: Texture2D = preload("res://art/npc_ana_chernog_event.png")
const KISS_CONTACT := [Vector2(9, 7), Vector2(-9, -7), Vector2(-18, 0), Vector2(18, 0)]

var _flight_gear := false

func setup(main, person_name: String, tex: Texture2D, entries: Array, entry_thing: Dictionary, activity_tex: Texture2D = null) -> void:
	_flight_gear = tex == FLIGHT_WALK
	super.setup(main, person_name, tex, entries, entry_thing, activity_tex)

func animation_frames() -> SpriteFrames:
	return FLIGHT_FRAMES if _flight_gear else STATION_FRAMES

func outfit_portrait() -> Texture2D:
	return preload("res://art/portrait_ana_chernog.png") if _flight_gear else null

func sleeping_eye_row() -> int:
	return 21 if _facing < 2 else 20

func kiss_contact(facing: int) -> Vector2:
	return KISS_CONTACT[clampi(facing, 0, 3)]

func set_flight_gear(equipped: bool) -> void:
	if _flight_gear == equipped:
		return
	var old_walk := _walk_tex
	var old_act := _act_tex
	var old_event := _event_tex
	var old_image := texture
	var old_cell := frame_coords
	_flight_gear = equipped
	_walk_tex = FLIGHT_WALK if equipped else STATION_WALK
	_act_tex = FLIGHT_ACT if equipped else STATION_ACT
	_event_tex = FLIGHT_EVENT if equipped else STATION_EVENT
	_walk_rows = WalkCycle.rows(_walk_tex)
	_act_rows = roundi(_act_tex.get_height() / 48.0)
	_images.clear()
	_hip_row = -1
	if _freya_action != "":
		var time := _scene_time
		scene_pose(_freya_action + " " + str(COMPASS[_dir]))
		scene_tick(time)
		return
	if not _sit_seat.is_empty():
		_sit_if_seat(_act_tex if _act_row >= 0 else null, _act_row, _act_rows, _row_label(_act_row))
	if old_image == old_walk:
		texture = _walk_tex
	elif old_image == old_act:
		texture = _act_tex
	elif old_event != null and old_image == old_event:
		texture = _event_tex
	elif old_image != null:
		var clip := old_image.resource_path.get_file().get_basename()
		var track := track_for(clip, _dir)
		if animation_frames().has_animation(track):
			var atlas := animation_frames().get_frame_texture(track, 0) as AtlasTexture
			texture = atlas.atlas
	frame_coords = old_cell

func _idle(delta: float) -> void:
	if _act == "eat" and _act_row == -1 and _sit_seat.is_empty():
		_idle_time += delta
		_schedule_motion("eat", _facing)
	else:
		super._idle(delta)

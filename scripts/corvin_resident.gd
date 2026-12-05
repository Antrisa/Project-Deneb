extends "res://scripts/freya_resident.gd"

const Artwork: SpriteFrames = preload("res://art/corvin/corvin_animations.tres")

func animation_frames() -> SpriteFrames:
	return Artwork

func sleeping_eye_row() -> int:
	return 18

func _clip_length(action: String) -> float:
	var track := track_for(action, 0)
	var duration := 0.0
	for key in Artwork.get_frame_count(track):
		duration += Artwork.get_frame_duration(track, key)
	return duration / Artwork.get_animation_speed(track)

var _arrange_seconds := 0.0
var _stall_seconds := 0.0

func _idle(delta: float) -> void:
	if _sit_seat.is_empty():
		if _act == "work" and _row_label(_act_row).begins_with("arrange "):
			_idle_time += delta
			if area == "el_corvin":
				_schedule_motion("count_stock", _facing)
				return
			if area in ["tidelight", "main"]:
				if _stall_seconds == 0.0:
					_arrange_seconds = _clip_length("arrange")
					_stall_seconds = _arrange_seconds + _clip_length("inspect_lamp")
				var elapsed := fposmod(_idle_time, _stall_seconds)
				if elapsed < _arrange_seconds:
					_schedule_motion("arrange", _facing, elapsed)
				else:
					_schedule_motion("inspect_lamp", _facing, elapsed - _arrange_seconds)
				return
			_schedule_motion("arrange", _facing)
			return
		if _act == "eat" and _act_row == -1:
			_idle_time += delta
			_schedule_motion("eat", _facing)
			return
	super._idle(delta)

extends "res://scripts/freya_resident.gd"

const Artwork: SpriteFrames = preload("res://art/artie/artie_animations.tres")
const KISS_CONTACT := [Vector2(9, 7), Vector2(-9, -7), Vector2(-17, 0), Vector2(17, 0)]

func animation_frames() -> SpriteFrames:
	return Artwork

func sleeping_eye_row() -> int:
	return 19

func kiss_contact(facing: int) -> Vector2:
	return KISS_CONTACT[clampi(facing, 0, 3)]

func _idle(delta: float) -> void:
	if _act == "eat" and _act_row == -1 and _sit_seat.is_empty():
		_idle_time += delta
		_schedule_motion("eat", _facing)
		return
	super._idle(delta)

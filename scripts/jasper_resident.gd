extends "res://scripts/freya_resident.gd"

const Artwork: SpriteFrames = preload("res://art/jasper/jasper_animations.tres")
const KITCHEN := [
	["chop", 3], ["cook", 4], ["toss", 2], ["taste", 1], ["plate", 2], ["serve", 1], ["wash", 2],
	["knead", 4], ["plate", 2], ["serve", 1], ["wash", 2],
]
const KISS_SPACING := [Vector2(9, 7), Vector2(-9, -7), Vector2(-20, 0), Vector2(20, 0)]

func animation_frames() -> SpriteFrames:
	return Artwork

func sleeping_eye_row() -> int:
	return 19

func kiss_contact(facing: int) -> Vector2:
	return KISS_SPACING[facing]

func _idle(delta: float) -> void:
	if _act == "work" and _sit_seat.is_empty() and _row_label(_act_row).begins_with("cook "):
		_idle_time += delta
		var beat := kitchen_at(_idle_time)
		_schedule_motion(beat[0], _facing, beat[1])
		return
	if _act == "eat" and _act_row == -1 and _sit_seat.is_empty():
		_idle_time += delta
		_schedule_motion("eat", _facing)
		return
	super._idle(delta)

var _kitchen_ends := PackedFloat32Array()

func kitchen_at(seconds: float) -> Array:
	if _kitchen_ends.is_empty():
		var total := 0.0
		for entry in KITCHEN:
			var track := track_for(entry[0], 0)
			var length := 0.0
			for key in Artwork.get_frame_count(track):
				length += Artwork.get_frame_duration(track, key)
			total += length * int(entry[1]) / Artwork.get_animation_speed(track)
			_kitchen_ends.append(total)
	var time := fposmod(seconds, _kitchen_ends[-1])
	var start := 0.0
	for index in KITCHEN.size():
		if time < _kitchen_ends[index]:
			return [KITCHEN[index][0], time - start]
		start = _kitchen_ends[index]
	return [KITCHEN[0][0], 0.0]

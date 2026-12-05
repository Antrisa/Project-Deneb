extends "res://scripts/freya_resident.gd"

const Artwork: SpriteFrames = preload("res://art/bram/bram_animations.tres")
const SHOP_CYCLES := {
	"restock": ["restock", "restock", "counter", "weigh", "counter"],
	"counter": ["counter", "weigh", "counter"],
}
var _shop_times := {}

func animation_frames() -> SpriteFrames:
	return Artwork

func sleeping_eye_row() -> int:
	return 20

func shop_beat(job: String, elapsed: float) -> Array:
	if not _shop_times.has(job):
		var entries := []
		var end := 0.0
		for action in SHOP_CYCLES[job]:
			var track := track_for(action, 0)
			for k in Artwork.get_frame_count(track):
				end += Artwork.get_frame_duration(track, k) / Artwork.get_animation_speed(track)
			entries.append([action, end])
		_shop_times[job] = entries
	var entries: Array = _shop_times[job]
	var time := fposmod(elapsed, float(entries[-1][1]))
	var start := 0.0
	for entry in entries:
		if time < float(entry[1]):
			return [entry[0], time - start]
		start = float(entry[1])
	return [entries[0][0], 0.0]

func _idle(delta: float) -> void:
	var action := _row_label(_act_row).get_slice(" ", 0)
	if action == "" and _act == "eat" and _act_row == -1:
		action = "eat"
	var authored := _sit_seat.is_empty() and action != "" and Artwork.has_animation(track_for(action, _facing))
	# The generic resident overlay draws the entire restocking sprite. Only one
	# renderer should own Bram while he uses an authored row.
	if activity_pose != null:
		activity_pose.set_process(not authored)
		if authored:
			activity_pose.hide()
	if authored:
		self_modulate.a = 1.0
		if action == "counter" or (action == "restock" and _act == "restock"):
			_idle_time += delta
			var beat := shop_beat(action, _idle_time)
			_schedule_motion(beat[0], _facing, beat[1])
			return
		if action == "eat" and _act_row == -1:
			_idle_time += delta
			_schedule_motion("eat", _facing)
			return
	super._idle(delta)

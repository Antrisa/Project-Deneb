extends Node2D
## The three lights in the family's six-heart scene. Positions are the bottom middle of each lantern.
signal reached_glass

const SHEET := preload("res://art/fx/paper_lantern.png")
const GLASS_FOLD := preload("res://art/fx/paper_lantern_reflection.png")
const ART := 2.0 / 3.0
const RISE_SECONDS := 2.6
# Maren, Pip, Owen. Pip lets his go first.
const START_AFTER := [0.22, 0.0, 0.42]
const AT_GLASS := [Vector2(-29, 3), Vector2(0, -6), Vector2(31, 1)]
# Bottom-center anchors on the existing four-frame lantern gestures. The paper
# sleeve covers the small light already painted into each character's hands.
const PIP_GRIPS := [
	[Vector2(17,43), Vector2(17,43), Vector2(17,42), Vector2(17,43)],
	[Vector2(26,41), Vector2(26,41), Vector2(26,40), Vector2(26,41)],
	[Vector2(14,42), Vector2(13,42), Vector2(13,41), Vector2(13,42)],
	[Vector2(21,42), Vector2(22,42), Vector2(22,41), Vector2(22,42)]]
const OWEN_GRIPS := [
	[Vector2(17,42), Vector2(17,41), Vector2(17,40), Vector2(17,41)],
	[Vector2(24,42), Vector2(23,41), Vector2(23,40), Vector2(23,41)],
	[Vector2(13,42), Vector2(12,41), Vector2(12,40), Vector2(12,41)],
	[Vector2(22,42), Vector2(23,41), Vector2(23,40), Vector2(23,41)]]
const MAREN_BACK_TALK_GRIP := [Vector2(10,31), Vector2(8,28), Vector2(10,26), Vector2(11,30)]

var lights: Array[Sprite2D] = []
var bearers: Array = []
var released := false
var settled := false
var _reflections: Array[Sprite2D] = []
var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _time := 0.0
var _air_time := 0.0


func hold(people: Array) -> void:
	bearers = people
	process_priority = 55 # Read the finished pose, including its breathing offset.
	for person in bearers:
		if "station_motion" in person and person.station_motion != null:
			person.station_motion.holding_lantern = true
			person.station_motion.present()
	z_index = 40
	var lit_paper := CanvasItemMaterial.new()
	lit_paper.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for i in bearers.size():
		var light := Sprite2D.new()
		light.texture = SHEET
		light.hframes = 4
		light.centered = false
		light.offset = Vector2(-4, -12)
		light.scale = Vector2.ONE * ART
		light.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		light.material = lit_paper
		add_child(light)
		lights.append(light)
		light.position = _hand(i)
		light.frame = i


func _hand(i: int) -> Vector2:
	var person = bearers[i]
	if "station_motion" in person and person.station_motion != null and person.station_motion.action.begins_with("lantern"):
		return _snap(to_local(person.station_motion.lantern_hand()))
	var body: Rect2 = person.get_rect()
	var path: String = person.texture.resource_path
	var frame: Vector2i = person.frame_coords
	if (i == 1 or i == 2) and path.ends_with("/lantern.png") and person.vframes == 4:
		var grips: Array = PIP_GRIPS if i == 1 else OWEN_GRIPS
		return _snap(to_local(person.to_global(body.position + grips[frame.y][frame.x])))
	if i == 0 and path.begins_with("res://art/maren/") and path.ends_with("/talk.png") and frame.y == 1:
		return _snap(to_local(person.to_global(body.position + MAREN_BACK_TALK_GRIP[frame.x])))
	var foot := Vector2(body.get_center().x, body.end.y)
	# Talk and sad use the front-facing event sheet even when the last walking direction was sideways.
	var facing: int = 0 if person._scene_pose_tex != null else person._dir
	var side := -1 if i == 0 else 1
	var reach := 7 if i == 1 else 11
	if facing == 2 or facing == 3:
		side = -1 if facing == 2 else 1
		reach = 6 if i == 1 else 7
	var grip := Vector2(side * reach, -13 if i == 1 else -17)
	return _snap(to_local(person.to_global(foot + grip)))


func release(glass: Vector2) -> void:
	if not released:
		for i in lights.size():
			lights[i].position = _hand(i)
			_from.append(lights[i].position)
			_to.append(_snap(to_local(glass) + AT_GLASS[i] * ART))
			# The glass catches the folded crown only as the paper reaches it.
			var reflection := Sprite2D.new()
			reflection.texture = GLASS_FOLD
			reflection.centered = false
			reflection.position = _to[i]
			reflection.offset = Vector2(0, -22)
			reflection.scale = Vector2.ONE * ART
			reflection.material = lights[i].material
			reflection.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			reflection.modulate.a = 0.0
			reflection.z_index = -1
			add_child(reflection)
			_reflections.append(reflection)
		released = true
		_free_hands()
	if not settled:
		await reached_glass


func follow_hands() -> void:
	if not released:
		for i in lights.size():
			lights[i].position = _hand(i)


func _free_hands() -> void:
	for person in bearers:
		if is_instance_valid(person) and "station_motion" in person and is_instance_valid(person.station_motion):
			person.station_motion.holding_lantern = false


func _exit_tree() -> void:
	_free_hands()


func _process(delta: float) -> void:
	_time += delta
	if released:
		_air_time += delta
	for i in lights.size():
		var light := lights[i]
		light.frame = (int(_time * 3.0) + i) % 4
		if not released:
			light.position = _hand(i)
			continue
		var age := maxf(0.0, _air_time - float(START_AFTER[i]))
		var u := minf(age / RISE_SECONDS, 1.0)
		_reflections[i].modulate.a = 0.48 * smoothstep(0.72, 0.98, u)
		var p := _from[i].lerp(_to[i], smoothstep(0.0, 1.0, u))
		# Each light catches a little air on its way up. At the glass it only stirs by an art pixel.
		p.x += sin(u * TAU + i) * sin(u * PI) * 3.0 * ART
		var rest := maxf(age - RISE_SECONDS, 0.0)
		p += Vector2(sin(rest * (0.8 + i * 0.2)), sin(rest * (1.1 + i * 0.15))) * ART
		light.position = _snap(p)
	if released and not settled and _air_time >= RISE_SECONDS + float(START_AFTER[2]):
		settled = true
		reached_glass.emit()


func _snap(p: Vector2) -> Vector2:
	return (p / ART).round() * ART

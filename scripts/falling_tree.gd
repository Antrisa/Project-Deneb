extends Node2D
## A felled tree, drawn from its own standing frame. The parent keeps drawing the stump.
## Local coordinates are native art pixels. The origin is the cut in the trunk.
const LAND := 0.72
const BREAKUP := 0.96
const END := 1.23

var direction: Vector2
var elapsed := 0.0
var trunk: Sprite2D
var crown: Polygon2D
var cut_face: Polygon2D
var ground_shadow: Polygon2D
var foot_y: float
var leaves: Array[Polygon2D] = []
var cut_y: float
var fork_y: float
var crown_y: float
var half_width: float


static func away_from(root: Vector2, hitter_feet: Vector2, facing: Vector2) -> Vector2:
	var away := root - hitter_feet
	if away.is_zero_approx():
		away = facing
	return Vector2.DOWN if away.is_zero_approx() else away.normalized()


func start(tree: Sprite2D, away: Vector2, kind: String) -> void:
	direction = away.normalized()
	var size := Vector2(tree.texture.get_width() / float(tree.hframes), tree.texture.get_height())
	half_width = size.x * 0.5
	# The three woodland sheets register the saw cut, first bare trunk row and crown at these heights.
	cut_y = roundf(size.y * 0.8733)
	fork_y = roundf(size.y * 0.68)
	crown_y = roundf(size.y * 0.36)
	position = tree.offset + Vector2(half_width, cut_y)
	foot_y = -position.y
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree.add_child(self)
	ground_shadow = Polygon2D.new()
	ground_shadow.polygon = PackedVector2Array([
		Vector2(-1.0, 0.0), Vector2(-0.80, -0.60), Vector2(-0.34, -0.96),
		Vector2(0.28, -1.0), Vector2(0.78, -0.65), Vector2(1.0, -0.1),
		Vector2(0.91, 0.48), Vector2(0.49, 0.9), Vector2(-0.17, 1.0), Vector2(-0.76, 0.68)])
	add_child(ground_shadow)
	trunk = _piece(tree.texture, Rect2(0, fork_y, size.x, cut_y - fork_y + 1.0))
	# The fallen trunk's cut face samples the rings on this tree's own stump.
	cut_face = Polygon2D.new()
	var ring := PackedVector2Array([Vector2(-10, 0), Vector2(-7, -2), Vector2(-2, -4),
		Vector2(4, -4), Vector2(9, -2), Vector2(10, 0), Vector2(5, 2), Vector2(-1, 3), Vector2(-6, 2)])
	cut_face.polygon = ring
	var stump_ring := Vector2(size.x + half_width, cut_y - 1.0)
	var ring_uv := PackedVector2Array()
	for point in ring:
		ring_uv.append(stump_ring + point)
	cut_face.uv = ring_uv
	cut_face.texture = tree.texture
	add_child(cut_face)
	crown = Polygon2D.new()
	crown.texture = tree.texture
	add_child(crown)
	var colors: Array = {
		"duskwood": ["37635d", "528d83", "a1c293"],
		"nightwood": ["34386a", "405493", "718ec8"],
		"gloak": ["4e366f", "7f53a3", "b68acb"],
	}.get(kind, ["37635d", "528d83", "a1c293"])
	for i in 8:
		var leaf := Polygon2D.new()
		leaf.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(0, -2), Vector2(3, -2), Vector2(2, 0), Vector2(0, 1)])
		leaf.color = Color(colors[i % colors.size()])
		leaves.append(leaf)
		add_child(leaf)
	_pose()


func _piece(sheet: Texture2D, region: Rect2) -> Sprite2D:
	var part := Sprite2D.new()
	part.texture = sheet
	part.centered = false
	part.region_enabled = true
	part.region_rect = region
	add_child(part)
	return part


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= END:
		queue_free()
		return
	_pose()


func _pose() -> void:
	var t := clampf(elapsed / LAND, 0.0, 1.0)
	var angle := PI * 0.5 * t * (0.14 + 0.86 * t)
	if elapsed > LAND:
		var settle := clampf((elapsed - LAND) / 0.16, 0.0, 1.0)
		angle -= 0.05 * sin(PI * settle)
	var tilt := sin(angle)
	var flat := tilt * tilt
	var depth := lerpf(1.0, 0.65, absf(direction.y))
	var axis := Vector2.UP * cos(angle) + direction * (tilt * depth)
	# On impact the cut end drops from axe height and slides clear of the planted stump.
	var slip := smoothstep(0.82, 1.0, t) * (12.0 + 16.0 * maxf(0.0, -direction.y))
	var butt := Vector2.DOWN * foot_y * flat + direction * slip
	var center := butt + axis * (cut_y - crown_y)
	var shade_center := Vector2(3.0, foot_y + 2.0) + direction * (slip + tilt * depth * (cut_y - crown_y))
	ground_shadow.position = shade_center.round()
	ground_shadow.scale = Vector2(half_width * lerpf(0.48, 0.86, flat), 8.0 + 15.0 * flat)
	var shade := (0.10 + 0.25 * flat) * (1.0 - smoothstep(BREAKUP, BREAKUP + 0.13, elapsed))
	ground_shadow.color = Color(0.13, 0.15, 0.16, shade)

	# Keep the canopy thick when the tree tips toward or away from the camera.
	var turn := direction.x * angle * 0.9
	var squash := lerpf(1.0, 0.53, flat)
	var right := Vector2(cos(turn), sin(turn) * squash)
	var down := Vector2(-sin(turn), cos(turn) * squash)
	crown.transform = Transform2D(right, down, center - right * half_width - down * crown_y)
	# A forward-rolling canopy hides the exposed fork under its scalloped leading edge.
	var fringe := PackedVector2Array([Vector2.ZERO, Vector2(half_width * 2.0, 0)])
	const EDGE := [0.74, 0.78, 0.82, 0.87, 0.85, 0.90, 0.86, 0.90, 0.85, 0.87, 0.82, 0.78, 0.74]
	for i in range(EDGE.size() - 1, -1, -1):
		var x := half_width * 2.0 * i / (EDGE.size() - 1.0)
		var y := fork_y * lerpf(1.0, EDGE[i], flat * maxf(0.0, direction.y))
		fringe.append(Vector2(x, roundf(y)))
	crown.polygon = fringe
	crown.uv = fringe
	# The trunk meets the original fork at rest and runs underneath the crown as it lands.
	var joint := center + down * ((fork_y - crown_y) * (1.0 - tilt))
	var length := cut_y - fork_y
	var wood_axis := (joint - butt).normalized()
	var across_trunk := Vector2(-wood_axis.y, wood_axis.x)
	if across_trunk.is_zero_approx() or is_zero_approx(direction.x):
		across_trunk = Vector2.RIGHT
	var ground_width := lerpf(0.55, 1.0, absf(direction.y))
	var bark_side := across_trunk * lerpf(1.0, ground_width, flat)
	trunk.transform = Transform2D(bark_side, (butt - joint) / length, joint - bark_side * half_width)
	show_behind_parent = direction.y < 0.0 and elapsed > LAND * 0.75
	crown.visible = elapsed < BREAKUP
	trunk.visible = crown.visible
	var across := Vector2(-direction.y, direction.x)
	if across.x < 0.0:
		across = -across
	across *= ground_width
	cut_face.transform = Transform2D(across, -direction * 0.72, butt)
	cut_face.visible = t > 0.86 and crown.visible
	cut_face.modulate.a = smoothstep(0.86, 1.0, t)

	for i in leaves.size():
		var age := elapsed - LAND - float(i % 3) * 0.025
		var life := 0.32 + float(i % 4) * 0.036
		var leaf := leaves[i]
		leaf.visible = age >= 0.0 and age < life
		if not leaf.visible:
			continue
		var side := direction.orthogonal() * (float(i) - 3.5)
		var start_at := center + side * 3.0 + direction * float((i * 7) % 15 - 7)
		var velocity := side * 8.0 + direction * float(16 + i * 2) + Vector2.UP * float(44 + i * 4)
		leaf.position = (start_at + velocity * age + Vector2.DOWN * 155.0 * age * age).round()
		leaf.rotation = (i - 3) * 0.32 + age * (i + 1)

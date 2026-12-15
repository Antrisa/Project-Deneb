extends Node2D
# One local, short-lived afterimage. Never touches an enemy's state or its drop.
const LIFE := 0.42
const RAYS := [
	Vector2(-9, -5),
	Vector2(-5, -11),
	Vector2(1, -8),
	Vector2(8, -9),
	Vector2(11, -2),
	Vector2(7, 4),
	Vector2(-1, 6),
	Vector2(-10, 2)
]
var world
var area: String
var floor_number: int
var body := Sprite2D.new()
var age := 0.0
var reach := 1.0


func setup(game, creature: Sprite2D) -> void:
	world = game
	area = world.current_area
	floor_number = world.me.cav_floor
	var size := creature.get_rect().size * creature.scale
	reach = clampf(size.x / 16.0, 0.85, 2.5)
	position = creature.position - Vector2(0, roundf(size.y * 0.44))
	body.texture = creature.texture
	body.hframes = creature.hframes
	body.vframes = creature.vframes
	body.frame = creature.frame
	body.flip_h = creature.flip_h
	body.scale = creature.scale
	body.centered = creature.centered
	body.offset = creature.offset
	body.position = creature.position - position
	body.self_modulate = Color(2.6, 1.85, 1.4)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)


func _process(delta: float) -> void:
	age += delta
	if age >= LIFE or world.current_area != area or world.me.cav_floor != floor_number:
		queue_free()
		return
	body.visible = age < 0.105
	if age >= 0.055:
		body.modulate.a = 0.56
	queue_redraw()


func _draw() -> void:
	var frame := int(age * 20.0)
	if frame == 0:
		return
	var t := minf(frame / 8.0, 1.0)
	for i in RAYS.size():
		if frame > 6 + i % 3:
			continue
		var v: Vector2 = RAYS[i] * (1.0 - pow(1.0 - t, 2)) * reach
		var at := (v + Vector2(0, t * t * 4.0)).round()
		var shade := Color("ed9967") if i % 2 else Color("e7d2b5")
		var wide := 2.0 if frame < 5 else 1.0
		draw_rect(Rect2(at + Vector2.DOWN, Vector2(wide, wide)), Color("874b55", .65))
		draw_rect(Rect2(at, Vector2(wide, wide)), shade)
		if (frame + i) % 4 == 0 and frame < 6:
			draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), Color("fff1c3"))
			draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), Color("fff1c3"))

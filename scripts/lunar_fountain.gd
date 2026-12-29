extends Node2D
# The plaza fountain (29 Nov), drawn by tools/dev/prop_art/fountain_art.py: an eight-sided stone basin with the
# community board and calendar on its south face, and in the middle a pedestal, an upper bowl that spills into the
# pool in three falls, and a lantern on top ("fountain_column", the name it had when it was a glass column). Each piece has its own
# depth anchor so people walk behind and in front of it properly. The water's surface and the falling spray are
# eight-frame loops (fountain_water.png, fountain_spray.png). Offsets are the art's canvas positions in world
# units (art pixels times two-thirds).
const FRAMES := 8
const FPS := 9.0
var phase := 0.0
var world: Node
var reveal := ShaderMaterial.new()
var water: Sprite2D
var spray: Sprite2D
func _ready() -> void:
	y_sort_enabled = true
	_add_part("fountain_rear",Vector2(0,-28),Vector2(-66.667,-25.333))
	water = _add_part("fountain_water",Vector2(0,0),Vector2(-66.667,-53.333))
	var column := _add_part("fountain_column",Vector2(0,0),Vector2(-34.667,-106.667))
	spray = _add_part("fountain_spray",Vector2(0,1),Vector2(-66.667,-83.667))
	reveal.shader = preload("res://shaders/fountain.gdshader")
	column.material = reveal
	spray.material = reveal
	for s in [water, spray]:
		s.hframes = FRAMES
	var front := Node2D.new()
	front.name="FrontRimAndPanels"
	front.position=Vector2(0,44)
	add_child(front)
	_sprite(front,"fountain_front",Vector2(-66.667,-97.333))
	_sprite(front,"fountain_board",Vector2(-38.667,-26.667))
	_sprite(front,"fountain_calendar",Vector2(6.667,-26.667))
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	phase += delta
	var f := int(phase * FPS) % FRAMES
	water.frame = f
	spray.frame = (f + 3) % FRAMES
	# The lane behind the lamp is walkable. Keep the solid rim and
	# pool, easing only the upper assembly out of the way of a walker.
	if world != null:
		var cover := _overlap(world.player)
		for r in world.residents:
			cover = maxf(cover, _overlap(r))
		for id in world.players:
			var avatar = world.players[id].avatar
			if avatar != null:
				cover = maxf(cover, _overlap(avatar))
		reveal.set_shader_parameter("cover", cover)


func _overlap(walker: Node2D) -> float:
	if not walker.visible:
		return 0.0
	var p := walker.position - position
	if p.y < -108.0 or p.y > -32.0 or absf(p.x) >= 30.0:
		return 0.0
	var width := lerpf(28.0, 15.0, smoothstep(56.0, 77.0, -p.y))
	return smoothstep(-108.0, -84.0, p.y) * (1.0 - smoothstep(width - 11.0, width, absf(p.x)))


func _add_part(asset: String,anchor: Vector2,draw_at: Vector2) -> Sprite2D:
	var part := Node2D.new()
	part.name=asset
	part.position=anchor
	add_child(part)
	return _sprite(part,asset,draw_at)
func _sprite(parent: Node2D,asset: String,at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture=load("res://art/lunar/%s.png"%asset)
	s.centered=false
	s.scale=Vector2.ONE*(2.0/3.0)   # 24-pixel-grid art, like everything else
	s.offset=at*1.5
	s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(s)
	return s

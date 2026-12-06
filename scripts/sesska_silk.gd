extends Node2D
# All positions on this node are native 24-pixel-map coordinates.
const WEB := preload("res://art/lunar/sesska/roof_web.png")
const CREVICE_WEB := preload("res://art/lunar/sesska/crevice_web.png")
const ADULT := preload("res://art/lunar/sesska/glow_spider_pulse.png")
const YOUNG := preload("res://art/lunar/sesska/spiderling_pulse.png")
const CLOTH := preload("res://art/lunar/sesska/loom_cloth.png")
const ROOF := Vector2(1145, 63)
const CREVICE := Vector2(1203, 72)
const VISITOR_KNOT := ROOF + Vector2(22, 31)
const VISITOR_HOME := VISITOR_KNOT + Vector2(0, 10)
const PULSE := [0, 0, 1, 2, 2, 1]

var cloth: Sprite2D
var visitor: Sprite2D
var visitor_thread: Line2D
var spiders: Array[Sprite2D] = []
var elapsed := 0.0
var luminous := CanvasItemMaterial.new()

func mount_pattern(loom: Sprite2D) -> void:
	cloth = Sprite2D.new()
	cloth.name = "LandingPattern"
	cloth.centered = false
	cloth.texture = CLOTH
	# Between the warp posts, immediately below the beater and above the cloth roller.
	cloth.position = loom.offset + Vector2(11, 28)
	cloth.hide()
	loom.add_child(cloth)

func _ready() -> void:
	name = "SesskaRoofSilk"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	luminous.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	z_index = 2
	# The wide web meets the flat rock lip. The smaller wedge spans the sloping crevice.
	_web(WEB, ROOF, "RoofWeb")
	_web(CREVICE_WEB, CREVICE, "CreviceWeb")
	var crevice_knot := CREVICE + Vector2(17, 21)
	var roof_knot := ROOF + Vector2(34, 17)
	_thread(crevice_knot, crevice_knot + Vector2(0, 5))
	_spider(YOUNG, crevice_knot + Vector2(0, 5), Vector2(-6, -2))
	_thread(roof_knot, roof_knot + Vector2(0, 4))
	_spider(YOUNG, roof_knot + Vector2(0, 4), Vector2(-6, -2)).flip_h = true
	visitor_thread = _thread(VISITOR_KNOT, VISITOR_HOME)
	visitor = _spider(ADULT, VISITOR_HOME, Vector2(-8, -2))
	visitor.name = "CuriousSpider"
	hide()
	set_process(false)

func _web(art: Texture2D, at: Vector2, label: String) -> void:
	var web := Sprite2D.new()
	web.texture = art
	web.name = label
	web.centered = false
	web.position = at
	add_child(web)

func _spider(strip: Texture2D, at: Vector2, attachment: Vector2) -> Sprite2D:
	var spider := Sprite2D.new()
	spider.texture = strip
	spider.hframes = 3
	spider.centered = false
	spider.offset = attachment
	spider.position = at
	spider.material = luminous
	add_child(spider)
	spiders.append(spider)
	return spider

func _thread(knot: Vector2, end: Vector2) -> Line2D:
	var silk := Line2D.new()
	silk.width = 1.0
	silk.default_color = Color("9fd1bf")
	silk.points = PackedVector2Array([knot, end])
	add_child(silk)
	return silk

func refresh(world) -> void:
	if cloth != null:
		cloth.visible = world._flag("sesska_landing_pattern")
	var scene: bool = world.cutscene != null and world.cutscene.running and world.cutscene.event_id == "sesska_6"
	var night: bool = world.minutes >= 19.0 * 60.0 or world.minutes < 6.0 * 60.0
	visible = world.current_area == "tunnels" and (scene or (night and world._flag("sesska_cavern_silk")))
	set_process(visible)

func _process(delta: float) -> void:
	elapsed = fmod(elapsed + delta, 60.0)
	for i in spiders.size():
		spiders[i].frame = PULSE[(int(elapsed * 2.0) + i * 2) % PULSE.size()]

func move_visitor(player: Node2D, lower: bool) -> void:
	var destination := (to_local(player.global_position) + Vector2(12, -42)).round() if lower else VISITOR_HOME
	if visitor.position == destination:
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_put_visitor, visitor.position, destination, 0.85 if lower else 0.62)
	await tween.finished

func _put_visitor(at: Vector2) -> void:
	visitor.position = at.round()
	visitor_thread.set_point_position(1, visitor.position)

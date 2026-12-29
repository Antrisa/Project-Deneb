extends Node2D
# Ground light and cast shadows. The normal contact patch stays on the prop.
# This second impression lives under the actors, crops at the baked wall faces
# and uses the same frame size and offset as the picture, including seats.
const Maps := preload("res://scripts/map_data.gd")
const Fx := preload("res://scripts/prop_fx.gd")
const TILE := 16
const CHUNK := 16 * TILE
const PATCH_RADIUS := 4 * TILE
const ART := 2.0 / 3.0
const AMBER := Color("ffcf78")
const ICE := Color("81e7fa")
const VIOLET := Color("bc93ff")
const WARM := ["fireplace", "kitchen_stove", "furnace", "lamp_post", "bollard_light", "work_light",
	"bedside_lamp", "candle_stand", "gloak_lamp", "sun_lamp", "beacon_mast", "welding_station"]
const COOL := ["glow_fungus", "moss_lamp", "terminal", "holo_dais", "hydroponics", "memory_core",
	"bed_monitor", "med_scanner", "fabricator", "launch_console", "lumen_fern", "spectrometer"]
const STONE := ["crystal_cluster", "crystal_column", "crystal_lamp", "crystal_pedestal", "brazier"]
const FLAT := ["menu_board", "tool_wall", "scoreboard", "breaker_panel", "sensor_panel", "shaft_mouth",
	"rock_chips", "wreck_plate", "wreck_wing", "court_hoop", "crash_wreck", "mother_drone", "fountain"]

# Keep the insertion order of fixtures in each terrain chunk. A new patch
# starts when the next prop would make the bounds too wide for culling.
class LightPatch extends Node2D:
	var origin: Vector2
	var fixtures: Dictionary = {}


static var _falloff: Texture2D
static var _panes: Texture2D
var _last_patch: Dictionary[Vector2i, LightPatch] = {}
var _ink: ShaderMaterial
var _ship: Sprite2D
var _hull: Sprite2D
var _pad: Vector2


func _ready() -> void:
	_ink = ShaderMaterial.new()
	_ink.shader = preload("res://shaders/floor_light.gdshader")
	material = _ink
	set_process(false)
	# Each entrance gets its own draw bounds. A single canvas containing
	# every shop would submit the whole concourse when one sill was visible.
	var key: String = get_parent().lunar.key
	if key in ["main", "east", "agri", "eng", "top", "west", "hotel", "aptEmpty"]:
		for door in Maps.ENTRANCES:
			if door[0] != key or door[6] != "S":
				continue
			var patch := Node2D.new()
			patch.use_parent_material = true
			patch.draw.connect(_front.bind(patch, key, door))
			add_child(patch)


# The ship changes shape with each repair. Its projection stays on the
# landing pad and softens as the hull is lifted during the flight scene.
func dock(ship: Sprite2D) -> void:
	_ship = ship
	_pad = ship.position
	_hull = Sprite2D.new()
	_hull.name = "HullShadow"
	_hull.use_parent_material = true
	_hull.texture = ship.texture
	_hull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hull.hframes = ship.hframes
	_hull.centered = ship.centered
	_hull.offset = ship.offset
	add_child(_hull)
	_ship.visibility_changed.connect(_ship_visible)
	_ship_visible()


func _ship_visible() -> void:
	_hull.visible = _ship.visible
	set_process(_ship.visible)
	if _ship.visible:
		_process(0.0)


func _process(_delta: float) -> void:
	var height := maxf(0, _pad.y - _ship.position.y)
	var fade := 1.0 / (1.0 + height * 0.038)
	_hull.frame = _ship.frame
	_hull.position = _pad + Vector2(4.0 + height * 0.06, 5.0)
	_hull.scale = _ship.scale * Vector2(1, 0.96)
	_hull.modulate = Color("211733", 0.46 * fade * _ship.modulate.a)


func track(prop: Sprite2D, id: String) -> void:
	var kind := id.trim_suffix("_steel")
	if (kind in Fx.NO_SHADOW and kind not in ["mag_clamp", "tarp_fighter"]) or kind in FLAT or kind.begins_with("rug"):
		return
	var sector := Vector2i(prop.position) / CHUNK
	var patch: LightPatch = _last_patch.get(sector)
	if patch == null or prop.position.distance_squared_to(patch.origin) > PATCH_RADIUS * PATCH_RADIUS:
		var previous := patch
		patch = LightPatch.new()
		patch.origin = prop.position
		patch.use_parent_material = true
		patch.draw.connect(_paint.bind(patch))
		add_child(patch)
		# Interleaved chunks can have overlapping pools at the seam. Keep
		# the new patch beside the preceding one so the blend stays stable.
		if previous != null:
			move_child(patch, previous.get_index() + 1)
		_last_patch[sector] = patch
	patch.fixtures[prop] = kind
	prop.visibility_changed.connect(patch.queue_redraw)
	prop.texture_changed.connect(patch.queue_redraw)
	prop.tree_exiting.connect(_remove.bind(prop, patch), CONNECT_ONE_SHOT)
	patch.queue_redraw()


func _remove(prop: Sprite2D, patch: LightPatch) -> void:
	if is_instance_valid(patch):
		patch.fixtures.erase(prop)
		patch.queue_redraw()


static func _pool() -> Texture2D:
	if _falloff == null:
		var img := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var r := maxf(0.0, 1.0 - Vector2(x - 47.5, y - 47.5).length_squared() / (48 * 48))
				var a := roundf(20.0 * r * r * r) / 20.0
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_falloff = ImageTexture.create_from_image(img)
	return _falloff


static func _pool_at(n: Node2D, at: Vector2, size: Vector2, hue: Color, amount: float) -> void:
	n.draw_texture_rect(_pool(), Rect2((at - size * 0.5).round() * ART, size * ART), false, Color(hue, amount))


# Three narrow lights broken by the sash and the window rail. The gentle
# diagonal falls away from the sill, with open space in front of the door.
static func _window() -> Texture2D:
	if _panes == null:
		var img := Image.create_empty(110, 58, false, Image.FORMAT_RGBA8)
		for y in 58:
			var t := y / 58.0
			for x in 110:
				var px := x - floori(y * 0.36)
				if px < 0 or px >= 90:
					continue
				var a := (1.0 - t) * (1.0 - t) * 0.78
				var inset := mini(px % 30, 29 - px % 30)
				if inset == 0 or y in [33, 34]:
					a *= 0.13
				elif inset < 3 or y == 32:
					a *= 0.65
				img.set_pixel(x, y, Color(1, 1, 1, roundf(19.0 * a) / 19.0))
		_panes = ImageTexture.create_from_image(img)
	return _panes


func _draw() -> void:
	var ground = get_parent().lunar
	if ground.walls_art == null:
		ground.prepare(get_parent().data["floor"])
	if ground.walls_art == null:
		return
	if _ink.get_shader_parameter("walls") == null:
		_ink.set_shader_parameter("walls", ground.walls_art)
		_ink.set_shader_parameter("extent", ground.walls_art.get_size() * ART)


func _front(patch: Node2D, key: String, door: Array) -> void:
	var sill := Vector2(door[1] * 24 + 12, door[2] * 24)
	var shop: String = door[3]
	var tint := ICE if shop in ["armoury", "medbay"] else AMBER
	# Narrow lifts have a pair of running lights and no shop window.
	if shop in ["top", "main", "agri", "west"] or key == "aptEmpty":
		var lamp := AMBER if key in ["hotel", "aptEmpty"] else ICE
		var landing := sill + Vector2(0, 20)
		var spread := 45 if key == "aptEmpty" else 24
		_pool_at(patch, landing, Vector2(142, 90), lamp, 0.205)
		for side in [-1, 1]:
			_pool_at(patch, landing + Vector2(spread * side, 4), Vector2(55, 76), lamp, 0.34)
		return
	var offset := 108
	var width := 84
	if key == "top":
		sill.y += 24
		offset = 61
		width = 43
	elif key == "east":
		offset = 82
		width = 50
	elif key == "agri":
		sill.y += 24
		offset = 90
		width = 76
	elif shop == "aptEmpty":
		offset = 132
		width = 34
	for sign_x in [-1, 1]:
		if (sign_x == -1 and shop in ["aptPlayer", "aptSec", "home6", "fab"]) or (sign_x == 1 and shop in ["aptCoop", "home2", "home8"]):
			continue
		var foot := sill + Vector2(sign_x * offset, -10)
		_pool_at(patch, foot, Vector2(width * 2, 114), tint, 0.32)
		if shop not in ["armoury", "fab"]:
			var box := Rect2(foot - Vector2(width * 0.5, 0), Vector2(roundi(width * 1.22), 63))
			patch.draw_texture_rect(_window(), Rect2(box.position * ART, box.size * ART), false, Color(tint, 0.38))
	_pool_at(patch, sill, Vector2(94, 73), ICE, 0.13)


func _paint(n: LightPatch) -> void:
	for prop: Sprite2D in n.fixtures:
		if not prop.visible:
			continue
		var id: String = n.fixtures[prop]
		var box := prop.get_rect()
		var foot := (prop.position / ART + box.position + box.size * Vector2(0.5, 1.0)).round()
		var w := box.size.x
		var h := box.size.y
		var tree := id in ["park_tree", "fruit_tree", "tree_tub", "garden_arch"]
		if id == "tarp_fighter":
			var at := foot - Vector2(w * 0.5 - 6, h - 9)
			n.draw_texture_rect(prop.texture, Rect2(at * ART, box.size * ART), false, Color("211733", 0.46))
			continue
		if id == "mag_clamp":
			_pool_at(n, foot, Vector2(93, 64), AMBER, 0.23)
		elif id == "cavern_ladder":
			# A warm patch below the lamp on the right stile marks the return.
			_pool_at(n, foot + Vector2(14, -20), Vector2(164, 130), Color("ffab4d"), 0.33)
			_pool_at(n, foot + Vector2(19, -41), Vector2(75, 76), AMBER, 0.26)
		elif id in WARM or id in COOL or id in STONE:
			var hue := AMBER if id in WARM else (ICE if id in COOL else VIOLET)
			var reach := clampf(w + h * 1.6, 85, 214)
			_pool_at(n, foot, Vector2(reach, roundf(0.73 * reach)), hue, 0.24 if id in WARM else 0.19)
		elif id in ["table", "cafe_table", "mess_table", "reading_table", "chess", "desk", "school_desk",
				"kiosk", "carpentry_bench", "fabric_counter", "arms_counter", "side_counter"]:
			_pool_at(n, foot - Vector2(4, 17), Vector2(172, 127), AMBER, 0.145)
		_pool_at(n, foot - Vector2(0, 3), Vector2(1.55 * w + 12, clampf(0.72 * w + 13, 20, 60)), Color("241733"), 0.35)
		var cast := Vector2(0.50, 0.24) if tree or id in ["glass_spire", "dead_tree_sun"] else Vector2(0.245, 0.123)
		var dx := Vector2(-1 if prop.flip_h else 1, 0)
		n.draw_set_transform_matrix(Transform2D(dx * ART, -cast * ART, (foot - Vector2(0, 2)) * ART))
		n.draw_texture_rect_region(prop.texture, Rect2(-w * 0.5, -h, w, h), Rect2(0, 0, w, h),
			Color("251837", 0.29 if tree else 0.225))
		n.draw_set_transform_matrix(Transform2D.IDENTITY)

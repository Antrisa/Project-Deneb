extends RefCounted

const TITLE := "The Night Watch"
const MUG_TITLE := "Rusk's mug sign"
const SCALE := 2.0 / 3.0
const PLAQUE := preload("res://art/lunar/rusk_night_watch_plaque.png")
const LINKS := preload("res://art/lunar/rusk_night_watch_hanging.png")
const CASK := preload("res://art/lunar/rusk_wine_cask.png")
const MUG_STRIP := preload("res://art/lunar/anim/rusk_bar_mug_hanging.png")
const ILSA := preload("res://art/lunar/rusk_ilsa_sign.png")

var named := false
var boards := {}
var mugs := {}
var mounts := {}
var targets := {}
var ilsa_mount: Node2D
var ilsa_board: Sprite2D
var ilsa_target: Dictionary
var cask: Sprite2D
var mug_frames: Array[AtlasTexture] = []
var current_mug_frame := -1

func mount(parent: Node2D, node_name: String, art_position: Vector2) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = art_position * SCALE
	node.scale = Vector2.ONE * SCALE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(node)
	return node

func portion(sheet: Texture2D, region: Rect2i) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = sheet
	tex.region = region
	tex.filter_clip = true
	return tex

func sprite(parent: Node2D, texture: Texture2D, offset: Vector2) -> Sprite2D:
	var face := Sprite2D.new()
	face.centered = false
	face.position = offset
	face.texture = texture
	parent.add_child(face)
	return face

func add_cask(taps: Sprite2D) -> void:
	# This is the right end of the existing tap worktop, in its native art pixels.
	cask = sprite(taps, CASK, taps.offset + Vector2(48, 0))
	cask.name = "RuskWineCask"
	cask.visible = false

func setup(world) -> void:
	for i in 4:
		mug_frames.append(portion(MUG_STRIP, Rect2i(i * 72 + 13, 36, 46, 36)))

	# The 48-pixel counter wall ends at art y=240. Its mounting pins start at y=196.
	var inside := mount(world.area_nodes.bar, "CounterWallSign", Vector2(440, 196))
	mounts.bar = inside
	sprite(inside, portion(LINKS, Rect2i(0, 0, 72, 17)), Vector2.ZERO)
	boards.bar = sprite(inside, PLAQUE, Vector2(0, 13))
	mugs.bar = sprite(inside, mug_frames[0], Vector2(13, 5))

	# The bedroom's north wall occupies art y=24..71. The carpet starts at y=72.
	ilsa_mount = mount(world.area_nodes.bar, "IlsaNorthWallSign", Vector2(577, 29))
	sprite(ilsa_mount, portion(LINKS, Rect2i(12, 0, 9, 17)), Vector2(5, 0))
	sprite(ilsa_mount, portion(LINKS, Rect2i(51, 0, 9, 17)), Vector2(34, 0))
	ilsa_board = sprite(ilsa_mount, ILSA, Vector2(0, 10))

	for target in world.things:
		if target.name == MUG_TITLE and target.area in mounts:
			targets[target.area] = target
			target.sign_face_only = true
	ilsa_target = {"kind": "rusk_ilsa", "name": "Ilsa's sign", "hint": "Read", "area": "bar",
		"pos": Vector2(400, 56), "radius": 25.0, "who": "", "sign_face_only": true}
	world.things.append(ilsa_target)
	refresh(world, true)

func refresh(world, force: bool = false) -> void:
	if ilsa_mount == null:
		return
	ilsa_mount.visible = world._flag("rusk_sea_chest")
	if cask != null:
		cask.visible = world._flag("rusk_first_page")
	var unveiled: bool = world._flag("rusk_sign_unveiled") or world._flag("vzzket_sentinels")
	if force or named != unveiled:
		named = unveiled
		for area in boards:
			var board: Sprite2D = boards[area]
			var mug: Sprite2D = mugs[area]
			board.visible = named
			mug.visible = not named
			var target: Dictionary = targets[area]
			target.name = TITLE if named else MUG_TITLE
			var face := board if named else mug
			target.click_rect = face.global_transform * face.get_rect()
	if not named:
		var frame := int(Time.get_ticks_msec() / 300) % mug_frames.size()
		if current_mug_frame != frame:
			current_mug_frame = frame
			for mug: Sprite2D in mugs.values():
				mug.texture = mug_frames[frame]

func at_point(area: String, point: Vector2) -> Dictionary:
	if area == "bar" and ilsa_mount.is_visible_in_tree():
		if Rect2(1, 3, 46, 18).has_point(ilsa_board.to_local(point)):
			return ilsa_target
	if targets.has(area) and (targets[area].click_rect as Rect2).has_point(point):
		return targets[area]
	return {}

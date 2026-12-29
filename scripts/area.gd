extends Node2D
# Draws one area of the station (a level, the mine, the outer walkways).
# The data comes from scripts/map_data.gd.

const TILE := 16
const MapData = preload("res://scripts/map_data.gd")

var data: Dictionary
var tiles_tex: Texture2D
var floor_light: Node2D
var overhead := false      # true for the layer drawn in front of characters (tops of tall objects)
var hidden_objects := {}
var lunar = preload("res://scripts/lunar_ground.gd").new()
var cell := 16             # size of one tile in tiles.png (16, or 32 for double-detail art)
var wall_top: Texture2D    # overhead layer only: the wall tops that lean over the floor (tools/bake_floor.py)


func setup(area_data: Dictionary, tex: Texture2D, is_overhead: bool = false) -> void:
	data = area_data
	# its baked pictures: by its title, or its own ("lunar": the bigger flats share their flat's title, 3 Dec)
	lunar.key = str(data.get("lunar", MapData.LUNAR_AREAS.get(data["title"], "main")))
	if data["title"] == "Community Concourse":
		for tile in MapData.CONCOURSE_HIDDEN:
			hidden_objects[Vector2i(int(tile[0]), int(tile[1]))] = true
	tiles_tex = tex
	overhead = is_overhead
	cell = tex.get_width() / int(MapData.TILE_COLUMNS)
	if MapData.LUNAR_AREAS.has(data["title"]) and not overhead:
		lunar.add_ground(self, data["floor"])
		_make_chunks()
		floor_light = preload("res://scripts/floor_light.gd").new()
		add_child(floor_light)
		_add_water()
		_add_paper()


# Animated water (23 Nov): where tools/bake_floor.py saved a water outline for this level (the lake, the underground
# ocean), a sprite over the baked floor runs shaders/water_surface.gdshader inside it. The outline leaves out the
# walls and the docks, so it only moves the water itself.
func _add_water() -> void:
	if lunar.key == "hotel":
		_add_hotel_fountain()
		return
	var path := "res://art/lunar/watermask_%s.png" % lunar.key
	if not ResourceLoader.exists(path):
		return
	var mask: Texture2D = load(path)
	var rows: Array = data["floor"]
	var s := Sprite2D.new()
	s.texture = mask
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * (rows[0].length() * TILE) / float(mask.get_width())
	var mat := ShaderMaterial.new()
	if lunar.key in ["tidelight", "upperlake", "timber", "nightfall3", "springfarm"]:
		mat.shader = preload("res://shaders/everlight_current.gdshader")
		mat.set_shader_parameter("moonlit", lunar.key == "nightfall3")
	else:
		mat.shader = load("res://shaders/water_surface.gdshader")
		if lunar.key.begins_with("sun_"):            # the Glare's molten glass
			mat.set_shader_parameter("light", Color(1.0, 0.86, 0.42))
			mat.set_shader_parameter("dark", Color(0.42, 0.06, 0.04))
	mat.set_shader_parameter("art_size", Vector2(mask.get_width(), mask.get_height()))
	s.material = mat
	add_child(s)


# The basin is part of the baked floor. Only the falling water and its
# reflections move. It belongs below all guests, luggage and furniture.
func _add_hotel_fountain() -> void:
	var strip: Texture2D = load("res://art/lunar/surfaces/jet.png")
	var side := strip.get_height()
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 10.0)
	for i in range(strip.get_width() / side):
		var frame := AtlasTexture.new()
		frame.atlas = strip
		frame.region = Rect2(i * side, 0, side, side)
		frames.add_frame(&"default", frame)
	var falls := AnimatedSprite2D.new()
	falls.name = "Fountain"
	falls.sprite_frames = frames
	falls.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	falls.position = Vector2(60, 21.5) * TILE
	falls.scale = Vector2.ONE * (TILE / 24.0)
	add_child(falls)
	falls.play()


# Wallpaper (4 Dec; scripts/home_style_data.gd): in the players' quarters, a sprite over the baked walls draws each
# room's chosen paper on the wall map tools/bake_floor.py made (shaders/wallpaper.gdshader). Hidden until a room has
# a paper; main.gd _refresh_paper calls set_paper.
var paper: Sprite2D


func _add_paper() -> void:
	var path := "res://art/lunar/wallmap_%s.png" % lunar.key
	if not ResourceLoader.exists(path) or not ResourceLoader.exists("res://art/lunar/wallpapers.png"):
		return
	var wall_map: Texture2D = load(path)
	var rows: Array = data["floor"]
	paper = Sprite2D.new()
	paper.texture = wall_map
	paper.centered = false
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.scale = Vector2.ONE * (rows[0].length() * TILE) / float(wall_map.get_width())
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/wallpaper.gdshader")
	mat.set_shader_parameter("papers", load("res://art/lunar/wallpapers.png"))
	mat.set_shader_parameter("map_size", Vector2(wall_map.get_width(), wall_map.get_height()))
	paper.material = mat
	paper.visible = false
	add_child(paper)


# Each room's paper: room ("o", "h", ...: home_style_data.gd ROOM_KINDS) -> its place in PAPERS, rooms left out keep
# the wall as built.
func set_paper(by_room: Dictionary) -> void:
	if paper == null:
		return
	var kinds: String = preload("res://scripts/home_style_data.gd").ROOM_KINDS
	var any := false
	for i in kinds.length():
		var idx: int = int(by_room.get(kinds[i], -1))
		(paper.material as ShaderMaterial).set_shader_parameter("room%d" % (i + 1), float(idx))
		any = any or idx >= 0
	paper.visible = any


# Levels in the promenade style are far bigger than the screen. Drawn as one item, Godot had to handle every tile of it
# every frame. Split into chunks 16 tiles square, it only draws the few chunks on screen.
const CHUNK := 16
func _make_chunks() -> void:
	var rows: Array = data["floor"]
	for cy in range(0, rows.size(), CHUNK):
		for cx in range(0, rows[0].length(), CHUNK):
			var chunk := Node2D.new()
			chunk.draw.connect(_draw_chunk.bind(chunk, Rect2i(cx, cy, CHUNK, CHUNK)))
			add_child(chunk)
	if not data.get("outlines", []).is_empty():
		var paint := Node2D.new()
		paint.name = "FloorMarkings"
		paint.draw.connect(_draw_outlines.bind(paint))
		add_child(paint)


func _draw_chunk(chunk: Node2D, r: Rect2i) -> void:
	lunar.paint_region(chunk, data["floor"], r)
	var obj_rows: Array = data["obj"]
	for y in range(r.position.y, mini(r.end.y, obj_rows.size())):
		var orow: String = obj_rows[y]
		for x in range(r.position.x, mini(r.end.x, orow.length())):
			var ch: String = orow[x]
			if ch != "x" and MapData.TILE_OBJ.has(ch):
				chunk.draw_texture_rect_region(tiles_tex, Rect2(x * TILE, y * TILE, TILE, TILE), Rect2(int(MapData.TILE_OBJ[ch]) * cell, cell, cell, cell))


func _draw() -> void:
	if MapData.LUNAR_AREAS.has(data["title"]):
		if not overhead:
			pass                 # drawn by the chunks (see _make_chunks)
		else:
			# The tops of thick walls where they lean over the floor (the bottom row of a room): drawn in front of
			# characters, so you walk under the wall at the bottom of a map instead of over it.
			var top_path := "res://art/lunar/walls_%s_top.png" % lunar.key
			if wall_top == null and ResourceLoader.exists(top_path):
				wall_top = load(top_path)
			if wall_top != null:
				var rows: Array = data["floor"]
				draw_texture_rect(wall_top, Rect2(0, 0, rows[0].length() * TILE, rows.size() * TILE), false)
			# Tops of the tall store-front objects (sign boards, racks, shelves), drawn in front of characters.
			for y in range(1, data.obj.size()):
				for x in data.obj[y].length():
					var top_ch: String = data.obj[y][x]
					if top_ch != "x" and MapData.TALL.contains(top_ch) and MapData.TILE_OBJ.has(top_ch):
						_top(int(MapData.TILE_OBJ[top_ch]), x, y - 1)
		return
	var floor_rows: Array = data["floor"]
	var obj_rows: Array = data["obj"]
	if overhead:
		# Tops of tall objects go over the tile above them, so you can walk behind.
		for y in range(1, floor_rows.size()):
			var frow_top: String = floor_rows[y]
			var orow_top: String = obj_rows[y]
			for x in frow_top.length():
				var fch_top: String = frow_top[x]
				if MapData.TALL.contains(fch_top) and MapData.TILE_FLOOR.has(fch_top):
					_top(int(MapData.TILE_FLOOR[fch_top]), x, y - 1)
				var och_top: String = orow_top[x]
				if MapData.TALL.contains(och_top) and MapData.TILE_OBJ.has(och_top):
					_top(int(MapData.TILE_OBJ[och_top]), x, y - 1)
		return
	for y in floor_rows.size():
		var frow: String = floor_rows[y]
		var orow: String = obj_rows[y]
		for x in frow.length():
			var fch: String = frow[x]
			if MapData.TILE_FLOOR.has(fch):
				# Floors have variations. The first is the common one; the others turn up now and then.
				var index: int = MapData.TILE_FLOOR[fch]
				var n: int = MapData.TILE_VARIANTS.get(fch, 1)
				if n > 1:
					var pick: int = absi((x * 73856093) ^ (y * 19349663)) % (n * 6)
					if pick < n:
						index += pick
				_tile(index, x, y)
			# Soft shadow on the floor just below a wall's front face.
			if y > 0 and not MapData.SOLID_FLOOR.contains(fch):
				var above: String = floor_rows[y - 1]
				var ach: String = above[x]
				if MapData.WALL_FACES.contains(ach):
					draw_rect(Rect2(x * TILE, y * TILE, TILE, 4), Color(0, 0, 0, 0.18))
			var och: String = orow[x]
			if MapData.TILE_OBJ.has(och) and not hidden_objects.has(Vector2i(x, y)):
				_tile(int(MapData.TILE_OBJ[och]), x, y)
	_draw_outlines(self)


func _draw_outlines(layer: Node2D) -> void:
	# Painted outlines on the floor (loading pad, landing pad). Values are in tiles.
	var outlines: Array = data["outlines"]   # (base layer only)
	for o in outlines:
		var r: Rect2 = Rect2(int(o[0]) * TILE, int(o[1]) * TILE, int(o[2]) * TILE, int(o[3]) * TILE)
		layer.draw_rect(r.grow(-1.0), Color("e6be3c"), false, 1.0)


# Each column of tiles.png is one cell wide and two cells tall: the tile is the lower half,
# the top of a tall object the upper half. Whatever size the art is, a tile is drawn 16x16 in the world.
func _tile(index: int, x: int, y: int) -> void:
	draw_texture_rect_region(tiles_tex, Rect2(x * TILE, y * TILE, TILE, TILE), Rect2(index * cell, cell, cell, cell))


func _top(index: int, x: int, y: int) -> void:
	draw_texture_rect_region(tiles_tex, Rect2(x * TILE, y * TILE, TILE, TILE), Rect2(index * cell, 0, cell, cell))

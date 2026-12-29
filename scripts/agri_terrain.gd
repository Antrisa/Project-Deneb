extends Node2D
## Soil and crops per map, below planters, characters and props.
## Water now follows the bank mask. Retain the pond sheet for unbaked maps.
##
## The field (21 Nov). One tile is one character wide, as in Stardew. Each dug tile is drawn on its own:
##  - with the farm art, when it exists (see the farm art instructions, docs/FARM_ART.md):
##      art/farm/field.png       untilled field dirt, 3 variants of 24 x 24 side by side
##      art/lunar/{dome,spring}_soil.png     four 4 x 4 sets of 24px dug tiles. Tile i joins its dug neighbours:
##                               i = 1 (north dug) + 2 (east) + 4 (south) + 8 (west); tile i is at column i % 4, row i / 4
##      art/lunar/{dome,spring}_soil_wet.png     the same sets, watered
##      art/farm/crops/<crop>.png  one 24 x 48 picture per growth stage, side by side, the last one ripe
##      art/farm/field_border.png  a grass edge drawn over the field's own edge tiles, in the same 16-tile layout
##                               as tilled.png, numbered by which neighbours are inside the field (21 Nov)
##  - until then, cut from the old 48-pixel soil art: a quarter of the furrowed (or watered) texture per tile, with a
##    raised lip drawn where it meets undug ground, and simple drawn crops.
const EDGES := preload("res://art/lunar/agri/crop_edges.png")
const SOIL := preload("res://art/lunar/agri/soil.png")
const WATERED := preload("res://art/lunar/agri/watered.png")
const PONDS := preload("res://art/lunar/agri/ponds.png")
const MapData = preload("res://scripts/map_data.gd")
const SPRING_TINT := Color(0.90, 1.04, 1.04)
const FPS := 6.25
const ART_CELL := 48
const WORLD_CELL := 32
const TILE := 16
const ART := 2.0 / 3.0                     # one art pixel, in world units
# Atlas rows of crop_edges.png run clockwise from the north edge, followed by grass on all four edges (8) and
# a tilled interior (9). Units here are two map tiles.
const HERB_PATCHES := [Vector2i(20, 16), Vector2i(21, 16), Vector2i(22, 16)]
const LIP := Color("a7764c")               # the raised edge of a dug tile, where it meets undug ground
const LIP_SHADOW := Color("3e2617")

var station: Node
var field_area: String
var plots: Dictionary:
	get: return station.plots_in(field_area)
var pond_cells: Array[Vector2i] = []
var spring_cells: Array[Vector2i] = []
var elapsed := 0.0
var _impact_left := 0.0
var _pouring := false
var _pending: Array[Vector2i] = []
const WITHERED := preload("res://shaders/withered.gdshader")     # last season's crops, until they're cleared
static var _withered: ShaderMaterial
var frame := -1
var cursor := Vector2i(-1, -1)
var field := Rect2i()
var art_field: Texture2D
var art_tilled: Texture2D
var art_wet: Texture2D
var art_border: Texture2D
var art_bed: Texture2D                     # art/farm/hydro_bed.png: a hydroponic bed set down on the soil
var art_sprinkler: Texture2D
var crop_art := {}
var _at := Vector2.INF
var _faded: Array[Sprite2D] = []
var crop_sprites := {}                     # tile -> Sprite2D in the game's depth-sorted layer (station.actors)

func setup(game: Node, rows: Array, area: String = "agri") -> void:
	station = game
	field_area = area
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if area == "agri" and not ResourceLoader.exists("res://art/lunar/watermask_agri.png"):
		for y in rows.size():
			for x in rows[y].length():
				match rows[y][x]:
					"Y": pond_cells.append(Vector2i(x, y))
					"O": spring_cells.append(Vector2i(x, y))
	var f: Array = MapData.FARM_FIELDS.get(area, [])
	if f.size() == 4:
		field = Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3]))
	art_field = _load("res://art/farm/field.png")
	if area != "agri" and area != "east":
		art_tilled = _load("res://art/lunar/spring_soil.png")
		art_wet = _load("res://art/lunar/spring_soil_wet.png")
	else:
		art_tilled = _load("res://art/lunar/dome_soil.png")
		art_wet = _load("res://art/lunar/dome_soil_wet.png")
	art_border = _load("res://art/farm/field_border.png")
	art_bed = _load("res://art/farm/hydro_bed.png")
	art_sprinkler = _load("res://art/items/sprinkler.png")
	visibility_changed.connect(_sync_visibility)

func _load(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null

func _sync_visibility() -> void:
	set_process(is_visible_in_tree())
	if is_processing():
		_process(0.0)
	else:
		_pending.clear()
		_impact_left = 0.0
		queue_redraw()

# Dense rows can cover a whole character. Only check the nearest
# plants and only when the player moves or a crop changes stage.
func _reveal_player() -> void:
	if not is_instance_valid(station.player):
		return
	var feet: Vector2 = station.player.position
	if feet == _at:
		return
	_at = feet
	for sp in _faded:
		if is_instance_valid(sp):
			sp.self_modulate.a = 1.0
	_faded.clear()
	var here := Vector2i((feet / TILE).floor())
	for y in range(here.y, here.y + 4):
		for x in range(here.x - 1, here.x + 2):
			var sp: Sprite2D = crop_sprites.get(Vector2i(x, y))
			if sp == null or sp.position.y < feet.y:
				continue
			var delta := sp.position - feet
			var overlap := minf(-sp.offset.y * ART - 2.0 - delta.y, -sp.offset.x * ART + 6.0 - absf(delta.x))
			if overlap > 0:
				sp.self_modulate.a = 1.0 - 0.62 * clampf(overlap / 9.0, 0, 1)
				_faded.append(sp)


# Save and share each action immediately. Hold only the changed surface
# pixels until the tool makes contact or the first drop touches the ground.
func show_on_contact(tiles: Array[Vector2i], pouring: bool, delay: float) -> void:
	_pending = tiles
	_pouring = pouring
	_impact_left = delay


func _process(delta: float) -> void:
	if _impact_left > 0.0:
		_impact_left -= delta
		if _impact_left <= 0.0:
			_pending.clear()
			if not _pouring:
				station.sfx("hoe_dig", randf_range(0.92, 1.08))
			queue_redraw()
	_reveal_player()
	elapsed = fmod(elapsed + delta, 8.0 / FPS)
	var next := floori(elapsed * FPS)
	var c: Vector2i = station.farm_cursor() if station.current_area == field_area else Vector2i(-1, -1)
	var animated := not pond_cells.is_empty() or not spring_cells.is_empty() or art_tilled == null
	if frame < 0 or (animated and next != frame) or c != cursor:
		frame = next
		cursor = c
		queue_redraw()

func _draw() -> void:
	if frame < 0:
		return
	_draw_field()
	_draw_water(pond_cells, Color.WHITE)
	_draw_water(spring_cells, SPRING_TINT)

# ---------------------------------------------------------------- the field

# Since 23 Nov the whole dome floor is soil (baked into the floor picture, tools/bake_floor.py), and any open tile
# can be dug or take a hydroponic bed, so there is no field rectangle or grass border to draw: only what you dug
# or set down.
func _draw_field() -> void:
	var day: int = station.day
	for tile in plots:
		var t: Dictionary = plots[tile]
		if not _pouring and tile in _pending:
			continue
		_draw_dug(tile, int(t["watered"]) == day and tile not in _pending)
	for tile in plots:
		var stage: int = station.crop_stage(plots[tile])
		if stage >= 0 and not crop_sprites.has(tile):          # stand-ins only: painted crops are sprites
			_draw_crop(tile, str(plots[tile]["crop"]), stage)
	if cursor.x >= 0:
		draw_rect(Rect2(cursor * TILE, Vector2.ONE * TILE).grow(-ART * 0.5), Color(1, 1, 1, 0.75), false, ART)

# Undug dirt over a rectangle of tiles, with the grass border round its edge (art/farm/field_border.png).
func _draw_undug(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var v := _variant(x, y)
			draw_texture_rect_region(art_field, Rect2(x * TILE, y * TILE, TILE, TILE), Rect2(v * 24, 0, 24, 24))
			var inside := (1 if y > r.position.y else 0) + (2 if x < r.end.x - 1 else 0) \
				+ (4 if y < r.end.y - 1 else 0) + (8 if x > r.position.x else 0)
			if art_border != null and inside != 15:
				draw_texture_rect_region(art_border, Rect2(x * TILE, y * TILE, TILE, TILE), Rect2((inside % 4) * 24, (inside / 4) * 24, 24, 24))

# Which piece of the old soil art a 2 x 2-tile cell of the field takes: its grass frame round the edge, plain
# dirt inside (-1).
func _frame_row(cx: int, cy: int, cells: Vector2i) -> int:
	var n := cy == 0
	var s := cy == cells.y - 1
	var w := cx == 0
	var e := cx == cells.x - 1
	if n and w: return 7
	if n and e: return 1
	if s and e: return 3
	if s and w: return 5
	if n: return 0
	if e: return 2
	if s: return 4
	if w: return 6
	return -1

func _variant(x: int, y: int) -> int:
	return ((x * 17) ^ (y * 29)) % 3

func _joins(tile: Vector2i, water_only: bool, drawing := false) -> int:
	var ground := plots
	var joins := 0
	var bit := 1
	for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if drawing and (_pouring == water_only) and tile + d in _pending:
			bit <<= 1
			continue
		var other: Dictionary = ground.get(tile + d, {})
		if not other.is_empty() and not other.get("bed", false) and not other.get("sprinkler", false):
			if not water_only or int(other["watered"]) == station.day:
				joins |= bit
		bit <<= 1
	return joins


func _soil_piece(joins: int, variant: int) -> Rect2:
	return Rect2((joins % 4) * 24, (joins / 4) * 24 + variant * 96, 24, 24)


func _draw_dug(tile: Vector2i, wet: bool) -> void:
	var dst := Rect2(tile * TILE, Vector2.ONE * TILE)
	if bool(plots[tile].get("sprinkler", false)):
		if art_sprinkler != null:
			draw_texture_rect(art_sprinkler, dst, false)
		else:
			draw_rect(dst.grow(-4 * ART), Color("8a8f96")); draw_rect(dst.grow(-6 * ART), Color("4a9be0"))
		return
	if bool(plots[tile].get("bed", false)):
		if art_bed != null:
			draw_texture_rect(art_bed, dst, false)
		else:
			draw_rect(dst.grow(-ART), Color("5a6a78")); draw_rect(dst.grow(-3 * ART), Color("2e2018"))
		return
	var joins := _joins(tile, false, true)
	if art_tilled != null:
		# Each 16-tile set has different flecks and frayed edges. First
		# join adjacent dug tiles, then the watered portion of the row.
		var variant := ((tile.x * 17) ^ (tile.y * 29) ^ (tile.x >> 2)) & 3
		draw_texture_rect_region(art_tilled, dst, _soil_piece(joins, variant))
		if wet and art_wet != null:
			draw_texture_rect_region(art_wet, dst, _soil_piece(_joins(tile, true, true), variant))
		return
	# The old art: the quarter of a 48-pixel furrow (or watered) cell that falls on this tile, so neighbours
	# join up into one texture, and a lip on every side that meets undug ground.
	var cell: Vector2i = tile / 2
	var v := _variant(cell.x, cell.y)
	var quarter := Vector2((tile.x % 2) * 24, (tile.y % 2) * 24)
	if wet:
		draw_texture_rect_region(WATERED, dst, Rect2(Vector2(frame * ART_CELL, v * ART_CELL) + quarter, Vector2(24, 24)))
	else:
		draw_texture_rect_region(EDGES, dst, Rect2(Vector2(v * ART_CELL, 9 * ART_CELL) + quarter, Vector2(24, 24)))
	var o: Vector2 = dst.position
	if joins & 1 == 0:
		draw_rect(Rect2(o, Vector2(TILE, ART)), LIP); draw_rect(Rect2(o + Vector2(0, ART), Vector2(TILE, ART)), LIP_SHADOW)
	if joins & 4 == 0:
		draw_rect(Rect2(o + Vector2(0, TILE - 2 * ART), Vector2(TILE, ART)), LIP_SHADOW); draw_rect(Rect2(o + Vector2(0, TILE - ART), Vector2(TILE, ART)), LIP)
	if joins & 8 == 0:
		draw_rect(Rect2(o, Vector2(ART, TILE)), LIP); draw_rect(Rect2(o + Vector2(ART, 0), Vector2(ART, TILE)), LIP_SHADOW)
	if joins & 2 == 0:
		draw_rect(Rect2(o + Vector2(TILE - 2 * ART, 0), Vector2(ART, TILE)), LIP_SHADOW); draw_rect(Rect2(o + Vector2(TILE - ART, 0), Vector2(ART, TILE)), LIP)

# ---------------------------------------------------------------- crops

# Painted crops stand in the same depth-sorted layer as people and props, with a translucent foreground
# when the farmer walks between rows (21 Nov). Their sort point is the
# planted tile's foot line, as for a person standing on it. Call after anything changes on the field.
func sync_crops() -> void:
	_at = Vector2.INF
	queue_redraw()
	if station == null or station.actors == null:
		return
	var keep := {}
	for tile in plots:
		var t: Dictionary = plots[tile]
		var stage: int = station.crop_stage(t)
		if stage < 0:
			continue
		var crop: String = str(t["crop"])
		if not crop_art.has(crop):
			crop_art[crop] = _load("res://art/farm/crops/%s.png" % crop)
		var tex: Texture2D = crop_art[crop]
		if tex == null:
			continue                                   # no art: the stand-in is drawn on the ground
		var sp: Sprite2D = crop_sprites.get(tile)
		if sp == null:
			sp = Sprite2D.new()
			sp.centered = false
			sp.region_enabled = true
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.scale = Vector2.ONE * ART
			sp.position = Vector2(tile.x * TILE + 8, tile.y * TILE + 12)
			station.actors.add_child(sp)
			station.area_sprites.append([sp, field_area])
			crop_sprites[tile] = sp
		sp.texture = tex
		# a crop is 24 x 48 a stage; a fruit tree (24 Nov) 48 x 72
		var fw: int = 48 if tex.get_height() > 48 else 24
		var fh: int = tex.get_height()
		sp.offset = Vector2(-fw / 2, -(fh - 6))        # bottom of the picture on the tile's bottom edge
		var frames: int = maxi(1, tex.get_width() / fw)
		if station.tree_bare(t, field_area) and frames > int(station.CROPS[crop]["stages"]) + 1:
			stage = frames - 1                         # the orchard trees' last picture is bare branches
		sp.region_rect = Rect2(mini(stage, frames - 1) * fw, 0, fw, fh)
		if bool(t.get("dead", false)) and _withered == null:
			_withered = ShaderMaterial.new()
			_withered.shader = WITHERED
		sp.material = _withered if bool(t.get("dead", false)) else null
		sp.visible = station.current_area == field_area
		keep[tile] = true
	for tile in crop_sprites.keys():
		if keep.has(tile):
			continue
		var gone: Sprite2D = crop_sprites[tile]
		crop_sprites.erase(tile)
		for i in range(station.area_sprites.size() - 1, -1, -1):
			if station.area_sprites[i][0] == gone:
				station.area_sprites.remove_at(i)
		gone.queue_free()


func _draw_crop(tile: Vector2i, crop: String, stage: int) -> void:
	if not crop_art.has(crop):
		crop_art[crop] = _load("res://art/farm/crops/%s.png" % crop)
	var tex: Texture2D = crop_art[crop]
	if tex != null:
		# One 24 x 48 picture per stage, standing on the bottom of the tile.
		var n: int = maxi(1, tex.get_width() / 24)
		var k: int = mini(stage, n - 1)
		draw_texture_rect_region(tex, Rect2(tile.x * TILE, tile.y * TILE - TILE, TILE, 2 * TILE), Rect2(k * 24, 0, 24, 48))
		return
	# Stand-ins until the crop art arrives, drawn in art pixels (24 to a tile; negative y reaches up).
	var ripe: bool = stage >= int(station.CROPS[crop]["stages"])
	var leaf := Color("5f9a3e")
	var leaf_dark := Color("3d6a2a")
	if stage == 0:
		_px(tile, 9, 14, 2, 2, Color("4a2c18")); _px(tile, 13, 16, 2, 2, Color("4a2c18")); _px(tile, 11, 11, 2, 2, Color("4a2c18"))
		return
	if not ripe:
		var h: int = 3 + stage * 4
		_px(tile, 11, 20 - h, 2, h, leaf_dark)
		_px(tile, 7, 20 - h, 4, 3, leaf); _px(tile, 13, 22 - h, 4, 3, leaf)
		if stage >= 2:
			_px(tile, 6, 23 - h, 4, 3, leaf_dark); _px(tile, 14, 18 - h + 6, 4, 3, leaf)
		return
	match crop:
		"crater_potato":
			_px(tile, 5, 8, 14, 10, leaf); _px(tile, 7, 6, 10, 3, leaf); _px(tile, 6, 14, 12, 4, leaf_dark)
			_px(tile, 6, 18, 5, 4, Color("8c6096")); _px(tile, 13, 19, 5, 3, Color("8c6096")); _px(tile, 7, 18, 2, 1, Color("b48cc0"))
		"moon_wheat":
			for x in [6, 11, 16]:
				_px(tile, x, -2, 2, 22, Color("b79c5a"))
				_px(tile, x - 1, -8, 4, 7, Color("e6d48c")); _px(tile, x, -9, 2, 1, Color("f4e8b4"))
		"star_tomato":
			_px(tile, 5, 2, 14, 18, leaf); _px(tile, 7, 0, 10, 3, leaf_dark); _px(tile, 11, 2, 2, 18, leaf_dark)
			for p in [Vector2i(6, 6), Vector2i(14, 4), Vector2i(9, 12), Vector2i(15, 13), Vector2i(7, 17)]:
				_px(tile, p.x, p.y, 3, 3, Color("d6403c")); _px(tile, p.x, p.y, 1, 1, Color("f08070"))
		_:
			_px(tile, 7, 6, 10, 14, leaf)

func _px(tile: Vector2i, ax: int, ay: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(Vector2(tile * TILE) + Vector2(ax, ay) * ART, Vector2(w, h) * ART), color)

# ---------------------------------------------------------------- herb patches and water

func _draw_cell(cell: Vector2i, row: int) -> void:
	var v := _variant(cell.x, cell.y)
	draw_texture_rect_region(EDGES, Rect2(cell * WORLD_CELL, Vector2i.ONE * WORLD_CELL), Rect2(v * ART_CELL, row * ART_CELL, ART_CELL, ART_CELL))

func _draw_water(cells: Array[Vector2i], tint: Color) -> void:
	for tile in cells:
		var cell := tile / 2
		var variant := ((cell.x * 17) ^ (cell.y * 29)) % 3
		var offset := (tile % 2) * 24
		var src := Rect2(Vector2i(frame, variant) * ART_CELL + offset, Vector2i(24, 24))
		draw_texture_rect_region(PONDS, Rect2(tile * 16, Vector2i(16, 16)), src, tint)

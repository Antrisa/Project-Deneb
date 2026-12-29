extends Node2D
# A reusable portal component: separate frame, sliding leaves, light and approach marker.
const NORTH_CANOPY = preload("res://art/lunar/portal_n_canopy.png")
const NORTH_LEAF = preload("res://art/lunar/portal_n_leaf.png")
const ACCESS_READY = preload("res://art/lunar/door_access_ready.png")
const ACCESS_LOCKED = preload("res://art/lunar/door_access_locked.png")

var facing := "S"
var kind := "shop"
var destination := ""
var title := ""
var facade_width := 0.0
var opening := 0.0:
	set(value):
		opening = clampf(value, 0.0, 1.0)
		queue_redraw()
# Local opening is the only movement permission. Someone else's
# passage just animates the leaves for a player watching from the hall.
var visitor_opening := 0.0:
	set(value):
		visitor_opening = clampf(value, 0.0, 1.0)
		queue_redraw()
var _passing: Tween
var locked := false:
	set(value):
		locked = value
		if value and _passing != null and _passing.is_valid():
			_passing.kill()
			visitor_opening = 0.0
		queue_redraw()
var n_height := 48.0
var s_drop := 0.0          # south-facing doors set into the wall face: how far below the door tile's top the face ends       # north-facing doors: the wall's height on screen, from its top edge to the foot of its face
var pulse := 0.0
var window: Texture2D = preload("res://art/lunar/home.png")
var panel: Texture2D = preload("res://art/lunar/material_2.png")
var metal: Texture2D = preload("res://art/lunar/material_6.png")
# Painted doors: a frame, and leaves that slide into the frame's jambs. Drawn at 2/3 size (24 pixels a tile).
var art := {}
func _art(art_name: String) -> Texture2D:
	if not art.has(art_name):
		art[art_name] = load("res://art/lunar/%s.png" % art_name) if ResourceLoader.exists("res://art/lunar/%s.png" % art_name) else null
	return art[art_name]
# Opening of each painted frame, in the frame picture's own pixels: x from, x to, y from (to the bottom).
# Redrawn 22 Nov at 24 pixels a tile like the rest of the art, so frames are drawn at 2/3 size (ART_K).
# Each frame fills its wall exactly (Zachary, 22 Nov: "flush with walls and ceilings"): south-facing frames cover
# the wall face from its foot (the top of the door tile) up to its lip, side doors the gap in the wall's top.
const APERTURE := {"door_s_frame": [13, 41, 18], "lift_frame": [18, 54, 16]}
const ART_K := 2.0 / 3.0

# Station bays. Their pivot is the centre of the existing threshold.
# The colour of each shutter follows its building. All motion is clipped
# to the clear opening so a sliding panel never paints over a jamb.
var porch: Texture2D
var side_inset := 0
const PORCH_FRAME := Rect2(0, 0, 432, 228)
const SHUTTER := Vector2(436, 0)
const LIGHT_OK := Color("81ffdd")
const LIGHT_OFF := Color("f47869")

func _porch_origin() -> Vector2:
	# Side panels run from y 88 to 127. Their centre belongs on the
	# landing centreline even when the frame is recessed into a wall.
	var pivot := Vector2(216, 108)
	if facing == "S":
		pivot.y = 192
	elif facing == "N":
		pivot.y = 48
	elif facing in ["E", "W"]:
		pivot.x += side_inset if facing == "E" else -side_inset
	return Vector2(0, -8 + s_drop) - pivot * ART_K

# Include the header and the point where the player steps onto the sill.
# Projecting wings and roof scenery don't steal the neighbouring displays.
func points_at_entrance(at: Vector2) -> bool:
	if porch == null:
		return false
	var local := (to_local(at) - _porch_origin()) / ART_K
	match facing:
		"S":
			return Rect2(187, 84, 58, 109).has_point(local)
		"N":
			return Rect2(187, 25, 58, 79).has_point(local)
		_:
			if side_inset > 6:
				# Right-clicking the exterior sill still opens the recessed frame.
				return Rect2(174 if facing == "W" else 198, 74, 60, 75).has_point(local)
			return Rect2(198, 74, 36, 75).has_point(local)

# Stop with the front of the boots on the sill. Freestanding south
# fronts end six units above the normal foot position. Inset frames
# already meet the landing. Keep all four collision probes on the tile.
func sill_step() -> Vector2:
	if porch != null:
		if facing == "S" and s_drop == 0.0:
			return Vector2.UP * 6.0
		if side_inset == 30:
			return Vector2.LEFT * 2.0 if facing == "E" else Vector2.RIGHT * 2.0
	return Vector2.ZERO


func show_passage() -> void:
	if locked or porch == null:
		return
	if _passing != null and _passing.is_valid():
		_passing.kill()
	_passing = create_tween()
	_passing.tween_property(self, "visitor_opening", 1.0, 0.35 * (1.0 - visitor_opening))
	var crossing := (16.0 + sill_step().length()) / preload("res://scripts/player.gd").WALK_SPEED
	_passing.tween_interval(crossing if kind == "lift" else crossing + 0.22)
	_passing.tween_property(self, "visitor_opening", 0.0, 0.35)


func _draw_porch() -> void:
	var slide := maxf(opening, visitor_opening)
	draw_set_transform(_porch_origin(), 0.0, Vector2.ONE * ART_K)
	draw_texture_rect_region(porch, PORCH_FRAME, PORCH_FRAME)
	var indicator: Rect2
	if facing == "S" or facing == "N":
		var top := 130 if facing == "S" else 48
		var width := 18 if facing == "S" else 19
		var height := 50 if facing == "S" else 12
		var shown := roundi(width * (1.0 - slide))
		if shown > 0:
			var size := Vector2(shown, height)
			draw_texture_rect_region(porch, Rect2(Vector2(216 - width, top), size), Rect2(SHUTTER + Vector2(width - shown, 0), size))
			draw_texture_rect_region(porch, Rect2(Vector2(216 + width - shown, top), size), Rect2(SHUTTER + Vector2(width, 0), size))
		indicator = Rect2(204, top - 9, 24, 3) if facing == "S" else Rect2(173, 35, 8, 4)
	else:
		var shown := roundi(40 * (1.0 - slide))
		if shown > 0:
			var size := Vector2(18, shown)
			draw_texture_rect_region(porch, Rect2(Vector2(207, 88), size), Rect2(SHUTTER + Vector2(0, 40 - shown), size))
		indicator = Rect2(211, 76, 10, 4)
	draw_rect(indicator, LIGHT_OFF if locked else LIGHT_OK)
	draw_set_transform(Vector2.ZERO)

# The closed front painted onto a picture of its deck, for the datapad's map.
# k is the picture's pixels per world unit: the fronts are drawn at the size of the baked decks.
func stamp(deck: Image, k: float) -> void:
	if porch == null or not is_equal_approx(k * ART_K, 1.0):
		return
	var art_img := porch.get_image()
	if art_img.is_compressed():
		art_img.decompress()
	art_img.convert(deck.get_format())
	var at := Vector2i(((position + _porch_origin()) * k).round())
	deck.blend_rect(art_img, Rect2i(PORCH_FRAME), at)
	if facing in ["S", "N"]:
		var size := Vector2i(36, 50) if facing == "S" else Vector2i(38, 12)
		var top := 130 if facing == "S" else 48
		deck.blend_rect(art_img, Rect2i(Vector2i(SHUTTER), size), at + Vector2i(216 - size.x / 2, top))
	else:
		deck.blend_rect(art_img, Rect2i(Vector2i(SHUTTER), Vector2i(18, 40)), at + Vector2i(207, 88))


func setup(e: Array, facade: Array = []) -> void:
	position = Vector2(float(e[1])*16+8,float(e[2])*16+16)
	facing = e[6]; title = e[7];destination = e[3];locked = e[8]
	var path := "res://art/lunar/entrances/%s_%s.png" % [e[0], destination]
	if ResourceLoader.exists(path):
		porch = load(path)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if facing in ["E", "W"]:
			# The frame is 36 art pixels wide. Inset six pixels if it
			# replaces a wall tile, another 24 on an exterior landing.
			var wall_rows: Array = preload("res://scripts/map_data.gd").AREAS[e[0]].floor
			var above: String = wall_rows[int(e[2])-1]
			side_inset = 6 if above[int(e[1])] in "#WzZw" else 30
	if facing == "N":
		# Count the wall rows below the door tile: the frame covers the wall from its top to the foot of its face.
		var rows: Array = preload("res://scripts/map_data.gd").AREAS[e[0]].floor
		var x := int(e[1]); var y := int(e[2]) + 1; var below := 0
		while y < rows.size() and String(rows[y][x]) in "#WzZwMN78":
			below += 1; y += 1
		# A thin wall shows its face below its top; a thick block (the promenade's buildings) has no face near the
		# door, so the frame is the usual two tiles plus the door tile there.
		n_height = 32.0 + 16.0 * below if below <= 2 else 48.0
	elif facing == "S":
		# A door whose tile sits in the wall itself (walls on both sides of it), as the lifts, the lounge and the
		# flats do: the wall's face runs down past the door tile, so the frame comes down with it to sit on the floor
		# (30 Nov, Zachary: "doors ... not flush with floor"). One tile for each wall row beside the door.
		var srows: Array = preload("res://scripts/map_data.gd").AREAS[e[0]].floor
		var sx := int(e[1]); var sy := int(e[2]); var k := 0
		while sy + k < srows.size() and sx > 0 and sx + 1 < String(srows[sy + k]).length() \
				and String(srows[sy + k][sx - 1]) in "#WzZwMN78" and String(srows[sy + k][sx + 1]) in "#WzZwMN78":
			k += 1
		s_drop = 16.0 * k
		# A door at the end of a short stretch of wall face (the library, Sesska's, the two residences) sat hard
		# against the roof block beside it, so it looked pushed into the wall (Zachary, 13 Dec). Nudge the frame
		# up to half a tile toward the middle of that stretch; the doorway's tile and path stay where they are.
		var face: String = String(srows[sy - 1]) if sy > 0 else ""
		if porch == null and s_drop == 0.0 and sx < face.length() and String(face[sx]) in "WzZwMN78":
			var a := sx; var b := sx
			while a > 0 and String(face[a - 1]) in "WzZwMN78": a -= 1
			while b + 1 < face.length() and String(face[b + 1]) in "WzZwMN78": b += 1
			if b - a + 1 <= 6:
				position.x += clampf((a + b + 1) * 8.0 - (sx * 16.0 + 8.0), -8.0, 8.0)
	kind = "lift" if destination in ["top","eng"] or "lift" in title.to_lower() else "shop"
	if not facade.is_empty():
		kind = facade[6]
		facade_width = float(facade[4])*16 if facing in ["N","S"] else 0.0
func _process(delta: float) -> void:
	if not visible or porch != null: return
	pulse += delta
	queue_redraw()
func _draw() -> void:
	if porch != null:
		_draw_porch()
		return
	var accent := Color("e9b65f")
	if destination == "medbay": accent = Color("91d8bc")
	elif destination == "fab": accent = Color("e5a56b")
	elif kind == "lift": accent = Color("78d6d0")
	if locked: accent = Color("d47972")
	# Inward-facing north entrances are under the near-side roof; do not paint a
	# south-facing storefront onto the back. Their lit threshold is readable from above.
	if facing == "N":
		# Seen from above as you walk down through it (Zachary, 22 Nov): the posts' tops and the passage floor
		# between them, covering the wall from its top edge to the foot of its face; the door is a slab across the
		# passage whose two halves slide into the posts. The picture is three 24-pixel bands: top, a plain middle
		# stretched to the wall's thickness, bottom.
		var top := -32.0
		var H := n_height
		draw_texture_rect_region(NORTH_CANOPY, Rect2(-24, top, 48, 16), Rect2(0, 0, 72, 24))
		draw_texture_rect_region(NORTH_CANOPY, Rect2(-24, top + 16, 48, H - 32), Rect2(0, 24, 72, 24))
		draw_texture_rect_region(NORTH_CANOPY, Rect2(-24, top + H - 16, 48, 16), Rect2(0, 48, 72, 24))
		var shown := roundf(16.0 * (1.0 - opening))
		var sy := top + 10.0
		if shown > 0.0:
			var lk: float = NORTH_LEAF.get_width() / 16.0
			var source := Rect2(NORTH_LEAF.get_width() - shown * lk, 0, shown * lk, NORTH_LEAF.get_height())
			draw_rect(Rect2(-16, sy + 8, shown, 2), Color(0, 0, 0, 0.25))      # the slab's shadow on the floor
			draw_rect(Rect2(16 - shown, sy + 8, shown, 2), Color(0, 0, 0, 0.25))
			draw_texture_rect_region(NORTH_LEAF, Rect2(-16, sy, shown, 8), source)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
			draw_texture_rect_region(NORTH_LEAF, Rect2(-16, sy, shown, 8), source)
			draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(-10, top + H - 8, 20, 1), accent)
		draw_texture_rect(ACCESS_LOCKED if locked else ACCESS_READY, Rect2(-22, top + 2, 4, 2), false)
		return
	if facing in ["E","W"]:
		var side := -1.0 if facing == "W" else 1.0
		var jamb := _art("door_side_frame")
		var slide := _art("door_side_leaf")
		if jamb != null and slide != null:
			# The picture faces right (an east-facing door); mirrored for a west-facing one.
			draw_set_transform(Vector2.ZERO,0.0,Vector2(side,1.0))
			# Fills the gap in the wall's top: the tile above the door tile and the door tile's own top half.
			var h := 26.0*(1.0-opening)
			if h>0.5:
				draw_texture_rect_region(slide,Rect2(-6,-29,12,h),Rect2(0,0,slide.get_width(),h*slide.get_height()/26.0))
			draw_texture_rect(jamb,Rect2(-8,-32,16,32),false)
			draw_rect(Rect2(5,-28,1,24),accent)
			draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
			return
		draw_rect(Rect2(-8,-40,16,40),Color("333e50"))
		draw_rect(Rect2(-5,-36,10,34*(1.0-opening)),Color("a69d8d"))
		draw_rect(Rect2(side*8-1,-36,2,30),accent)
		return
	# (The old painted facade strips that ran along the shop's wall here are gone: the baked walls are the facade.)
	var frame_name := "lift_frame" if kind == "lift" else "door_s_frame"
	var frame := _art(frame_name)
	var leaf_art := _art("lift_leaf" if kind == "lift" else "door_s_leaf")
	if frame != null and leaf_art != null:
		_painted_door(frame,frame_name,leaf_art,accent)
		return
	var half := 16.0 if kind in ["major","lift"] else 12.0
	draw_style_box(frame_style(),Rect2(-half-5,-42,half*2+10,44))
	draw_rect(Rect2(-half,-36,half*2,36),Color("263440"))
	# Shallow lit vestibule is visible through independently moving leaves.
	draw_rect(Rect2(-half+2,-32,half*2-4,30),Color("686b62"))
	draw_rect(Rect2(-half+2,-3,half*2-4,3),Color("d7ba8a"))
	var leaf := floorf(half*(1.0-opening))
	if leaf>0:
		draw_texture_rect_region(metal,Rect2(-half,-35,leaf,34),Rect2(0,0,leaf*2,64))
		draw_texture_rect_region(metal,Rect2(half-leaf,-35,leaf,34),Rect2(32,0,leaf*2,64))
		draw_rect(Rect2(-half+leaf-2,-24,1,12),accent)
		draw_rect(Rect2(half-leaf+1,-24,1,12),accent)
	draw_rect(Rect2(-half+1,-39,half*2-2,2),accent.lightened(0.08*sin(pulse*2)))
	draw_rect(Rect2(-half-2,1,half*2+4,3),Color("a29b8a"))
	icon(Vector2(0,-51),accent)
func frame_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=Color("c0ad99");s.border_color=Color("474958");s.set_border_width_all(2);s.set_corner_radius_all(4)
	return s
func icon(at: Vector2, color: Color) -> void:
	draw_rect(Rect2(at-Vector2(10,7),Vector2(20,14)),Color("394557"))
	if destination == "medbay":
		draw_rect(Rect2(at-Vector2(2,5),Vector2(4,10)),color);draw_rect(Rect2(at-Vector2(5,2),Vector2(10,4)),color)
	elif destination in ["mess","bar"]:
		draw_arc(at+Vector2(0,-1),6,0,PI,8,color,2);draw_line(at+Vector2(-6,-1),at+Vector2(6,-1),color,1)
		draw_line(at+Vector2(-2,-5),at+Vector2(-1,-3),color,1)
	elif kind=="lift":
		draw_polyline(PackedVector2Array([at+Vector2(-6,1),at+Vector2(-3,-3),at+Vector2(0,1)]),color,1)
		draw_polyline(PackedVector2Array([at+Vector2(1,-1),at+Vector2(4,3),at+Vector2(7,-1)]),color,1)
	elif destination=="fab":
		draw_arc(at,5,0,TAU,8,color,2);draw_line(at+Vector2(-7,0),at+Vector2(7,0),color,1)
	else:
		draw_rect(Rect2(at-Vector2(5,4),Vector2(10,8)),color,false,1);draw_line(at+Vector2(0,-4),at+Vector2(0,4),color,1)
# A painted doorway: dark opening, two leaves sliding apart into the jambs, then the frame over them.
# The frame stands on the door tile's bottom edge, centred on it, at half size.
func _painted_door(frame: Texture2D,frame_name: String,leaf_art: Texture2D,accent: Color) -> void:
	var fw := frame.get_width()*ART_K
	var fh := frame.get_height()*ART_K
	var top_left := Vector2(-fw*0.5,-16.0-fh+s_drop)      # bottom on the wall face's foot
	var ap: Array = APERTURE[frame_name]
	var ax0: float = top_left.x+ap[0]*ART_K
	var ax1: float = top_left.x+ap[1]*ART_K
	var ay0: float = top_left.y+ap[2]*ART_K
	var ay1 := -16.0+s_drop
	draw_rect(Rect2(ax0,ay0,ax1-ax0,ay1-ay0),Color("263440"))
	draw_rect(Rect2(ax0+1,ay1-3,ax1-ax0-2,2),Color("d7ba8a"))
	var half := (ax1-ax0)*0.5
	var shown := floorf(half*(1.0-opening))
	if shown>0.5:
		var src_w := shown*2.0*leaf_art.get_width()/(half*2.0)
		var src := Rect2(leaf_art.get_width()-src_w,0,src_w,leaf_art.get_height())
		draw_texture_rect_region(leaf_art,Rect2(ax0,ay0,shown,ay1-ay0),src)
		draw_set_transform(Vector2.ZERO,0.0,Vector2(-1,1))
		draw_texture_rect_region(leaf_art,Rect2(-ax1,ay0,shown,ay1-ay0),src)
		draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
	draw_texture_rect(frame,Rect2(top_left,Vector2(fw,fh)),false)
	draw_rect(Rect2(ax0+2,ay0-1,ax1-ax0-4,1),accent.lightened(0.08*sin(pulse*2)))
	if kind != "lift":
		small_icon(Vector2(0,top_left.y+6),accent)      # on the sign panel in the header, not on the roof above
# The shop's sign, small enough for the panel in the door frame's header (16 x 8).
func small_icon(at: Vector2, color: Color) -> void:
	if destination == "medbay":
		draw_rect(Rect2(at-Vector2(1,3),Vector2(2,6)),color);draw_rect(Rect2(at-Vector2(3,1),Vector2(6,2)),color)
	elif destination in ["mess","bar"]:
		draw_arc(at+Vector2(0,-1),3.5,0,PI,8,color,1);draw_line(at+Vector2(-4,-1),at+Vector2(4,-1),color,1)
	elif destination=="fab":
		draw_arc(at,2.5,0,TAU,8,color,1);draw_line(at+Vector2(-5,0),at+Vector2(5,0),color,1)
	else:
		draw_rect(Rect2(at-Vector2(3,2),Vector2(6,4)),color,false,1);draw_line(at+Vector2(0,-2),at+Vector2(0,2),color,1)

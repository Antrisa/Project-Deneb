extends RefCounted
## Composes the pilot on the same 16 × 32 grid as the residents. The older
## atlas size remains the public interface for saves, portraits and pair scenes.
const Poses = preload("res://scripts/player_poses.gd")
const CELL := Vector2i(16, 32)
const STRIP := Vector2i(64, 32)
const ROW := Rect2i(Vector2i.ZERO, STRIP)
const PATH := "res://art/player/pilot.png"
const GROUPS := ["hairColor", "topColor", "bottomColor", "skinColor", "eyeColor"]
const BOOTS := ["work_boots", "survey_boots", "aegis_greaves", "sunstride_boots"]
# A wide stance, a shift of weight into the swing and a bent-knee reach.
const STANCE := [-1,-1,-1,-1,-1, 0,0,1,-1,0,1,1,2,-1,0,0,0,-1,-1,-1]
enum { HALF = 5, BLINK, BREATH, SQUINT, GLANCE, CHECK, TAP, SIT, SIT_BLINK, SIT_BREATH,
	RELEASE, BITE, CHEW, GULP, SMILE, RUN, RUN_CONTACT_B, RUN_PASS_A, RUN_PASS_B, ROWS }
const PARTS_SIZE := Vector2i(640, 29 * 32)

class WalkSheet extends ImageTexture:
	var motion: Texture2D

var _parts: Image
var _current: Array = []
var _extra: Image
var _palette: Array = []
var _combination := Vector3i(-1, -1, -1)


# The new dye masks encode a five-tone index in blue on each fabric
# and skin pixel. Check the format independently of the character design.
static func matches(masks: Dictionary) -> bool:
	if masks.faces.get_size() != Vector2i(96, 2400):
		return false
	for mask: Image in masks.values():
		var indexed := false
		for y in 48:
			for x in 24:
				var sample := mask.get_pixel(x, y)
				if sample.a8 == 0 or (sample.r8 == 0 and sample.g8 == 0):
					continue
				if sample.b8 < 128 or sample.b8 > 132:
					return false
				indexed = true
				break
			if indexed:
				break
		if not indexed:
			return false
	return true


func _init(parts: Image) -> void:
	_parts = parts


static func _ramp(group: int, color: Color) -> Array:
	var rgb := Vector3(color.r8, color.g8, color.b8)
	var v := color.v
	if group == 3:
		return [rgb.lerp(Vector3(57,15,51), .86), rgb.lerp(Vector3(107,28,70), .67),
			rgb.lerp(Vector3(208,47,85), .40), rgb.lerp(Vector3(255,172,151), .16),
			rgb.lerp(Vector3(255,246,239), .11 + .58 * v)]
	if group == 4:
		return [rgb.lerp(Vector3(36,44,65), .05), rgb.lerp(Vector3(148,255,229), .24),
			rgb.lerp(Vector3(27,13,41), .83)]
	var hair := group == 0
	var legs := group == 2
	var base := rgb * (0.89 if v > .83 else 1.0) + Vector3(.68,.54,.82) * maxf(0, 54.0 - v*255.0)
	var cool := maxf(0, 1.0-3.0*v)
	var glow := Vector3(255,146,105).lerp(Vector3(119,121,172), cool) if hair else Vector3(165,247,247)
	var shine := Vector3(255,219,145).lerp(Vector3(124,141,198), cool) if hair else Vector3(219,255,250)
	return [base.lerp(Vector3(29,14,52), .85), base.lerp(Vector3(41,22,67), .5), base,
		base.lerp(Vector3(208,171,221) if legs else glow, .48 if hair else .29 if legs else .39),
		base.lerp(shine, .76 if hair else .64)]


func _colors(look: Dictionary) -> void:
	var values := []
	for key in GROUPS:
		values.append(look[key])
	if values == _current:
		return
	_current = values
	_extra = null
	_palette.clear()
	for i in GROUPS.size():
		var colors: Array[Vector3i] = []
		for tone: Vector3 in _ramp(i,Color.html(values[i])):
			colors.append(Vector3i(tone.round()))
		_palette.append(colors)


# The paired mask uses the main, skin and eye channels. An opaque indexed
# extra instead stores (1, material, stop). Unmarked details keep their ink.
func tint(image: Image, look: Dictionary, mask: Image = null, group: int = 0) -> Image:
	_colors(look)
	var px := image.get_data()
	var mk := mask.get_data() if mask != null else PackedByteArray()
	var i := 0
	var end := px.size()
	while i < end:
		if px[i+3] != 0:
			var mat := -1
			var stop := 0
			if mask == null:
				if px[i] == 1:
					mat = px[i+1]
					stop = px[i+2]
			elif mk[i+3] != 0:
				mat = group if mk[i] != 0 else 3 if mk[i+1] != 0 else 4
				stop = px[i] if mat == 4 else mk[i+2] - 128
			if mat >= 0:
				var c: Vector3i = _palette[mat][stop]
				px[i] = c.x
				px[i+1] = c.y
				px[i+2] = c.z
		i += 4
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, px)


# Only the currently selected clothes need to be coloured. No drawing or
# recolouring runs on the frame loop.
func _extras(look: Dictionary, worn: Dictionary) -> Image:
	_colors(look)
	var boot := BOOTS.find(str(worn.get("worn_boots", "")))
	var combo := Vector3i(look.tops, look.bottoms, boot)
	if _extra != null and _combination == combo:
		return _extra
	_combination = combo
	var sheet := Image.create_empty(64, 28*32, false, Image.FORMAT_RGBA8)
	var block := Rect2i(64*int(look.bottoms), 0, 64, 4*32)
	sheet.blit_rect(_parts, block, Vector2i.ZERO)
	if boot >= 0:
		sheet.blend_rect(_parts, Rect2i(boot*64, 4*32, 64, 4*32), Vector2i.ZERO)
	sheet.blit_rect(_parts, Rect2i(64*int(look.tops), 8*32, 64, 8*32), Vector2i(0, 4*32))
	for i in 8:
		sheet.blit_rect(_parts, Rect2i(i*64, 16*32, 64, 32), Vector2i(0, (12+i)*32))
	# Rows 20–23 are the selected running legs. Rows 24–27 are the bent sleeves.
	sheet.blit_rect(_parts, Rect2i(64*int(look.bottoms), 17*32, 64, 4*32), Vector2i(0, 20*32))
	if boot >= 0:
		sheet.blend_rect(_parts, Rect2i(64*boot, 21*32, 64, 4*32), Vector2i(0, 20*32))
	sheet.blit_rect(_parts, Rect2i(64*int(look.tops), 25*32, 64, 4*32), Vector2i(0, 24*32))
	_extra = tint(sheet, look)
	return _extra



static func native(source: Image) -> Image:
	var im := source.duplicate() as Image
	im.resize(im.get_width()*2/3, im.get_height()*2/3, Image.INTERPOLATE_NEAREST)
	return im


# Mirror the rounding of half pixels about each face, so one iris cannot
# become twice as wide as the other in the larger legacy portraits.
static func portrait(source: Image) -> Image:
	var im := source.duplicate() as Image
	var w := im.get_width()*3/2
	var h := im.get_height()*3/2
	im.resize(w, h, Image.INTERPOLATE_NEAREST)
	var copy := im.duplicate() as Image
	for x in range(0,w,24):
		for col in [13,16,19,22]:
			im.blit_rect(copy, Rect2i(x+col-1,0,1,h), Vector2i(x+col,0))
	for y in range(0,h,48):
		im.blit_rect(im, Rect2i(0,y+15,w,1), Vector2i(0,y+16))
	return im


static func _paste(out: Image, at: Vector2i, layer: Image, start: Vector2i, shift := Vector2i.ZERO) -> void:
	var rect := Rect2i(start+(-shift).max(Vector2i.ZERO), CELL-shift.abs())
	out.blend_rect(layer, rect, at+shift.max(Vector2i.ZERO))


# The pose list references legs, expression, torso and a vertical breath offset
# in the selected native layers. The hair and any headgear follow the face.
func walk(look: Dictionary, worn: Dictionary, layers: Array) -> WalkSheet:
	var tex := WalkSheet.new()
	var standard: Image = layers[0].duplicate()
	for i in range(1,4):
		standard.blend_rect(layers[i], Rect2i(Vector2i.ZERO,standard.get_size()), Vector2i.ZERO)
	tex.set_image(standard)
	var sheet := Image.create_empty(64, ROWS*32, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(native(standard), Rect2i(0,0,64,160), Vector2i.ZERO)
	var legs := native(layers[0].get_region(Rect2i(0,0,96,48)))
	var shirt := native(layers[2].get_region(Rect2i(0,0,96,48)))
	var hair := native(layers[3].get_region(Rect2i(0,0,96,48)))
	var parts := _extras(look, worn)
	var expressions := [1,2,0,2,3,3,3,0,2,0,4,5,6,7,5]
	var arms := [-1,-1,-1,-1,5,6,7,4,4,4,8,9,10,11,-1]
	for k in RUN-5:
		var row := k+5
		var seated := row >= SIT and row <= SIT_BREATH
		var lift := -1 if row in [BREATH,SQUINT,SIT_BREATH,RELEASE] else 1 if row in [GULP,TAP] else 0
		var at := Vector2i(0,row*32)
		var origin := at+Vector2i(0,lift)
		if seated:
			sheet.blit_rect(parts, Rect2i(0,3*32,64,32), at)
		else:
			sheet.blit_rect(legs, ROW, at)
		sheet.blend_rect(parts, Rect2i(0,(12+expressions[k])*32,64,32), origin)
		if arms[k] == -1:
			sheet.blend_rect(shirt, ROW, origin)
		else:
			sheet.blend_rect(parts, Rect2i(0,arms[k]*32,64,32), origin if seated else at)
		sheet.blend_rect(hair, ROW, origin)
	var target := Vector2i(0, RUN*32)
	var steps := Rect2i(0, 32, 64, 4*32)
	sheet.blit_rect(parts, Rect2i(0, 20*32, 64, 4*32), target)
	sheet.blend_rect(native(layers[1]), steps, target)
	sheet.blend_rect(parts, Rect2i(0, 24*32, 64, 4*32), target)
	sheet.blend_rect(native(layers[3]), steps, target)
	tex.motion = ImageTexture.create_from_image(sheet)
	return tex


func actions(look: Dictionary, worn: Dictionary, layers: Array, stencil: Image) -> Poses.ActionSheet:
	var legs := native(layers[0])
	var face := native(layers[1])
	var tops := native(layers[2])
	var hair := native(layers[3])
	var foreground := native(stencil.get_region(Rect2i(int(look.tops)*96,0,96,48*Poses.COUNT)))
	var parts := _extras(look, worn)
	var sheet := Image.create_empty(64,32*Poses.COUNT,false,Image.FORMAT_RGBA8)
	var arms := Image.create_empty(64,32*Poses.WATER_ROWS.size(),false,Image.FORMAT_RGBA8)
	var aim := Image.create_empty(64,4*32,false,Image.FORMAT_RGBA8)
	for row in Poses.COUNT:
		var stance: int = STANCE[row]
		var start := Vector2i(0,row*32)
		var walk_row := row if row < Poses.GRIP else 0
		var src := Vector2i(0,walk_row*32)
		var win := Rect2i(start,STRIP)
		if row != Poses.BRACE:
			if stance >= 0:
				sheet.blit_rect(parts,Rect2i(0,stance*32,64,32),start)
			else:
				sheet.blit_rect(legs,Rect2i(src,STRIP),start)
		for d in 4:
			var col := Vector2i(d*16,0)
			var head := Poses.head_offset(row,d).sign()
			if row == Poses.REACH and d != 1:
				head.y = 2
			_paste(sheet, start+col, face, src+col, head)
			_paste(sheet, start+col, tops, start+col)
			_paste(sheet, start+col, hair, src+col, head)
		sheet.blit_rect_mask(tops, foreground, win, start)
		var water := Poses.WATER_ROWS.find(row)
		if water >= 0:
			arms.blit_rect_mask(tops, foreground, win, Vector2i(0,water*32))
		if row == Poses.BRACE:
			var brace := sheet.get_region(win)
			sheet.blit_rect(parts, Rect2i(0,0,64,32),start)
			sheet.blend_rect(brace,ROW,start)
			for i in 4:
				aim.blit_rect(legs,Rect2i(0,(i+1)*32,64,32),Vector2i(0,i*32))
				var y := i*32+int(i<2)
				aim.blend_rect(brace, ROW, Vector2i(0,y))
				# Keep long coat hems in the same place when the player aims.
				aim.blit_rect(sheet, Rect2i(0,(i+1)*32+25,64,7), Vector2i(0,i*32+25))
	var tex := Poses.ActionSheet.new()
	tex.set_image(portrait(sheet))
	tex.watering_arms = ImageTexture.create_from_image(portrait(arms))
	tex.aim_walk = ImageTexture.create_from_image(portrait(aim))
	return tex


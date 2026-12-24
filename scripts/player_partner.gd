extends RefCounted
## The player half of the paired animation, shared by all partners.
## The standing face has three-pixel eyes on native rows 16 through 18.
const PilotMotion = preload("res://scripts/pilot_motion.gd")
const PilotArt = preload("res://scripts/pilot_art.gd")


static func _pilot_blink(walking: Texture2D, view: int, hair: Image) -> Image:
	var motion := PilotMotion.walk_texture(walking)
	if motion == null:
		return null
	var cell := Rect2i(view * 16, PilotArt.BLINK * 32, 16, 32)
	var closed := PilotArt.portrait(motion.get_image().get_region(cell))
	# The two design pixels of each eye occupy three columns here. Centre
	# the painted lid on row 17 and keep the player's own cheek and fringe.
	for start in [[7, 14], [], [6], [15]][view]:
		for x in range(start, start + 3):
			var skin := closed.get_pixel(x, 17)
			var lid := closed.get_pixel(x, 18)
			_eye_pixel(closed, hair, x, 16, skin)
			_eye_pixel(closed, hair, x, 17, lid)
			_eye_pixel(closed, hair, x, 18, skin)
	return closed


static func _eye_pixel(im: Image, hair: Image, x: int, y: int, color: Color) -> void:
	if im.get_pixel(x,y).a > 0.8 and (hair == null or hair.get_pixel(x,y).a < 0.5):
		im.set_pixel(x,y,color)

static func _closed_eyes(im: Image, view: int, hair: Image) -> void:
	if view == 1:
		return
	var centers: Array = [9, 14] if view == 0 else [7 if view == 2 else 16]
	for e in centers:
		var x := int(e)
		var toward := 1 if x < 12 else -1
		var skin := im.get_pixel(x+toward,18)
		var brow := im.get_pixel(x,15)
		if skin.a < 0.8 or brow.a < 0.8:
			continue
		# Eye geometry comes from the shared face. Hair laid over an eye keeps its own pixels.
		var outer := x - toward
		for y in range(16,19):
			_eye_pixel(im,hair,x,y,skin)
			_eye_pixel(im,hair,outer,y,skin)
		_eye_pixel(im,hair,x,17,brow)
		_eye_pixel(im,hair,outer,17,brow)

static func _hair_front(hair_index: int, view: int, rows: int) -> Image:
	const PATH := "res://art/player/hair.png"
	if hair_index < 0 or not ResourceLoader.exists(PATH):
		return null
	var texture := load(PATH) as Texture2D
	var layers := texture.get_image()
	if layers == null:
		return null
	if layers.is_compressed() and layers.decompress() != OK:
		return null
	var width := layers.get_width()/4
	var stride := width * 2 * rows
	if width < 1 or rows not in [3, 5] or layers.get_height() % stride != 0:
		return null
	var part := layers.get_region(Rect2i(view*width,clampi(hair_index, 0, layers.get_height() / stride - 1) * stride,width,width*2))
	if width != 24:
		part.resize(24,48,Image.INTERPOLATE_NEAREST)
	return part

static func partner_atlas(walking: Texture2D, view: int, hair_index: int = -1) -> ImageTexture:
	if walking == null:
		return null
	var source := walking.get_image()
	if source == null or source.is_empty():
		return null
	if source.is_compressed() and source.decompress() != OK:
		return null
	var fw := int(source.get_width()/4)
	var fh := 2*fw
	if fw < 1 or source.get_height() < fh:
		return null
	var count := int(source.get_height()/fh)
	var result := Image.create_empty(36*8,48,false,Image.FORMAT_RGBA8)
	var hair := _hair_front(hair_index, view, count)
	var blink := _pilot_blink(walking, view, hair)
	var max_shift: Array = [0,0,1,2,2,2,1,0]
	for k in 8:
		var walk_row := (1 if k == 1 else 2 if k == 6 else 0) if count >= 3 else 0
		var cell := source.get_region(Rect2i(view*fw,walk_row*fh,fw,fh))
		if fw != 24:
			cell.resize(24,48,Image.INTERPOLATE_NEAREST)
		cell.convert(Image.FORMAT_RGBA8)
		if k in [3,4,5]:
			if blink != null:
				cell = blink
			else:
				_closed_eyes(cell,view,hair)
		for y in 48:
			var weight := clampf((36.0-y)/14.0,0,1)
			var lean := roundi(float(max_shift[k])*weight)
			var sx := -lean if view == 2 else lean if view == 3 else 0
			var sy := clampi(y-(roundi(lean*0.5) if view==0 else -roundi(lean*0.5) if view==1 else 0),0,47)
			result.blit_rect(cell, Rect2i(0,sy,24,1),Vector2i(k*36+6+sx,y))
	return ImageTexture.create_from_image(result)

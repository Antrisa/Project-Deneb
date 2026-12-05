extends Node2D
## A one-shot paired animation. Both characters keep their actual positions for movement,
## collisions and saves. Only their rendered poses step in, meet and ease back out.
signal finished
const Frames: SpriteFrames = preload("res://art/ixali/ixali_animations.tres")
const Resident = preload("res://scripts/ixali_resident.gd")
const FACES := ["d", "u", "l", "r"]
const OPPOSITE := [1, 0, 3, 2]
const ART_SCALE := 2.0 / 3.0
const APPROACH := [0.0, 0.28, 0.72, 0.96, 1.0, 0.96, 0.43, 0.0]
# Delta between foot origins at face contact, measured in native art pixels.
const CONTACT := [Vector2(10, 7), Vector2(-10, -7), Vector2(-18, 0), Vector2(18, 0)]

var _resident: Sprite2D
var _player: Node2D
var _resident_sprite: Sprite2D
var _heart_sprite: Sprite2D
var _partner_sprite: Sprite2D
var _resident_visible := true
var _player_visible := true
var _was_in_scene := false
var _playing := false
var _elapsed := 0.0
var _duration := 0.0
var _art: SpriteFrames = Frames
var _contact := Vector2.ZERO
var _track: StringName
var _facing := 0
var _start_f := Vector2.ZERO
var _start_p := Vector2.ZERO
var _key_starts: Array[float] = []

static func facing_for(delta: Vector2) -> int:
	if absf(delta.x) > absf(delta.y):
		return 2 if delta.x < 0.0 else 3
	return 1 if delta.y < 0.0 else 0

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
		var brow := im.get_pixel(x,13)
		if skin.a < 0.8 or brow.a < 0.8:
			continue
		# Eye geometry comes from the shared face. Hair laid over an eye keeps its own pixels.
		var outer := x - toward
		for y in range(14,17):
			_eye_pixel(im,hair,x,y,skin)
			_eye_pixel(im,hair,outer,y,skin)
		_eye_pixel(im,hair,x,15,brow)
		_eye_pixel(im,hair,outer,15,brow)

static func _hair_front(hair_index: int, view: int) -> Image:
	const PATH := "res://art/player/hair.png"
	if hair_index < 0 or not ResourceLoader.exists(PATH):
		return null
	var texture := load(PATH) as Texture2D
	var layers := texture.get_image()
	if layers == null:
		return null
	var width := layers.get_width()/4
	var stride := layers.get_height()/10
	if width < 1 or stride < width*2:
		return null
	var part := layers.get_region(Rect2i(view*width,clampi(hair_index,0,9)*stride,width,width*2))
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
	var hair := _hair_front(hair_index, view)
	var max_shift: Array = [0,0,1,2,2,2,1,0]
	for k in 8:
		var walk_row := (1 if k == 1 else 2 if k == 6 else 0) if count >= 3 else 0
		var cell := source.get_region(Rect2i(view*fw,walk_row*fh,fw,fh))
		if fw != 24:
			cell.resize(24,48,Image.INTERPOLATE_NEAREST)
		cell.convert(Image.FORMAT_RGBA8)
		if k in [3,4,5]:
			_closed_eyes(cell,view,hair)
		for y in 48:
			var weight := clampf((36.0-y)/14.0,0,1)
			var lean := roundi(float(max_shift[k])*weight)
			var sx := -lean if view == 2 else lean if view == 3 else 0
			var sy := clampi(y-(roundi(lean*0.5) if view==0 else -roundi(lean*0.5) if view==1 else 0),0,47)
			result.blit_rect(cell, Rect2i(0,sy,24,1),Vector2i(k*36+6+sx,y))
	return ImageTexture.create_from_image(result)

func begin(player_actor, resident_actor, requested_facing := -1, hair_index := -1) -> bool:
	if _playing or not is_instance_valid(player_actor) or not is_instance_valid(resident_actor):
		return false
	var walking: Texture2D = player_actor.front_sheet()
	if walking == null:
		return false
	_player = player_actor
	_resident = resident_actor
	var fw := walking.get_width()/4
	var original: Sprite2D = player_actor._sprite
	var foot_p := original.to_global(Vector2(fw/2.0,fw*2))
	var foot_f := resident_actor.global_position as Vector2
	_facing = requested_facing if requested_facing in [0,1,2,3] else facing_for(foot_p-foot_f)
	if resident_actor.has_method("animation_frames"):
		_art = resident_actor.animation_frames()
	_contact = resident_actor.kiss_contact(_facing) if resident_actor.has_method("kiss_contact") else CONTACT[_facing]
	var peer := partner_atlas(walking,OPPOSITE[_facing],hair_index)
	if peer == null:
		return false
	_track = StringName("kiss_"+str(FACES[_facing]))
	global_position = (foot_p+foot_f)/2.0
	_start_f = to_local(foot_f)/ART_SCALE
	_start_p = to_local(foot_p)/ART_SCALE
	_key_starts.clear()
	_duration = 0.0
	for k in _art.get_frame_count(_track):
		_key_starts.append(_duration)
		_duration += _art.get_frame_duration(_track,k)/_art.get_animation_speed(_track)
	_resident_sprite = Sprite2D.new()
	_partner_sprite = Sprite2D.new()
	_partner_sprite.texture = peer
	_partner_sprite.hframes = 8
	_resident_sprite.modulate = _resident.modulate
	_partner_sprite.modulate = original.modulate
	for actor in [_resident_sprite,_partner_sprite] if _facing==0 else [_partner_sprite,_resident_sprite]:
		actor.centered=false
		actor.offset=Vector2(-18,-48)
		actor.scale=Vector2.ONE*ART_SCALE
		actor.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(actor)
	_heart_sprite = Sprite2D.new()
	_heart_sprite.texture = preload("res://art/ixali/kiss_heart.png")
	_heart_sprite.centered = false
	_heart_sprite.offset = Vector2(-3,-5)
	_heart_sprite.scale = Vector2.ONE*ART_SCALE
	_heart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_heart_sprite)
	_resident_visible = _resident.visible
	_player_visible = _player.visible
	_was_in_scene = _resident.get("in_scene")
	_resident.set("in_scene",true)
	_resident.hide()
	_player.hide()
	_elapsed = 0.0
	_playing = true
	show_time(0.0)
	return true

func show_time(seconds: float) -> void:
	var k := Resident.key_at(_track, seconds, _art)
	var span := _art.get_frame_duration(_track,k)/_art.get_animation_speed(_track)
	var phase := clampf((seconds-_key_starts[k])/span,0,1)
	var weight := lerpf(APPROACH[k],APPROACH[mini(k+1,7)],smoothstep(0,1,phase))
	if k == 4:
		weight = 1.0
	var goal: Vector2 = _contact
	var mid := (_start_f+_start_p)/2
	_resident_sprite.position = (_start_f.lerp(mid-goal*0.5,weight)-_start_f).round()*ART_SCALE+_start_f*ART_SCALE
	_partner_sprite.position = (_start_p.lerp(mid+goal*0.5,weight)-_start_p).round()*ART_SCALE+_start_p*ART_SCALE
	_resident_sprite.texture = _art.get_frame_texture(_track,k)
	_partner_sprite.frame = k
	_heart_sprite.visible = k in [4,5]
	_heart_sprite.position = Vector2((_resident_sprite.position.x+_partner_sprite.position.x)*0.5,
		minf(_resident_sprite.position.y,_partner_sprite.position.y) - (44 + int(k == 5)*2)*ART_SCALE).snapped(Vector2.ONE*ART_SCALE)

func _process(delta: float) -> void:
	if not _playing:
		return
	if not is_instance_valid(_player) or not is_instance_valid(_resident) or not _player.is_inside_tree() or not _resident.is_inside_tree():
		finish()
		return
	_elapsed += delta
	if _elapsed >= _duration:
		finish()
	else:
		show_time(_elapsed)

func _restore() -> void:
	_playing = false
	if is_instance_valid(_player):
		_player.visible = _player_visible
	if is_instance_valid(_resident):
		_resident.set("in_scene",_was_in_scene)
		_resident.visible = _resident_visible

func finish() -> void:
	if _playing:
		_restore()
		hide()
		finished.emit()
	queue_free()

func _exit_tree() -> void:
	if _playing:
		_restore()
		finished.emit()

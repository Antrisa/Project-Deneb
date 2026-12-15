extends SceneTree

const ID := "nub_drawing"
const EVENT := "nub_8"
const DISPLAY := "res://art/lunar/nub_drawing.png"
const DETAIL := "res://art/portrait_framed.png"
const LEGACY_POSE := "res://art/nub_framed_gift.png"
const NATIVE_POSE := "res://art/nub/present_frame.png"
const SPOT := Vector2i(6,6)
var failures: Array[String] = []
var saves: String


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)


func travel(s, area: String, tile: Vector2i) -> void:
	s._go_to(area,tile,false)
	s._event_area=s.current_area


func showing_picture(s) -> bool:
	var tex: Texture2D=s.dialogue._portrait_tex
	return tex!=null and tex.resource_path==DETAIL and tex.get_size()==Vector2(128,128)


# Find the 11 x 8 frame by its nine-pixel rails and two sides. This
# follows the gift in every pose without tying it to one skin palette.
func framed_art(cell: Image) -> Rect2i:
	for y in range(cell.get_height() - 7):
		for x in range(cell.get_width() - 10):
			var trim := cell.get_pixel(x + 1, y)
			if trim.a == 0 or cell.get_pixel(x + 1, y + 7) != trim:
				continue
			var ok := true
			for i in range(1, 10):
				if cell.get_pixel(x + i, y) != trim or cell.get_pixel(x + i, y + 7) != trim:
					ok = false
					break
			if not ok:
				continue
			for i in range(1, 6):
				if cell.get_pixel(x, y + i) != trim or cell.get_pixel(x + 10, y + i) != trim:
					ok = false
					break
			if ok:
				var colors := {}
				for dx in range(1, 10):
					for dy in range(1, 7):
						var c := cell.get_pixel(x + dx, y + dy)
						if c.a > 0:
							colors[c] = true
				if colors.size() >= 6:
					return Rect2i(x, y, 11, 8)
	return Rect2i()


# Measure the actual picture pixels against the player's current animation frame.
func hand_visible(nub: Sprite2D, player_sprite: Sprite2D) -> bool:
	var row: Image=nub.texture.get_image()
	var stock: Image=load("res://art/npc_nub_event.png").get_image()
	var body: Image=player_sprite.texture.get_image()
	var w:=row.get_width()/nub.hframes
	var cell:=Vector2i(body.get_width()/player_sprite.hframes,body.get_height()/player_sprite.vframes)
	var player_origin:=player_sprite.frame_coords*cell
	var known:=0
	var native := nub.texture.resource_path == NATIVE_POSE
	var height := row.get_height()/nub.vframes
	var frame := Rect2i()
	if native:
		var size := Vector2i(w, height)
		frame = framed_art(row.get_region(Rect2i(nub.frame_coords * size, size)))
		if not frame.has_area(): return false
	for y in height:
		for x in w:
			var atlas_x:=nub.frame_coords.x*w+x
			var pixel:=row.get_pixel(atlas_x,nub.frame_coords.y*height+y)
			if pixel.a<=0.0: continue
			if native:
				if not frame.has_point(Vector2i(x,y)): continue
				# The four clear corners show either clothing or background.
				var p := Vector2i(x,y) - frame.position
				if p.x in [0, 10] and p.y in [0, 7]: continue
			elif pixel==stock.get_pixel(atlas_x,4*48+y): continue
			known+=1
			var nx:=w-1-x if nub.flip_h else x
			var point:=nub.to_global(nub.get_rect().position+Vector2(nx+0.5,y+0.5))
			var loc:=Vector2i((player_sprite.to_local(point)-player_sprite.get_rect().position).floor())
			if not Rect2i(Vector2i.ZERO,cell).has_point(loc): continue
			if player_sprite.flip_h: loc.x=cell.x-1-loc.x
			if body.get_pixelv(player_origin+loc).a>0.0: return false
	return known == 84 if native else known >= 30


func gift(s,reply: int) -> void:
	s.events_seen.erase(EVENT)
	s.story_flags.erase("nub_framed")
	s.persons.Nub.friendship=800
	s.day=3
	s.minutes=1150
	s.me.sleeping=false
	travel(s,"aptMoog",Vector2i(17,22))
	var before: int=s._count(ID)
	s._check_heart_events()
	check(s.cutscene.running and s.cutscene.event_id==EVENT,"An evening visit to the family flat starts Framed.")
	var seen:={}
	for i in 5000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			var line: String=s.dialogue._lines[s.dialogue._index]
			var nub: Sprite2D=s.cutscene._actors.get("Nub")
			var native := nub != null and nub.has_method("track_for")
			var pose_path := NATIVE_POSE if native else LEGACY_POSE
			if line.begins_with("Their flat."):
				seen.start=true
				check(nub!=null and nub.texture.resource_path!=pose_path and not showing_picture(s),"The first line keeps the drawing out of sight.")
			if line.begins_with("A drawing in a frame.") and not seen.has("gift"):
				seen.gift=true
				check(showing_picture(s) and s._count(ID)==before,"The drawing is visible before the inventory reward.")
				if nub:
					check(nub.texture.resource_path==pose_path and nub.vframes==(4 if native else 1) and nub.hframes==4,"Nub holds his little frame in his gift pose.")
					var rect:=nub.get_global_transform_with_canvas()*nub.get_rect()
					check(s.get_viewport_rect().encloses(rect) and (s.dialogue._pad==null or not rect.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top))),"Nub and his gift clear the dialogue panel.")
					var phases:={}
					for f in 85:
						if not phases.has(nub.frame):
							check(hand_visible(nub,s.player._sprite),"The player leaves every painted handoff frame visible.")
							phases[nub.frame]=true
						await process_frame
					check(phases.size()==4,"All four hand positions play during the gift.")
			if line.begins_with("And you, the tall one"):
				seen.ship=true
				check(showing_picture(s),"The close-up stays through the line about the smiling ship.")
			if line.begins_with("It's the next drawing."):
				seen.speaker=true
				check(not showing_picture(s) and s.dialogue._portrait_tex!=null,"Nub's portrait returns when he speaks.")
			if "By your bed!" in line: seen.bed=true
			if "I drew it now" in line: seen.tree=true
			if "don't sell presents" in line: seen.sell=true
			if line.begins_with("He did eleven"):
				seen.reward=true
				check(s._count(ID)==before+1 and s.slots.has(ID) and nub.texture.resource_path!=pose_path,"Nub lowers the frame and gives exactly one drawing.")
			if s.dialogue._choosing(): s.dialogue._option_at=reply
			s.dialogue.advance()
		await process_frame
	check(seen.has_all(["start","gift","ship","speaker","reward"]) and seen.has(["bed","tree","sell"][reply]),"All stages play for reply "+str(reply+1))
	check(s._flag("nub_framed") and s.events_seen.has(EVENT) and s._count(ID)==before+1,"The gift and completed event are recorded once.")
	check(s.persons.Nub.friendship==(780 if reply==2 else 800),"The original friendship result is preserved.")


func point_action(s, at: Vector2, place: bool) -> void:
	var vp: Viewport = s.get_viewport()
	var previous := vp.canvas_transform
	var shifted := previous
	shifted.origin += previous.basis_xform(s.get_global_mouse_position()-at)
	vp.canvas_transform = shifted
	if place: s._use_tool()
	else: s._interact_clicked()
	vp.canvas_transform = previous

func use_at(s,spot: Vector2i) -> void:
	s.selected = s.slots.find(ID)
	check(s.selected >= 0 and s._selected_use() == "build", "The existing drawing works from the hotbar.")
	if s.selected >= 0:
		point_action(s,Vector2(spot)*16.0+Vector2(8,8),true)

func drop(s,area: String,spot: Vector2i) -> String:
	travel(s,area,spot+Vector2i.DOWN)
	s.player.scene_face(1)
	var before: int = s._count(ID)
	check(s.place_blocked(ID,spot) == "", "The test location is a clear floor tile in " + area)
	use_at(s,spot)
	var key: String = s._placed_at(spot)
	check(key != "" and s._count(ID) == before-1, "Hotbar placement consumes one drawing in " + area)
	if key != "":
		var info: Dictionary = s.placed_nodes[key]
		var prop: Sprite2D = info.sprite
		check(prop.texture.resource_path == DISPLAY and prop.texture.get_size() == Vector2(24,36), "The placed keepsake uses its dedicated 24-by-36 art.")
		check(prop.scale.is_equal_approx(Vector2.ONE*s.ART) and prop.position.y == (spot.y+1)*16 and info.tiles == [spot], "The easel stands at the floor edge of its single tile.")
		check(prop.is_visible_in_tree() and s.solid_at(Vector2(spot)*16+Vector2(8,8)), "Placed easel is present and occupies one tile.")
	return key


func inspect(s,key: String) -> void:
	if key.is_empty() or not s.placed_nodes.has(key): return
	var info: Dictionary=s.placed_nodes[key]
	var pos: Vector2=info.thing.pos
	var before: int=s._count(ID)
	point_action(s,pos,false)
	check(s.dialogue.active and showing_picture(s) and "smiling ship" in " ".join(s.dialogue._lines),"Right-click shows the same crayon picture and identifies the smiling ship.")
	s.dialogue.cancel()
	check(s.placed_nodes.has(key) and s._count(ID)==before,"Closing inspection leaves the drawing on its easel.")
	point_action(s,pos,false)
	if s.dialogue.active: s.dialogue._pick(0)
	check(not s.placed_nodes.has(key) and s._count(ID)==before+1 and not s.solid_at(pos),"Pickup returns one drawing and frees its display tile.")


func check_atlas(s) -> void:
	var icon: Image=load("res://art/items/nub_drawing.png").get_image()
	var tile: Image=s.items_tex.get_image().get_region(Rect2i(138*24,0,24,24))
	check(icon.get_size()==Vector2i(24,24) and s._item_icon(ID)==138,"The icon uses the existing 24-pixel slot 138.")
	for y in 24:
		for x in 24:
			var a:=icon.get_pixel(x,y)
			var b:=tile.get_pixel(x,y)
			if a.a!=b.a or (a.a>0.0 and a!=b):
				check(false,"The hotbar shows the new drawing.")
				return


func close_game(s) -> void:
	# Allow the audio mixer to release active streams during accelerated headless playback.
	s.process_mode = Node.PROCESS_MODE_DISABLED
	for player in s.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	s.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)

func ready_game(s) -> void:
	s.creator.open=false
	s.creator.visible=false
	s.title.open=false
	s.welcomed=true
	s.me.sleeping=false
	s.events_seen.append("station_history")

func run() -> void:
	var game=preload("res://main.tscn").instantiate()
	saves="user://nub_framed_%d.cfg" % Time.get_ticks_usec()
	game.save_path=saves
	root.add_child(game)
	await process_frame
	ready_game(game)
	game.events_seen.append_array(["nub_2","nub_4"])
	game.day=3
	game.minutes=1140
	game.persons.Nub.friendship=800
	var ev: Dictionary=game.cutscene.scene_def(EVENT)
	check(not game._event_ready(ev),"Nub's previous six-heart event is required.")
	game.events_seen.append("nub_6")
	game.minutes=1080
	check(not game._event_ready(ev),"The gift waits until after dinner.")
	game.minutes=1150
	game.persons.Nub.friendship=700
	check(not game._event_ready(ev),"The gift waits for eight hearts.")
	Engine.time_scale=2.0
	for a in 3: await gift(game,a)
	check_atlas(game)
	var count: int=game._count(ID)
	travel(game,"aptPlayer",Vector2i(14,22))
	use_at(game,Vector2i(14,23))
	check(game._count(ID)==count and game._placed_at(Vector2i(14,23)).is_empty(),"The display keeps the flat's doorway clear.")
	travel(game,"aptCoop",SPOT+Vector2i.DOWN)
	use_at(game,SPOT)
	check(game._count(ID)==count and game._placed_at(SPOT).is_empty(),"You can only furnish your own flat.")
	for venue in [["agri",Vector2i(58,61)],["hotel",Vector2i(24,20)]]:
		var elsewhere:=drop(game,venue[0],venue[1])
		inspect(game,elsewhere)
	var key:=drop(game,"aptPlayer",SPOT)
	inspect(game,key)
	key=drop(game,"aptPlayer",SPOT)
	game.flat_works["aptPlayer"]={"level":1}
	game._refresh_flats()
	var bigger: String=game.flat_key("aptPlayer")
	key=game._placed_at(SPOT)
	check(bigger==game.current_area and bigger!="aptPlayer" and key.begins_with(bigger),"The easel follows the apartment expansion.")
	game._save_game()
	await close_game(game)
	var restored=preload("res://main.tscn").instantiate()
	restored.save_path=saves
	root.add_child(restored)
	await process_frame
	ready_game(restored)
	travel(restored,restored.flat_key("aptPlayer"),SPOT+Vector2i.DOWN)
	key=restored._placed_at(SPOT)
	check(restored._flag("nub_framed") and restored.events_seen.has(EVENT) and not key.is_empty(),"The placed drawing and Nub's gift survive reload.")
	inspect(restored,key)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves))
	await close_game(restored)
	print("NUB FRAMED QA: three replies, handoff, close-up, placement, pickup and reload; ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

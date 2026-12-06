extends SceneTree

const ID := "deputy_badge"
const EVENT := "kit_8"
const DETAIL := "res://art/portrait_deputy.png"
const PROP := "res://art/lunar/deputy_badge.png"
const ICON := "res://art/items/deputy_badge.png"
const NATIVE := "res://art/kit/badge.png"
const LEGACY := "res://art/kit_deputy_gift.png"
const SPOT := Vector2i(6,6)
var failures: Array[String] = []
var game
var saves: String


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok and not failures.has(label):
		failures.append(label)
		push_error(label)


func boot() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = saves
	root.add_child(game)
	await process_frame
	game.creator.open = false
	game.creator.visible = false
	game.title.open = false
	game.welcomed = true
	game.me.sleeping = false
	if not game.events_seen.has("station_history"): game.events_seen.append("station_history")


func close_game() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for a in game.find_children("*","AudioStreamPlayer",true,false): a.stop()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


func travel(area: String, t: Vector2i) -> void:
	game._go_to(area,t,false)
	game._event_area=area


func detail() -> bool:
	var face: Texture2D = game.dialogue._portrait_tex
	return face!=null and face.resource_path==DETAIL and face.get_size()==Vector2(128,128)


func hand_in_scene(who: Sprite2D) -> void:
	var native: bool = who.texture.resource_path==NATIVE
	check(native or who.texture.resource_path==LEGACY, "Kit uses the painted tin-star handoff")
	check(who.hframes==4 and who.vframes==(4 if native else 1), "The handoff has all four keys")
	check(who.tile==Vector2i(43,34) and game.player_tile()==Vector2i(42,37) and who.frame_coords.y==0, "Kit presents the pin from the open end of the customs desk")
	var on_screen:=who.get_global_transform_with_canvas()*who.get_rect()
	check(game.get_viewport_rect().encloses(on_screen), "Kit is in the camera frame")
	if game.dialogue._pad!=null:
		check(not on_screen.intersects(game.dialogue._pad.talk_canvas_rect(game.dialogue._top)), "The dialogue box leaves Kit visible")
	var poses:={}
	for step in 85:
		var key:=who.frame_coords.x
		if not poses.has(key):
			var at: Vector2 = [Vector2(18,28),Vector2(19,25),Vector2(21,24),Vector2(21,24)][key] if native else [Vector2(18,31),Vector2(20,31),Vector2(22,31),Vector2(22,32)][key]
			var hand:=who.global_transform*Rect2(who.get_rect().position+at,Vector2(8,8))
			var body: Sprite2D=game.player._sprite
			check(not hand.intersects(body.global_transform*body.get_rect()),"The player's sprite leaves every handoff frame visible")
			if game.player._emote!=null:
				var bubble: Sprite2D=game.player._emote.bubble
				if bubble!=null and bubble.is_visible_in_tree():
					check(not hand.intersects(bubble.global_transform*bubble.get_rect()),"The player's emote stays clear of the badge")
			poses[key]=true
		await process_frame
	check(poses.size()==4, "All four hand positions play before the player advances")


func ceremony(reply: int) -> void:
	game.story_flags.erase("kit_deputy")
	game.events_seen.erase(EVENT)
	game.persons.Kit.friendship=800
	game.day=7
	game.minutes=645
	travel("west",Vector2i(44,40))
	var before: int=game._count(ID)
	game._check_heart_events()
	check(game.cutscene.running and game.cutscene.event_id==EVENT, "A weekend visit starts Deputy at the West Terminal")
	var beats:={}
	for i in 5000:
		if not game.cutscene.running: break
		if game.dialogue.active:
			var d=game.dialogue
			var line: String=d._lines[d._index]
			var kit: Sprite2D=game.cutscene._actors.get("Kit")
			if line.begins_with("The customs hall"):
				beats.start=true
				check(not detail() and game._count(ID)==before,"The gift waits for the ceremony")
			if line.begins_with("You hand over a seed receipt"):
				beats.stamp=true
				check(not detail(), "The paperwork uses its original dialogue")
			if d._choosing():
				beats.choice=true
				d._option_at=reply
			if "I told Pip" in line: beats.yes=true
			if "Pip would want" in line: beats.pip=true
			if "It's real." in line and "not for kids" in line: beats.kids=true
			if line.begins_with("A tin star") and not beats.has("badge"):
				beats.badge=true
				check(game._count(ID)==before+1 and detail(), "The award and 128-pixel stamped close-up appear together")
				if kit!=null: await hand_in_scene(kit)
			if "Dad says it's real enough" in line:
				beats.officer=true
				check(not detail() and d._portrait_tex!=null, "Kit's face returns for his last line")
			d.advance()
		await process_frame
	check(beats.has_all(["start","stamp","choice","badge","officer"]) and beats.has(["yes","pip","kids"][reply]),"All gift beats and the chosen response play for reply "+str(reply+1))
	check(not game.cutscene.running and game._flag("kit_deputy") and game.events_seen.has(EVENT) and game._count(ID)==before+1, "The completed event records exactly one deputy badge")
	check(game.persons.Kit.friendship==(780 if reply==2 else 800), "The original friendship outcome is preserved")
	print("DEPUTY PLAYED ",reply+1," ",beats.keys())


func aim(at: Vector2, put: bool) -> void:
	var vp: Viewport = game.get_viewport()
	var original:=vp.canvas_transform
	var shifted:=original
	shifted.origin+=original.basis_xform(game.get_global_mouse_position()-at)
	vp.canvas_transform=shifted
	if put: game._use_tool()
	else: game._interact_clicked()
	vp.canvas_transform=original


func use_badge(at: Vector2i) -> void:
	game.selected=game.slots.find(ID)
	check(game.selected>=0 and game._selected_use()=="build","The existing badge is placeable from the hotbar")
	if game.selected>=0: aim(Vector2(at)*16+Vector2(8,8),true)


func put(area: String, tile: Vector2i) -> String:
	travel(area,tile+Vector2i.DOWN)
	game.player.scene_face(1)
	var before: int=game._count(ID)
	check(game.place_blocked(ID,tile)=="","The display tile is clear in "+area)
	use_badge(tile)
	var key: String=game._placed_at(tile)
	check(key!="" and game._count(ID)==before-1,"Placing the stand uses one badge in "+area)
	if not key.is_empty():
		var info: Dictionary=game.placed_nodes[key]
		var prop: Sprite2D=info.sprite
		check(prop.is_visible_in_tree() and prop.texture.resource_path==PROP and prop.texture.get_size()==Vector2(24,36),"The new stand is visible at native size")
		check(info.tiles==[tile] and prop.scale.is_equal_approx(Vector2.ONE*game.ART) and prop.position.y==(tile.y+1)*16,"The stand uses one tile and sits on the floor")
	return key


func inspect(key: String, pick: bool) -> void:
	if key.is_empty() or not game.placed_nodes.has(key): return
	var info: Dictionary=game.placed_nodes[key]
	var before: int=game._count(ID)
	aim(info.thing.pos,false)
	check(game.dialogue.active and detail() and "Garrick" in " ".join(game.dialogue._lines), "Right-click shows Garrick's stamp and the item text")
	if not game.dialogue.active: return
	if pick:
		game.dialogue._pick(0)
		check(not game.placed_nodes.has(key) and game._count(ID)==before+1, "Pickup frees the stand and restores exactly one badge")
	else:
		game.dialogue.cancel()
		check(game.placed_nodes.has(key) and game._count(ID)==before, "Closing inspection leaves the badge on display")


func atlas_check() -> void:
	var icon: Image=load(ICON).get_image()
	var atlas: Image=game.items_tex.get_image().get_region(Rect2i(139*24,0,24,24))
	check(icon.get_size()==Vector2i(24,24) and game._item_icon(ID)==139, "The badge occupies its existing inventory slot 139")
	for y in 24:
		for x in 24:
			var a:=icon.get_pixel(x,y)
			var b:=atlas.get_pixel(x,y)
			if a.a!=b.a or (a.a>0.0 and a!=b):
				check(false, "The inventory atlas matches the separate badge icon")
				return


func run() -> void:
	saves="user://kit_deputy_test_%d.cfg" % Time.get_ticks_usec()
	await boot()
	var ev: Dictionary=game.cutscene.scene_def(EVENT)
	game.persons.Kit.friendship=800
	game.events_seen.append_array(["kit_2","kit_4"])
	game.day=7
	game.minutes=640
	check(not game._event_ready(ev), "Kit's six-heart event comes first")
	game.events_seen.append("kit_6")
	game.day=3
	check(not game._event_ready(ev), "The ceremony waits for the weekend")
	game.day=6
	game.minutes=720
	check(not game._event_ready(ev), "Customs closes at noon")
	game.minutes=605
	game.persons.Kit.friendship=700
	check(not game._event_ready(ev), "The ceremony requires eight hearts")
	game.persons.Kit.friendship=800
	check(game._event_ready(ev), "Saturday morning is also eligible")
	Engine.time_scale=2
	for reply in 3: await ceremony(reply)
	var count: int=game._count(ID)
	travel("west",Vector2i(44,40))
	game._check_heart_events()
	check(not game.cutscene.running and game._count(ID)==count,"Revisiting the hall does not repeat the reward")
	atlas_check()
	travel("aptPlayer",Vector2i(14,22))
	use_badge(Vector2i(14,23))
	check(game._count(ID)==count and game._placed_at(Vector2i(14,23)).is_empty(), "The badge cannot block the apartment entrance")
	travel("aptCoop",SPOT+Vector2i.DOWN)
	use_badge(SPOT)
	check(game._count(ID)==count and game._placed_at(SPOT).is_empty(),"The stand respects apartment ownership")
	for venue in [["agri",Vector2i(58,61)],["hotel",Vector2i(24,20)]]:
		var k:=put(venue[0],venue[1])
		inspect(k,true)
	var home:=put("aptPlayer",SPOT)
	inspect(home,false)
	game.flat_works["aptPlayer"]={"level":1}
	game._refresh_flats()
	var bigger: String=game.flat_key("aptPlayer")
	check(bigger!="aptPlayer" and game.current_area==bigger and not game._placed_at(SPOT).is_empty(), "The display follows a flat expansion")
	game._save_game()
	await close_game()
	await boot()
	travel(game.flat_key("aptPlayer"),SPOT+Vector2i.DOWN)
	home=game._placed_at(SPOT)
	check(game.events_seen.has(EVENT) and game._flag("kit_deputy") and not home.is_empty(),"The badge and its display persist on reload")
	inspect(home,true)
	await close_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves))
	print("KIT DEPUTY QA: three replies, timed handoff, native icon, placement, inspection, pickup, doorway and reload; ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

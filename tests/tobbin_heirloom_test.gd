extends SceneTree

const CHAIR := "heirloom_chair"
const WOOD := "real_wood"
const PROP := "res://art/lunar/heirloom_chair.png"
const COVER := "res://art/lunar/sheeted_chair.png"
const EVENT := "tobbin_8"
const POST := "tobbin_planks"
var failures: Array[String] = []
var file := ""


func _initialize() -> void:
	test.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func game():
	var s=preload("res://main.tscn").instantiate()
	s.save_path=file
	root.add_child(s)
	await process_frame
	s.title.open=false
	s.creator.open=false
	s.creator.visible=false
	s.welcomed=true
	s.me.sleeping=false
	for id in ["station_history","tobbin_2"]:
		if not s.events_seen.has(id): s.events_seen.append(id)
	return s


func travel(s,where: String,tile: Vector2i) -> void:
	s._go_to(where,tile,false)
	s._event_area=where


func finish_game(s) -> void:
	s.process_mode=Node.PROCESS_MODE_DISABLED
	for stream in s.find_children("*","AudioStreamPlayer",true,false): stream.stop()
	s.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


func same_icon(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x,y)
			var q := b.get_pixel(x,y)
			# Godot pads fully transparent pixels with neighbouring colours at import.
			if p.a != q.a or (p.a > 0.0 and p != q):
				return false
	return true


# Compare the native silhouette and the outline of the blue cushion separately.
# The wood can still catch light from the left.
func faces_front(pic: Image, hip_row: int, foot_row: int) -> bool:
	var width := pic.get_width()
	var middle := floori(width * 0.5)
	for y in pic.get_height():
		for x in middle:
			var a := pic.get_pixel(x,y)
			var b := pic.get_pixel(width-1-x,y)
			if a.a != b.a:
				return false
			if a.a > 0.0 and ((a.b > a.r) != (b.b > b.r)):
				return false
	var hip := pic.get_pixel(middle,hip_row)
	var feet := pic.get_region(Rect2i(0,foot_row,width,1)).get_used_rect()
	if feet.size.x < 6 or pic.get_pixel(middle,foot_row).a != 0.0:
		return false
	return hip.a == 1.0 and hip.b > hip.r


func icons(s) -> void:
	var prop: Image = load(PROP).get_image()
	check(faces_front(prop,20,33),"The chair and cushion face straight forward, with level feet.")
	for pair in [[WOOD,136],[CHAIR,137]]:
		var loose: Image = load("res://art/items/%s.png" % pair[0]).get_image()
		var slot: Image = s.items_tex.get_image().get_region(Rect2i(24*pair[1],0,24,24))
		if pair[0]==CHAIR:
			check(faces_front(loose,13,22),"The inventory chair uses the same front view.")
		loose.convert(Image.FORMAT_RGBA8)
		slot.convert(Image.FORMAT_RGBA8)
		check(s._item_icon(pair[0])==pair[1] and loose.get_size()==Vector2i(24,24) and same_icon(loose,slot),"The actual inventory atlas uses the new " + pair[0] + " icon.")


func first_wood(s) -> void:
	var ev: Dictionary=s.cutscene.scene_def("tobbin_4")
	s.shops.shop="Tobbin"
	s.day=7
	s.minutes=541
	s.persons.Tobbin.friendship=425
	check(s.shops._price(WOOD)<0 and not s._event_ready(ev),"The original wood supply waits for the dome and the pruning scene.")
	s.story_flags["east_dome"]=true
	travel(s,"east",Vector2i(126,36))
	s._check_heart_events()
	check(s.cutscene.running and s.cutscene.event_id=="tobbin_4","Visiting the reopened garden on Sunday starts First Real Wood.")
	for i in 5000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			if s.dialogue._choosing(): s.dialogue._option_at=0
			s.dialogue.advance()
		await process_frame
	var price: int = s.shops._price(WOOD)
	check(s._flag("tobbin_first_wood") and price == 70, "First Real Wood unlocks Tobbin's 70-scrip plank.")
	check(s.mail_due.get(POST) == 8, "Tobbin posts his letter for the next morning.")
	var n: int=s._count(WOOD)
	var cash: int=s.credits
	s.shops._buy(WOOD,1)
	check(s._count(WOOD) == n + 1 and s.credits == cash - price, "Buying one plank charges the displayed price.")
	s.day+=1
	s._deliver_mail()
	s.read_letter(POST)
	s.read_letter(POST)
	check(s._count(WOOD)==n+3 and not s.mail_waiting.has(POST),"The next-morning letter awards exactly two more planks.")


func cushion(chair: Sprite2D) -> Vector2:
	return chair.to_global(chair.get_rect().position+Vector2(11,20))


func check_seated(s,chair: Sprite2D) -> void:
	var pose: Sprite2D=s.player._sit_sprite
	check(s.player.sitting and pose!=null and pose.visible and s.player._dir==0,"The player uses the south-facing seated pose.")
	if pose==null: return
	var body: Array=s.player._sit_picture(0)
	var point:=pose.to_global(Vector2(float(body[1]),s.player.SIT_HIP))
	check(point.distance_to(cushion(chair))<0.9,"The player's hips land on the blue hide.")
	check(s.player.global_position.y>chair.global_position.y and chair.z_index==0,"The chair sorts behind the seated player.")


func story(s,answer: int) -> void:
	s.events_seen.erase(EVENT)
	s.story_flags.erase("tobbin_heirloom")
	s.story_flags.erase("perk_heirloom_chair")
	s.persons.Tobbin.friendship=800
	s.day=2
	s.minutes=610
	travel(s,"furn",Vector2i(6,10))
	var qty: int=s._count(CHAIR)
	s._check_heart_events()
	check(s.cutscene.running and s.cutscene.event_id==EVENT,"The workshop visit starts A Chair That Stays.")
	var seen := {}
	var before: Rect2
	for tick in 6000:
		if not s.cutscene.running: break
		if s.dialogue.active:
			var line: String=s.dialogue._lines[s.dialogue._index]
			var chair: Sprite2D=s.cutscene._world_sprites.get("chair")
			if line.begins_with("Tobbin's workshop"):
				seen.cover=true
				check(chair!=null and chair.texture.resource_path==COVER,"The workshop initially shows the sheet.")
				if chair: before=chair.global_transform*chair.get_rect()
			if line.begins_with("Nub whips the sheet off"):
				seen.reveal=true
				check(chair!=null and chair.texture.resource_path==PROP,"Nub reveals the new woodwork at the original cue.")
				if chair:
					var bounds:=chair.global_transform*chair.get_rect()
					check(chair.texture.get_size()==Vector2(22,34) and chair.scale.is_equal_approx(Vector2.ONE*s.ART),"The workshop chair has its native dimensions.")
					check((bounds.get_center()-before.get_center()).length()<1.0 and absf(bounds.end.y-before.end.y)<0.1,"The revealed chair stands on the covered chair's footprint.")
					var screen:=chair.get_global_transform_with_canvas()*chair.get_rect()
					check(s.get_viewport_rect().encloses(screen) and (s.dialogue._pad==null or not screen.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top))),"The revealed chair clears the dialogue box.")
			if line.begins_with("You sit."):
				seen.sat=true
				check(answer==0 and not s.seated,"Only accepting the seat starts a cutscene pose.")
				if chair: check_seated(s,chair)
			if "That's exactly why." in line: seen.first=true
			if "Strangers would sit in it." in line: seen.lobby=true
			if line.begins_with("One more thing."):
				seen.gift=true
				check(not s.player.sitting and s._count(CHAIR)==qty+1,"The player is on the floor again when Tobbin teaches the joints.")
			if s.dialogue._choosing():
				seen.choice=true
				s.dialogue._option_at=answer
			s.dialogue.advance()
		await process_frame
	check(seen.has_all(["cover","reveal","choice","gift"]) and seen.has(["sat","first","lobby"][answer]),"The reveal and reply %d play in full." % (answer+1))
	check(not s.cutscene.running and not s.player.sitting and s.cutscene._world_sprites.is_empty(),"The workshop prop and pose clear when the visit ends.")
	check(s._count(CHAIR)==qty+1 and s._flag("perk_heirloom_chair") and s._flag("tobbin_heirloom") and s.events_seen.has(EVENT),"Every reply gives one chair and its recipe.")
	check(s.persons.Tobbin.friendship==(780 if answer==2 else 800),"The original eight-heart friendship outcome is preserved.")


func point(s,p: Vector2,place: bool) -> void:
	var viewport: Viewport=s.get_viewport()
	var old:=viewport.canvas_transform
	var shifted:=old
	shifted.origin+=old.basis_xform(s.get_global_mouse_position()-p)
	viewport.canvas_transform=shifted
	if place: s._use_tool()
	else: s._interact_clicked()
	viewport.canvas_transform=old


func patch_of_floor(s,area: String,near: Vector2i) -> Vector2i:
	travel(s,area,near-Vector2i(1,0))
	for dy in range(0,7):
		for dx in range(0,7):
			var t:=near+Vector2i(dx,dy)
			var next:=t+Vector2i.LEFT
			if not s.solid_at(Vector2(next)*16+Vector2(8,8)) and s.place_blocked(CHAIR,t)=="":
				return t
	return Vector2i(-1,-1)


func place_chair(s,area: String,spot: Vector2i) -> String:
	travel(s,area,spot+Vector2i.LEFT)
	s.player.scene_face(3)
	s.selected=s.slots.find(CHAIR)
	var qty: int=s._count(CHAIR)
	check(s.selected>=0 and s._selected_use()=="build" and s.place_blocked(CHAIR,spot)=="","The hotbar can place the chair in "+area+".")
	if s.selected<0: return ""
	point(s,Vector2(spot)*16.0+Vector2(8,8),true)
	var key: String=s._placed_at(spot)
	check(not key.is_empty() and s._count(CHAIR)==qty-1,"Placement consumes one chair in "+area+".")
	if not key.is_empty():
		var info: Dictionary=s.placed_nodes[key]
		var sp: Sprite2D=info.sprite
		check(sp.texture.resource_path==PROP and sp.scale.is_equal_approx(Vector2.ONE*s.ART) and info.tiles==[spot,spot+Vector2i.DOWN],"The same 22 by 34 chair stands on its original one-by-two footprint.")
		check(absf((sp.global_transform*sp.get_rect()).end.y-(spot.y+2)*16.0)<0.1,"The chair's feet meet the floor.")
	return key


func use_chair(s,key: String,remove_on_sit: bool=false) -> void:
	if key.is_empty(): return
	var sp: Sprite2D=s.placed_nodes[key].sprite
	var back: Vector2=s.player.position
	point(s,cushion(sp),false)
	check(s.dialogue.active and s.dialogue._options==["Sit down","Pick it up","Leave it"],"Right-click on the blue cushion offers sitting and pickup.")
	if not s.dialogue.active: return
	s.dialogue.cancel()
	check(not s.seated and s.placed_nodes.has(key),"Closing the chair menu leaves it in place.")
	point(s,cushion(sp),false)
	s.dialogue._pick(0)
	check(s.seated and s.seated_piece_key==key,"The placed chair is in use.")
	check_seated(s,sp)
	if remove_on_sit:
		s.partner_picked_up(key)
	else:
		var step:=InputEventAction.new()
		step.action="move_left"
		step.pressed=true
		s._unhandled_input(step)
	check(not s.seated and not s.player.sitting and s.player.position.is_equal_approx(back),"Standing returns the player to their clear approach tile.")


func collect(s,key: String) -> void:
	if key.is_empty() or not s.placed_nodes.has(key): return
	var qty: int=s._count(CHAIR)
	point(s,cushion(s.placed_nodes[key].sprite),false)
	if s.dialogue.active: s.dialogue._pick(1)
	check(not s.placed_nodes.has(key) and s._count(CHAIR)==qty+1,"Picking it up returns one chair.")


func test() -> void:
	file="user://tobbin_heirloom_%d.cfg" % Time.get_ticks_usec()
	var s=await game()
	s.credits=500
	Engine.time_scale=2.0
	icons(s)
	await first_wood(s)
	var recipe: int=s.ItemData.RECIPES.find_custom(func(r): return r.makes==CHAIR)
	check(recipe>=0 and s.ItemData.RECIPES[recipe].needs=={WOOD:3,"hide":1},"The original three-plank and one-hide recipe is present.")
	travel(s,"agri",Vector2i(55,57))
	s.place_piece("manufacturing_hub",Vector2i(54,56))
	s._give("hide",1)
	check(s.nearby_stations().has("Manufacturing Hub") and not s.craft(recipe),"Materials alone do not unlock Tobbin's joinery.")
	s.events_seen.append("tobbin_6")
	for answer in 3: await story(s,answer)
	travel(s,"agri",Vector2i(55,57))
	var wood: int=s._count(WOOD)
	var hide: int=s._count("hide")
	var qty: int=s._count(CHAIR)
	check(s.craft(recipe) and s._count(WOOD)==wood-3 and s._count("hide")==hide-1 and s._count(CHAIR)==qty+1,"The learned recipe produces the matching chair at a Manufacturing Hub.")
	var apartment: String=s.flat_key(s.my_flat())
	var spot:=patch_of_floor(s,apartment,Vector2i(6,6))
	check(spot.x>=0,"The flat has a clear area for the furniture.")
	var key:=place_chair(s,apartment,spot)
	use_chair(s,key)
	for warp in s.warps.get(apartment,{}):
		check(s.place_blocked(CHAIR,warp)=="Keep doorways clear","The chair cannot cover the apartment door.")
	var hotel_spot:=patch_of_floor(s,"hotel",Vector2i(12,70))
	check(hotel_spot.x>=0,"The hotel guest wing has a clear placement.")
	var other:=place_chair(s,"hotel",hotel_spot)
	use_chair(s,other)
	collect(s,other)
	s._save_game()
	await finish_game(s)
	var saved=await game()
	travel(saved,apartment,spot+Vector2i.LEFT)
	var loaded: String=saved._placed_at(spot)
	check(loaded==key and not loaded.is_empty() and saved._flag("perk_heirloom_chair"),"The placed chair and learned recipe survive a save and reload.")
	use_chair(saved,loaded)
	collect(saved,loaded)
	var moved:=place_chair(saved,apartment,spot)
	use_chair(saved,moved,true)
	check(not saved.placed_nodes.has(moved),"Removing an occupied chair releases its sitter.")
	await finish_game(saved)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("TOBBIN HEIRLOOM QA: pruning, shop and mail, three workshop replies, crafting, apartment and hotel seating, reload; ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

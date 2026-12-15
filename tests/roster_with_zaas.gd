extends SceneTree

const ProfileWalk = preload("res://tests/profile_walk.gd")

const NEW_STEPS = ["Ana", "Ana_chernog", "Artie", "Freya", "Garrick", "Job", "Maren", "Maren_weekend", "Maren_winter", "Owen", "Pip", "Jasper", "Kit", "Kit_cap", "Saffi", "Rusk", "Wren", "Wren_summer", "Wren_winter", "Bram", "Merrow", "Nub", "Stu", "Stu_uniform", "Tobbin", "Tobbin_summer", "Tobbin_winter", "Corvin", "Evarra", "Ilvessa", "Quill", "Ix'ali", "TarBesh", "Tavrin", "Tavrin_summer", "Tavrin_winter", "Vzzket", "Vzzket_summer", "Vzzket_winter", "Garo", "Moro", "Ooma", "Zaas", "Zaas_summer", "Zaas_winter"]
const Clock = preload("res://scripts/walk_cycle.gd")
const DIRECTIONS := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]
const NAMES := ["Ana", "Artie", "Bram", "Corvin", "Eshu", "Evarra", "Freya", "Garo", "Garrick", "Ilvessa", "Ix'ali", "Jasper", "Job", "Kit", "Maren", "Merrow", "Moro", "Nub", "Okko", "Ooma", "Owen", "Pip", "Quill", "Rusk", "Saffi", "Sesska", "Stu", "Tar'Besh", "Tav'rin", "Tikka", "Tobbin", "Vzz'ket", "Wren", "Zaas"]

class TestRoom extends Node2D:
	var current_area := "main"
	var story_flags := {}
	var blocked := {"main": {}}
	var warps := {"main": {}}
	func resident_bump(_place: String, _tile: Vector2i) -> void:
		pass
	func find_path(_place: String, _from: Vector2i, goals: Array, _seed: int = 0) -> Array:
		return goals
	func seat_for(_place: String, _tile: Vector2i) -> Dictionary:
		return {}

var failures: Array[String] = []
var checks := 0
var variants := 0
var captures := ""
var distances := {}
var room: TestRoom

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, where: String) -> void:
	checks += 1
	if not ok and not failures.has(where):
		failures.append(where)

func visible_equal(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var c := a.get_pixel(x, y)
			var d := b.get_pixel(x, y)
			if c != d and (c.a > 0 or d.a > 0):
				return false
	return true

func rect(d: int, k: int) -> Rect2i:
	return Rect2i(24 * k, 48 * d, 24, 48)

func check_ooma_sleeve(picture: Image, facing: int, beat: int) -> void:
	var profile := picture.duplicate() as Image
	if facing == 3:
		profile.flip_x()
	var hand := profile.get_size().x
	for y in range(32,39):
		for x in profile.get_width():
			if profile.get_pixel(x,y).is_equal_approx(Color.html("ffc0a7")):
				hand = mini(hand,x)
	var target := [Vector2i(16,21),Vector2i(10,15),Vector2i(2,7),Vector2i(10,15)]
	check(hand >= target[beat].x and hand <= target[beat].y, "Ooma's near hand swings from her shoulder on beat %d" % (beat+1))
	for y in range(31,34):
		var has_sleeve := false
		for x in profile.get_width():
			var c := profile.get_pixel(x,y)
			if c.is_equal_approx(Color.html("994f6a")) or c.is_equal_approx(Color.html("d58693")):
				has_sleeve = true
		check(has_sleeve,"Ooma's lit sleeve reaches through the forearm on beat %d" % (beat+1))

func test_mode(actor, label: String, mode: String, action: String, facing: int, source: Image, base: Image, frames: SpriteFrames) -> void:
	actor.scene_end()
	actor.scene_begin()
	room.story_flags["stu_uniform"] = label == "Stu_uniform"
	var spot := "hotel" if label == "Stu_uniform" else "main"
	room.warps[spot] = {}
	room.blocked[spot] = {}
	actor.scene_place(spot, Vector2i(20, 20), facing)
	if action == "cap_walk":
		actor.scene_pose("officer_salute")
	if action == "run":
		actor.scene_pose("race_start")
	var finish: Vector2i = actor.tile + DIRECTIONS[facing] * 10
	if mode == "schedule":
		actor._path = [finish]
	else:
		actor.scene_walk_to(finish)
	var stride: float = actor.RACE_STRIDE if action == "run" else Clock.STRIDE
	var n := 8 if action == "run" else 4
	var prefix := "%s %s %d" % [label, mode, facing]
	var seen: Array[int] = []
	var timeline: Array[int] = []
	var travel: Array[float] = []
	var origin: Vector2 = actor.position
	var sheet := Image.create_empty(24*n, 48, false, Image.FORMAT_RGBA8)
	var last := -1
	var track := StringName(action + "_" + ["d", "u", "l", "r"][facing])
	check(frames.has_animation(track) and frames.get_frame_count(track) == n, prefix + " authored beat count")
	for tick in 192:
		var dt := (0.5 if tick == 0 else 1.0) / 96.0
		if mode == "schedule":
			actor._move(dt)
		else:
			actor.scene_step(dt)
		var walked: float = origin.distance_to(actor.position)
		var beat := floori(fposmod(walked, stride)*n/stride)
		var ordered: bool = label.begins_with("Kit")
		var row := beat+1 if ordered else Clock.pose(beat,n+1)
		check(actor.frame_coords == Vector2i(facing,row),prefix + " actual row %d" % beat)
		timeline.append(beat)
		travel.append(walked)
		if beat == last:
			continue
		last = beat
		if beat in seen:
			continue
		seen.append(beat)
		var got: Image = actor.texture.get_image().get_region(Rect2i(24*actor.frame_coords.x, 48*actor.frame_coords.y, 24, 48))
		if label == "Ooma" and facing >= 2:
			check_ooma_sleeve(got,facing,beat)
		var expect := source.get_region(rect(facing,beat))
		var authored: AtlasTexture = frames.get_frame_texture(track,beat)
		check(visible_equal(got,expect),prefix+" displayed source %d" % beat)
		check(visible_equal(authored.atlas.get_image().get_region(Rect2i(authored.region)),expect),prefix+" cutscene resource %d" % beat)
		if action != "run" and beat in [1,3] and label not in NEW_STEPS and (facing < 2 or not ProfileWalk.two_legs(label)):
			var feet := Rect2i(0,37,24,11)
			check(visible_equal(got.get_region(feet),base.get_region(rect(facing,0)).get_region(feet)),prefix+" flat standing feet on beat %d" % (beat+1))
		sheet.blit_rect(got,Rect2i(0,0,24,48),Vector2i(24*beat,0))
	check(seen.size()==n,prefix+" complete cycle")
	check(not visible_equal(sheet.get_region(rect(0,0)),sheet.get_region(rect(0,n/2))), prefix+" opposite contacts")
	if action != "run" and facing >= 2 and ProfileWalk.two_legs(label):
		check(ProfileWalk.alternates(sheet, facing), prefix + " distinct steps on alternating feet")
	elif action != "run" and label in NEW_STEPS:
		check(ProfileWalk.lifts(sheet), prefix + " four distinct north and south footfalls")
	elif action != "run":
		check(visible_equal(sheet.get_region(Rect2i(24,37,24,11)),sheet.get_region(Rect2i(72,37,24,11))),prefix+" repeated plant")
	if not captures.is_empty():
		sheet.save_png(captures.path_join(label+"_"+mode+"_"+str(facing)+".png"))
		if mode=="schedule":
			distances[label+str(facing)]={"timeline":timeline,"travel":travel}
	actor._path.clear()
	if mode == "cutscene":
		actor.scene_step(4.0)
		check(actor.tile==finish,prefix+" destination")
	actor.scene_end()

func test_variant(who: String, label: String, folder: String, stock: String, action: String="walk") -> void:
	var actor = load("res://scripts/"+who.to_lower().replace("'","")+"_resident.gd").new()
	room.add_child(actor)
	var rootpath := "res://art/"+folder+"/"
	var stand: Image = (load(rootpath+"stand.png") as Texture2D).get_image()
	var source: Image = (load(rootpath+action+".png") as Texture2D).get_image()
	var frames: SpriteFrames = load(rootpath+who.to_lower().replace("'","")+"_animations.tres")
	actor.setup(room,who,load("res://art/npc_"+stock+".png"),[],{},load("res://art/npc_"+stock+"_act.png"))
	for facing in 4:
		for mode in (["cutscene"] if action in ["cap_walk","run"] else ["schedule","cutscene"]):
			test_mode(actor,label,mode,action,facing,source,stand,frames)
	variants += 1
	actor.free()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="):
			captures=arg.trim_prefix("--captures=")
			DirAccess.make_dir_recursive_absolute(captures)
	room=TestRoom.new()
	root.add_child(room)
	for who in NAMES:
		var slug: String=who.to_lower().replace("'","")
		if not ResourceLoader.exists("res://scripts/"+slug+"_resident.gd"):
			continue
		if who=="Maren":
			test_variant(who,who,slug+"/clinic",slug)
			for outfit in ["weekend","winter"]:
				test_variant(who,who+"_"+outfit,slug+"/"+outfit,slug+"_"+outfit)
		elif who in ["Tav'rin","Tikka", "Tobbin", "Vzz'ket", "Wren", "Zaas"]:
			var label: String=who.replace("'","")
			label="Tavrin" if who=="Tav'rin" else ("Vzzket" if who=="Vzz'ket" else label)
			test_variant(who,label,slug,slug)
			for outfit in ["summer","winter"]:
				test_variant(who,label+"_"+outfit,slug+"/"+outfit,slug+"_"+outfit)
		else:
			test_variant(who,"TarBesh" if who=="Tar'Besh" else who,slug,"tally" if who=="Eshu" else slug)
		if who=="Stu":
			test_variant(who,"Stu_uniform",slug+"/uniform","stu_uniform")
		if who=="Ana":
			test_variant(who,"Ana_chernog","ana_chernog","ana_chernog")
		if who=="Kit":
			test_variant(who,"Kit_cap",slug,slug,"cap_walk")
			test_variant(who,"Kit_run",slug,slug,"run")
	check(variants>0,"at least one installed redesigned resident")
	if "--require-all" in OS.get_cmdline_user_args():
		check(variants==52,"34 residents and eighteen additional outfits or movement modes")
	if not captures.is_empty():
		var file:=FileAccess.open(captures.path_join("travel.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(distances))
	room.free()
	print("%d movement checks across %d configurations, %d failures." % [checks,variants,failures.size()])
	for issue in failures:
		printerr(issue)
	quit(0 if failures.is_empty() else 1)

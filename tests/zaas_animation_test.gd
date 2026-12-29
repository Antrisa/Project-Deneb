extends SceneTree

const ProfileWalk = preload("res://tests/profile_walk.gd")

const Zaas = preload("res://scripts/zaas_resident.gd")
const Station = preload("res://scripts/main.gd")
const Map = preload("res://scripts/map_data.gd")
const Walk = preload("res://scripts/walk_cycle.gd")
const Director = preload("res://scripts/cutscene.gd")
const DIRECTIONS := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

class DialogueProbe extends RefCounted:
	var voice_pitch := 1.0
	var on_done: Callable
	var speaker := ""
	var buttons: Array = []
	var callbacks: Array = []
	func start(who: String, _lines: Array, yes: Callable, yes_text: String, _portrait: Texture2D, no: Callable, no_text: String) -> void:
		speaker = who
		buttons = [yes_text, no_text, yes.is_valid(), no.is_valid()]
		callbacks = [yes, no]

class Room extends Node2D:
	var current_area := "main"
	var blocked := {"main": {}}
	var warps := {"main": {}}
	var seat := {}
	var story_flags := {}
	var pillow := -1
	var day := 1
	var speaking_face := ""
	var dialogue := {"active":false}
	func seat_for(_area: String, _tile: Vector2i) -> Dictionary:
		return seat
	func bed_slot(_area: String, _tile: Vector2i, eyes: int, _scale: float) -> Vector2:
		pillow = eyes
		return Vector2(32, 72 - eyes)
	func resident_bump(_area: String, _tile: Vector2i) -> void:
		pass
	func find_path(_area: String, _start: Vector2i, goals: Array, _seed: int = 0) -> Array:
		return goals
	func player_overlaps_tile(_area: String, _tile: Vector2i) -> bool:
		return false

var failures: Array[String] = []
var count := 0
var capture_dir := ""

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, note: String) -> void:
	count += 1
	if not result:
		failures.append(note)

func check_actions(actor, clips: Dictionary, outfit := 0) -> void:
	var prefix: String = ["","summer/","winter/"][outfit]
	var frames: SpriteFrames = Zaas.WARDROBE[outfit]
	for action in clips:
		var source: Texture2D = load("res://art/zaas/%s%s.png" % [prefix,action])
		var clip: Dictionary = clips[action]
		for facing in 4:
			var captured := Image.create_empty(int(clip.width)*clip.ms.size(),48,false,Image.FORMAT_RGBA8)
			var track: StringName = Zaas.track_for(action, facing)
			check(frames.has_animation(track), "track " + str(track))
			check(frames.get_frame_count(track) == clip.ms.size(), "frame count " + str(track))
			check(actor.scene_pose(action + " " + Zaas.COMPASS[facing]), "scene " + str(track))
			var time := 0.0
			for key in clip.ms.size():
				actor._scene_time = 0.0
				actor.scene_tick(time + 0.001)
				check(actor.texture == source and actor.frame_coords == Vector2i(key, facing), "displayed art " + str(track))
				check(is_equal_approx(frames.get_frame_duration(track, key), clip.ms[key] / 1000.0), "duration")
				if not capture_dir.is_empty():
					var cel:=cell(actor.texture,actor.frame_coords,clip.width)
					captured.blit_rect(cel,Rect2i(0,0,clip.width,48), Vector2i(key*int(clip.width),0))
				time += clip.ms[key] / 1000.0
			if not capture_dir.is_empty():
				check(captured.save_png(capture_dir.path_join("%sclip_%s_%s.png" % [prefix.replace("/","_"),action,facing])) == OK,"capture "+str(track))
			actor._scene_time = 0.0
			actor.scene_tick(2.0 * time + 0.001)
			check(actor.frame_coords.x == (0 if clip.loop else clip.ms.size() - 1), "loop " + str(track))

func check_design(actor) -> void:
	var sclera:=Color.html("fff1d9")
	var pupil:=Color.html("35404a")
	for row in 5:
		var y:=15+int(row in [1,2])
		for facing in [0,2,3]:
			var sprite:=cell(actor._walk_tex,Vector2i(facing,row),24)
			var eyes:Array=[[8,9],[15,14]] if facing==0 else ([[8,7]] if facing==2 else [[15,16]])
			var h:=3 if facing==0 else 2
			for pair in eyes:
				for offset in h:
					check(sprite.get_pixel(pair[0],y+offset).is_equal_approx(sclera) and sprite.get_pixel(pair[1],y+offset).is_equal_approx(pupil),"eyes retain their native shape")
				check(not sprite.get_pixel(pair[0],y-1).is_equal_approx(sclera) and not sprite.get_pixel(pair[0],y+h).is_equal_approx(sclera),"separate brows and clear edge below the eye")
			var bx:=11 if facing==0 else (5 if facing==2 else 18)
			check(sprite.get_pixel(bx,y+4).is_equal_approx(Color.html("f49c48")),"orange beak sits below the eye")
		var left:=cell(actor._walk_tex,Vector2i(2,row),24)
		left.flip_x()
		check(same_drawing(left,cell(actor._walk_tex,Vector2i(3,row),24)),"both side profiles match")
	for row in [1,2]:
		var front:=cell(actor._walk_tex,Vector2i(0,row),24)
		var toward:=6 if row==1 else 17
		var toe:=15 if row==1 else 8
		check(front.get_pixel(toward,36).is_equal_approx(Color.html("8bb8ac")) and front.get_pixel(toe,45).a>.99 and front.get_pixel(23-toe,45).a<.01,"front hand advances opposite the planted boot")
		var side:=cell(actor._walk_tex,Vector2i(2,row),24)
		check(side.get_pixel(18 if row==1 else 6,34).is_equal_approx(Color.html("8bb8ac")),"profile arm swings across the hip")

func check_motion(actor) -> void:
	var origin_tile := Vector2i(24, 24)
	for facing in 4:
		var goal: Vector2i = origin_tile + DIRECTIONS[facing] * 12
		for mode in ["schedule", "cutscene"]:
			actor.scene_end()
			actor.scene_begin()
			actor.scene_place("main", origin_tile, facing)
			if mode == "schedule":
				actor._path = [goal]
			else:
				actor.scene_walk_to(goal)
			var origin: Vector2 = actor.position
			var used := []
			var shown := Image.create_empty(96,48,false,Image.FORMAT_RGBA8)
			for tick in 96:
				var dt := (0.5 if tick == 0 else 1.0) / 96.0
				if mode == "schedule":
					actor._move(dt)
				else:
					actor.scene_step(dt)
				var phase := Walk.phase(origin.distance_to(actor.position))
				var row := Walk.pose(phase, 5)
				check(actor.frame_coords == Vector2i(facing, row), "%s frame at phase %d" % [mode, phase])
				if not row in used:
					used.append(row)
					var current := cell(actor.texture, actor.frame_coords, 24)
					var native := cell(load("res://art/zaas/walk.png"), Vector2i(phase,facing), 24)
					check(same_drawing(current, native), "%s shows authored key %d" % [mode, phase])
					shown.blit_rect(current, Rect2i(0,0,24,48), Vector2i(24*phase,0))
			check(used == [1, 3, 2, 4], "alternating contacts and passing poses")
			if facing >= 2:
				check(ProfileWalk.alternates(shown, facing), "Zaas supports each step on a different leg")
			else:
				check(ProfileWalk.lifts(shown), "Zaas lifts each foot clear of the floor through the passing beats")
			for band in [Rect2i(0,25,24,11), Rect2i(0,37,24,9)]:
				var second := Rect2i(band.position+Vector2i(48,0),band.size)
				check(not same_drawing(shown.get_region(band), shown.get_region(second)), "opposite arms and legs")
			if not capture_dir.is_empty():
				check(shown.save_png(capture_dir.path_join("zaas_%s_%s.png" % [mode,facing])) == OK,"write motion capture")
			if mode == "cutscene":
				actor.scene_step(4.0)
				check(actor.tile == goal and actor.frame_coords == Vector2i(facing, 0), "settle at destination")
			actor._path.clear()


func same_drawing(a: Image, b: Image) -> bool:
	if a.get_size()!=b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var p:=a.get_pixel(x,y)
			var q:=b.get_pixel(x,y)
			if p!=q and (p.a>0.0 or q.a>0.0):
				return false
	return true

func cell(tex: Texture2D, coords: Vector2i, width: int) -> Image:
	var size := Vector2i(width,48)
	return tex.get_image().get_region(Rect2i(coords*size,size))


func schedule_test(actor) -> void:
	var schedules:Array=[[{},Map.SCHEDULES.Zaas]]
	schedules.append_array(Map.SCHEDULE_DAYS.Zaas)
	for route in schedules:
		actor.world.story_flags.clear()
		for flag in route[0].get("flags",[]):actor.world.story_flags[flag]=true
		actor.schedule=route[1]
		for entry in actor.schedule:
			actor.snap(float(entry[0])+.1)
			actor._idle_time=0
			actor._idle(.004)
			var coord:=Vector2i(entry[2],entry[3])
			var area:String=entry[1]
			var action:String=Map.ACTION_ROWS.Zaas[int(entry[7])].get_slice(" ",0)
			match action:
				"survey":action={"mine":"listen_hatch","tunnels":"sound_pipes" if coord.x==44 else "log_readings","lake":"test_current","tidelight":"visit_waterfront","west":"log_readings"}.get(area,"survey")
				"observe":action={"lake":"lake_watch","upperlake":"observe_falls"}.get(area,"observe")
				"rest":action={"common":"read_log","home7":"polish_buckle"}.get(area,"rest")
				"eat":action="shore_lunch" if area in ["lake","tidelight"] else "eat"
				"sleep":check(actor.world.pillow==16 and actor.position==Vector2(32,56),"hatless sleeping eye meets the pillow")
			check(actor.texture.resource_path.ends_with("/"+action+".png") and actor.frame_coords.y==actor.FACING[entry[5]],"scheduled action and facing at "+area+str(coord))
			check(not actor.activity_pose.visible and not actor.activity_pose.is_processing(),"only the authored limbs and equipment are visible")
	actor.world.story_flags.clear()
	actor.schedule=Map.SCHEDULES.Zaas

func check_carried_walks(actor, prefix := "") -> void:
	var start := Vector2i(24, 24)
	for pair in [["hold_helmet","helmet_walk"],["wear_helmet","fogged_walk"],["hold_boots","shore_walk"],["hold_crate","crate_walk"],["hold_receiver","receiver_walk"]]:
		for facing in 4:
			var destination: Vector2i = start + DIRECTIONS[facing] * 6
			actor.scene_place("main", start, facing)
			actor.scene_pose(pair[0])
			actor.scene_walk_to(destination)
			var phases := {}
			var shown := Image.create_empty(144,48,false,Image.FORMAT_RGBA8)
			var arrived := false
			for tick in 900:
				actor.scene_tick(.01)
				arrived = actor.scene_step(.01)
				if arrived:
					break
				var key := Walk.phase(actor._walk_distance)
				check(actor.texture.resource_path.ends_with("/%s.png" % pair[1]) and actor.frame_coords == Vector2i(key, facing), "item stays in the hands during travel")
				if not phases.has(key):
					phases[key] = true
					shown.blit_rect(cell(actor.texture, actor.frame_coords, 36), Rect2i(0,0,36,48), Vector2i(36*key,0))
			check(phases.size() == 4 and arrived and actor.tile == destination, "four loaded footsteps reach the destination")
			check(actor._scene_track == Zaas.track_for(pair[0], facing), "keep holding the prop on arrival")
			if not capture_dir.is_empty():
				check(shown.save_png(capture_dir.path_join(prefix+"travel_%s_%s.png" % [pair[1],facing])) == OK,"capture loaded travel")
			actor.scene_pose("")
			actor.scene_walk_to(start)
			actor.scene_step(.02)
			check(actor.texture == actor._walk_tex, "regular walk after handing over the item")
			actor.scene_step(9.0)

func count_cues(value: Variant, target: Array) -> int:
	var found:=0
	if value is Array:
		if value==target:
			found+=1
		for child in value:
			found += count_cues(child,target)
	elif value is Dictionary:
		for child in value.values():
			found += count_cues(child,target)
	return found

func story_test() -> void:
	var hearts=preload("res://scripts/heart_events.gd").EVENTS
	var stories=preload("res://scripts/story_scenes.gd").SCENES
	for entry in [["zaas_2",89,74,"d","try_helmet d"],["zaas_4",35,47,"d","listen_hatch d"],["zaas_6",30,40,"u","hold_boots u"],["zaas_8",15,29,"r","inspect_winch r"]]:
		check(count_cues(hearts[entry[0]].cast,["Zaas"]+entry.slice(1))==1,"correct opening art for "+str(entry[0]))
	check(count_cues(hearts.zaas_8.backup.cast,["Zaas",113,98,"u","inspect_winch u"])==1,"bell at the fountain also has its winch")
	for entry in [["zaas_2","wear_helmet"],["zaas_2","bump_scrubber"],["zaas_4","offer_earpiece"],["zaas_4","record_heartbeat"],["zaas_6","dive_in"],["zaas_6","surface"],["zaas_6","name_the_deep"],["zaas_6","retrieve_hat"],["zaas_6","replace_hat u"],["zaas_8","pin_badge"],["zaas_8","offer_lure"],["job_4","check_sonar_crate"]]:
		check(count_cues(hearts[entry[0]].steps,["pose","Zaas",entry[1]])==1,"personal pose "+str(entry))
	check(count_cues(hearts.zaas_8.steps,["pose","Zaas","lower_bell"])==2,"bell descends at the pier or the fountain")
	for step in hearts.zaas_2.steps:
		if step[0]=="choose":
			check(count_cues(step[1][0],["pose","Zaas","wear_helmet"])==0 and count_cues(step[1][1],["pose","Zaas","wear_helmet"])==1,"only the helmet branch puts it over his hat")
	check(hearts.zaas_6.flags.has("leviathan_slain") and count_cues(hearts.zaas_6.steps,["flag","merrow_deep"])==1 and count_cues(hearts.zaas_6.steps,["mail","merrow_plaque",1])==1,"sea naming retains its story gate and mail")
	check(count_cues(hearts.zaas_8.steps,["perk","deep_sea_sonar_lure","New: the Deep-Sea Sonar Lure (deep-water fish bite sooner and more often)"])==1,"one sonar lure unlock")
	check(count_cues(hearts.job_4.steps,["mail","zaas_hydrophones",1])==1 and count_cues(hearts.job_4.steps,["pose","Zaas","hold_crate"])==2,"different crate rescues preserve one letter")
	# The north entrance moves with the springs. Zaas listens on the tile just above it.
	var springs := Vector2i(-1, -1)
	for gate in Map.INNER_DOORS:
		if gate[0] == "agri" and gate[5] == "S" and gate[6] == "repair:ponds":
			springs = Vector2i(gate[1], gate[2])
	check(springs.x >= 0 and stories.leviathan_quiet.area == "agri", "sealed springs door")
	check(count_cues(stories.leviathan_quiet.cast,["Zaas",springs.x,springs.y - 1,"d","quiet_pipes d"])==1,"kneels with hydrophone at the sealed springs")
	check(count_cues(stories.leviathan_quiet.steps,["pose","Zaas","offer_earpiece"])==2 and not stories.leviathan_heard.has("cast"),"radio-only encounter and both post-fight lines")
	check(count_cues(stories.landing_day_main.steps,["pose","Zaas","salute"])==1,"captain salutes for the group photo")

func director_test(actor,room,station) -> void:
	var hearts=preload("res://scripts/heart_events.gd").EVENTS
	var director:=Director.new()
	director._actors={"Zaas":actor}
	director.world=station
	actor.scene_begin()
	for entry in [["east",89,74,95,74,"hold_helmet","helmet_walk"],["east",89,74,94,72,"wear_helmet","fogged_walk"],["lake",30,40,31,40,"hold_boots","shore_walk"]]:
		actor.scene_place(entry[0],Vector2i(entry[1],entry[2]),2)
		director._step(["pose","Zaas",entry[5]])
		actor.scene_walk_to(Vector2i(entry[3],entry[4]));actor.scene_step(.025)
		check(actor.texture.resource_path.ends_with("/"+str(entry[6])+".png"),"correct carried drawing along route")
		actor.scene_step(10.0)
		check(actor.texture.resource_path.ends_with("/"+str(entry[5])+".png"),"retains same gear on arrival")
	var steps:Array=hearts.zaas_6.steps
	var dive:=steps.find(["pose","Zaas","dive_in"])
	var gone:=steps.find(["hide","Zaas"])
	var found:=steps.find(["show","Zaas"])
	check(dive>=0 and steps[dive+1][0]=="wait" and gone>dive and found>gone and steps[found+1]==["pose","Zaas","surface"],"dive is visible before submerging and surfaces without the hat")
	director._step(steps[found+1]);actor.scene_tick(.48)
	check(actor.texture.resource_path.ends_with("/surface.png") and actor.frame_coords.x==2,"live resurfacing key")
	var badge:Array=hearts.zaas_8.steps
	check(badge.find(["pose","Zaas","pin_badge"])<badge.find(["pose","Zaas","offer_lure"]),"Merrow receives the badge before the player receives the lure")
	actor.scene_end();director.free()

func wardrobe(actor,room,manifest:Dictionary) -> void:
	for combo in [[28,0],[29,1],[59,1],[60,0],[90,0],[91,2],[121,2],[122,0]]:
		room.day=combo[0]
		actor.scene_place("main",Vector2i(27,21),3)
		var index:int=combo[1]
		check(actor.animation_frames()==Zaas.WARDROBE[index] and actor._walk_tex==Zaas.WALKS[index] and actor._act_tex==Zaas.ACTIVITIES[index],"calendar boundary "+str(combo))
	for index in 3:
		room.day=[1,29,91][index]
		actor.scene_place("main",Vector2i(24,24),0)
		check_actions(actor,manifest,index)
		check_carried_walks(actor,["","summer_","winter_"][index])
		check_design(actor)
	room.day=1
	actor.scene_place("main",Vector2i(24,24),0)

func conversation_test(room,actor,station) -> void:
	room.current_area="mine"
	room.dialogue={"active":true,"_index":0}
	room.speaking_face="Zaas"
	station.current_area="mine"
	actor.scene_end();actor.scene_place("mine",Vector2i(9,40),2)
	actor.visible=true;actor._act="idle"
	station.dialogue=DialogueProbe.new()
	station.hud_toast=Label.new();room.add_child(station.hud_toast)
	var old_rod:int=station._count("fishing_rod")
	var old_bait:int=station._count("bait")
	station._zaas_teaches_fishing()
	check(station.dialogue.speaker=="Zaas" and station.story_flags.fishing_taught and station._count("fishing_rod")==old_rod+1 and station._count("bait")==old_bait+10,"original fishing lesson and actual rod and bait grant")
	for sitting in [false,true]:
		if sitting:
			room.seat={"dir":2,"hip":Vector2(39,45),"sort_y":46.0,"behind":true}
			actor._sit_if_seat(null,0,1,"sit")
			room.dialogue.active=true;room.dialogue._index=0;actor.present_fishing_lesson()
		var track: String="seated_" if sitting else ""
		var pos:Vector2=actor.position
		var base:Sprite2D=actor._sit_sprite if sitting else actor
		for line in [0,1,2,3,4]:
			room.dialogue._index=line;actor._process(.16)
			actor.station_motion.present(.16)
			var target=track+("cast_line" if line in [2,3] else "present_rod")
			check(actor._conversation_track==Zaas.track_for(target,2) and is_instance_valid(actor._conversation_sprite),"rod and cast match the dialogue page")
			check(actor.position==pos and base.self_modulate.a==0,"single actor drawing at the correct foot origin")
			check(actor.station_motion.action==target.trim_prefix("seated_") and actor.station_motion.seated==sitting and actor._conversation_sprite.self_modulate.a==0, "current model plays the lesson")
		room.dialogue.active=false;actor._process(.01)
		actor.station_motion.present(.01)
		check(not is_instance_valid(actor._conversation_sprite) and base.self_modulate.a==0 and actor.station_motion.visible and actor.station_motion.action not in ["present_rod","cast_line"],"restores live art when the lesson closes")
	room.seat={};actor._sit_up();room.current_area="main";station.current_area="main"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="):
			capture_dir=arg.trim_prefix("--captures=")
			DirAccess.make_dir_recursive_absolute(capture_dir)
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/zaas/clips.json"))
	var room:=Room.new()
	root.add_child(room)
	for entry in Map.SCHEDULES["Zaas"]:
		room.blocked[entry[1]]={}
	for variant in Map.SCHEDULE_DAYS.get("Zaas",[]):
		for entry in variant[1]:
			room.blocked[entry[1]]={}
	var station:=Station.new()
	station.actors=room
	station.gamepad=station.GamepadScript.new()
	station.gamepad.world=station
	station.add_child(station.gamepad)
	station._add_resident("Zaas",Map.SCHEDULES["Zaas"])
	var actor=station.residents[0]
	check(actor.get_script()==Zaas and not Station.ROMANCE.has("Zaas"),"factory and existing friendship status")
	check(station.persons["Zaas"]["portrait"] != null, "existing portrait resolves")
	check(Zaas.ARTWORK.get_animation_names().size()==manifest.clips.size()*4,"every action in every direction")
	check(PackedInt32Array(manifest.clips.walk.ms)==PackedInt32Array([167,166,167,166]),"Freya walking cadence")
	actor.world=room
	actor.scene_begin()
	actor.scene_place("main",Vector2i(24,24),0)
	wardrobe(actor,room,manifest.clips)
	check_motion(actor)
	actor.scene_begin()
	actor.scene_place("main",Vector2i(24,24),2)
	actor.scene_pose("log_readings l")
	actor.scene_tick(.39)
	var prev: int=actor.frame_coords.x
	actor.scene_face(3)
	check(actor.frame_coords==Vector2i(prev,3),"turn while displaying the same drawing")
	room.seat={"dir":2,"hip":Vector2(39,45),"sort_y":46.0,"behind":false}
	for pair in [["log_readings","seated_log_readings"],["hear_tide","seated_hear_tide"],["offer_lure","seated_offer_lure"],["eat","seated_eat"],["read","seated_read"],["read_log","seated_read_log"]]:
		check(actor.scene_pose(pair[0]+" l"),"select chair gesture")
		var track:StringName=Zaas.track_for(pair[1],2)
		actor.scene_tick(actor.animation_frames().get_frame_duration(track,0)+.01)
		check(actor._sit_sprite.texture==actor.animation_frames().get_frame_texture(track,1),"seated drawing "+str(pair[1]))
	check(actor.scene_pose("listen_hatch l") and actor._sit_seat.is_empty(),"leaves the chair to listen at the hatch")
	room.seat={}
	actor.scene_end()
	for day in [1,29,91]:
		room.day=day
		schedule_test(actor)
	story_test()
	room.day=1
	actor.scene_place("main",Vector2i(102,119),0)
	conversation_test(room,actor,station)
	director_test(actor,room,station)
	room.free()
	station.free()
	for note in failures:
		printerr(note)
	print("%d Zaas animation checks, %d failures." % [count,failures.size()])
	quit(0 if failures.is_empty() else 1)

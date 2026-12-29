extends SceneTree

const EVENT := "family_6"
const SHEET := "res://art/fx/paper_lantern.png"
const FAMILY := ["Maren", "Pip", "Owen"]
const LETTER := "pip_lanterns"
var failures: Array[String] = []
var known_hands := {}
var pictures := {}
var save_file := ""


func _initialize() -> void:
	test.call_deferred()


func verify(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func set_up(s) -> void:
	s.creator.open = false
	s.creator.visible = false
	s.title.open = false
	s.welcomed = true
	s.me.sleeping = false
	for prior in ["station_history", "family_4", "maren_2", "maren_4", "owen_2", "owen_4", "pip_2", "pip_4"]:
		if not s.events_seen.has(prior): s.events_seen.append(prior)


func new_game():
	var s = preload("res://main.tscn").instantiate()
	s.save_path = save_file
	root.add_child(s)
	await process_frame
	set_up(s)
	return s


func image_for(tex: Texture2D) -> Image:
	if not pictures.has(tex.resource_path):
		pictures[tex.resource_path] = tex.get_image()
	return pictures[tex.resource_path]


func touching(person: Sprite2D, lamp: Sprite2D) -> bool:
	var body := person.get_rect()
	var cell := Vector2i(body.size)
	var src := image_for(person.texture)
	var paper := image_for(lamp.texture)
	# Test the painted bottom seam against the visible body, with one art pixel of contact tolerance.
	for y in range(9,12):
		for x in range(1,7):
			if paper.get_pixel(x+8*lamp.frame,y).a < 0.5: continue
			var pixel := lamp.to_global(lamp.get_rect().position + Vector2(x+0.5,y+0.5))
			var uv := Vector2i((person.to_local(pixel) - body.position).floor())
			for dy in range(-1,2):
				for dx in range(-1,2):
					var q := uv+Vector2i(dx,dy)
					if not Rect2i(Vector2i.ZERO,cell).has_point(q): continue
					if person.flip_h: q.x = cell.x-1-q.x
					if person.flip_v: q.y = cell.y-1-q.y
					q += Vector2i(person.region_rect.position) if person.region_enabled else person.frame_coords*cell
					if src.get_pixelv(q).a > 0.5: return true
	return false


func visible_lamps(s, lamps, check_box: bool) -> void:
	var previous: Array[Rect2] = []
	for lamp in lamps.lights:
		var frame: Rect2 = lamp.get_global_transform_with_canvas()*lamp.get_rect()
		verify(s.get_viewport_rect().encloses(frame), "All three lanterns fit inside the story camera.")
		for other in previous:
			verify(not frame.intersects(other), "All three paper silhouettes stay distinct.")
		if check_box and s.dialogue._pad != null:
			verify(not frame.intersects(s.dialogue._pad.talk_canvas_rect(s.dialogue._top)), "The dialogue panel leaves the lights in view.")
		previous.append(frame)


func held(s, lamps) -> void:
	verify(lamps.lights.size()==3 and lamps.bearers.size()==3, "Each member of the family holds one lantern.")
	for i in lamps.lights.size():
		var person = s.cutscene._actors[FAMILY[i]]
		var lamp: Sprite2D = lamps.lights[i]
		verify(lamps.bearers[i]==person and lamp.texture.resource_path==SHEET and lamp.get_rect().size==Vector2(8,12), "The right resident holds the native 8 by 12 sprite.")
		verify(lamp.scale.is_equal_approx(Vector2.ONE*s.ART) and lamp.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST, "Lanterns use the station pixel grid.")
		verify(lamp.material.light_mode==CanvasItemMaterial.LIGHT_MODE_UNSHADED, "Lit paper keeps its warm core under the evening tint.")
		var motion = person.station_motion
		verify(motion.visible and motion.action.begins_with("lantern") and person.self_modulate.a == 0, "%s holds the lantern in the current outfit (%s, visible %s, underlying opacity %.1f)." % [person.who, motion.action, motion.visible, person.self_modulate.a])
		var signature: String = "%s:%s:%s" % [person.who,motion.texture.resource_path,motion.region_rect.position]
		if not known_hands.has(signature):
			known_hands[signature] = true
			verify(touching(motion,lamp), "The lower seam meets a hand for " + signature)


func play_choice(s, pick: int) -> void:
	s.day=3
	s.minutes=1212
	s.events_seen.erase(EVENT)
	s.story_flags.erase("family_lanterns")
	s.mail_days.erase(LETTER)
	s.mail_due.erase(LETTER)
	s.mail_waiting.erase(LETTER)
	for who in FAMILY: s.persons[who].friendship=625
	s._go_to("west",Vector2i(58,12),false)
	s._event_area=s.current_area
	s._check_heart_events()
	verify(s.cutscene.running and s.cutscene.event_id==EVENT, "An ordinary evening visit starts Lanterns.")
	var opened := false
	var answered := false
	var mid_flight := false
	var goodbye := false
	var floated := false
	var last_id := 0
	var flicker := {}
	var arrivals: Array = []
	var played_poses := {}
	for tick in 7500:
		if not s.cutscene.running: break
		var lamps = s.cutscene._fx.get("paper_lanterns")
		if lamps != null:
			if last_id==0:
				last_id=lamps.get_instance_id()
			verify(lamps.get_instance_id()==last_id and not s.cutscene._fx.has("fireflies"), "The same three lights go from the family to the glass.")
			if lamps.released:
				if lamps._air_time < 0.6:
					for r in lamps._reflections: verify(is_zero_approx(r.modulate.a), "The glass reflection appears only near the end of the rise.")
				if lamps._air_time > 0.6 and lamps._air_time < 2.2:
					mid_flight = true
					for i in 3:
						verify(lamps.lights[i].position.y < lamps._from[i].y and lamps.lights[i].position.y > lamps._to[i].y, "Each lantern rises from its own grip to its own place.")
					visible_lamps(s,lamps,false)
				if lamps.settled:
					verify(lamps._reflections.size()==3, "The glass catches one edge from each paper lantern.")
					for i in 3:
						var r: Sprite2D = lamps._reflections[i]
						verify(r.position==lamps._to[i] and r.modulate.a>0.4 and r.modulate.a<0.6, "The partial reflections stay on the pane as the paper stirs.")
						verify(lamps._from[i].y - lamps._to[i].y > 46.0 and lamps.lights[i].position.distance_to(lamps._to[i]) < 1.1, "The lights stay near the star dome glass.")
		if s.dialogue.active:
			var line: String = s.dialogue._lines[s.dialogue._index]
			if line.begins_with("The West Terminal's little star dome"):
				opened = true
				verify(lamps!=null and not lamps.released and s.cutscene._fade.color.a<0.01, "Three lit lanterns are already held when the scene opens.")
			if lamps != null and not lamps.released:
				held(s,lamps)
				visible_lamps(s,lamps,true)
				for person in lamps.bearers:
					var pose: String = "%s/%s" % [person.who,person._scene_pose_row]
					if pick==0 and person._scene_pose_tex!=null and not played_poses.has(pose):
						played_poses[pose]=true
						for f in 44:
							await process_frame
							held(s,lamps)
			if s.dialogue._choosing():
				answered = true
				s.dialogue._option_at=pick
			if line.begins_with("Three lanterns lift"):
				verify(lamps!=null and lamps.settled, "A fast reader still sees the full release.")
				if lamps != null: visible_lamps(s,lamps,true)
			if "Bye, Mum. Bye, Dad." in line and not goodbye:
				goodbye=true
				if lamps != null:
					var starts: Array = lamps.lights.map(func(n): return n.position)
					# by time, not frame count: headless frames run fast and the light flickers at 3 fps
					var t0 := Time.get_ticks_msec()
					while Time.get_ticks_msec() - t0 < 1500 or flicker.size() < 4 and Time.get_ticks_msec() - t0 < 3000:
						await process_frame
						flicker[lamps.lights[0].frame]=true
						for i in 3:
							floated = floated or lamps.lights[i].position != starts[i]
					arrivals=lamps.lights.map(func(n): return n.position)
					visible_lamps(s,lamps,true)
			s.dialogue.advance()
		await process_frame
	verify(opened and answered and mid_flight and goodbye and floated and arrivals.size()==3 and flicker.size()==4, "Each answer plays the hold, release, hovering goodbye and four light frames.")
	verify(not s.cutscene.running and (last_id==0 or not is_instance_id_valid(last_id)) and s.cutscene._fx.is_empty(), "When the event ends all three sprites are removed.")
	verify(s.player._cam.offset==Vector2.ZERO and s._flag("family_lanterns") and s.events_seen.has(EVENT), "The camera and the completed story are restored after the cutscene.")
	verify(int(s.persons.Maren.friendship)==625 + (60 if pick<2 else 0) and int(s.persons.Pip.friendship)==625 + (60 if pick<2 else -20) and int(s.persons.Owen.friendship)==625, "The original friendship results for reply %d are preserved." % (pick+1))
	verify(s.mail_due.get(LETTER,-1)==s.day+1 and not s.mail_waiting.has(LETTER), "Pip's letter is scheduled for the next morning.")


func close_game(s) -> void:
	s.process_mode=Node.PROCESS_MODE_DISABLED
	for stream in s.find_children("*","AudioStreamPlayer",true,false): stream.stop()
	s.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(6)


func test() -> void:
	save_file="user://paper_lantern_qa_%d.cfg" % Time.get_ticks_usec()
	var s=await new_game()
	for who in FAMILY: s.persons[who].friendship=625
	var ev: Dictionary=s.cutscene.scene_def(EVENT)
	s.minutes=1169
	verify(not s._event_ready(ev),"The event waits until 19:30.")
	s.minutes=1170
	verify(s._event_ready(ev),"The event opens at 19:30 with six hearts and Sunday Dinner complete.")
	s.events_seen.erase("family_4")
	verify(not s._event_ready(ev),"Sunday Dinner is still required.")
	s.events_seen.append("family_4")
	s.persons.Owen.friendship=599
	verify(not s._event_ready(ev),"The whole family still needs six hearts.")
	s.persons.Owen.friendship=625
	s.minutes=1290
	verify(not s._event_ready(ev),"The event closes at 21:30.")
	Engine.time_scale=2.0
	for pick in 3:
		await play_choice(s,pick)
	s._save_game()
	await close_game(s)
	var saved=await new_game()
	verify(saved.events_seen.has(EVENT) and saved._flag("family_lanterns") and saved.mail_due.get(LETTER,-1)==saved.day+1,"The completed event and Pip's pending letter survive reloading.")
	saved.day+=1
	saved._deliver_mail()
	saved._deliver_mail()
	verify(saved.mail_waiting.count(LETTER)==1 and not saved.mail_due.has(LETTER),"Exactly one letter from Pip arrives the following morning.")
	await close_game(saved)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	pictures.clear()
	print("PAPER LANTERNS QA: three replies, ",known_hands.size()," held poses, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)

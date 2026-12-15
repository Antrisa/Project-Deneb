extends "res://tests/coop/session.gd"

const ProfileWalk = preload("res://tests/profile_walk.gd")
const Cycle = preload("res://scripts/walk_cycle.gd")
const Guests = preload("res://scripts/hotel_guests.gd")
const DELTA = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]


func game():
	super.game()
	if not host:
		return
	# Only the host gets this roster. Player two must receive the Friday
	# guests with their welcome save and build the same visible actors.
	world.day = 5
	world.hotel.stage = 1
	world.hotel.first_guests_day = 5
	for i in 10:
		world.hotel.guests.append({
			"room": str(i), "look": i + 1, "name": "Visitor %02d" % (i + 1),
			"race": Guests.LOOK_RACES[i], "mood": "Happy", "score": 3.5
		})
	world._snap_residents()


func test_walk(actor, look: int, direction: int):
	var pos: Vector2i = [Vector2i(115, 102), Vector2i(115, 106), Vector2i(126, 95), Vector2i(122, 95)][direction]
	var end: Vector2i = pos + DELTA[direction] * 3
	var message := "Guest %02d, facing %d" % [look, direction]
	actor.scene_place("main", pos, direction)
	actor.scene_walk_to(end)
	var atlas: Texture2D = actor.texture
	var img := atlas.get_image()
	var seen := {}
	var start: Vector2 = actor.position
	var distance: float = actor._walk_distance
	var valid := atlas.resource_path.ends_with("guest_%02d.png" % look)
	for t in 144:
		if actor.scene_step(1.0 / 96.0):
			break
		var beat := Cycle.phase(distance + actor.position.distance_to(start))
		seen[beat] = true
		valid = valid and actor.is_visible_in_tree() and not actor.flip_h and actor.texture == atlas
		valid = valid and actor.frame_coords == Vector2i(direction, Cycle.pose(beat, 5))
	check(valid and seen.size() == 4, message + " plays all four keys")
	check(actor.tile == end and actor.frame_coords == Vector2i(direction, 0), message + " stands at arrival")
	check(ProfileWalk.atlas(img, direction, look == 8), message + " changes supporting feet")


func run():
	await connect_both()
	world._go_to("main", Vector2i(116 if host else 114, 103), false)
	await until(func(): return world.players[other_id].area == "main", "meet at fountain")
	var visitors = world.hotel.people.walkers
	check(world.day == 5 and visitors.size() == 10, "Friday guest list reached both games")
	for visitor in visitors:
		var i := int(visitor.i)
		var g = world.hotel.guests[i]
		check(g.name == "Visitor %02d" % (i + 1) and g.race == Guests.LOOK_RACES[i], "same guest %d" % i)
		var actor = visitor.r
		actor.scene_begin()
		for d in 4:
			test_walk(actor, i + 1, d)
		actor.scene_end()
		await process_frame
	await barrier("MeetSara")
	world._go_to("top", Vector2i(22 if host else 24, 23), false)
	await until(func(): return world.players[other_id].area == "top", "survey with partner")
	var total := 0
	for pad in world.sara_nodes:
		if pad[1] != "top":
			continue
		var actor = pad[0]
		actor.automatic_idle = false
		actor.set_process(false)
		check(actor.is_visible_in_tree(), "visible survey projection")
		for name in actor.animation_names():
			world._sara_play(name)
			var clip = actor.clips[name]
			var ok: bool = actor.current_clip == name
			var body: Image = actor.body.texture.get_image()
			var props: Image = actor.objects.texture.get_image()
			var object_spotted := false
			for i in 24:
				var frame := Rect2i(80 * i, 0, 80, 96)
				var drawn: bool = not body.get_region(frame).is_invisible()
				var prop_frame := Rect2i(128 * i, 0, 128, 96)
				var has_prop: bool = not props.get_region(prop_frame).is_invisible()
				if drawn and actor.body.frame == i:
					total += 1
				if i == 12:
					ok = ok and drawn
				object_spotted = object_spotted or has_prop
				ok = ok and actor.body.frame == i and actor.objects.frame == i
				actor._process(1.0 / float(clip.fps) + 0.000001)
			check(ok and object_spotted == (clip.prop != null), "projection and objects " + name)
	check(total >= 780, "all projection clips reached the dais")
	check(world.link.together(), "both games stayed connected")
	await finish()

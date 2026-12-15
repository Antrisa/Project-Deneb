extends "res://tests/coop/session.gd"

const ProfileWalk = preload("res://tests/profile_walk.gd")
const Clock = preload("res://scripts/walk_cycle.gd")
const DIRECTIONS := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]
# The straight stretches on the south and east sides of the fountain.
const START := [Vector2i(115, 102), Vector2i(115, 106), Vector2i(126, 95), Vector2i(122, 95)]


func crossing(actor, direction: int):
	var label: String = actor.who + " / " + str(direction)
	var origin: Vector2i = START[direction]
	var end: Vector2i = origin + DIRECTIONS[direction] * 4
	actor.scene_place("main", origin, direction)
	actor.scene_walk_to(end)
	var seen := {}
	var source: Texture2D = actor.texture
	var img := source.get_image()
	var strip := Image.create_empty(96, 48, false, Image.FORMAT_RGBA8)
	var clean := true
	var start_distance: float = actor._walk_distance
	var start_position: Vector2 = actor.position
	for step in 190:
		if actor.scene_step(1.0 / 96.0):
			break
		var travel := start_position.distance_to(actor.position)
		var beat := Clock.phase(start_distance + travel)
		var row := beat + 1 if actor.who == "Kit" else Clock.pose(beat, 5)
		if (
			actor.texture != source or not actor.is_visible_in_tree()
			or actor.frame_coords != Vector2i(direction, row) or actor.flip_h
		):
			clean = false
		if not seen.has(beat):
			var frame := Rect2i(actor.frame_coords * Vector2i(24, 48), Vector2i(24, 48))
			strip.blit_rect(img, frame, Vector2i(24 * beat, 0))
			seen[beat] = true
	check(clean and seen.size() == 4, label + " visible four-beat walk in travel order")
	check(actor.tile == end and actor.frame_coords == Vector2i(direction, 0), label + " arrival")
	if direction >= 2 and ProfileWalk.two_legs(actor.who):
		check(ProfileWalk.alternates(strip, direction), label + " two distinct supporting boots")
	elif direction < 2 and actor.who in ["Ana", "Artie", "Freya", "Garrick", "Job", "Maren", "Owen", "Pip", "Jasper", "Kit", "Saffi", "Rusk", "Wren", "Bram", "Merrow", "Nub", "Stu", "Tobbin", "Corvin", "Evarra", "Ilvessa", "Quill", "Ix'ali", "Tar'Besh", "Tav'rin", "Vzz'ket", "Garo", "Moro", "Ooma", "Zaas"]:
		check(ProfileWalk.lifts(strip), label + " four distinct steps")
	check(actor.scene_pose("wave"), label + " wave after walking")
	var first: int = actor.frame
	var posed := false
	for tick in 10:
		actor.scene_tick(0.10)
		posed = posed or first != actor.frame
	check(posed and actor.visible, label + " playing gesture")
	actor.scene_pose("")
	check(actor.texture == source and actor.frame_coords.y == 0, label + " standing again")


func run():
	await connect_both()
	world._go_to("main", Vector2i(116 if host else 114, 103), false)
	var other = world.players[other_id]
	await until(func(): return other.area == "main", "partner at the fountain")
	await barrier("AtFountain")
	var cast := {}
	for actor in world.residents:
		if not world._resident_models.has(actor.who):
			continue
		cast[actor.who] = true
		actor.scene_begin()
		for direction in 4:
			crossing(actor, direction)
		actor.scene_end()
		await process_frame
	check(cast.size() == 34, "all 34 named residents took a turn " + str(cast.keys()))
	check(world.link.together() and other.area == "main", "both players stayed together")
	await finish()

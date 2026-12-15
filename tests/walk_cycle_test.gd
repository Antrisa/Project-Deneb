extends SceneTree

const ProfileWalk = preload("res://tests/profile_walk.gd")

const Walk = preload("res://scripts/walk_cycle.gd")
const Player = preload("res://scripts/player.gd")
const Resident = preload("res://scripts/resident.gd")
const MapData = preload("res://scripts/map_data.gd")
const Npcs = preload("res://scripts/npc_data.gd")

class WalkWorld extends Node2D:
	var wall := false
	var right_wall := INF
	var lower_wall := INF
	var footsteps := 0
	var pickups_ended := 0
	var blocked := {"test": {}}
	var warps := {"test": {}}
	var current_area := "test"

	func solid_at(point: Vector2) -> bool:
		return wall or point.x > right_wall or point.y > lower_wall

	func sfx(effect: String, _pitch: float, _volume: float) -> void:
		if effect.begins_with("step"):
			footsteps += 1

	func player_did(action: String, _args: Array, _dir: int) -> void:
		if action == "put_away_pickup":
			pickups_ended += 1

	func step_sound() -> String:      # main.gd picks a footstep to suit the floor
		return "step_base"

	func player_overlaps_tile(_area: String, _tile: Vector2i) -> bool:
		return false

	func resident_bump(_place: String, _tile: Vector2i) -> void:
		pass

var errors: Array[String] = []


func check(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)


func _initialize() -> void:
	call_deferred("run")


func check_commute(world: WalkWorld) -> void:
	# Half a second down the corridor and around a corner, at very
	# different frame rates. Stopping short on every tile used to add up.
	for hz in [10, 30, 60, 120]:
		var walker := Resident.new()
		walker.setup(world, "Freya", load("res://art/npc_freya.png"), [], {})
		world.add_child(walker)
		walker.area = "test"
		walker._lane = Vector2.ZERO
		walker.position = walker._spot(Vector2i.ZERO)
		walker._path = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]
		for tick in (hz / 2):
			walker._move(1.0 / hz)
		var expected := walker._spot(Vector2i(1, 0)) + Vector2(0, 8)
		check(walker.position.distance_to(expected) < 0.001, "Corner at %d Hz" % hz)
		check(absf(walker._walk_distance - 24.0) < 0.001, "Stride at %d Hz" % hz)
		walker.free()

	var stu := preload("res://scripts/stu_resident.gd").new()
	stu.setup(world, "Stu", stu.DRIFTER_WALK, [], {})
	world.add_child(stu)
	stu.area = "test"
	stu._lane = Vector2.ZERO
	stu.position = stu._spot(Vector2i.ZERO)
	stu._path = [Vector2i(1,0), Vector2i(2,0), Vector2i(3,0)]
	stu._hauling = true
	for i in 4:
		stu._move(1.0 / 6.0)
		check(stu.texture.resource_path.ends_with("/luggage_walk.png"), "Suitcase visible at step %d" % i)
	check(is_zero_approx(stu._walk_distance), "Reached Stu's loop boundary")
	stu.free()


func check_scene_walk(world: WalkWorld) -> void:
	# Both sides of a paired walk must round the bend and arrive together,
	# including the frame where they plant their feet and start a dialogue.
	for hz in [10, 30, 60, 120, 144]:
		var player := Player.new()
		player.world = world
		world.add_child(player)
		player.set_process(false)
		var npc := Resident.new()
		npc.setup(world, "Freya", load("res://art/npc_freya.png"), [], {})
		world.add_child(npc)
		npc.area = "test"
		npc.position = npc._spot(Vector2i.ZERO)
		player.position = npc.position + Vector2(0, 32)
		npc._scene_path = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]
		var points := []
		for tile in npc._scene_path:
			points.append(npc._spot(tile) + Vector2(0, 32))
		var delta: float = 1.0 / hz
		for i in hz:
			var arrived := player.scene_step(points, delta)
			var together := npc.scene_step(delta)
			check(arrived == together and arrived == (i == hz - 1), "Paired arrival at %d Hz, tick %d" % [hz, i])
			check(player.position.distance_to(npc.position + Vector2(0, 32)) < 0.002, "Side by side at %d Hz" % hz)
			if i == hz / 2 - 1:
				check(absf(player._walk_distance - 24.0) < 0.001, "Unbroken scene stride at %d Hz" % hz)
		player.scene_halt()
		check(npc.tile == Vector2i(2, 1) and points.is_empty(), "Paired walk complete")
		check(npc.frame_coords == Vector2i(3, 0) and player._sprite.frame_coords == npc.frame_coords, "Both standing at the end of the scene walk")
		npc.free()
		player.free()
	world.footsteps = 0


func check_slow_walk(world: WalkWorld) -> void:
	# Walk alongside a resident at the same speed, well away from (0, 0).
	# Subtracting two rounded map positions can delay a contact by a tick.
	for hz in [10, 30, 60, 120, 144]:
		var player := Player.new()
		player.world = world
		world.add_child(player)
		player.set_process(false)
		var npc := Resident.new()
		npc.setup(world, "Freya", load("res://art/npc_freya.png"), [], {})
		world.add_child(npc)
		npc.area = "test"
		npc._lane = Vector2.ZERO
		npc.position = npc._spot(Vector2i(69, 32))
		for x in range(70, 78):
			npc._path.append(Vector2i(x, 32))
		player.position = npc.position + Vector2(0, 32)
		Input.action_press("walk_slow")
		Input.action_press("move_right")
		var missed := 0
		for i in 2 * hz:
			player._process(1.0 / hz)
			npc._move(1.0 / hz)
			var phase := floori((i + 1) * 6.0 / hz) % 4
			var pose := Vector2i(3, Walk.POSES[phase])
			if player._sprite.frame_coords != pose or npc.frame_coords != pose:
				missed += 1
		check(missed == 0, "%d mistimed poses walking beside Freya at %d Hz" % [missed, hz])
		Input.action_release("move_right")
		Input.action_release("walk_slow")
		npc.free()
		player.free()
	world.footsteps = 0


func check_kit(world: WalkWorld) -> void:
	# Kit's artist arranged rows chronologically. Walking left at 30 Hz on
	# a large map used to switch the second drawing one tick too late.
	for hz in [10, 30, 60, 120, 144]:
		for scene in [false, true]:
			var kit = preload("res://scripts/kit_resident.gd").new()
			kit.setup(world, "Kit", load("res://art/npc_kit.png"), [], {})
			world.add_child(kit)
			kit.area = "test"
			kit.position = kit._spot(Vector2i(81, 33))
			kit._lane = Vector2.ZERO
			for x in range(80, 74, -1):
				if scene:
					kit._scene_path.append(Vector2i(x, 33))
				else:
					kit._path.append(Vector2i(x, 33))
			kit._scene_path.append(Vector2i(75, 32))
			kit._path.append(Vector2i(75, 32))
			var missed := 0
			for frame in 2 * hz:
				if scene:
					kit.scene_step(1.0 / hz)
				else:
					kit._move(1.0 / hz)
				var phase := Walk.phase(48.0 * (frame + 1) / hz)
				if kit.frame_coords.y != 1 + phase:
					missed += 1
			check(missed == 0, "Kit %d late poses at %d Hz, cutscene %s" % [missed, hz, scene])
			kit.free()


func run() -> void:
	var world := WalkWorld.new()
	root.add_child(world)
	check_commute(world)
	check_scene_walk(world)
	check_kit(world)
	var player := Player.new()
	player.world = world
	world.add_child(player)
	player.set_process(false)
	var actions := ["move_down", "move_up", "move_left", "move_right"]
	for action in actions + ["walk_slow"]:      # main.gd adds walk_slow (Shift) at start-up
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	check_slow_walk(world)
	for d in 4:
		Input.action_press(actions[d])
		player._process(0.01)
		check(player._sprite.frame_coords == Vector2i(d, 1), "First contact in direction %s" % d)
		for expected in [3, 2, 4, 1]:
			player._process(Walk.UNITS_PER_PHASE / Player.SPEED)
			check(player._sprite.frame_coords == Vector2i(d, expected), "Player direction %d, row %d" % [d, expected])
		Input.action_release(actions[d])
		player._process(0.01)
		check(player._sprite.frame_coords == Vector2i(d, 0), "Standing on release")
	check(world.footsteps == 12, "A sound only when a foot lands")
	player.show_pickup(preload("res://art/items/frost_berry.png"))
	player._process(0.35)
	check(player._held.visible and world.pickups_ended == 0, "Hold the harvest up while standing still")
	world.wall = true
	var before := player.position
	Input.action_press("move_right")
	player._process(0.2)
	check(world.footsteps == 12 and player.position == before and player._sprite.frame_coords == Vector2i(3, 0), "No stride or step against a solid wall")
	check(not player._held.visible and world.pickups_ended == 1, "Walking puts the harvest away for both players")
	world.wall = false
	# Sliding along a wall takes only the vertical part of the diagonal step.
	world.right_wall = player.position.x + 8.0
	Input.action_press("move_down")
	player._process(9.0 / Player.SPEED)
	check(player.position.x == before.x and player.position.y > before.y, "Slide along the wall")
	check(absf(player._walk_distance - player.position.distance_to(before)) < 0.001, "Slide uses only the free axis")
	check(player._sprite.frame_coords.y == 1, "A blocked axis cannot advance the gait")
	world.right_wall = INF
	world.lower_wall = player.position.y + 1.0
	before = player.position
	player._process(9.0 / Player.SPEED)
	check(player.position.x > before.x and player.position.y == before.y, "Slide under a horizontal wall")
	check(player._sprite.frame_coords.x == 3, "Facing follows the open axis")
	world.lower_wall = INF
	Input.action_release("move_down")
	player.scene_halt()
	player.set_carrying(true)
	player._process(0.01)
	player._process(Walk.UNITS_PER_PHASE / Player.CARRY_SPEED)
	check(player._sprite.frame_coords.y == 3, "Carrying follows actual distance")
	player.frozen = true
	player._process(0.1)
	check(player._sprite.frame_coords.y == 0, "Frozen during dialogue")
	Input.action_release("move_right")

	var scheduled := MapData.SCHEDULES.size()
	for who in MapData.SCHEDULES:
		var path := "res://art/npc_%s.png" % Npcs.PEOPLE[who].id
		var tex := load(path) as Texture2D
		check(tex != null and tex.get_size() == Vector2(96, 240), who + " has a native, independent walk")
		if tex == null:
			continue
		# Activities and their poses come from each resident's art/<who>/ SpriteFrames since the 5 Dec animation
		# pack (tests/resident_day_test.gd, tests/roster_with_zaas.gd), not the old npc_<id>_act.png rows.
		var img := tex.get_image()
		for d in 4:
			var drawings: Array = []
			for row in Walk.POSES:
				var pixels := img.get_region(Rect2i(d * 24, row * 48, 24, 48)).get_data()
				if not drawings.has(pixels):
					drawings.append(pixels)
			if d >= 2 and ProfileWalk.two_legs(who):
				check(ProfileWalk.atlas(img, d), "%s changes the supporting foot in profile" % who)
			else:
				check(drawings.size() >= 3, "%s direction %d needs its own walk drawings" % [who, d])

	for i in range(1, 11):
		var guest := load("res://art/guests/guest_%02d.png" % i) as Texture2D
		for facing in 4:
			check(ProfileWalk.atlas(guest.get_image(), facing, i == 8), "guest %d alternates feet, facing %d" % [i, facing])
	var solid := load("res://art/npc_sara_solid.png") as Texture2D
	for facing in 4:
		check(ProfileWalk.atlas(solid.get_image(), facing), "S.A.R.A. alternates feet, facing %d" % facing)

	var resident := Resident.new()
	var entry := [[0, "test", 3, 0, 26, "r", "work", 0]]
	var freya: Texture2D = load("res://art/npc_freya.png")
	var activity: Texture2D = load("res://art/npc_freya_act.png")
	resident.setup(world, "Freya", freya, entry, {}, activity)
	world.add_child(resident)
	resident.area = "test"
	resident._entry = 0
	resident._target_area = "test"
	resident._target_tile = Vector2i(3, 0)
	resident.position = resident._spot(Vector2i.ZERO)
	resident._path = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	resident._move(0.01)
	check(resident.frame_coords == Vector2i(3, 1), "NPC contact")
	# Move in small steps, as in the game, so each tile transition remains part of the stride.
	var seen: Array = [resident.frame_coords.y]
	while not resident._path.is_empty():
		resident._move(1.0 / 60.0)
		if resident.frame_coords.y != seen.back():
			seen.append(resident.frame_coords.y)
	check(seen.slice(0, 5) == [1, 3, 2, 4, 1], "NPC gait across adjacent tiles")
	resident._move(0.01)
	resident._idle(0.1)
	check(resident.texture == activity and resident.vframes == int(activity.get_height() / 48), "Action rows after arrival")
	resident._unsettle()
	check(resident.texture == freya and resident.vframes == 5 and resident.offset == Vector2(-12, -48), "Activity back to full native walk")
	resident._act = "chess"
	resident._idle(0.1)
	check(resident.vframes == 5 and resident.frame_coords.y == 0, "Seated activity uses a single standing cell")

	var legacy: Texture2D = load("res://art/npc_sara.png")
	check(Walk.rows(legacy) == 3, "Three-row legacy sheet")
	for phase in 4:
		check(Walk.pose(phase, 3) == [1, 0, 2, 0][phase], "Legacy row order")
	player.set_sheet(legacy)
	check(player._sprite.vframes == 3, "Player accepts legacy sheets")
	world.free()
	for message in errors:
		push_error(message)
	if errors.is_empty():
		print("PASS: %d scheduled resident sheets, player and resident gait, contacts, collision, carrying, activities and legacy sheets." % scheduled)
	quit(0 if errors.is_empty() else 1)

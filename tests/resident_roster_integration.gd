extends SceneTree

const Station = preload("res://scripts/main.gd")
const MapData = preload("res://scripts/map_data.gd")
const Cutscene = preload("res://scripts/cutscene.gd")
const Player = preload("res://scripts/player.gd")
const DIRECTIONS := [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]
const FACES := ["d", "u", "l", "r"]
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func test_partner(world, director, resident, player) -> void:
	var who: String = resident.who
	world.partner = who
	world.spouse = ""
	world.current_area = "lounge"
	resident.area = "lounge"
	resident.position = Vector2(80, 80)
	resident.visible = true
	resident._act = "idle"
	resident.in_scene = true
	player.position = resident.position + Vector2(-24, -2)
	var steps: Array = world.wedding_scene().steps
	var kiss := steps.find(["kiss", who])
	check(kiss > 0 and steps[kiss - 1][0] == "say", who + " has one kiss after the vows")
	check(steps.count(["kiss", who]) == 1, who + " has one ceremony cue")
	director._actors[who] = resident
	director._step(["kiss", who])
	var ceremony = world._freya_pairing
	check(is_instance_valid(ceremony), who + " wedding plays")
	if is_instance_valid(ceremony):
		ceremony.finish()
	check(resident.in_scene and resident.visible and player.visible, who + " returns to ceremony")
	resident.in_scene = false
	world.partner = ""
	world.spouse = who
	var resource: SpriteFrames = resident.animation_frames()
	for i in 4:
		player.position = resident.position + DIRECTIONS[i] * (24 if i >= 2 else 18) - Vector2(0, 2)
		var player_origin: Vector2 = player.position
		var resident_origin: Vector2 = resident.position
		world._spouse_choice(1, who)
		var pair = world._freya_pairing
		check(is_instance_valid(pair), who + " can kiss in " + FACES[i])
		if not is_instance_valid(pair):
			continue
		var track := StringName("kiss_" + FACES[i])
		check(pair._facing == i and pair._art == resource, who + " uses personal art and the requested facing")
		check(resource.get_frame_count(track) == 8, who + " uses eight kiss drawings")
		pair.show_time(pair._key_starts[4] + 0.10)
		var frame: AtlasTexture = pair._freya_sprite.texture
		var expected: AtlasTexture = resident.station_motion.paired_frame(i, 4)
		check(frame.atlas == expected.atlas and frame.region == expected.region and frame.atlas.resource_path.begins_with("res://art/scene_motion/"), who + " uses the current outfit")
		check(pair._partner_sprite.texture == pair.Pilot.walk_texture(player.front_sheet()) and pair._partner_sprite.frame_coords == Vector2i(pair.OPPOSITE[i], pair.Pilot.Art.BLINK) and pair._heart_sprite.visible, who + " and player make contact")
		pair.finish()
		check(player.position == player_origin and resident.position == resident_origin and player.visible and resident.visible, who + " restores both actors")
	world.spouse = ""

func run() -> void:
	var world := Station.new()
	var room := Node2D.new()
	root.add_child(room)
	world.actors = room
	world.day = 1
	var player := Player.new()
	room.add_child(player)
	world.player = player
	var director := Cutscene.new()
	director.world = world
	check(MapData.SCHEDULES.size() == 34, "all scheduled residents are accounted for")
	check(world._resident_models.size() == MapData.SCHEDULES.size(), "one model for each scheduled resident")
	for who in MapData.SCHEDULES:
		world._add_resident(who, MapData.SCHEDULES[who])
		var npc = world._resident_named(who)
		var slug: String = who.to_lower().replace("'", "")
		var id: String = world.persons[who].id
		check(is_instance_valid(npc) and npc.get_script().resource_path == "res://scripts/" + slug + "_resident.gd", who + " uses the personal resident at the game factory")
		check(world.persons[who].portrait != null, who + " existing game portrait resolves")
		var texture_path: String = npc._walk_tex.resource_path if npc._walk_tex != null else ""
		var has_walk: bool = texture_path == "res://art/kit/walk_motion.png" if who == "Kit" else texture_path.get_file().begins_with("npc_" + id)
		check(has_walk, who + " loads personal walking atlas")
		check(world.PAIRED_RESIDENTS.has(who) == world.ROMANCE.has(who), who + " keeps the established friendship or romance role")
	for who in world.ROMANCE:
		test_partner(world, director, world._resident_named(who), player)
	print("%d integration checks across %d residents and %d marriage partners, %d failures." % [checks, MapData.SCHEDULES.size(), world.ROMANCE.size(), failures.size()])
	for note in failures:
		printerr(note)
	director.free()
	room.free()
	world.free()
	quit(0 if failures.is_empty() else 1)

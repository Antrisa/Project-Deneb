extends SceneTree
## Regression checks at the 16 × 32 render grid, after dye, outfit and gear composition.
const Art = preload("res://scripts/pilot_art.gd")
const Motion = preload("res://scripts/pilot_motion.gd")
const Maker = preload("res://scripts/player_maker.gd")
const Player = preload("res://scripts/player.gd")
const Partner = preload("res://scripts/player_partner.gd")
const Poses = preload("res://scripts/player_poses.gd")
const Walk = preload("res://scripts/walk_cycle.gd")

var failures: Array[String] = []


func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)


# Clear pixels can carry different hidden colours after a blend.
func same_picture(a: Image, b: Image) -> bool:
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if p.a8 != q.a8 or (p.a8 > 0 and p != q):
				return false
	return true


func _initialize() -> void:
	run.call_deferred()


func _eyes(maker: Maker) -> void:
	# Check the white, the pupil and the lower iris in every facing with
	# visible eyes. These pixels must survive bangs, headgear and lifted arms.
	var hats := ["", "knit_cap", "straw_hat", "hard_hat", "aegis_helm", "glare_visor"]
	for i in maker.choice_count("hair"):
		var look := maker.defaults(i % 2)
		look.hair = i
		look.tops = i % 10
		look.bottoms = (i * 3) % 10
		look.worn_head = hats[i % hats.size()]
		look.worn_hat = "woven_scarf"
		look.worn_boots = Art.BOOTS[i % Art.BOOTS.size()]
		look.eyeColor = "#14ae95"
		var face := Art.native(maker._tinted("faces", look))
		var walk := maker.sheet(look) as Art.WalkSheet
		var poses := maker.action_sheet(look) as Poses.ActionSheet
		var body := walk.motion.get_image()
		var carry := Art.native(poses.get_image())
		check(body.get_size() == Vector2i(64, 32 * Art.ROWS), "Pilot atlas dimensions")
		for row in 5:
			var y := row * 32 + 11 + int(row in [1, 2])
			for x in [5, 6, 9, 10, 36, 37, 58, 59]:
				for v in [y, y+1]:
					var c := face.get_pixel(x, v)
					if row > 0:
						var run_y: int = (Art.RUN - 1)*32 + v
						check(body.get_pixel(x, run_y) == c, "Run eye occlusion")
					check(c.a8 == 255 and body.get_pixel(x, v) == c and carry.get_pixel(x, v) == c,
						"Eye occlusion at %s for cut %s" % [Vector2i(x, v), i])
		check(body.get_pixel(6, 12).g8 > body.get_pixel(6, 12).r8, "Iris dye")
		check(body.get_pixel(5, 12) == Color("fffdf3"), "Eye white")
		check(body.get_pixel(6, 12 + 32*Art.BLINK) == Color("1f112a"), "Closed eyelid")
		for d in 4:
			if d != 1:
				var paired := Partner.partner_atlas(walk, d, i).get_image()
				var origin := Vector2i(4*36 + 6 + [0, 0, -2, 2][d], int(d == 0))
				for start in [[7, 14], [], [6], [15]][d]:
					for x in range(start, start + 3):
						var lid := paired.get_pixelv(origin + Vector2i(x, 17))
						var cheek := paired.get_pixelv(origin + Vector2i(x, 18))
						check(lid == Color("1f112a") and cheek != Color("fffdf3"), "Paired eyelid edge")
			# The expedition coat can sway through y=26. The ankles and boots
			# below that hem stay put, including during the swallow.
			var feet := body.get_region(Rect2i(16*d, 27, 16, 5))
			for row in [Art.BLINK, Art.BREATH, Art.GLANCE, Art.CHECK, Art.TAP, Art.GULP]:
				var boot := body.get_region(Rect2i(16*d, row*32 + 27, 16, 5))
				check(boot.get_data() == feet.get_data() and not boot.is_invisible(), "Planted feet on row %d cut %d dir %d" % [row, i, d])
			for row in 4:
				var run := body.get_region(Rect2i(d*16, (Art.RUN + row)*32, 16, 32))
				var walk_pose := body.get_region(Rect2i(d*16, (row+1)*32, 16, 32))
				# Both gaits pass through the same stand; only the strides differ.
				check(same_picture(run, walk_pose) == (row >= 2), "Run strides apart, shared pass")
				check(not run.get_region(Rect2i(0, 30, 16, 1)).is_invisible(), "Running foot on baseline")
				check(run.get_region(Rect2i(0, 31, 16, 1)).is_invisible(), "Running foot margin")
				# The hands of a walking contact reach row 25, so compare from the shin down.
				var aim := Art.native(poses.aim_walk.get_image().get_region(Rect2i(d*24, row*48, 24, 48)))
				var base := body.get_region(Rect2i(d*16, (row+1)*32 + 26, 16, 6))
				check(aim.get_region(Rect2i(0, 26, 16, 6)).get_data() == base.get_data(), "Aimed steps match walk")


func _seated(p: Player, maker: Maker) -> void:
	p.position = Vector2(17, 30)
	var hip := p.position + Vector2(0, -4)
	for d in 4:
		p.set_sitting(true, d, hip, hip.y)
		var at := p._sit_sprite.position
		check(at + Vector2(8, 24) + p.position == hip, "Hip anchor")
		check(p._pilot_seat.is_visible_in_tree() and not p._pilot.is_visible_in_tree(), "Only seated pose visible")
		var picture := p._pilot_seat.texture.get_image()
		for i in 3:
			var hidden := picture.get_region(Rect2i(0, i*32+24, 16, 8))
			check(hidden.is_invisible(), "Seat back must cover rest, blink and breath")
		p._idle_seconds = 2.52
		p._refresh_body_pose()
		check(p._pilot_seat.frame == 1, "Blink seated")
		p._idle_seconds = 9.9
		p._refresh_body_pose()
		check(p._pilot_seat.frame in [0, 2], "No wrist gesture while seated")
		var look := maker.defaults((d+1) % 2)
		p.set_sheet(maker.sheet(look), maker.action_sheet(look))
		check(p._pilot_seat.texture.get_image().get_data() != picture.get_data(), "Seated wardrobe refresh")
		check(p._sit_sprite.position == at, "Seat anchor unchanged on costume switch")
		p.set_sitting(false, d)
		check(p._pilot.frame_coords == Vector2i(d, 0) and not p._sit_sprite.visible, "Stand facing seat direction")


func _controller(maker: Maker) -> void:
	var p := Player.new()
	p.remote = true
	root.add_child(p)
	p.set_process(false)
	check(p._pilot.visible and p._pilot_tools.visible, "Fallback textures include pilot motion")
	var look := maker.defaults()
	var walk := maker.sheet(look)
	var actions := maker.action_sheet(look)
	p.set_sheet(walk, actions)
	check(p._pilot.global_scale.is_equal_approx(Vector2.ONE), "One world pixel per drawn pixel")
	check(p._pilot_tools.texture.get_size() == Vector2(64, Poses.COUNT*32), "Action row count")
	check(p._pilot_sleeve.texture.get_size() == Vector2(64, 128), "Watering overlay")
	for entry in [[1.35, Art.BREATH], [2.52, Art.BLINK], [9.50, Art.GLANCE], [10.0, Art.CHECK], [10.20, Art.TAP]]:
		p._idle_seconds = entry[0]
		p._refresh_body_pose()
		check(p._pilot.frame_coords.y == entry[1], "Idle at %.2f" % entry[0])
	var distance := 0.0
	# Sample both gaits at the same interval as a remote player. The phase
	# is continuous as a player alternates between holding and releasing Shift.
	for i in 20:
		var running := i >= 7 and i < 14
		distance += (Player.SPEED if running else Player.WALK_SPEED) * Walk.POSE_INTERVAL
		p.remote_follow(Vector2(distance, 0), 3, true, Walk.POSE_INTERVAL)
		p._process(Walk.POSE_INTERVAL)
		var row: int = Walk.POSES[Walk.phase(distance)]
		var display: int = Art.RUN + row - 1 if running else row
		check(p._idle_seconds == 0.0 and p._pilot.frame_coords == Vector2i(3, display), "Walk and run phase")
		if running:
			continue
		p.set_carrying(true)
		check(p._pilot_tools.is_visible_in_tree() and p._pilot_tools.frame_coords == p._pilot.frame_coords, "Carry feet")
		p.set_carrying(false)
	p.scene_halt()
	_seated(p, maker)
	check(p.play_eating(look), "Eating starts")
	for entry in [[.5, Art.RELEASE], [.61, Art.BITE], [.76, Art.CHEW], [.86, Art.GULP], [.96, Art.SMILE]]:
		p._eat_time = entry[0]
		p._animate_eating()
		check(p._pilot.frame_coords == Vector2i(0, entry[1]) and p._sprite.position == Vector2(-8, -30), "Bite %.2f" % entry[0])
	p._process(.2)
	check(not p.eating and p._pilot.frame_coords.y == 0 and not p._eat_mouth.visible, "Eating ends cleanly")
	p.set_sheet(ImageTexture.create_from_image(walk.get_image()))
	check(not p._pilot.visible and p._sprite.self_modulate.a == 1.0, "Ordinary texture fallback")
	p.set_sheet(walk, actions)
	check(p._pilot.visible and p._sprite.self_modulate.a == 0.0, "Restore pilot")
	p.free()


func run() -> void:
	var maker := Maker.new()
	if not maker.load_layers() or maker._pilot == null:
		push_error("Could not load the pilot art. Import the new wardrobe layers first.")
		quit(1)
		return
	_eyes(maker)
	_controller(maker)
	for message in failures.slice(0, 12):
		push_error(message)
	if failures.is_empty():
		print("PASS: 16 × 32 eyes, dyed layers, steps, carrying, idle, seated gear changes, eating and fallback.")
	else:
		print("Failures: ", failures.size())
	quit(0 if failures.is_empty() else 1)

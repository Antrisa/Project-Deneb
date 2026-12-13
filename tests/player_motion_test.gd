extends SceneTree

const Maker = preload("res://scripts/player_maker.gd")
const Player = preload("res://scripts/player.gd")
const Poses = preload("res://scripts/player_poses.gd")
const Partner = preload("res://scripts/player_partner.gd")

var contacts := 0


func _initialize() -> void:
	run.call_deferred()


func check_tool_keys(p: Player, d: int) -> void:
	var origin := p.position
	for item in ["axe", "steel_axe"]:
		contacts = 0
		assert(p.tool_action(item, "chop"))
		var frames := []
		for i in 45:
			if p._held.visible:
				var row := p._action_body.frame_coords.y
				if frames.is_empty() or row != frames.back():
					frames.append(row)
				var grip: Vector2 = p.CHOP_GRIPS[d][p._chop_frame()]
				var where := p.to_local(p._held.to_global(grip - Vector2(40, 40)))
				assert(where.is_equal_approx(Poses.world_grip(row, d)))
			p._process(0.01)
			assert(contacts == (1 if i >= 23 else 0), "Single contact at the original hit time")
		p._process(0.01)
		assert(frames == [Poses.GRIP, Poses.LIFT, Poses.STRIKE, Poses.RECOVER])
		assert(not p._held.visible and p._sprite.visible)

	# Simulate main.gd refreshing the target every tick while mining.
	var rows := []
	for i in 40:
		assert(p.tool_action("mining_laser_basic", "laser", origin + p.facing() * 32.0))
		var row := p._action_body.frame_coords.y
		if rows.is_empty() or row != rows.back():
			rows.append(row)
		assert(p._held.position.is_equal_approx(Poses.world_grip(row, d)))
		assert(p._beam.get_point_position(0).is_equal_approx(p._held.position + p.LASER_EMITTER[d] * Poses.ART_SCALE))
		p._process(0.02)
	assert(rows == [Poses.BRACE, Poses.RECOIL, Poses.BRACE])
	p._process(0.25)
	assert(not p._held.visible and not p._beam.visible)
	for kind in ["sword", "spear", "precursor_sword", "precursor_spear"]:
		p.scene_face(d)
		p.swing(kind)
		# A second input cannot rotate the body away from the current swing.
		p._dir = (d + 1) % 4
		for i in 12:
			p._process(0.02)
			var coord := p._action_body.frame_coords
			assert(coord.x == d and p._action_body.position == Vector2(-8, -30))
			assert(p._weapon.position.is_equal_approx(Poses.world_grip(coord.y, d)))
		p._process(0.05)
		assert(not p._weapon.visible and not p._slash.visible)
	assert(p.position == origin and p._sprite.visible)


func check_expressions(maker: Maker) -> void:
	for i in Maker.CHOICES:
		var look := maker.defaults()
		look.hair = i
		var walk := maker.sheet(look)
		for d in [0, 2, 3]:
			var strip := Partner.partner_atlas(walk, d, i).get_image()
			var sx: int = 4 * 36 + 6 + [0, 0, -2, 2][d]
			var sy := 1 if d == 0 else 0
			var eyes := [9, 14] if d == 0 else [7 if d == 2 else 16]
			for eye in eyes:
				var at := Vector2i(sx + eye, sy + 17)
				var skin := strip.get_pixelv(at + Vector2i(1 if eye < 12 else -1, 1))
				assert(strip.get_pixelv(at + Vector2i.UP) == skin)
				assert(strip.get_pixelv(at + Vector2i.DOWN) == skin)
				assert(strip.get_pixelv(at) != skin, "Closed lids follow the new face")


func run() -> void:
	var maker := Maker.new()
	assert(maker.load_layers())
	check_expressions(maker)
	var p := Player.new()
	root.add_child(p)
	p.set_process(false)
	p.frozen = true
	p.axe_contact.connect(func(): contacts += 1)
	for d in 4:
		p.scene_face(d)
		check_tool_keys(p, d)
	p.free()
	print("PASS: paired expressions, four-beat chop, continuous mining and planted swings in all directions.")
	quit()

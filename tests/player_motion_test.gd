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


func check_aim_walk(p: Player) -> void:
	# Follow a second player's steps perpendicular to the held pose. A new
	# aim every other step must keep both foot phase and hand registration.
	p.remote = true
	for d in 4:
		var aim: Vector2 = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT][d]
		p.scene_halt()
		for j in 4:
			p.remote_follow(p.position + Vector2(4 if j == 0 else 8, 0), (d + 2) % 4, true, 0.1)
			if j % 2 == 0:
				p.aim_blaster(aim, 0)
			p._process(0.05)
			var step: int = [1, 3, 2, 4][j]
			assert(p._aim_walk.visible and not p._sprite.visible and not p._action_body.visible)
			assert(p._aim_walk.frame_coords == Vector2i(d, step - 1))
			var drop := Poses.ART_SCALE if step in [1, 2] else 0.0
			assert(p._tool.position.is_equal_approx(Poses.world_grip(Poses.BRACE, d) + Vector2(0, drop)))
		p.remote_follow(p.position, d, false, 0.01)
		p._process(0.01)
		assert(p._action_body.visible and not p._aim_walk.visible and p._action_body.frame_coords.x == d)
		p._process(0.4)
		assert(p._sprite.visible and not p._aim_walk.visible and not p._tool.visible)
	p.aim_blaster(Vector2.UP, 0)
	assert(p.tool_action("hoe_basic", "hoe"))
	assert(p._aim_time <= 0 and not p._tool.visible and p._held.visible)
	p._process(0.7)
	p.remote = false


func check_remote_stride(p: Player) -> void:
	p.remote = true
	for hz in [30, 60, 120]:
		p.scene_halt()
		p.position = Vector2.ZERO
		var phases := []
		for packet in 8:
			# Five world units per packet, then a short gap. The foot
			# must stay where the walk stopped until another sample arrives.
			var goal := Vector2(5 * (packet + 1), 0)
			for i in roundi(hz * 0.1):
				p.remote_follow(goal, 3, true, 1.0 / hz)
				var phase := p._sprite.frame_coords.y
				if phases.is_empty() or phase != phases.back():
					phases.append(phase)
			assert(p.position.is_equal_approx(goal))
			var phase := p._last_phase
			p.remote_follow(goal, 3, true, 0.04)
			assert(p._last_phase == phase)
			assert(absf(p._walk_distance - fmod(goal.x, 32.0)) < 0.001)
		assert(phases == [1, 3, 2, 4, 1, 3], str(phases))
		for i in hz:
			p.remote_follow(p.position, 3, true, 1.0 / hz)
		assert(not p.is_walking() and p._sprite.frame_coords == Vector2i(3, 0))
		p.remote_follow(Vector2(1010, 80), 1, true, 0.05)
		assert(p.position == Vector2(1010, 80) and not p.is_walking())
		p.remote_follow(p.position + Vector2(0, 3), 0, false, 0.1)
		assert(not p.is_walking())
	p.remote = false


func check_remote_pickup(p: Player) -> void:
	assert("put_away_pickup" in preload("res://scripts/net.gd").ACTS)
	p.remote = true
	for d in 4:
		p.scene_halt()
		p.scene_face(d)
		p.show_pickup(preload("res://art/items/frost_berry.png"))
		# A final correction to a stationary position is still part of the pickup.
		p.remote_follow(p.position + Vector2(1, 0), d, false, 0.02)
		p._process(0.35)
		assert(p._held.visible and p._action_body.visible)
		# The walking player releases the pose before its timer runs out.
		p.put_away_pickup()
		p.remote_follow(p.position + Vector2(5, 0), d, true, 0.1)
		p._process(0.01)
		assert(not p._held.visible and p._sprite.visible and not p._action_body.visible)
		assert(p._sprite.frame_coords.x == d and p._sprite.frame_coords.y != 0)
	p.scene_halt()
	p.remote = false


func check_expressions(maker: Maker) -> void:
	for i in maker.choice_count("hair"):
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
				assert(strip.get_pixelv(at + Vector2i.UP) == skin, str(["open eye", i, d, eye]))
				assert(strip.get_pixelv(at + Vector2i.DOWN) == skin, str(["open eye", i, d, eye]))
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
	# Baked fallback and the player's chosen clothes.
	check_aim_walk(p)
	check_remote_stride(p)
	check_remote_pickup(p)
	var look := maker.defaults(1)
	look.hair = 9
	look.tops = 6
	p.set_sheet(maker.sheet(look), maker.action_sheet(look))
	check_aim_walk(p)
	check_remote_pickup(p)
	p.free()
	print("PASS: paired expressions, four-beat chop, continuous mining, co-op pickup, moving aim and planted swings in all directions.")
	quit()

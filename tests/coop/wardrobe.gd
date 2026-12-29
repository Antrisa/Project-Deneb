extends "res://tests/coop/session.gd"
const Profile = preload("res://tests/profile_walk.gd")
const Poses = preload("res://scripts/player_poses.gd")


func _same_boot_frame(walk: Image, carry: Image, direction: int, row: int) -> bool:
	# Swinging hands can reach row 38. Compare the visible boot pixels down to the sole.
	var origin := Vector2i(direction, row) * Poses.SIZE
	for y in range(39, Poses.FOOT.y + 1):
		for x in Poses.SIZE.x:
			var at := origin + Vector2i(x, y)
			var walking := walk.get_pixelv(at)
			var carrying := carry.get_pixelv(at)
			if walking != carrying and (walking.a > 0.0 or carrying.a > 0.0):
				return false
	return true


func run():
	await connect_both()
	var other = world.players[other_id]
	world._go_to("aptPlayer", Vector2i(7, 7), false)
	await until(func(): return other.area == world.current_area, "shared room")
	var look = world.maker.defaults(0 if host else 1)
	look.hair = 10 if host else 11
	look.hairColor = "#34746b" if host else "#82482e"
	world.shops.wearing["boots"] = "survey_boots" if host else "work_boots"
	world.set_appearance(look)
	await until(
		func():
			return (
				other.avatar_look().get("worn_boots", "") == ("work_boots" if host else "survey_boots")
			),
		"different boots arrived"
	)
	var actor = other.avatar
	actor.set_process(false)
	var local = world.player
	for figure in [local, actor]:
		var sheet = figure._sprite.texture.get_image()
		var poses = figure._action_body.texture.get_image()
		for d in [2, 3]:
			# The pilot alternates two contacts with a shared standing pose.
			check(Profile.strides(sheet, d), "pilot opens a stride on each foot")
			check(Profile.strides(poses, d), "carrying keeps both strides")
			var front = (6 if d == 2 else 17) + 24 * d
			var rear = (7 if d == 2 else 16) + 24 * d
			for row in 5:
				check(_same_boot_frame(sheet, poses, d, row), "carrying keeps boot timing %d/%d" % [d, row])
				var y = row * 48 + 17 + int(row in [1, 2])
				check(
					(
						sheet.get_pixel(front, y).get_luminance()
						< sheet.get_pixel(rear, y).get_luminance()
					),
					"eyes look out"
				)
				check(
					sheet.get_pixel(front, y) == poses.get_pixel(front, y), "sleeve clears the eyes"
				)
	await barrier("looks")
	var item = "stone" if host else "crater_potato"
	local.set_overhead(item, world._held_item_picture(item))
	await until(
		func(): return actor.overhead_item == ("crater_potato" if host else "stone"),
		"partner holding different item"
	)
	for figure in [local, actor]:
		for d in 4:
			for beat in [0, 1, 3, 2, 4]:
				figure.scene_face(d)
				figure._sprite.frame_coords = Vector2i(d, beat)
				figure._refresh_body_pose()
				var obj = figure._overhead
				var bottom = obj.position.y + obj.texture.get_height() * obj.scale.y * .5
				var palm = 11 + int(beat in [1, 2])
				check(
					(
						obj.visible
						and is_equal_approx(bottom, (palm - Poses.FOOT.y) * Poses.ART_SCALE)
					),
					"item meets raised palms"
				)
	await barrier("carry")
	var here = actor.position
	if not host:
		# Force the ordinary bag update across while the boots are visible.
		world.me.energy = 141
		world.link._block_t = 0.0
	else:
		await until(func(): return other.energy == 141, "guest inventory snapshot")
	await barrier("snapshot")
	check(not other.appearance.has("worn_boots"), "gear stays out of the saved base look")
	check(
		other.avatar_look().get("worn_boots") == ("work_boots" if host else "survey_boots"),
		"equipped boots survive the inventory update"
	)
	world.set_armour_hidden(true)
	await until(func(): return not other.avatar_look().has("worn_boots"), "partner hid armour")
	check(
		other.avatar == actor and actor.position == here and actor._overhead.visible,
		"changing clothes keeps the same figure and held item"
	)
	await barrier("hidden")
	world.set_armour_hidden(false)
	await until(func(): return other.avatar_look().has("worn_boots"), "partner restored armour")
	check(other.avatar == actor and actor._overhead.visible, "restoring equipment keeps carry pose")
	await barrier("restored")
	local.set_overhead("")
	await until(func(): return actor.overhead_item == "", "partner put item away")
	for d in [2, 3]:
		var frames = {}
		var start = world._feet(Vector2i(6 if d == 3 else 10, 7))
		local.position = start
		local.frozen = false
		var action = "move_right" if d == 3 else "move_left"
		await barrier("step" + str(d))
		Input.action_press(action)
		for frame in 72:
			local._move_player(.014)
			world._place_others(.014)
			if actor._dir == d and actor._last_phase >= 0:
				frames[actor._sprite.frame_coords.y] = true
			await create_timer(.014).timeout
		Input.action_release(action)
		local._move_player(.014)
		check(frames.size() == 4, "live partner showed all four walking frames " + str(frames))
		await barrier("done" + str(d))
	await finish()

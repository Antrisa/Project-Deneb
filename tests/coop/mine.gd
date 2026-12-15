extends "res://tests/coop/session.gd"


func shift():
	world.day = 8
	world.minutes = 360
	world._go_to("mine", Vector2i(61, 25), false)
	world._snap_residents()
	var job = world._resident_named("Job")
	var settled = []
	var left = 0
	var walked_in := false
	for minute in range(360, 1111):
		world.minutes = minute
		var previous = job.area
		for frame in 90:
			job.tick(1.0 / 60.0, minute)
			if job._settled:
				break
		if job.area == "mine":
			walked_in = true
		if walked_in and previous == "mine" and job.area != "mine" and left == 0:
			left = minute
		if (
			job._settled
			and job.area == "mine"
			and (settled.is_empty() or job._act != settled.back()[0])
		):
			settled.append([job._act, minute])
			check(job.visible, "visible at " + str(minute))
			if job._act == "eat":
				check(not job._sit_seat.is_empty(), "Job actually sits down for lunch")
			else:
				check(world._in_shop("Job"), "Job available at his bench")
	print("Job's actual stops ", settled, " left for dinner at ", left)
	check(settled.size() == 3, "two shifts and one lunch")
	if settled.size() == 3:
		check(settled[0][1] <= 540 and settled[1][1] - settled[0][1] >= 180, "morning shift")
		check(settled[1][0] == "eat" and settled[1][1] in range(720, 728), "lunch at noon")
		check(settled[2][1] <= 780 and left >= 1020, "at least four hours back on duty")


func walk(action: String, frames: int):
	var player = world.player
	player.frozen = false
	Input.action_press(action)
	for i in frames:
		player._move_player(1.0 / 60)
	Input.action_release(action)


func stair(tile: Vector2i, action: String, notice: String):
	world._go_to("mine", tile, false)
	world.hud_toast.text = ""
	var start = world.player.position
	walk(action, 25)
	var end = world.player.position
	check(end != start and world._player_tile() == tile, "walk up to the boundary " + str(tile))
	check(world.hud_toast.text.contains(notice), "explains the closure " + notice)
	world.hud_toast.text = ""
	walk(action, 45)
	world._process(0.001)
	check(world.player.position == end and world.current_area == "mine", "no pushback or travel")
	check(
		world.hud_toast.text == "" and not world.dialogue.active,
		"holding does not repeat the notice"
	)
	walk("move_down" if action == "move_up" else "move_up", 5)
	check(world.player.position.distance_to(end) > 4.0, "can turn back")


func clear_text():
	for i in 36:
		if not world.dialogue.active or world.dialogue._choosing():
			break
		world.dialogue.advance()


func claim_gear(id: String):
	var who = "Vzz'ket"
	world.player.position = world._feet(Vector2i(7, 27))
	world.persons[who].met = true
	world.persons[who].intro_due = false
	world._talk(who)
	clear_text()
	check(world.dialogue._choosing(), "personal gear still offered")
	if world.dialogue._choosing():
		world.dialogue._option_at = 1 if id == "sword" else 0
		world.dialogue.advance()
		clear_text()
	check(world.weapon == id and world._own(id) == 1, "gets own " + id)


func run():
	await connect_both()
	var other = world.players[other_id]
	shift()
	await barrier("Shifts")
	world.minutes = 1100
	world._snap_residents()
	world.weapon = ""
	for i in 4:
		stair(Vector2i(27 + i, 2), "move_up", "North tunnels")
		stair(Vector2i(34 + i, 47), "move_down", "Flooded stair")
	world._go_to("mine", Vector2i(7, 26), false)
	await until(func(): return other.area == "mine", "at the mine together")
	var lamp = Vector2i(2, 29)
	check(world.solid_at(world._feet(lamp)), "no pocket behind the shaft work light")
	for y in range(24, 28):
		var inner = Vector2i(4, y)
		check(world.solid_at(world._feet(inner)), "sealed landing " + str(y))
		check(not world._npc_walkable("mine", inner, {}), "no path behind fence " + str(y))
		var t = Vector2i(5, y)
		check(world.solid_at(world._feet(t)), "fence blocks lane " + str(y))
		check(not world._npc_walkable("mine", t, {}), "guard cannot pass " + str(y))
		world.player.position = world._feet(Vector2i(7, y))
		walk("move_left", 43)
		check(world._player_tile() == Vector2i(6, y), "physical stop at the closed gate")
	for y in [23, 28]:
		for x in range(2, 6):
			check(
				world.solid_at(world._feet(Vector2i(x, y))), "cannot bypass " + str(Vector2i(x, y))
			)
	world.player.position = world._feet(Vector2i(6, 25))
	var gate = world.mine_access
	check(gate.picture.texture == gate.LOCKED and gate.front.texture == gate.LOCKED, "locked art")
	check(world._nearest_thing() == gate.target, "gate reachable from outside")
	world._interact_nearest()
	check(
		world.speaking_face == "Cavern gate" and world.dialogue._portrait_tex == null,
		"gate sign while guard is out"
	)
	clear_text()
	await barrier("BothLocked")
	world.minutes = 620
	world._snap_residents()
	if host:
		world.job_quest = 3
		claim_gear("sword")
	await until(func(): return world.job_quest == 4, "partner progressed to the tunnel", 6.0)
	await barrier("Gear")
	world.minutes = 1100
	world._snap_residents()
	world.player.position = world._feet(Vector2i(6, 25))
	if host:
		world.job_quest = 5
	await until(func(): return world.job_quest == 5, "shared tunnel clearance", 6.0)
	world._interact_nearest()
	check(
		world.speaking_face == "Cavern gate" and not world.caverns_open, "night before the letter"
	)
	clear_text()
	world.mail_days["vzzket_caverns"] = world.day
	world._interact_nearest()
	check(
		world.speaking_face == "Cavern gate" and not world.caverns_open, "await guard after letter"
	)
	clear_text()
	await barrier("Notice")
	world.minutes = 620
	world._snap_residents()
	check(gate.at_post(world), "guard returns")
	await barrier("Post")
	if not host:
		world._interact_nearest()
		check(
			world.speaking_face == "Vzz'ket" and world.dialogue._portrait_tex != null,
			"only present guard briefs us"
		)
		clear_text()
		check(world.caverns_open, "guest can open gate")
		world.dialogue.cancel()
	await until(func(): return world.caverns_open, "clearance reaches both screens", 6.0)
	check(gate.picture.texture == gate.OPEN and gate.front.texture == gate.OPEN, "open art")
	for y in range(24, 28):
		check(not world.solid_at(world._feet(Vector2i(5, y))), "open lane " + str(y))
		check(world._npc_walkable("mine", Vector2i(4, y), {}), "landing now clear " + str(y))
		world.player.position = world._feet(Vector2i(6, y))
		walk("move_left", 38)
		check(world._player_tile() == Vector2i(4, y), "walk through and stop at the pit")
	await barrier("WalkedIn")
	world.minutes = 1100
	world._snap_residents()
	world._interact_nearest()
	check(
		world.speaking_face == "Cavern gate" and not "Vzz" in str(world.dialogue._lines),
		"open ladder needs no guard"
	)
	clear_text()
	check(world.dialogue._choosing(), "can descend")
	world.dialogue._option_at = 0
	world.dialogue.advance()
	await until(
		func(): return other.remote_cav == 1 and world.cav_floor == 1, "both descended", 8.0
	)
	check(world.current_area == other.area, "common cavern")
	await barrier("Down")
	world._leave_caverns()
	check(
		world.current_area == "mine" and world._player_tile() == Vector2i(7, 26),
		"return outside gate"
	)
	world.minutes = 620
	world._snap_residents()
	if not host:
		claim_gear("spear")
	await barrier("LateGear")
	check(world.job_quest == 5 and world.caverns_open, "late gear does not reset shared clearance")
	world._go_to("mine", Vector2i(28, 2), false)
	walk("move_up", 12)
	world._process(.001)
	check(world.current_area == "tunnels", "access to the north cave")
	if not host:
		world.leviathan_slain = true
	await until(func(): return world._sea_open(), "shared stair clearance", 6.0)
	world._go_to("mine", Vector2i(35, 47), false)
	walk("move_down", 12)
	world._process(.001)
	check(world.current_area == "lake", "access to the lake")
	await finish()

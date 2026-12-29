extends "res://tests/coop/session.gd"
## A season change on one player's screen must leave the other player's
## conversation intact. Check the actual draw commands, including choices.
const MOODS := ["neutral", "happy", "sad", "surprised", "love", "angry", "shocked", "thinking"]


func draw_command(pad, key: String) -> Array:
	for c in pad.commands:
		if c[0] in ["i", "g"] and c[1] == key:
			return c
	return []


func watch(who: String, label: String, path: String, face_of := "") -> void:
	var box = world.dialogue
	var pad = box._pad
	var lines := []
	for mood in MOODS:
		lines.append("[%s] Hello." % mood)
	world._say(who, lines, Callable(), "", Callable(), "", face_of)
	var face: Texture2D = box._portrait_tex
	check(face != null and face.resource_path == path, label + " strip")
	if face == null:
		box._close()
		return
	var side := face.get_height()
	check(side == 128 and face.get_width() == MOODS.size() * side, label + " eight native cells")
	for i in MOODS.size():
		var part := draw_command(pad, "talk_portrait")
		check(box.active and box._current == "Hello." and part.size() == 11 and
				part[4] == part[5] and is_equal_approx(part[4] * pad._px, 128 * pad._talk_face_scale()) and
				part[6] == side * i and part[7] == 0 and part[8] == side and part[9] == side,
				label + " " + MOODS[i])
		box.advance()
		box.advance()
	check(not box.active, label + " closed")


func landing(summer: bool, key: String):
	var zone := "springfarm" if summer else "main"
	var turn := Vector2i(30, 30) if summer else Vector2i(73, 73)
	world._go_to(zone, turn, false)
	var other_zone := "main" if summer else "springfarm"
	await until(func(): return world.players[other_id].area == other_zone, "separate areas " + key)
	await barrier(key)
	check_contacts("summer" if summer else "spring")
	await barrier(key + "read")


func check_contacts(here: String) -> void:
	var pad = world.datapad.pad
	var root_path := "res://art/"
	if here in ["summer", "winter"]:
		root_path += here + "/"
	check(world._portrait_climate() == here, "climate " + here)
	for who in world.persons:
		world.persons[who].met = true
	pad.show_page("Crew")
	check(pad.crew.size() == world.persons.size(), "all contacts")
	for n in pad.crew.size():
		if n > 0 and n % 16 == 0:
			pad.crew_page += 1
			pad.refresh()
		var who := str(pad.crew[n][0])
		var cmd := draw_command(pad, "p_" + who)
		var thumb: Texture2D = pad.extra_textures.get("p_" + who)
		check(not cmd.is_empty() and cmd[4] == cmd[5] and thumb != null and
				thumb.get_width() == thumb.get_height(), here + " contact " + who)
		var expected: Texture2D = world.persons[who].portrait
		if who == "Sara":
			check(expected.get_image().get_data() == preload("res://art/portrait_sara.png").get_image().get_data(),
					here + " Sara stays in her AI outfit")
		var side := expected.get_height()
		check(thumb != null and thumb.get_height() == side and
				thumb.get_image().get_data() == expected.get_image().get_region(
				Rect2i(0, 0, side, side)).get_data(), here + " neutral " + who)
	pad.crew_page = 0
	pad.show_page("HUD")
	for who in world.persons:
		var id := str(world.persons[who].id)
		var path := root_path + "portrait_" + id + ".png"
		check(world.persons[who].portrait.resource_path == path, here + " file photo " + who)
		var actor = world._resident_named(who)
		if actor != null and actor.area == world.current_area and not actor.away and actor.has_method("outfit_portrait"):
			var outfit: Texture2D = actor.outfit_portrait()
			if outfit != null:
				path = outfit.resource_path
		watch(who, here + " " + who, path)
	# Ship calls use the lookup for speakers outside the crew roster.
	watch("Ivan", here + " Ivan", root_path + "portrait_ivan.png")


func calendar() -> void:
	world._go_to("main", Vector2i(73, 73), false)
	var today: int = world.day
	var seasons := {29: "summer", 60: "autumn", 91: "winter"}
	for day in seasons:
		world.day = day
		world._apply_portrait_season()
		check_contacts(seasons[day])
	world.day = today
	world._apply_portrait_season()


func wardrobe():
	world._go_to("main", Vector2i(73, 73), false)
	watch("Sara", "solid", "res://art/portrait_sara_solid.png", "sara_solid")
	var ana = world._resident_named("Ana")
	ana.away = false
	ana.area = "main"
	ana.set_flight_gear(true)
	watch("Ana", "flight", "res://art/portrait_ana_chernog.png")
	ana.set_flight_gear(false)
	watch("Ana", "plain", "res://art/portrait_ana.png")
	var doctor = world._resident_named("Maren")
	doctor.away = false
	doctor.area = "main"
	world.day = 1 + doctor.PEOPLE.DAYS_OFF["Maren"][0]
	doctor._dress_for("main")
	watch("Maren", "day off", "res://art/portrait_maren_weekend.png")
	world._say_choice("Maren", ["[bashful] Hello."], ["Yes", "No"], func(_answer): pass)
	world.dialogue.advance()
	var frame := draw_command(world.dialogue._pad, "talk_portrait")
	check(world.dialogue._choosing() and not frame.is_empty() and frame[6] == frame[8] * 4 and
			world.dialogue._portrait_tex.resource_path == "res://art/portrait_maren_weekend.png",
			"bashful choice keeps the costume")
	world.dialogue.advance()
	doctor._dress_for("medbay")
	doctor.area = "medbay"
	world._go_to("medbay", Vector2i(6, 6), false)
	watch("Maren", "clinic", "res://art/portrait_maren.png")


func run():
	await connect_both()
	await landing(host, "VisitA")
	await landing(not host, "VisitB")
	calendar()
	await wardrobe()
	await finish()

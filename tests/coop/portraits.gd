extends "res://tests/coop/session.gd"
## A season change on one player's screen must leave the other player's
## conversation intact. Check the actual draw commands, including choices.
const MOODS := ["neutral", "happy", "sad", "surprised", "love", "angry", "shocked"]


func draw_command(pad, key: String) -> Array:
	for c in pad.commands:
		if c[0] in ["i", "g"] and c[1] == key:
			return c
	return []


func watch(who: String, label: String, path: String) -> void:
	var box = world.dialogue
	var pad = box._pad
	var lines := []
	for mood in MOODS:
		lines.append("[%s] Hello." % mood)
	world._say(who, lines)
	var face: Texture2D = box._portrait_tex
	check(face != null and face.resource_path == path, label + " strip")
	if face == null:
		box._close()
		return
	var side := face.get_height()
	check(face.get_width() == 7 * side, label + " seven cells")
	for i in MOODS.size():
		var part := draw_command(pad, "talk_portrait")
		check(box.active and box._current == "Hello." and part.size() == 11 and
				part[4] == part[5] and is_equal_approx(part[4] * pad._px, side * pad._talk_face_scale()) and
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
	var pad = world.datapad.pad
	var here := "summer" if summer else "spring"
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
		var side := expected.get_height()
		check(thumb != null and thumb.get_height() == side and
				thumb.get_image().get_data() == expected.get_image().get_region(
				Rect2i(0, 0, side, side)).get_data(), here + " neutral " + who)
	pad.crew_page = 0
	pad.show_page("HUD")
	for who in world.persons:
		var id := str(world.persons[who].id)
		var root_path := "res://art/summer/" if summer else "res://art/"
		var path := root_path + "portrait_" + id + ".png"
		var actor = world._resident_named(who)
		if actor != null and actor.area == zone and not actor.away and actor.has_method("outfit_portrait"):
			var outfit: Texture2D = actor.outfit_portrait()
			if outfit != null:
				path = outfit.resource_path
		watch(who, here + " " + who, path)
	await barrier(key + "read")


func wardrobe():
	world._go_to("main", Vector2i(73, 73), false)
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
	await wardrobe()
	await finish()

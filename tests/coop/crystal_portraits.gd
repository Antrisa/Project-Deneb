extends "res://tests/coop/session.gd"
## Real dialogue, menus and pedestals on two independent screens.
const Data = preload("res://scripts/custodian_data.gd")
const Box = preload("res://scripts/dialogue_box.gd")
const SIDE := 256
const STILL_SIDE := 128


func face() -> Array:
	for draw in world.dialogue._pad.commands:
		if draw[0] == "g" and draw[1] == "talk_portrait":
			return draw
	return []


func check_frames(id: String, voice: String) -> void:
	var box = world.dialogue
	var lines := []
	for mood in Box.EMOTES:
		lines.append("[%s] Echo." % mood)
	world._say("???", lines, Callable(), "", Callable(), "", voice)
	var tex: Texture2D = box._portrait_tex
	check(tex != null and tex.resource_path == "res://art/portrait_%s.png" % id and
			tex.get_size() == Vector2(SIDE * 7, SIDE * 8), id + " signal")
	if tex == null:
		box._close()
		return
	for i in Box.EMOTES.size():
		# Thinking uses the neutral loop on the seven-column animated sheets.
		var col := i if i < 7 else 0
		box.advance()
		var sequence := {}
		for _t in Box.SIGNAL_PHASES:
			var cmd := face()
			if cmd.size() == 11 and cmd[4] == cmd[5] and cmd[6] == SIDE * col and cmd[8] == SIDE and cmd[9] == SIDE:
				sequence[int(cmd[7])] = true
			box._process(Box.SIGNAL_SECONDS[col])
		var correct: bool = box._speaker_name == "???" and box._current == "Echo."
		for n in Box.SIGNAL_PHASES:
			correct = correct and sequence.has(n * SIDE)
		check(correct, id + " " + Box.EMOTES[i] + " eight phases and masked name")
		box.advance()
	check(not box.active, id + " ends")
	if id in Data.ORDER:
		world.datapad._giver_face(voice)
		var thumb: Texture2D = world.datapad.pad.extra_textures.get("p_" + voice)
		check(thumb != null and thumb.get_size() == Vector2.ONE * SIDE and
				thumb.get_image().get_data() == tex.get_image().get_region(Rect2i(0, 0, SIDE, SIDE)).get_data(),
				id + " journal neutral frame")


func collect_lines(value: Variant, lines: Array) -> void:
	if value is Array:
		if not value.is_empty() and value[0] is String and value[0] in ["say", "say_timed"]:
			lines.append(value)
		else:
			for item in value:
				collect_lines(item, lines)
	elif value is Dictionary and value.has("steps"):
		collect_lines(value.steps, lines)


func story_signals() -> void:
	var scene = world.cutscene
	var box = world.dialogue
	var labels := {
		"MotherDrone": ["???"], "YoungOne": ["???", "The young one"],
		"Temple": ["The High Temple"], "Elder": ["???"],
	}
	var order: Array = labels.keys()
	if not host:
		order.reverse()
	for voice in order:
		check_frames(voice.to_lower(), voice)
	# Check the actual labels independently of the image IDs. Several voices share "???".
	var counts := {}
	for id in ["tarbesh_6", "storm_ends", "the_vision", "prologue"]:
		var speeches := []
		collect_lines(scene.scene_def(id).steps, speeches)
		for step in speeches:
			if not labels.has(step[1]):
				continue
			var voice: String = step[1]
			var label: String = step[3]
			check(label in labels[voice], voice + " display name")
			counts[voice] = counts.get(voice, 0) + 1
			# Check the original lines without waiting for the whole prologue score.
			scene._step(["say", voice, step[2], label])
			for line in step[2]:
				var cmd := face()
				var tex: Texture2D = box._portrait_tex
				check(box.active and box._speaker_name == label and tex != null and
						tex.resource_path.ends_with("portrait_" + voice.to_lower() + ".png") and
						box._portrait_rows == 8 and not cmd.is_empty() and cmd[6] == SIDE * box._emote,
						id + " " + voice + " " + label)
				box.turn_line()
	check(counts == {"MotherDrone": 6, "YoungOne": 11, "Temple": 1, "Elder": 1}, "all story signals including alternate answers")
	await barrier("Vision")


func run():
	await connect_both()
	world.custodians_found.assign(Data.ORDER)
	world._go_to("sanctum", Vector2i(24, 12), false)
	await barrier("Sanctum")
	var ids: Array = Data.ORDER.duplicate()
	if not host:
		ids.reverse()
	var box = world.dialogue
	world.datapad._sync_relics()
	for id in ids:
		var c: Dictionary = Data.CUSTODIANS[id]
		var mark: Texture2D = world.datapad.pad.extra_textures.get("crystal_" + id)
		check(mark != null and mark.get_size() == Vector2(184, 256), id + " Relics emblem")
		world._custodian_crystal(id)
		var ticks := 0
		while box.active and not box._choosing() and ticks < 12:
			box.advance()
			ticks += 1
		check(box._choosing() and box._speaker_name == c.name and world.speaking_face == c.voice,
				id + " offering choice")
		if id in ["sovereign", "chancellor", "forgemaster"]:
			world._crystals_tick()
			check(world.speaking_crystal() != null and world.crystal_nodes[id][2] == "talk", id + " pedestal")
		var start := face()
		await barrier("Talk%d" % ids.find(id))
		await until(func(): return face() != start, id + " choice animates", 3.0)
		check(box._choosing() and world.speaking_face == c.voice, id + " local conversation preserved")
		box.cancel()
		check(not box.active and world.speaking_crystal() == null, id + " declined")
		check_frames(id, c.voice)
	world._kindler_talk()
	check(box.active and box._speaker_name == "The Kindler" and world.speaking_face == "Kindler" and
			box._portrait_tex != null and box._portrait_tex.resource_path.ends_with("portrait_kindler.png"),
			"Kindler has a portrait without becoming a seventh bundle")
	box._close()
	check_frames("kindler", "Kindler")
	await story_signals()
	world._say("Ana", ["[happy] Hello."])
	var still := face()
	box._process(.6)
	check(not still.is_empty() and still == face() and still[6] == STILL_SIDE and still[7] == 0 and
			still[8] == STILL_SIDE and still[9] == STILL_SIDE, "back to a still portrait")
	box._close()
	world._say("", ["The end."])
	check(face().is_empty(), "narration clears the portrait")
	box._close()
	await finish()

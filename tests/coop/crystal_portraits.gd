extends "res://tests/coop/session.gd"
## Real dialogue, menus and pedestals on two independent screens.
const Data = preload("res://scripts/custodian_data.gd")
const Box = preload("res://scripts/dialogue_box.gd")
const SIDE := 256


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
	for col in Box.EMOTES.size():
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
		check(correct, id + " " + Box.EMOTES[col] + " eight phases and masked name")
		box.advance()
	check(not box.active, id + " ends")
	if id in Data.ORDER:
		world.datapad._giver_face(voice)
		var thumb: Texture2D = world.datapad.pad.extra_textures.get("p_" + voice)
		check(thumb != null and thumb.get_size() == Vector2.ONE * SIDE and
				thumb.get_image().get_data() == tex.get_image().get_region(Rect2i(0, 0, SIDE, SIDE)).get_data(),
				id + " journal neutral frame")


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
	world._say("Ana", ["[happy] Hello."])
	var still := face()
	box._process(.6)
	check(not still.is_empty() and still == face() and still[6] == SIDE and still[7] == 0 and
			still[8] == SIDE and still[9] == SIDE, "back to a still portrait")
	box._close()
	world._say("", ["The end."])
	check(face().is_empty(), "narration clears the portrait")
	box._close()
	await finish()

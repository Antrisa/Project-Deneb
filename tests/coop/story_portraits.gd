extends "res://tests/coop/session.gd"
## A shared hotel stay, with a separate greeting and dialogue timing on each screen.
const ENVOYS := {
	"Commodore Hale": "Hale", "Hierarch Kesh'val": "Keshval", "Delegate Dacre": "Dacre",
}
const BOX = preload("res://scripts/dialogue_box.gd")


func face_is(id: String) -> bool:
	var box = world.dialogue
	var texture: Texture2D = box._portrait_tex
	if texture == null or world.speaking_face != id or not box.active:
		return false
	if texture.resource_path != "res://art/portrait_%s.png" % id.to_lower():
		return false
	for cmd in box._pad.commands:
		if cmd[0] == "g" and cmd[1] == "talk_portrait":
			return (texture.get_size() == Vector2(8 * 128, 128) and cmd[4] == cmd[5]
					and cmd[6] == box._emote * 128 and cmd[7] == 0 and cmd[8] == 128 and cmd[9] == 128)
	return false


func inspector():
	var box = world.dialogue
	var hotel = world.hotel
	hotel.stage = 1
	hotel.inspection_day = 131
	world.day = 130
	world._go_to("hotel", Vector2i(26, 23), false)
	world.me.busy = false
	hotel.greet_inspector()
	check(not box.active, "no early greeting")
	world.day = 131
	world.me.busy = true
	hotel.greet_inspector()
	check(not box.active, "no interruption while busy")
	world.me.busy = false
	world._say("Sara", ["One moment."])
	hotel.greet_inspector()
	check(world.speaking_face == "Sara", "existing call wins")
	box._close()
	await barrier("AtHotel")
	if host:
		hotel.greet_inspector()
	await barrier("HostCall")
	if not host:
		check(not box.active, "guest can keep moving")
		hotel.greet_inspector()
	check(box._speaker_name == "Grand Inspector (comm)" and face_is("Inspector") and box._emote == 0, "introduction")
	if host:
		await barrier("StillTalking")
	box.advance()
	box.advance()
	check(face_is("Inspector") and box._emote == 1, "smile at the lunch request")
	box.advance()
	box.advance()
	if not host:
		await barrier("StillTalking")
	world.day += 1
	hotel.greet_inspector()
	check(not box.active and hotel.inspections == 0 and hotel.inspector_days.is_empty(), "one call per pilot, no scoring")
	world.day = 257
	hotel.inspection_day = 257
	hotel.greet_inspector()
	check(face_is("Inspector"), "new stay can greet again")
	box._close()
	await barrier("DoneWithLunch")


func summit():
	var box = world.dialogue
	var scene = world.cutscene
	world.artie_found_day = 1
	world.ana_found_day = 1
	for who in ["Sara", "Garrick", "Tar'Besh", "Ix'ali", "Saffi", "Bram"]:
		world.persons[who].friendship = world.FRIEND_PER_HEART * 7
	var answers := [0, 0, 0, 0] if host else [1, 2, 1, 1]
	var seen := {}
	var picks := 0
	var crystal := false
	var after_crystal := false
	scene.play("neutral_summit")
	var start := Time.get_ticks_msec()
	while scene.running and Time.get_ticks_msec() - start < 35000:
		if box.active:
			var label: String = box._speaker_name
			if label in ENVOYS:
				var id: String = ENVOYS[label]
				seen[id] = true
				check(face_is(id), label + " " + BOX.EMOTES[box._emote])
				if id == "Keshval" and crystal and box._emote == 6:
					after_crystal = true
				if id == "Hale" and not seen.has("opening"):
					seen.opening = true
					await barrier("Hale")
					if not host:
						await create_timer(0.35).timeout
						check(face_is("Hale"), "reader still on Hale")
			elif world.speaking_face == "Sovereign":
				crystal = true
			elif label == "The charter":
				check(box._portrait_tex == null, "charter clears the last portrait")
			if box._choosing():
				if picks == 1:
					check(face_is("Keshval"), "Hierarch waits for the pilot's answer")
				if picks == 3:
					check(face_is("Dacre"), "Dacre at the flag decision")
				box._option_at = answers[picks] if picks < answers.size() else 0
				picks += 1
			box.advance()
		await process_frame
	check(not scene.running and picks == answers.size() and world.events_seen.has("neutral_summit"), "summit and votes complete")
	check(seen.has_all(ENVOYS.values()), "all three empires spoke")
	if host:
		check(crystal and after_crystal, "Sovereign to startled Hierarch")
	await barrier("Signed")


func visitors():
	var scene = world.cutscene
	var box = world.dialogue
	var labels := {
		"Pell (comm)": "Pell", "Freighter pilot (comm)": "Venn", "Tam (recording)": "Tam",
		"Captain Venn (comm)": "Venn", "Captain Venn": "Venn", "Pirate lieutenant (muffled)": "Lieutenant",
	}
	var calls := {}
	for id in ["bram_2", "bram_4", "bram_6", "bram_8", "owen_4", "refugee_night", "refugee_morning", "prologue"]:
		for step in scene.scene_def(id).steps:
			if step[0] not in ["say", "say_timed"] or step.size() < 4 or not labels.has(step[3]):
				continue
			var label: String = step[3]
			var face: String = labels[label]
			calls[label] = calls.get(label, 0) + 1
			scene._step(step)
			for line in step[2]:
				check(box._speaker_name == label and face_is(face), label)
				check(not box._current.begins_with("[") and box._current == str(line).split("] ")[-1], label + " text")
				if step[0] == "say_timed":
					check(scene._hands_off and step[4] == [4.49], "prologue score cue intact")
					scene.handle_click(MOUSE_BUTTON_LEFT)
					scene.handle_click(MOUSE_BUTTON_LEFT)
					check(face_is("Lieutenant"), "clicks ignored during the radio interruption")
					await until(func(): return not box.active or box._shown >= box._current.length(), "radio text", 6)
					check(face_is("Lieutenant"), "radio line readable before cue ends")
					await until(func(): return not box.active and not scene._hands_off, "radio clears itself", 6)
				else:
					box.turn_line()
			check(not box.active, label + " clears")
	check(calls == {
		"Pell (comm)": 6, "Freighter pilot (comm)": 1, "Tam (recording)": 1,
		"Captain Venn (comm)": 1, "Captain Venn": 6, "Pirate lieutenant (muffled)": 1,
	}, "every visitor has a turn")
	world._loyalists_speak()
	check(face_is("Loyalist") and box._emote == 5, "the loyalist answers Ana")
	box.on_done = Callable()  # stop before the battle
	box._close()
	for id in ["Wayfarer", "Traveller"]:
		scene._step(["say", id, ["[happy] Welcome.", "[thinking] Wait."], "Guest"])
		check(face_is(id) and box._speaker_name == "Guest" and box._emote == 1, id + " spare")
		box.turn_line()
		check(face_is(id) and box._emote == 7 and box._current == "Wait.", id + " thinking")
		box.turn_line()
	await barrier("Visitors")


func run():
	await connect_both()
	await inspector()
	await visitors()
	await summit()
	await finish()

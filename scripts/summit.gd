extends Node
# The Neutral Zone Summit (2 Dec 2026): the epilogue after the vision (docs/story/CUSTODIANS.md, "The epilogue").
# Zachary, 1 Dec: the vision is the end of the main story, "after that ends maybe like an epilouge we do some stuff
# for ... the neutral zone summit"; 2 Dec, on when it starts: "once hotel reaches 5 stars, or maybe when you get a
# signifigint number of guests". The rest is Claude's draft, his unanswered questions taking Claude's suggestions:
# no bad ending, a week's notice to ready three suites and a banquet, and three new envoys.
#
# Once the vision is seen and the hotel shows 5.0 stars or has had 100 guests, S.A.R.A. takes three calls the next
# morning: envoys of the Terran Admiralty, the Zaa'sh Junta's Temple and the Collective will meet at the Landing's
# hotel in a week. The Journal counts the preparations. From that day, once they're ready, the scene plays the next
# time you walk into the hotel on a weekday (Monday to Thursday, 9 to 6, when no guests are in): StoryScenes
# "neutral_summit". Main.gd keeps the state in story_flags: "summit_called" and "summit_day" (days), and the
# outcomes "summit_navy", "summit_temple" and "summit_accord".

const GUESTS_NEEDED := 100          # guests the hotel has had, all told (hotel.gd guests_served)
const RATING_NEEDED := 4.95         # the desk shows the rating to one decimal: this is "5.0 stars"
const NOTICE_DAYS := 7              # the envoys come a week after the calls
const SUITES := 3                   # one suite an envoy: Luxurious, and open at the desk
const SUITE_GRADE := 2.0            # hotel.gd TIERS: Luxurious
const BANQUET := 6                  # made dishes in the hotel pantry, a lunch star or more each
const BANQUET_STARS := 1.0          # hotel.gd lunch_score: ratatouille (1.05) and up

var world                           # main.gd
var _call_due := false


func setup(main_world) -> void:
	world = main_world


func called() -> bool:
	return world.story_flags.has("summit_called")


func finished() -> bool:
	return world.events_seen.has("neutral_summit")


func summit_day() -> int:
	return int(world.story_flags.get("summit_day", -1))


# main.gd _next_day, after the hotel's own morning.
func new_day() -> void:
	if called() or finished() or not world._flag("vision_seen") or world.hotel == null:
		return
	if float(world.hotel.rating) >= RATING_NEEDED or int(world.hotel.guests_served) >= GUESTS_NEEDED:
		var d: int = int(world.day) + NOTICE_DAYS
		while (d - 1) % 7 > 3:                    # a weekday when no hotel guests are in, Monday to Thursday
			d += 1
		world.story_flags["summit_called"] = int(world.day)
		world.story_flags["summit_day"] = d
		_call_due = true


func tick() -> void:
	if not _call_due or world.dialogue.active or (world.cutscene != null and world.cutscene.running):
		return
	_call_due = false
	var lines: Array = [
		"[surprised] Pilot! I have had three calls this morning. I have never had three calls about anything.",
		"The Terran Admiralty. The Zaa'sh Junta. The Collective. The storm going out, the crystals, a hotel everyone talks about...",
		"They all know about the Landing now. And they all want something from it.",
	]
	if world._arrived("Eshu"):
		lines.append("Eshu has a line to all three, and he says they will only meet somewhere that belongs to none of them. He means us. He means the hotel.")
	else:
		lines.append("They will only meet somewhere that belongs to none of them. That's us. That's the hotel.")
	lines.append_array([
		"[bashful] So I said yes. Before I asked you. I'm sorry. I was excited.",
		"Three envoys, here, in a week. Each needs a suite: Luxurious, and open at the desk.",
		"And a banquet in the hotel pantry: six good dishes, ratatouille or better, cooked and ready.",
		"It's all in your Journal.",
		"[happy] Oh, Pilot. The whole Neutral Zone is going to sit down at our tables.",
	])
	world._say("Sara", lines)
	world.sfx("quest")


# ---------------------------------------------------------------- the preparations

# Luxurious rooms, open at the desk.
func suites() -> int:
	var n := 0
	for room in world.hotel.rooms():
		var g: Dictionary = world.hotel.grade(room)
		if bool(g["rentable"]) and float(g["total"]) >= SUITE_GRADE and world.hotel.is_open(str(room["id"])):
			n += 1
	return n


# Made dishes in the pantry worth a lunch star or more: {dish: count}, cheapest first when taken.
func _banquet_dishes() -> Dictionary:
	var out := {}
	var pantry: Dictionary = world.chest_items(world.hotel.PANTRY)
	for item in pantry:
		if world.hotel.lunch_score(str(item)) >= BANQUET_STARS and int(pantry[item]) > 0:
			out[str(item)] = int(pantry[item])
	return out


func banquet() -> int:
	var n := 0
	var dishes := _banquet_dishes()
	for d in dishes:
		n += int(dishes[d])
	return n


func prepared() -> bool:
	return suites() >= SUITES and banquet() >= BANQUET


# main.gd's story scenes: walking into the hotel on the day or after, ready, Monday to Thursday, 9 to 6.
func due() -> bool:
	if not called() or finished() or world.current_area != "hotel":
		return false
	if world.cutscene == null or world.cutscene.running or int(world.day) < summit_day():
		return false
	if (int(world.day) - 1) % 7 > 3 or world.minutes < 9 * 60 or world.minutes >= 18 * 60:
		return false
	return prepared()


# When the scene ends (main.gd _heart_event_done, which also sends S.A.R.A.'s letter): the banquet is eaten.
func done() -> void:
	var dishes := _banquet_dishes()
	var order: Array = dishes.keys()
	order.sort_custom(func(a, b): return world.hotel.lunch_score(str(a)) < world.hotel.lunch_score(str(b)))
	var pantry: Dictionary = world.chest_items(world.hotel.PANTRY).duplicate()
	var left := BANQUET
	for d in order:
		var take: int = mini(left, int(pantry.get(d, 0)))
		pantry[d] = int(pantry.get(d, 0)) - take
		if int(pantry[d]) <= 0:
			pantry.erase(d)
		left -= take
		if left <= 0:
			break
	world.chests[world.hotel.PANTRY] = pantry


# The Journal (main.gd _story_journal): [title, lines, done], or [] before the calls.
func journal() -> Array:
	if finished():
		var won: Array = []
		if world._flag("summit_navy"):
			won.append("Order Seven-Null is rescinded")
		if world._flag("summit_temple"):
			won.append("the Temple has dropped its claim")
		if world._flag("summit_accord"):
			won.append("the Collective recognises the Landing Accord")
		var line := "The envoys signed the Echo Landing Charter: a free port, under no flag."
		if not won.is_empty():
			var said: String = str(won[0]) if won.size() == 1 else \
				", ".join(PackedStringArray(won.slice(0, won.size() - 1))) + " and " + str(won[won.size() - 1])
			line += " " + said.substr(0, 1).to_upper() + said.substr(1) + "."
		return ["The Neutral Zone Summit", [line], true]
	if not called():
		return []
	var lines: Array = ["The Terran Admiralty, the Zaa'sh Junta and the Collective are sending envoys to meet at the hotel. S.A.R.A. wants it ready.",
		"Luxurious suites, open at the desk: %d of %d" % [mini(suites(), SUITES), SUITES],
		"A banquet in the hotel pantry, ratatouille or better, made: %d of %d" % [mini(banquet(), BANQUET), BANQUET]]
	var d: int = summit_day()
	if int(world.day) < d:
		lines.append("The envoys arrive on %s, day %d" % [world.WEEKDAYS[(d - 1) % 7], d])
	elif prepared():
		lines.append("Go to the hotel, Monday to Thursday, 9 am to 6 pm")
	else:
		lines.append("The envoys are waiting at the edge of the Zone until the hotel is ready")
	return ["The Neutral Zone Summit", lines, false]

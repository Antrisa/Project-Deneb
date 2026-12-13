extends RefCounted
## A visit lasts until the host rings out or the player leaves.
## The bell is shared in co-op. Entries, memories and friendships are personal.

const Items = preload("res://scripts/item_data.gd")
const Shops = preload("res://scripts/shop_data.gd")
const CHECKS := {
	"keys":
	[
		"The guest sleeps through the day and asked for quiet. Which key?",
		["Beside the lift", "End of the hall", "By the kitchen"],
		1,
		"The last room is two doors away from the nearest cart.",
		"Listen. That trolley just rattled past. Try the rack again."
	],
	"linen":
	[
		"The visitor's note says 'pollen allergy'. Which bundle goes upstairs?",
		["Plain cotton", "Meadow sachet", "Lily quilt"],
		0,
		"There's a clean cover tucked into the fold, too.",
		"The note mentions pollen. Better read the tags again."
	],
	"breakfast":
	[
		"Two guests are leaving an hour before service. What can they take through the airlock?",
		["An open coffee", "Warm soup", "Wrapped rolls"],
		2,
		"Two warm parcels. The seal will keep the crumbs out of the vents.",
		"Imagine carrying that in low gravity. Try the trolley again."
	]
}
const STALLS := {
	"seed":
	[
		"Evarra",
		"Leaf",
		"Press a little harder. See the veins in it? There'll be a whole garden on that bit of cloth."
	],
	"glass":
	["Zaas", "Drop", "A lens cut from a bottle gives you a perfect drop. Turn it sideways to make a fish."],
	"loom":
	[
		"Sesska",
		"Knot",
		"This crossing holds all five colours. Keep the loose end. Somebody else will need it."
	],
	"grain":
	[
		"Jasper",
		"Grain",
		"My grandmother marked every loaf like this. You could smell her window two decks away."
	],
	"reed":
	["Tobbin", "Note", "A tune needs a gap to breathe in. Let me leave you a little space beside this one."],
}
const PARCELS := [["A brass bookmark", "Pip"], ["A hand bell", "Kit"], ["A keel weight", "Nub"]]
const KIDS := ["Kit", "Nub", "Pip"]
const LIGHTS := {
	"tide":
	[
		"Blue",
		"the long way home",
		"A blue line skims over the pool. The pilots answer with their cabin lights."
	],
	"dawn":
	[
		"Gold",
		"a new beginning",
		"A gold stripe stretches to the lift. Someone high above turns a reading lamp towards the glass."
	],
	"dusk":
	[
		"Rose",
		"the people beside you",
		"There's a patch of pink on Quill's cheek. It spreads to the faces on the other bank."
	]
}
const WISHES := ["A place to belong", "Safe journeys", "Time together"]
const FINISHES := ["Pepper flakes", "Fresh herbs", "Warm bread"]
const STATIONS := {"flame": "Heat", "press": "Stamp", "water": "Cool"}
const BADGES := [
	["flame", "press", "water"],
	["flame", "press", "press", "water"],
	["flame", "press", "flame", "press", "water"]
]

var world
var kind := ""
var marks: Array = []
var companion := ""
var wish := -1
var spice := -1
var garnish := -1
var dish := ""
var mistakes := 0
var votes: Array = []
var pattern: Array = []
var before_lights := ""
var claimed := false


func _init(station):
	world = station


func clear() -> void:
	kind = ""
	marks = []
	companion = ""
	wish = -1
	spice = -1
	garnish = -1
	dish = ""
	mistakes = 0
	votes = []
	pattern = []
	before_lights = ""
	claimed = false


func begin(f: Dictionary) -> void:
	clear()
	kind = str(f.get("activity", ""))
	if kind == "forge_tourney":
		pattern = BADGES[((int(world.day) - 1) / 121) % BADGES.size()]


func _active(which: String) -> bool:
	return (
		world.fest_state == "on"
		and kind == which
		and not claimed
		and world._fest().get("activity", "") == which
	)


func _done(text: String) -> void:
	world.sfx("dial_hit")
	world._toast(text)


func talk(who: String, lines: Array) -> bool:
	if kind != "midsummer" or who == companion or not world._fest().spots.has(who):
		return false
	var said = lines.duplicate()
	var ask = "Watch the stars together?"
	if companion != "":
		ask = "Switch your invitation from %s to %s?" % [companion, who]
	said.append(ask)
	world._say(who, said, _invite.bind(who), "Invite", Callable(), "Just chat")
	return true


func _invite(who: String) -> void:
	if not _active("midsummer") or not world._arrived(who):
		return
	companion = who
	world._emote(who, &"love" if _pair() else &"joy")
	_done("%s will meet you by the telescope." % who)


func _pair() -> bool:
	return companion != "" and (companion == world.spouse or companion == world.partner)


func use(what: String) -> void:
	if not _active(kind):
		return
	match kind:
		"hotel_open_day":
			if not CHECKS.has(what):
				return
			var station: Array = CHECKS[what]
			if marks.has(what):
				world._say("Service card", [station[3], progress()])
			else:
				world._say_choice(
					"Service card", [station[0]], station[1] + ["Come back later"], _check.bind(what), "", 3
				)
		"midsummer":
			world._say_choice(
				"Brass orrery",
				["Turn the globe towards a falling star. What will you wish for?"],
				WISHES + ["Step back"],
				_wish,
				"",
				3
			)
		"forge_tourney":
			_stamp(what)
		"cook_off":
			_taste()
		"founders_fair":
			_imprint(what)
		"gumbo":
			if spice != -1:
				world._say("Job", ["[happy] One pinch is plenty. Leave a little for the next shift."])
			else:
				world._say_choice(
					"Job",
					["Something smoky, cher. The old crew liked to smell the fire even up here. Which tin?"],
					["Salt crystals", "Toasted peppers", "Lemon peel", "Think again"],
					_season,
					"",
					3
				)
		"yule_tide":
			if marks.size() == 3:
				(
					world
					. _say(
						"Owen",
						[
							"[happy] Three presents, three names. The children are trying very hard to look surprised."
						]
					)
				)
			else:
				var label: String = PARCELS[marks.size()][0]
				world._say_choice(
					"Under the tree",
					["%s. Whose name belongs on the label?" % label],
					KIDS + ["Ask around"],
					_parcel,
					"",
					3
				)
		"winter_lights":
			if not LIGHTS.has(what):
				return
			if marks.has(what):
				world._say("Winter Lights", [str(LIGHTS[what][2]), progress()])
			else:
				world._say(
					"Winter Lights",
					["%s, for %s. Light it now?" % [LIGHTS[what][0], LIGHTS[what][1]]],
					_light.bind(what),
					"Light it",
					Callable(),
					"Wait"
				)


func _check(index: int, what: String) -> void:
	if not _active("hotel_open_day") or marks.has(what) or index < 0 or index >= 3:
		return
	var row: Array = CHECKS[what]
	if index == row[2]:
		marks.append(what)
		_done("%s  %d / 3" % [row[3], marks.size()])
	else:
		world.sfx("deny")
		world._say("Evarra", [row[4]])


func _wish(index: int) -> void:
	if not _active("midsummer") or index < 0 or index >= WISHES.size():
		return
	wish = index
	_done("You set the dial. " + progress())


func _sequence() -> String:
	var order := PackedStringArray()
	for station in pattern:
		order.append(STATIONS[station])
	return " - ".join(order)


func _stamp(what: String) -> void:
	if not STATIONS.has(what) or pattern.is_empty():
		return
	if marks.size() == pattern.size():
		world._say("Ix'ali", ["You'll wear the pattern off if you do it twice. Come see me."])
		return
	if what != pattern[marks.size()]:
		mistakes += 1
		marks.clear()
		world.sfx("deny")
		world._say("Ix'ali", ["Fresh brass. Try this pattern from the left again.", _sequence()])
		return
	marks.append(what)
	world.sfx({"flame": "fire_crackle", "press": "build_place", "water": "water_pour"}[what])
	world._toast(progress())


func _taste() -> void:
	if dish != "":
		world._say(
			"Tasting table", ["Your %s is on the table. One entry each." % world._item_name(dish).to_lower()]
		)
		return
	var slot: int = world.selected
	var item: String = world.slots[slot] if slot >= 0 and slot < world.slots.size() else ""
	if item == "" or not world._potluck_food(item) or world._own(item) <= 0:
		(
			world
			. _say(
				"Tasting table",
				[
					"Hold something edible and use the table to enter one portion. The judges will supply a garnish."
				]
			)
		)
		return
	world._say_choice(
		"Tasting table",
		["Enter one %s. What would you like to add?" % world._item_name(item).to_lower()],
		FINISHES + ["Keep my dish"],
		_enter.bind(item),
		"",
		3
	)


# Each judge has one vote. A garnish can win one of them. A cooked dish
# keeps the tastes of its actual recipe, even after a balance change.
static func judging(item: String, finish_index: int) -> Array:
	var base = Items.base_of(item)
	var hot: bool = base.contains("ion_pepper") or finish_index == 0
	var fresh: bool = Items.QUALITY_FOODS.has(base) or finish_index == 1
	var hearty: bool = int(Items.ITEMS.get(item, {}).get("energy", 0)) >= 80 or finish_index == 2
	for recipe in Shops.COOKING:
		if recipe.makes == base:
			for ingredient in recipe.needs:
				if ingredient == "ion_pepper":
					hot = true
				if Items.QUALITY_FOODS.has(ingredient) and ingredient != "moon_wheat":
					fresh = true
			break
	var result = []
	if hot:
		result.append("Rusk")
	if fresh:
		result.append("Maren")
	if hearty:
		result.append("Jasper")
	return result


func _enter(index: int, item: String) -> void:
	if not _active("cook_off") or dish != "" or index < 0 or index >= FINISHES.size():
		return
	if not world._potluck_food(item) or not world.take_stack(item, 1):
		world._toast("That portion is no longer in your pack.")
		return
	dish = item
	garnish = index
	votes = judging(item, index)
	_done(progress())


func _imprint(what: String) -> void:
	if not STALLS.has(what):
		return
	var stall: Array = STALLS[what]
	if marks.has(what):
		world._say(stall[0], ["You've got my stamp already.", progress()])
		return
	marks.append(what)
	world.sfx("relic_place")
	world._say(
		stall[0],
		[stall[2], "You press the %s stamp into your strip. %d / 5." % [stall[1].to_lower(), marks.size()]]
	)


func _season(index: int) -> void:
	if not _active("gumbo") or spice != -1 or index < 0 or index >= 3:
		return
	spice = index
	world.sfx("water_pour")
	world._toast(progress())


func _parcel(index: int) -> void:
	if not _active("yule_tide") or index < 0 or index >= KIDS.size() or marks.size() >= 3:
		return
	var parcel: Array = PARCELS[marks.size()]
	if KIDS[index] != parcel[1]:
		world.sfx("deny")
		world._say("Owen", ["Pencil comes off easily, thank goodness. Ask %s what they'd like." % parcel[1]])
		return
	marks.append(parcel[1])
	_done("%s gets a label. %d / 3" % [parcel[0], marks.size()])


func _light(what: String) -> void:
	if not _active("winter_lights") or marks.has(what):
		return
	if marks.is_empty():
		before_lights = what
	marks.append(what)
	for row in world._fest_nodes:
		if row[1].get("what", "") == what:
			row[0].self_modulate = Color.WHITE
			var tween = world.create_tween()
			tween.tween_property(row[0], "self_modulate", Color(1.8, 1.6, 1.3), 0.3)
			tween.tween_property(row[0], "self_modulate", Color.WHITE, 0.5)
	world.sfx("ward_light")
	world._say("Winter Lights", [LIGHTS[what][2], progress()])


func dress(nodes: Array) -> void:
	if kind != "winter_lights":
		return
	for row in nodes:
		if LIGHTS.has(str(row[1].get("what", ""))):
			row[0].self_modulate = Color(0.58, 0.62, 0.72)


func progress() -> String:
	var n = marks.size()
	match kind:
		"hotel_open_day":
			return "Service checks %d / 3. Look for the keys, towels and breakfast cart." % n
		"midsummer":
			var guest = "With %s." % companion if companion != "" else "You can invite a neighbour."
			return (
				guest
				+ " "
				+ ("Wish set. " + WISHES[wish] + "." if wish >= 0 else "Choose a wish at the brass orrery.")
			)
		"forge_tourney":
			if pattern.is_empty():
				return ""
			if n == pattern.size():
				return "Badge ready. Take it to Ix'ali."
			return "%s. Step %d of %d is %s." % [_sequence(), n + 1, pattern.size(), STATIONS[pattern[n]]]
		"cook_off":
			if dish == "":
				return "No entry yet. Hold one edible dish at the tasting table to enter."
			return "Entered %s with %s." % [world._item_name(dish), FINISHES[garnish].to_lower()]
		"founders_fair":
			var missing = PackedStringArray()
			for stamp in STALLS:
				if not marks.has(stamp):
					missing.append(STALLS[stamp][1])
			return (
				"All five stamps collected."
				if missing.is_empty()
				else "Cloth %d / 5. Still needed - %s." % [n, ", ".join(missing)]
			)
		"gumbo":
			return "Pick one tin at the gumbo pot." if spice == -1 else "The gumbo is ready to share."
		"yule_tide":
			return (
				"All three parcels are labelled."
				if n == 3
				else "%d / 3 gifts labelled. Next up - %s." % [n, PARCELS[n][0].to_lower()]
			)
		"winter_lights":
			return "%d / 3 lamps lit around the fountain." % n
	return ""


func score() -> int:
	match kind:
		"hotel_open_day", "yule_tide", "winter_lights":
			return marks.size() * 10
		"midsummer":
			return 25 if wish >= 0 else 0
		"forge_tourney":
			return (
				30
				if marks.size() == pattern.size() and mistakes == 0
				else (20 if marks.size() == pattern.size() else 0)
			)
		"cook_off":
			return votes.size() * 10
		"founders_fair":
			return marks.size() * 6
		"gumbo":
			return 30 if spice == 1 else (15 if spice >= 0 else 0)
	return 0


# The permanent badge goes on the calendar, never in a backpack slot.
func gold_pennant(id: String) -> bool:
	var entry = "gumbo" if id == "deep_soak" or id == "aurora_watch" else id
	return entry != "" and world._flag("holiday_ribbon_" + entry)


func finish(f: Dictionary) -> void:
	if claimed or kind == "" or not _active(kind):
		return
	claimed = true
	var amount = score()
	for r in world.residents:
		if r.away or not f.spots.has(r.who):
			continue
		if amount > 0:
			world._add_friendship(r.who, amount)
		if kind == "midsummer" and r.who == companion:
			world._add_friendship(r.who, 40)
			world.story_flags["holiday_star_" + companion] = true
			world._toast("%s remembers the shower. +40 friendship" % companion)
	if amount > 0:
		world._toast("%s   +%d friendship with everyone here." % [f.name, amount])
	world.story_flags["holiday_" + kind] = true
	if kind == "midsummer" and wish >= 0:
		for i in WISHES.size():
			world.story_flags.erase("holiday_wish_%d" % i)
		world.story_flags["holiday_wish_%d" % wish] = true
	if amount == 30 or (kind == "midsummer" and companion != "" and wish >= 0):
		world.story_flags["holiday_ribbon_" + kind] = true


# The fixed blocking, dialogue and music live in holiday_scenes.gd. Only the
# parts that depend on who came or what a player actually did are built here.
func _line(who: String, text: String) -> Array:
	return ["say", who, [text]]


func interlude(beat: String) -> Array:
	var steps = []
	match beat:
		"pattern":
			steps.append(
				_line("Ix'ali", "Three benches. On the left, heat. In the middle, stamp. On the right, cool.")
			)
			steps.append(
				_line(
					"Ix'ali",
					"Today's pattern goes like this. " + _sequence() + ". You can check it in your Journal."
				)
			)
		"inspection":
			var n: int = world.hotel.rooms().size()
			if n == 0:
				(
					steps
					. append(
						_line(
							"Evarra",
							"Our first guest still needs a room. The plans are on the hotel desk. Pick a quiet corner."
						)
					)
				)
			else:
				steps.append(
					_line(
						"Evarra",
						(
							"%d guest room%s on the sheet. Enough keys to make a proper racket."
							% [n, "" if n == 1 else "s"]
						)
					)
				)
			(
				steps
				. append(
					_line(
						"Evarra",
						(
							"[happy] All three checked. Have you ever considered a career in hospitality?"
							if marks.size() == 3
							else (
								"We managed %d checks out of three. I'll see to the rest before the late arrivals."
								% marks.size()
							)
						)
					)
				)
			)
			if world.hotel.accredited:
				(
					steps
					. append(
						_line(
							"Sara",
							"You have a gold seal from the Merrow Line and a handwritten request from the pillow department."
						)
					)
				)
			elif world.hotel.inspecting():
				steps.append(
					_line(
						"Sara",
						"The Grand Inspector is still here this weekend. I've saved him a place at lunch."
					)
				)
			elif n > 0:
				(
					steps
					. append(
						_line(
							"Sara",
							(
								"The Merrow Line counts every stay for accreditation. We've looked after %d guests so far."
								% world.hotel.guests_served
							)
						)
					)
				)
		"companion":
			if companion != "" and world._arrived(companion):
				steps.append(["place", companion, 38, 8, "u"])
				steps.append(["face", companion, "player"])
				steps.append(["emote", companion, "love" if _pair() else "joy"])
				if _pair():
					steps.append(
						_line(companion, "[love] Here. Your hand fits in the gap between mine and the rail.")
					)
				elif world._flag("holiday_star_" + companion):
					steps.append(
						_line(
							companion,
							"[happy] Same spot as last time. There's still that little scratch on the glass."
						)
					)
				else:
					(
						steps
						. append(
							_line(
								companion,
								"[happy] Thanks for saving me a place. I'll watch the left if you watch the right."
							)
						)
					)
				steps.append(["face", companion, "u"])
			else:
				(
					steps
					. append(
						_line(
							"",
							"The brass rail is still warm where the last watcher stood. You have the whole window to yourself."
						)
					)
				)
		"wish":
			var lines = [
				"Down in the glass you can see your own reflection, with the lights of the Landing behind it.",
				"One little ship crosses the shower. You follow its lights all the way to the airlock.",
				"For a long minute, even the clock on the wall seems to be watching."
			]
			if wish == -1:
				steps.append(
					_line("", "Three streaks across the glass. For a moment you forget to wish for anything.")
				)
			else:
				steps.append(_line("", WISHES[wish] + ". " + str(lines[wish])))
			if _pair():
				steps.append(_line(companion, "[love] We missed one. I was looking at you."))
		"badge":
			if marks.size() == pattern.size() and not pattern.is_empty():
				steps.append(["sfx", "fest_fanfare"])
				(
					steps
					. append(
						_line(
							"Ix'ali",
							(
								"[happy] A clean sun on the very first blank. Full marks."
								if mistakes == 0
								else "[happy] Look at that sun. Some of the best work in this room is on the second blank."
							)
						)
					)
				)
				steps.append(["emote", "player", "joy"])
			else:
				steps.append(_line("Ix'ali", "There's always a spare blank at this bench. Try it next year."))
		"judges":
			if dish == "":
				steps.append(
					_line(
						"Rusk",
						"A spectator! Take a spoon. There are a great many dishes and only three of us."
					)
				)
			else:
				steps.append(
					_line(
						"",
						(
							"Your %s comes round with %s."
							% [world._item_name(dish).to_lower(), FINISHES[garnish].to_lower()]
						)
					)
				)
				steps.append(
					_line(
						"Rusk",
						(
							"[happy] That's got a little sting at the end. Yes from me."
							if "Rusk" in votes
							else "I'd put another pinch of pepper in."
						)
					)
				)
				steps.append(
					_line(
						"Maren",
						(
							"[happy] There it is. Something fresh. My vote's yours."
							if "Maren" in votes
							else "I'd love something straight out of the garden with this."
						)
					)
				)
				steps.append(
					_line(
						"Jasper",
						(
							"[happy] That would see me through to morning. You have my vote."
							if "Jasper" in votes
							else "I'd need a second plate halfway through the shift."
						)
					)
				)
				steps.append(
					_line(
						"Saffi",
						(
							"[happy] All three! Somebody write it down before they start arguing."
							if votes.size() == 3
							else (
								"%d out of three. You've beaten my uncle's dessert from last year."
								% votes.size()
							)
						)
					)
				)
		"cloth":
			for row in world._fest_nodes:
				if row[1].get("what", "") == "seed":
					var roll = FairCloth.new()
					for stamp in marks:
						roll.panels.append(STALLS.keys().find(stamp) + 1)
					row[0].add_child(roll)
					steps.append(["wait", 1.45])
					break
			if marks.is_empty():
				steps.append(
					_line(
						"Sesska",
						"I always leave a length of plain cloth at the end. For the people still on the way."
					)
				)
			else:
				var order = PackedStringArray()
				for stamp in marks:
					order.append(STALLS[stamp][1])
				steps.append(_line("", "Your strip comes through the loom. %s." % ", ".join(order)))
				steps.append(
					_line(
						"Sesska",
						(
							"[happy] Five marks in a handspan. You made it all the way round."
							if marks.size() == 5
							else "Look, a gap between the marks. The light gets through."
						)
					)
				)
		"gumbo":
			steps.append(
				_line(
					"Job",
					[
						"[happy] Salt. Now I can taste the stock.",
						"[happy] There's that smoke! Takes me right back to the first lift down.",
						"Lemon! Who put lemon in my tin? ...Pass me that tin again.",
						"I left it plain. Watch Maren go back for seconds."
					][spice if spice >= 0 else 3]
				)
			)
		"parcels":
			for i in PARCELS.size():
				var kid: String = PARCELS[i][1]
				if kid in marks:
					steps.append(["emote", kid, "joy"])
					steps.append(
						_line(
							kid,
							[
								"[happy] It clips on! Look, I can turn the book upside down!",
								"[happy] My turn to ring it!",
								"[happy] Dad! It floats the right way up!"
							][i]
						)
					)
			if marks.size() < 3:
				steps.append(
					_line(
						"Owen",
						"I'll sit with the children and sort out the rest. I think the boat gives one away."
					)
				)
			if "Kit" in marks:
				steps.append(["sfx", "bell_ring"])
		"signal":
			var signal_lights := FountainSignal.new()
			var order := marks.duplicate()
			for key in LIGHTS:
				if not order.has(key):
					order.append(key)
			signal_lights.order = order
			for row in world._fest_nodes:
				var key: String = str(row[1].get("what", ""))
				if LIGHTS.has(key):
					row[0].self_modulate = Color.WHITE
					signal_lights.sources[key] = row[0].position - Vector2(0, 24)
			world.actors.add_child(signal_lights)
			world.sfx("ward_light")
		"lights":
			if before_lights != "":
				steps.append(
					_line(
						"Quill",
						(
							"You went for %s first. For %s."
							% [str(LIGHTS[before_lights][0]).to_lower(), LIGHTS[before_lights][1]]
						)
					)
				)
			if marks.size() < 3:
				steps.append(_line("Quill", "Pip, could you get the rest? Careful of the water."))
			for i in WISHES.size():
				if world._flag("holiday_wish_%d" % i):
					(
						steps
						. append(
							_line(
								"",
								(
									"For an instant you can see the brass dial in the lounge as clearly as if it were here. "
									+ WISHES[i]
									+ "."
								)
							)
						)
					)
					break
			if world._flag("vision_seen"):
				steps.append(
					_line("", "Something green moves out past the glass, slowly enough to match the lamps.")
				)
			elif world.events_seen.has("custodians_wake"):
				steps.append(
					_line("", "For an instant, three notes sound in your head. Somebody else is watching.")
				)
	return steps


# Three reflections meet on the water in the order the player lit the lamps.
class FountainSignal:
	extends Node2D
	const COLOURS := {"tide": Color("68e5fa"), "dusk": Color("ff84b1"), "dawn": Color("ffcb61")}
	const POOL := Vector2(115.5, 94.15) * 16.0
	var order: Array
	var sources := {}
	var elapsed := 0.0

	func _ready() -> void:
		z_index = 9

	func _process(delta: float) -> void:
		elapsed += delta
		if elapsed >= 3.4:
			queue_free()
		else:
			queue_redraw()

	func _glint(p: Vector2, size: int, colour: Color, alpha: float) -> void:
		var q := p.round()
		draw_rect(Rect2(q - Vector2(2, 2) * size, Vector2(4, 4) * size), Color(colour, alpha * .07))
		draw_rect(Rect2(q - Vector2(size, 0), Vector2(size * 2 + 1, 1)), Color(colour, alpha))
		draw_rect(Rect2(q - Vector2(0, size), Vector2(1, size * 2 + 1)), Color(colour, alpha))
		draw_rect(Rect2(q - Vector2.ONE, Vector2(3, 3)), Color(Color("fff4d5"), alpha))

	func _draw() -> void:
		for i in order.size():
			var key = order[i]
			if not sources.has(key):
				continue
			var shade: Color = COLOURS[key]
			var start: Vector2 = sources[key]
			var t := elapsed - i * .34
			if t < 0:
				continue
			var end := POOL + Vector2((i - 1) * 19, -2 if i == 1 else 4)
			for step in 12:
				var u: float = (t - step * .035) / 1.12
				if u < 0 or u > 1:
					continue
				var at := start.lerp(end, u) - Vector2(0, 4.0 * u * (1.0 - u) * 49)
				_glint(at, maxi(1, 5 - step / 2), shade, 1.0 - step / 12.0)
			if t > 1.1:
				var age := t - 1.1
				var alpha := clampf((3.4 - elapsed) * 1.45, 0, 1)
				_glint(end, 5, shade, alpha)
				for band in 4:
					var offset := roundi(sin(age * 5 + band * 4) * 3.0)
					draw_rect(
						Rect2(end + Vector2(offset - 7 + band, 3 * band + 3), Vector2(14 - 2 * band, 1)),
						Color(shade, alpha * .78)
					)
				for particle in 7:
					var phase := TAU * particle / 7
					var velocity := Vector2(cos(phase) * 20, -26 + sin(phase) * 17)
					var position_2d := end + velocity * age + Vector2(0, 25 * age * age)
					if age < 1.35:
						_glint(position_2d, 1, shade, alpha * (1.0 - age / 1.35))


# Pinned to the first stall so a warp or early end removes the whole display.
# Each of the five woven panels holds the stamp collected in that position.
class FairCloth:
	extends Node2D
	const CLOTH := preload("res://art/lunar/holiday_embroidery.png")
	var panels: Array[int] = []
	var roll := 0.0

	func _ready() -> void:
		position = Vector2(36, -101)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		roll = minf(1.0, roll + delta / 1.35)
		queue_redraw()
		if roll >= 1.0:
			set_process(false)

	func _draw() -> void:
		# The two corner sockets are twelve tiles apart.
		for x in [0, 288]:
			draw_rect(Rect2(x - 2, 0, 5, 41), Color("482539"))
			draw_rect(Rect2(x - 1, 0, 3, 41), Color("bf6943"))
			draw_rect(Rect2(x - 1, 1, 1, 31), Color("fcce73"))
			draw_rect(Rect2(x - 3, -2, 7, 4), Color("f3ad5e"))
		draw_rect(Rect2(0, 0, 288, 3), Color("502634"))
		draw_rect(Rect2(0, 1, 288, 1), Color("ffd183"))
		var end := roundi(roll * 230)
		for index in 5:
			var panel := panels[index] if index < panels.size() else 0
			var width := clampi(end - 46 * index, 0, 46)
			if width == 0:
				break
			draw_texture_rect_region(
				CLOTH, Rect2(29 + 46 * index, 0, width, 30), Rect2(panel * 46, 0, width, 30)
			)
		if roll < 1.0:
			draw_rect(Rect2(29 + end, -1, 3, 31), Color("864342"))
			draw_rect(Rect2(30 + end, -1, 1, 31), Color("ffd388"))

extends RefCounted
# What a resident says when you stop to chat (main.gd _chat): Z, 25 Dec: "alot more dialogue for events and relating
# to things happening in the world, make em more like living NPCs".
#
# The lines are in talk_station_a/b/c.gd, talk_everlight.gd, talk_anytime.gd and talk_events.gd. Each has a "when": words that must
# all hold for it to be said (holds, below; talk_station_a.gd lists them). Lines fall into two kinds:
#
#   Timely: something is going on (news, a strange night, a holiday near, a birthday, a gift, a wound). Said first, at
#     most one a day, in the order of URGENT, and not again until REST has passed.
#   Everyday: what they say otherwise, with their old lines (NpcData). Unheard ones come first, then the ones you
#     heard longest ago, so nobody repeats themselves while there's something else to say.
#
# The day each line was last heard is kept per resident, per player: persons[who]["heard"], {hash of the line: day}.
#
# News is dated by story flags "news_<topic>" (the day it became true), shared by both players in co-op and kept in the
# save. In a save from before this, whatever had already happened is old news and isn't brought up as if it were fresh.
# To add a topic, give it a line in _happened and write "news:<topic>" lines.

const BridgeScript = preload("res://scripts/datapad_bridge.gd")
const ItemData = preload("res://scripts/item_data.gd")
const LoungeSky = preload("res://scripts/lounge_sky.gd")
const MapData = preload("res://scripts/map_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")
const TidelightVisits = preload("res://scripts/tidelight_visits.gd")
const Events = preload("res://scripts/talk_events.gd")
const PEOPLE := [preload("res://scripts/talk_station_a.gd"), preload("res://scripts/talk_station_b.gd"),
	preload("res://scripts/talk_station_c.gd"), preload("res://scripts/talk_everlight.gd"),
	preload("res://scripts/talk_anytime.gd")]

const NEWS_DAYS := 12              # how long something stays news
const NEVER := -9999
const TOPICS := ["shipfixed", "flown", "ivan", "artie", "stu", "eshu", "ana", "caverns", "leviathan", "blast", "suite",
	"dock", "kiosks", "wing", "gates", "orchard", "timber", "hotel", "stars", "springs", "storm", "everlight", "ward",
	"glare", "halfway", "halfway_gone", "summit"]
# A wedding and a collapse belong to one player, so they're dated by married_day and this flag (main.gd OWN_FLAGS).
const FELL := "talk_fell"

# Timely words, most pressing first.
const URGENT := ["bday", "missed", "hurt", "night", "eve", "news", "new", "last", "after", "thanks", "ate", "tired"]
# Days before the same timely line can come round again (news: never).
const REST := {"bday": 60, "missed": 20, "hurt": 6, "night": 20, "eve": 60, "new": 60, "last": 60, "after": 60,
	"thanks": 6, "ate": 6, "tired": 6}
const HEARD_KEPT := 80             # lines remembered per resident

const FLOWERS := ["sun_lily", "ember_aster"]        # crops nobody eats

const ACTIVITY := {
	"garden": "These flowers make the base feel like a place to live. The irrigation tank recycles every drop.",
	"chess": "One more move. Pull up a chair when this round is finished.",
	"hologame": "The glowing pieces are easy to learn. Winning takes a little more practice.",
	"observe": "Look at those shadows along the crater rim. The view never stays quite the same.",
	"read": "Someone left notes in this book. It has travelled farther than most of us.",
	"browse": "I only came for one thing. Now I'm looking at the seed packets too.",
	"restock": "Fresh stock on the counter. Let me know if you need work or have metal to sell.",
}
const ACTIVITY_CHANCE := 0.12
const PLACE_CHANCE := 0.25         # off duty: a line about where they are (NpcData.AREA_TALK)

var world                          # main.gd
var _lines := {}                   # who -> [[when, line, key, timely word or ""], ...]


func _init(main) -> void:
	world = main
	for file in PEOPLE:
		for who in file.LINES:
			for entry in file.LINES[who]:
				for i in range(1, entry.size()):
					_add(who, str(entry[0]), str(entry[i]))
	for when in Events.EVENTS:
		for who in Events.EVENTS[when]:
			_add(who, when, str(Events.EVENTS[when][who]))


func _add(who: String, when: String, line: String) -> void:
	if not _lines.has(who):
		_lines[who] = []
	_lines[who].append([when, line, line.hash(), _timely_word(when)])


func _timely_word(when: String) -> String:
	for word in when.split(" ", false):
		var kind := word.get_slice(":", 0)
		if URGENT.has(kind):
			return kind
	return ""


# ---------------------------------------------------------------- the news

# Dates anything that has happened since last time. Called each morning and before a chat; in co-op the host does it.
func note_news() -> void:
	if world.link != null and world.link.is_guest():
		return
	var flags: Dictionary = world.story_flags
	var first: bool = not flags.has("news_start")
	if first:
		flags["news_start"] = world.day
	for topic in TOPICS:
		var key := "news_" + str(topic)
		if not flags.has(key) and _happened(topic):
			flags[key] = NEVER if first and world.day > 1 else world.day


func _happened(topic: String) -> bool:
	match topic:
		"shipfixed": return world.repair_stage >= world.REPAIRS.size()
		"flown": return world.flights > 0
		"ivan": return world.artie_found_day >= 0
		"artie": return world._arrived("Artie")
		"stu": return world._arrived("Stu")
		"eshu": return world._arrived("Eshu")
		"ana": return world._arrived("Ana")
		"caverns": return world.caverns_open
		"leviathan": return world.leviathan_slain
		"suite": return world._flag("suite_restored")
		"dock": return world._flag("shipyard")
		"wing": return world._flag("hotel_wing")
		"timber": return world._flag("timber_trade")
		"hotel": return world.hotel != null and world.hotel.stage > 0
		"stars": return world.hotel != null and world.hotel.accredited
		"springs": return world.station_fixed.has("ponds")
		"storm": return world._flag("storm_ends")
		"everlight": return world.events_seen.has("tidelight_arrival")
		"ward": return world._flag("ward_lamps")
		"glare": return world._flag("glare_open")
		"halfway": return world.events_seen.has("refugee_night")
		"halfway_gone": return world.events_seen.has("refugee_morning")
		"summit": return world.events_seen.has("neutral_summit")
	return world._flag(topic)              # blast, kiosks, gates, orchard


# The day a topic became true, or a very long time ago; -1 if it hasn't.
func _news_day(topic: String) -> int:
	if topic == "wedding":
		return int(world.married_day) if world.spouse != "" and world.married_day > 0 else -1
	if topic == "collapse":
		return int(world.story_flags.get(FELL, -1))
	return int(world.story_flags.get("news_" + topic, -1))


func _is_news(topic: String) -> bool:
	var since := _news_day(topic)
	return since != -1 and since <= world.day and world.day - since <= (3 if topic == "collapse" else NEWS_DAYS)


# ---------------------------------------------------------------- when a line fits

func holds(when: String, who: String) -> bool:
	for word in when.split(" ", false):
		if not _holds_word(word, who):
			return false
	return true


func _holds_word(word: String, who: String) -> bool:
	if word.contains(":"):
		var kind := word.get_slice(":", 0)
		for arg in word.get_slice(":", 1).split("|", false):
			if _holds_about(kind, arg, who):
				return true
		return false
	if word.begins_with("@"):
		return world._on_duty(who) if word == "@work" else _area_of(who) == word.substr(1)
	match word:
		"spring", "summer", "autumn", "winter": return _season(world.day) == word
		"early": return world.minutes < 600
		"late": return world.minutes >= 1200
		"hurt": return world.hp * 2 < world._max_hp()
		"tired": return world.energy * 5 < world.max_energy
		"dating": return world.partner == who and world.spouse != who
		"missed": return int(_st(who).get("gap", 0)) >= 7
		"thanks", "ate":
			var gave: String = str(_st(who).get("liked_gift", ""))
			var since: int = world.day - int(_st(who).get("liked_day", -99))
			return gave != "" and since >= 1 and since <= 3 and _eaten(gave) == (word == "ate")
	if word.length() == 2 and word[1].is_valid_int():
		var n := int(word[1])
		return world._hearts(who) >= n if word[0] == "h" else world._hearts(who) < n
	push_error("resident_talk: no such word as '%s'" % word)
	return false


func _holds_about(kind: String, arg: String, who: String) -> bool:
	match kind:
		"news":
			# (the person you married doesn't congratulate you)
			return _is_news(arg) and not (arg == "wedding" and who == world.spouse)
		"old": return _news_day(arg) != -1 and not _is_news(arg)
		"seen": return world.events_seen.has(arg)
		"flag": return world._flag(arg)
		"no": return not (world.events_seen.has(arg) or world._flag(arg) or _news_day(arg) != -1)
		"eve": return _festival_within(arg, 1, 3)
		"after": return _festival_within(arg, -4, -1)
		"bday": return arg != who and world._special_day(arg) and world._arrived(arg)
		"here": return _area_of(arg) == _area_of(who)
		"sky":
			var tonight: String = world.night_events.sky_today()
			return (tonight if tonight != "" else LoungeSky.sky_for(world.day)) == arg
		"night": return _night_was(arg)
		"new": return _season(world.day) == arg and _date(world.day) <= 4 and world.day > 4
		"last": return _season(world.day) == arg and _season(world.day + 3) != arg
	push_error("resident_talk: no such word as '%s:'" % kind)
	return false


func _st(who: String) -> Dictionary:
	return world.persons.get(who, {})


func _season(when: int) -> String:
	return str(BridgeScript.season_date(when)[0]).to_lower()


func _date(when: int) -> int:
	return int(BridgeScript.season_date(when)[1])


func _area_of(who: String) -> String:
	var r = world._resident_named(who)
	if r == null:
		return str(world.current_area) if who == "Sara" else ""
	return "" if r.away else str(r.area)


func _festival_within(id: String, from: int, to: int) -> bool:
	for ahead in range(from, to + 1):
		if world.day + ahead > 0 and world.festival_on(world.day + ahead) == id:
			return true
	return false


# Last night or the night before (scripts/night_events.gd).
func _night_was(id: String) -> bool:
	var ago: int = world.night_events.nights_since(id)
	return ago >= 0 and ago <= 1


func _eaten(item: String) -> bool:
	var info: Dictionary = ItemData.ITEMS.get(item, {})
	var plain := item.trim_suffix("_silver").trim_suffix("_gold")
	if plain in FLOWERS or plain in ["medpack", "xeno_salve", "lexicon_shard"]:
		return false
	return str(info.get("use", "")) == "eat" or info.has("fish") or ItemData.QUALITY_FOODS.has(plain)


# ---------------------------------------------------------------- choosing

func _heard_day(who: String, key: int) -> int:
	return int((_st(who).get("heard", {}) as Dictionary).get(key, NEVER))


func _mark(who: String, key: int) -> void:
	var st: Dictionary = _st(who)
	if not st.has("heard"):
		st["heard"] = {}
	var heard: Dictionary = st["heard"]
	heard.erase(key)                       # back in at the end: a dictionary keeps its order, so the first is the oldest
	heard[key] = world.day
	while heard.size() > HEARD_KEPT:
		heard.erase(heard.keys()[0])


func _say(who: String, line: String, key: int) -> String:
	_mark(who, key)
	return _filled(who, line)


func _filled(who: String, line: String) -> String:
	if not line.contains("{gift}"):
		return line
	return line.replace("{gift}", str(world._item_name(str(_st(who).get("liked_gift", "")))).to_lower())


# Something going on that they'd bring up, or "". Pass peek to ask without them having said it.
func timely(who: String, peek := false) -> String:
	note_news()
	var best: Array = []
	var best_rank := URGENT.size()
	for entry in _lines.get(who, []):
		var kind: String = entry[3]
		if kind == "" or URGENT.find(kind) > best_rank:
			continue
		if world.day - _heard_day(who, entry[2]) < int(REST.get(kind, 99999)) and _heard_day(who, entry[2]) != NEVER:
			continue
		if not holds(entry[0], who):
			continue
		if URGENT.find(kind) < best_rank:
			best_rank = URGENT.find(kind)
			best.clear()
		best.append(entry)
	if best.is_empty():
		return ""
	var pick: Array = best.pick_random()
	return _filled(who, pick[1]) if peek else _say(who, pick[1], pick[2])


# Everything they say. weekday: their line for this day of the week (main.gd _day_line), kept for one chat a day.
func chat(who: String, weekday: String) -> String:
	var st: Dictionary = _st(who)
	if int(st.get("timely_day", -1)) != world.day:
		var line := timely(who)
		if line != "":
			st["timely_day"] = world.day
			return line
	if weekday != "" and int(st.get("weekday_day", -1)) != world.day:
		st["weekday_day"] = world.day
		return weekday
	return everyday(who)


func everyday(who: String) -> String:
	var duty: bool = world._on_duty(who)
	var area := _area_of(who)
	var r = world._resident_named(who)
	if r != null and r._settled and ACTIVITY.has(r._act) and randf() < ACTIVITY_CHANCE:
		var doing: String = ACTIVITY[r._act]
		if _heard_day(who, doing.hash()) == NEVER:
			return _say(who, doing, doing.hash())
	if not duty and randf() < PLACE_CHANCE and not NpcData.AREA_SKIP.get(area, []).has(who):
		var here := _freshest(who, _keyed(NpcData.AREA_TALK.get(area, [])))
		if not here.is_empty():
			return _say(who, here[1], here[2])
	# New lines and their old ones, two to one while both have some you haven't heard.
	var special: Array = []
	for entry in _lines.get(who, []):
		if entry[3] == "" and holds(entry[0], who):
			special.append(entry)
	var usual := _keyed(_usual(who, area, duty))
	var fresh := func(e): return _heard_day(who, e[2]) == NEVER
	var new_special := special.filter(fresh)
	var new_usual := usual.filter(fresh)
	var pick: Array = []
	if not new_special.is_empty() and (new_usual.is_empty() or randf() < 0.67):
		pick = new_special.pick_random()
	elif not new_usual.is_empty():
		pick = new_usual[0]                # in the order they were written: the first few introduce them
	else:
		pick = _freshest(who, special + usual)
	if pick.is_empty():
		return "[happy] Good to see you, {name}."
	return _say(who, pick[1], pick[2])


# For someone you're married to, now and then in place of their usual lines: the season and what's going on.
func at_home(who: String) -> String:
	var line := timely(who)
	if line != "":
		return line
	var seasonal: Array = []
	for entry in _lines.get(who, []):
		if entry[0] in ["spring", "summer", "autumn", "winter"] and holds(entry[0], who) and _heard_day(who, entry[2]) == NEVER:
			seasonal.append(entry)
	if seasonal.is_empty():
		return ""
	return _say(who, seasonal[0][1], seasonal[0][2])


# Their lines from NpcData that fit where they are: "@work " and "@<area> " lines only there, and the off-duty ones.
func _usual(who: String, area: String, duty: bool) -> Array:
	var pool: Array = []
	for line in _st(who).get("repeat", []):
		var l: String = str(line)
		if l.begins_with("@"):
			var tag: String = l.get_slice(" ", 0).substr(1)
			if (tag == "work" and not duty) or (tag != "work" and tag != area):
				continue
			l = l.substr(tag.length() + 2)
		pool.append(l)
	if not duty:
		pool.append_array(NpcData.OFF_DUTY.get(who, []))
		if world.EVERLIGHT_OUTDOORS.has(area):          # on a day out at Everlight
			pool.append_array(TidelightVisits.TALK.get(who, []))
	return pool


func _keyed(lines: Array) -> Array:
	return lines.map(func(l): return ["", str(l), str(l).hash(), ""])


# The one you heard longest ago (or never).
func _freshest(who: String, entries: Array) -> Array:
	var best: Array = []
	var best_day := 1 << 30
	for entry in entries:
		var heard := _heard_day(who, entry[2])
		if heard < best_day:
			best_day = heard
			best = entry
	return best


# The greeting over a shop counter: the usual one and Events.SHOP_HELLO take turns by the day.
func shop_hello(who: String, usual: String) -> String:
	var all: Array = [usual] + Events.SHOP_HELLO.get(who, [])
	return str(all[posmod(world.day + who.length(), all.size())])


# ---------------------------------------------------------------- what main.gd tells it

# You've spoken to someone for the first time today (main.gd _talk).
func spoke(who: String) -> void:
	var st: Dictionary = _st(who)
	var last: int = int(st.get("last_talk", 0))
	st["gap"] = world.day - last if last > 0 else 0
	st["last_talk"] = world.day


# They liked or loved a gift (main.gd _try_gift).
func gift(who: String, item: String) -> void:
	_st(who)["liked_gift"] = item
	_st(who)["liked_day"] = world.day

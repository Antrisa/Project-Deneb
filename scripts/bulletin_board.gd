extends RefCounted
# The bulletin boards' rules (25 Dec): which notes go up each week, what you've taken on, handing things over and
# pay. The notes themselves are scripts/board_data.gd; the screen is scripts/board_view.gd. main.gd makes one
# (main.board) and keeps the two saved variables, so co-op can share them (scripts/net.gd):
#   board_quests  {"week": which week, "town": [ids], "village": [ids], "past": [last week's ids]}. A new week's
#                 notes go up on Monday morning; whatever wasn't finished comes down, with no penalty.
#   board_state   id -> "taken" or "done"; "g/<id>/<item>/<player>" -> how many that player has handed in towards
#                 an order; "k/<id>/<player>" -> how many of a hunt's creatures they've beaten. Counting per player
#                 means two of you can add to one note at the same moment and neither count is lost.
# Take as many notes as you like. In co-op either of you can take one, and either can finish it.

const Data = preload("res://scripts/board_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const ItemData = preload("res://scripts/item_data.gd")
const Fishing = preload("res://scripts/fishing.gd")
const Bridge = preload("res://scripts/datapad_bridge.gd")

const BOARDS := {"town": "Bulletin board", "village": "Village notice board"}
const SMALL := {"town": 6, "village": 4}      # little notes a week, besides the one big order
const SORT_MOST := {"errand": 1, "hunt": 1, "crop": 2, "fish": 2, "dish": 1, "ore": 2, "find": 2}
const RATE := {"bring": 1.7, "order": 2.0}    # what a note pays, times what the things sell for
const FRIEND := {"bring": 60, "errand": 40, "hunt": 60, "order": 150}
const GROW_BY := 5                            # a crop sown on Monday must be ripe within this many days
# The first cavern floor each find turns up on (main.gd CAV_VEINS). Iron, copper and stone are in the mine itself.
const FIRST_FLOOR := {"quartz": 1, "carbon": 1, "silica_sand": 1, "geode": 1, "aluminium_ore": 5, "gold_ore": 16,
	"titanium_ore": 16, "rare_earths": 20, "lithium_salts": 31, "thermal_quartz": 31, "sulphur": 31}
const EVERLIGHT := ["hardwood", "resin", "sun_lily", "ember_aster", "glow_moss", "shade_silk"]

var world
var _kept := {}                    # orders you said "not yet" to today: id -> the day


func _init(owner_main) -> void:
	world = owner_main


static func week_of(day: int) -> int:
	return (maxi(day, 1) - 1) / 7


# Days left before the notes come down, today included.
static func days_left(day: int) -> int:
	return 7 - posmod(day - 1, 7)


# ---------------------------------------------------------------- the week's notes

# Puts up this week's notes if they aren't up yet. A guest's game leaves Monday to the host, whose save it gets.
func ensure() -> void:
	var week := week_of(world.day)
	var q: Dictionary = world.board_quests
	if int(q.get("week", -1)) != week:
		if world.link != null and world.link.is_guest():
			return
		var past: Array = q.get("town", []) + q.get("village", [])
		world.board_state = {}
		world.board_quests = {"week": week, "town": _pick("town", week, past), "village": _pick("village", week, past), "past": past}
	elif (q.get("village", []) as Array).is_empty() and rule_met("everlight"):
		# you reached Everlight in the middle of the week. (A new dictionary, so co-op sees the change.)
		var now := q.duplicate(true)
		now["village"] = _pick("village", week, q.get("past", []))
		world.board_quests = now


func ids(which: String) -> Array:
	return (world.board_quests.get(which, []) as Array).filter(func(id): return Data.QUESTS.has(id))


# The same week of the same story always gives the same notes. Last week's are kept back while there are others.
func _pick(which: String, week: int, past: Array) -> Array:
	if which == "village" and not rule_met("everlight"):
		return []
	var fresh: Array = []
	var again: Array = []
	for id in Data.QUESTS:
		if Data.QUESTS[id]["board"] == which and available(id):
			(again if past.has(id) else fresh).append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("board_%s_%d" % [which, week])
	_shuffle(fresh, rng)
	_shuffle(again, rng)
	var pool: Array = fresh + again
	var out: Array = []
	var who := {}
	var items := {}
	for id in pool:                              # the big order first, so nothing small asks for the same thing
		if Data.QUESTS[id]["kind"] == "order":
			_add(id, out, who, items)
			break
	var sorts := {}
	# An errand always, then a mix; the second pass lets the limits go if there isn't much to choose from yet.
	for strict in [true, false]:
		for first in ([["errand"], []] if strict else [[]]):
			for id in pool:
				var q: Dictionary = Data.QUESTS[id]
				var sort: String = q["sort"]
				if _small(out) >= int(SMALL[which]) or (first == ["errand"] and int(sorts.get("errand", 0)) > 0):
					break
				if q["kind"] == "order" or out.has(id) or who.has(q["who"]) or (not first.is_empty() and not first.has(sort)):
					continue
				if strict and (int(sorts.get(sort, 0)) >= int(SORT_MOST[sort]) or q.get("needs", {}).keys().any(func(i): return items.has(i))):
					continue
				_add(id, out, who, items)
				sorts[sort] = int(sorts.get(sort, 0)) + 1
	return out


func _add(id: String, out: Array, who: Dictionary, items: Dictionary) -> void:
	out.append(id)
	who[Data.QUESTS[id]["who"]] = true
	for item in Data.QUESTS[id].get("needs", {}):
		items[item] = true


func _small(list: Array) -> int:
	return list.filter(func(id): return Data.QUESTS[id]["kind"] != "order").size()


func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held = list[i]
		list[i] = list[j]
		list[j] = held


# Whether a note could go up today: everyone in it is here, and everything it wants can be had by Sunday.
func available(id: String) -> bool:
	var q: Dictionary = Data.QUESTS[id]
	for who in [q["who"], q.get("to", q["who"])]:
		if not world.persons.has(who) or not world._arrived(who):
			return false
	if not rule_met(str(q.get("rule", ""))):
		return false
	for item in q.get("needs", {}):
		if not can_get(item):
			return false
	return true


func rule_met(rule: String) -> bool:
	if rule == "":
		return true
	if rule == "caverns":
		return bool(world.caverns_open)
	if rule.begins_with("floor:"):               # you've been that far down (or a floor or two short of it)
		return world.caverns_open and int(world.cav_deepest) + 2 >= int(rule.trim_prefix("floor:"))
	return world.shops.unlocked(rule)


func can_get(item: String) -> bool:
	if item in ["stone", "iron_ore", "copper_ore", "milk_powder"]:
		return true
	if item == ShopData.ANY_FISH:
		return world._flag("fishing_taught")
	if item in EVERLIGHT:
		return rule_met("everlight")
	if item in ["chitin", "hide"]:
		return world.caverns_open
	if FIRST_FLOOR.has(item):
		return rule_met("floor:%d" % int(FIRST_FLOOR[item]))
	if ItemData.ITEMS.get(item, {}).has("fish"):
		return _biting(item)
	for crop in world.CROPS:
		if str(world.CROPS[crop]["item"]) == item:
			return _in_season(crop)
	var dish: Dictionary = ShopData.cooking_for(item)
	if not dish.is_empty():
		return world.shops.known_recipes.has(item) and dish["needs"].keys().all(func(i): return can_get(i))
	if item == "flour":
		return true                              # Jasper sells it
	for ore in ItemData.FURNACE:
		var melt: Dictionary = ItemData.FURNACE[ore]
		if str(melt["makes"]) == item:
			return can_get(ore) and melt.get("also", {}).keys().all(func(i): return can_get(i))
	return false


# Fish you can hook this half of the year by day, without going out deep or up past the falls.
func _biting(item: String) -> bool:
	if not world._flag("fishing_taught"):
		return false
	var warm: bool = Fishing.warm_now(world.day)
	for water in ["pond", "lake", "stream"]:
		if water == "stream" and not rule_met("everlight"):
			continue
		for f in Fishing.FISH[water]:
			if f[0] == item and (f[2] == "" or f[2] == ("warm" if warm else "cold")):
				return true
	return false


# Whether seed from the shops, sown this morning or already in the ground, would be ripe by Sunday. A crop's
# "seasons" (main.gd CROPS) are when it grows on the station; without them it grows all year. Wellspring Farm on
# Everlight grows everything.
func _in_season(crop: String) -> bool:
	if not _seed_sold(crop + "_seeds"):
		return false
	var days: int = int(world.CROPS[crop]["days"])
	if world._flag("spring_farm_open") and days <= GROW_BY:
		return true
	var seasons: Array = world.CROPS[crop].get("seasons", ["Spring", "Summer", "Autumn", "Winter"])
	if not seasons.has(str(Bridge.season_date(world.day)[0])):
		return false
	var before := 0                              # days it has already been able to grow, and days it still can
	while before < days and world.day - before > 1 and seasons.has(str(Bridge.season_date(world.day - before - 1)[0])):
		before += 1
	var after := 0
	while after < GROW_BY and seasons.has(str(Bridge.season_date(world.day + after + 1)[0])):
		after += 1
	return days <= before + after


func _seed_sold(seeds: String) -> bool:
	for keeper in ["Bram", "Corvin"]:
		for row in ShopData.STOCK[keeper]:
			if row[0] == seeds and (keeper == "Bram" or rule_met("everlight")):
				return true
	return false


# ---------------------------------------------------------------- what a note pays

func pay(id: String) -> int:
	var q: Dictionary = Data.QUESTS[id]
	if q.has("pay"):
		return int(q["pay"])
	var worth := 0.0
	var shop := 0                                # what it would cost to buy the lot, if somebody sells it all
	var sold := true
	for item in q["needs"]:
		var n: int = int(q["needs"][item])
		worth += n * (40 if item == ShopData.ANY_FISH else ShopData.value(item))
		var price := _shop_price(item)
		sold = sold and price > 0
		shop += n * price
	var out: int = maxi(30, int(round(worth * float(RATE[q["kind"]]) / 5.0)) * 5)
	# Never more than the shelf price, or you could buy the things across the square and sell them back to the board.
	return mini(out, shop) if sold else out


func _shop_price(item: String) -> int:
	var least := 0
	for keeper in ShopData.STOCK:
		for row in ShopData.STOCK[keeper]:
			if row[0] == item and world.shops.unlocked(str(row[2])) and (least == 0 or int(row[1]) < least):
				least = int(row[1])
	return least


# ---------------------------------------------------------------- how far along a note is

func state(id: String) -> String:
	return str(world.board_state.get(id, ""))


func taken() -> Array:
	return (ids("town") + ids("village")).filter(func(id): return state(id) == "taken")


func _tally(prefix: String) -> int:
	var n := 0
	for key in world.board_state:
		if str(key).begins_with(prefix):
			n += int(world.board_state[key])
	return n


# How many of an item have been handed in towards an order.
func given(id: String, item: String) -> int:
	return _tally("g/%s/%s/" % [id, item])


func beaten(id: String) -> int:
	return mini(_tally("k/%s/" % id), int(Data.QUESTS[id].get("n", 0)))


# [what, how many you have towards it, how many it wants] for each thing on the note.
func parts(id: String) -> Array:
	var q: Dictionary = Data.QUESTS[id]
	if q["kind"] == "hunt":
		return [["", beaten(id), int(q["n"])]]
	var out: Array = []
	for item in q.get("needs", {}):
		var n: int = int(q["needs"][item])
		out.append([item, n if state(id) == "done" else mini(n, given(id, item) + int(world._count(item))), n])
	return out


func ready_to_finish(id: String) -> bool:
	return parts(id).all(func(p): return int(p[1]) >= int(p[2]))


func item_words(item: String) -> String:
	return "fish (any kind)" if item == ShopData.ANY_FISH else str(world._item_name(item)).to_lower()


# One line on what to do next, for under the clock and the Journal.
func next_step(id: String) -> String:
	var q: Dictionary = Data.QUESTS[id]
	if q["kind"] == "errand":
		return "Talk to %s for %s" % [q["to"], q["who"]]
	if ready_to_finish(id):
		return "See %s: %s" % [q["who"], "it's done" if q["kind"] == "hunt" else "you have it all"]
	if q["kind"] == "hunt":
		return "%s's hunt %d/%d" % [q["who"], beaten(id), int(q["n"])]
	var bits := PackedStringArray()
	for p in parts(id):
		bits.append("%s %d/%d" % [item_words(p[0]), p[1], p[2]])
	return "%s: %s" % [q["who"], ", ".join(bits)]


# ---------------------------------------------------------------- taking and finishing

func take(id: String) -> void:
	if state(id) != "":
		return
	world.board_state[id] = "taken"
	world.sfx("page_tick")


func creature_beaten(kind: String) -> void:
	for id in taken():
		var q: Dictionary = Data.QUESTS[id]
		if q["kind"] != "hunt" or not q["foes"].has(kind) or beaten(id) >= int(q["n"]):
			continue
		var key := "k/%s/%d" % [id, int(world.me.id)]
		world.board_state[key] = int(world.board_state.get(key, 0)) + 1
		var n := beaten(id)
		if n >= int(q["n"]):
			world.sfx("quest")
			world._toast("%s: done. Tell %s." % [q["title"], q["who"]])
		else:
			world._toast("%s: %d of %d" % [q["title"], n, int(q["n"])])


# Whether this is something they're waiting on, so talking hands it over and doesn't make a gift of it.
func wants(who: String, item: String) -> bool:
	for id in taken():
		var q: Dictionary = Data.QUESTS[id]
		if q["who"] == who and q.get("needs", {}).keys().any(func(i): return ShopData.pool_ids(i).has(item)):
			return true
	return false


# You've talked to someone: finish what you can for them. True if they had something to say about it.
func talk(who: String) -> bool:
	for id in taken():
		var q: Dictionary = Data.QUESTS[id]
		match str(q["kind"]):
			"errand":
				if q["to"] == who:
					_finish(id)
					world._add_friendship(q["who"], int(FRIEND["errand"]))
					world._say(who, [q["there"]])
					return true
			"order":
				if q["who"] == who and int(_kept.get(id, 0)) != world.day and not _can_give(id).is_empty():
					_ask_order(id)
					return true
			_:
				if q["who"] == who and ready_to_finish(id):
					for item in q.get("needs", {}):
						world._give(item, -int(q["needs"][item]))
					_finish(id)
					world._say(who, [q["thanks"]])
					return true
	return false


func _can_give(id: String) -> Dictionary:
	var out := {}
	for item in Data.QUESTS[id]["needs"]:
		var n: int = mini(int(Data.QUESTS[id]["needs"][item]) - given(id, item), int(world._count(item)))
		if n > 0:
			out[item] = n
	return out


# An order takes what you've brought so far, but asks first: you might be saving some.
func _ask_order(id: String) -> void:
	var bits := PackedStringArray()
	var offer := _can_give(id)
	for item in offer:
		bits.append("%d %s" % [offer[item], item_words(item)])
	world._say(Data.QUESTS[id]["who"], ["Is that for my order? Hand over %s?" % " and ".join(bits)],
		hand_over.bind(id), "Hand over", func(): _kept[id] = world.day, "Not yet")


func hand_over(id: String) -> void:
	if state(id) != "taken":                     # your partner finished it while you were being asked
		return
	var offer := _can_give(id)
	for item in offer:
		world._give(item, -int(offer[item]))
		var key := "g/%s/%s/%d" % [id, item, int(world.me.id)]
		world.board_state[key] = int(world.board_state.get(key, 0)) + int(offer[item])
	var q: Dictionary = Data.QUESTS[id]
	var left := PackedStringArray()
	for item in q["needs"]:
		var n: int = int(q["needs"][item]) - given(id, item)
		if n > 0:
			left.append("%d %s" % [n, item_words(item)])
	if not left.is_empty():
		world.sfx("item_pickup")
		world._say(q["who"], ["[happy] That's a good start. Still to come: %s." % " and ".join(left)])
		return
	_finish(id)
	var gifts := PackedStringArray()
	for item in q["gift"]:
		world._give(item, int(q["gift"][item]))
		gifts.append("+%d %s" % [int(q["gift"][item]), world._item_name(item)])
	world._toast(", ".join(gifts))
	world._say(q["who"], [q["thanks"]])


func _finish(id: String) -> void:
	var q: Dictionary = Data.QUESTS[id]
	world.board_state[id] = "done"
	world._money(pay(id), "Requests")
	var friend: String = q.get("to", q["who"])
	world._add_friendship(friend, int(FRIEND[q["kind"]]))
	world.sfx("quest")
	world._toast("%s: done  +%d cr" % [q["title"], pay(id)])


# ---------------------------------------------------------------- the Journal and the line under the clock

func objective() -> String:
	var mine := taken()
	if mine.is_empty():
		return ""
	mine.sort_custom(func(a, b): return ready_to_finish(a) and not ready_to_finish(b))
	return "Board: " + next_step(mine[0]) + ("  (+%d more)" % (mine.size() - 1) if mine.size() > 1 else "")


func journal() -> Array:
	var left := days_left(world.day)
	var until := "Today is the last day for these." if left == 1 else "These come down on Sunday night: %d days left, counting today." % left
	var out: Array = []
	for which in BOARDS:
		var title: String = "This week's notes" if which == "town" else "Everlight's notes"
		var all := ids(which)
		if all.is_empty():
			continue
		var mine := all.filter(func(id): return state(id) == "taken")
		var done := all.filter(func(id): return state(id) == "done").size()
		if done == all.size():
			out.append([title, ["Every note on the board is done. New ones go up on Monday."], true])
		elif mine.is_empty():
			out.append([title, ["%d notes on the %s, %s. %d done so far." % [all.size(), "bulletin board" if which == "town" else "board",
				"at the fountain in the town square" if which == "town" else "in Elder Ilvessa's house", done]], false])
		else:
			var lines: Array = []
			for id in mine:
				lines.append(next_step(id) + ".")
			lines.append(until)
			out.append([title, lines, false])
	return out


# A new week's notes you haven't looked at yet: the paper that bobs over the board (scripts/board_flag.gd).
func unread(which: String) -> bool:
	return int(world.board_seen.get(which, -1)) != week_of(world.day) and not ids(which).is_empty()

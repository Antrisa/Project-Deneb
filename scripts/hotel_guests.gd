extends Node
# The hotel's guests, out walking (30 Nov 2026). Zachary: "what about seeing hotel guests in hotel and map, lets
# generate 10 random sprites of random races to see them yes? they do not need portriats just text boxes".
#   - Ten looks (art/guests/guest_01.png ... guest_10.png, artwork/crew/travellers.aseprite): three humans and seven of the
#     other races. Each guest who checks in gets one (all ten before any repeats), a race to match and a name.
#   - Up to SHOWN guests walk about (hotel.gd's plan: 10 round the hotel and about 5 elsewhere; any more are counted
#     but not seen). They're residents in all but name (scripts/resident.gd): a day of stops, walking between them,
#     taking the lifts. Mornings in the lobby and lounge, lunch in the dining room, and in the afternoon about a
#     third go out on the station (the Concourse, Rusk's bar, the mess, the library, the museum); everyone's back
#     in their room by half past nine.
#   - Talk to one and they say how their stay is going: a text box with their name, no portrait. What they say
#     follows their mood and the best and worst parts of their day (the room, lunch, things to do).
#   - They show on the datapad's map with the residents (scripts/datapad_bridge.gd), in gold.
# Built each morning from hotel.guests (refresh, from main.gd _next_day) and after loading, so a reload or the
# co-op guest's morning copy of the save gives the same people in the same places (the stops are seeded by the
# day and the guest).
# 2 Dec, after Zachary and Loki's hotel test ("we did not see guest NPCs at hotel", though the transport came and
# the guests paid and rated):
#   - On the Friday they arrive, everyone starts the day in the lobby, not already in their rooms: every guest
#     began every day in their room until about 7:30 to 8:10, so a look round the lobby first thing found nobody.
#   - Each refresh says what it did in the Output panel, on a line starting [hotel]: how many guests, how many
#     were put out walking and where they are, and why any were left out. The hotel test kit (F2) shows the same
#     line as a toast each morning.

const ResidentScript = preload("res://scripts/resident.gd")
const MapData = preload("res://scripts/map_data.gd")
const ItemData = preload("res://scripts/item_data.gd")

const SHOWN := 15                   # walking: the first 10 stay round the hotel, the next 5 spend afternoons out
const IN_HOTEL := 10
# The looks, in art/guests/ order, and their races.
const LOOK_RACES := ["Human", "Ervani", "Moogli", "Zaa'sh", "Human", "Scyldar", "Vuultam", "Arachnay", "Ervani", "Human"]
# Claude's names, a few for each race.
const NAMES := {
	"Human": ["Mira Holt", "Dev Okafor", "Lena Park", "Tomas Reyes", "Ada Quinn", "Sol Brandt", "Rhea Castell", "Joss Ward"],
	"Ervani": ["Fenn Ashtail", "Brisa Copperbrush", "Tamsin Redleaf", "Orrin Briarfoot"],
	"Moogli": ["Pib Marshwell", "Gloop Ondry", "Tibby Reed", "Wobb Lilyhop"],
	"Zaa'sh": ["Vash'ri", "Kesh'tal", "Ul'Moren", "Sa'Teth"],
	"Scyldar": ["Quorra", "Ilun", "Thessa", "Oru"],
	"Vuultam": ["Ysolde", "Caelin", "Orlaith", "Vanyel"],
	"Arachnay": ["Ixxa", "Trellis", "Zhiv", "Nessith"],
}
const HOTEL_ZONES := {"lobby": "Hotel lobby", "dining": "Dining room", "lounge": "Lounge", "corridor": "Guest corridor"}
const OUT_AREAS := ["main", "bar", "mess", "library", "museum"]
const OUT_ACTS := ["idle", "eat", "read", "observe", "browse", "chess", "hologame"]

var world                           # main.gd
var hotel                           # scripts/hotel.gd
var walkers: Array = []             # [{"r": resident node, "thing": its talk entry, "i": index in hotel.guests}]
var last_report := ""               # what the last refresh did (the Output panel, and the F2 test kit's toast)
var _taken := {}
var _connected := {}
var _out_spots: Array = []          # [area, tile] beside the residents' own public stops, worked out once


func setup(main_world, the_hotel) -> void:
	world = main_world
	hotel = the_hotel


# ---------------------------------------------------------------- who they are

# A look, race and name for each guest who hasn't one (check-in, and guests from older saves).
func dress(list: Array) -> void:
	var used_looks := {}
	var used_names := {}
	for g in list:
		if g.has("look"):
			used_looks[int(g["look"])] = true
			used_names[str(g.get("name", ""))] = true
	var deck: Array = []
	for i in range(1, LOOK_RACES.size() + 1):
		if not used_looks.has(i):
			deck.append(i)
	deck.shuffle()
	for g in list:
		if g.has("look") and g.has("name"):
			continue
		if deck.is_empty():
			for i in range(1, LOOK_RACES.size() + 1):
				deck.append(i)
			deck.shuffle()
		var look: int = int(deck.pop_back())
		var race: String = LOOK_RACES[look - 1]
		var names: Array = (NAMES[race] as Array).duplicate()
		names.shuffle()
		var pick: String = str(names[0])
		for n in names:
			if not used_names.has(str(n)):
				pick = str(n)
				break
		used_names[pick] = true
		g["look"] = look
		g["race"] = race
		g["name"] = pick


# ---------------------------------------------------------------- walking about

func clear() -> void:
	for w in walkers:
		var r = w["r"]
		if is_instance_valid(r):
			r._unsettle()
			r.queue_free()
		world.things.erase(w["thing"])
	walkers.clear()


# Each morning and after loading: today's guests out walking, at their stops for this time of day.
func refresh() -> void:
	clear()
	var weekday: int = (int(world.day) - 1) % 7
	if hotel.guests.is_empty() or weekday < 4:
		_report("day %d: nobody walking (%s)" % [int(world.day),
			"no guests are staying" if hotel.guests.is_empty() else "guests only stay Friday to Sunday"])
		return
	dress(hotel.guests)
	_taken.clear()
	_connected = hotel.guest_floor.connected(world, {})
	var no_art := 0
	var no_spot := 0
	var rooms := {}
	for room in hotel.rooms():
		rooms[str(room["id"])] = room
	for i in mini(hotel.guests.size(), SHOWN):
		var g: Dictionary = hotel.guests[i]
		var path := "res://art/guests/guest_%02d.png" % int(g["look"])
		if not ResourceLoader.exists(path):
			no_art += 1
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%d:%s" % [int(world.day), i, str(g["name"])])
		var entries := _day(i, g, rooms.get(str(g["room"]), {}), rng)
		if entries.is_empty():
			no_spot += 1
			continue
		var t := {"kind": "guest", "name": str(g["name"]), "hint": "Talk to %s" % str(g["name"]), "area": "",
			"pos": Vector2.ZERO, "radius": 26.0, "who": "", "guest": i}
		world.things.append(t)
		var r = ResidentScript.new()
		r.setup(world, "guest " + str(g["name"]), load(path), entries, t)
		r.enable_station_motion()
		r.visible = false
		world.actors.add_child(r)
		r.snap(float(world.minutes))
		walkers.append({"r": r, "thing": t, "i": i})
	var text := "day %d: %d guest%s staying, %d walking" % [int(world.day), hotel.guests.size(),
		"" if hotel.guests.size() == 1 else "s", walkers.size()]
	if not walkers.is_empty():
		text += " (%s)" % where_now()
	if hotel.guests.size() > SHOWN:
		text += "; %d more are counted but not shown" % (hotel.guests.size() - SHOWN)
	if no_art > 0:
		text += "; %d left out: their picture in art/guests isn't there" % no_art
	if no_spot > 0:
		text += "; %d left out: no free floor in their room or the corridor" % no_spot
	_report(text)


# Say what the last refresh did, once each time it changes (refresh runs whenever the residents are put back).
func _report(text: String) -> void:
	if text == last_report:
		return
	last_report = text
	print("[hotel] " + text)


# Where the guests out walking are right now, counted: "3 in the lobby, 2 in their rooms".
func where_now() -> String:
	var count := {}
	var order: Array = []
	for w in walkers:
		var r = w["r"]
		if not is_instance_valid(r):
			continue
		var place := "out on the station"
		if str(r.area) == "hotel":
			place = "elsewhere in the hotel"
			for z in MapData.AREAS["hotel"]["zones"]:
				if r.tile.x >= int(z[1]) and r.tile.x <= int(z[3]) and r.tile.y >= int(z[2]) and r.tile.y <= int(z[4]):
					var zone := str(z[0])
					place = "in their rooms" if zone.ends_with("guest wing") else "in the " + zone.to_lower().trim_prefix("hotel ")
					break
		if not count.has(place):
			count[place] = 0
			order.append(place)
		count[place] = int(count[place]) + 1
	var parts: Array = []
	for place in order:
		parts.append("%d %s" % [int(count[place]), place])
	return ", ".join(PackedStringArray(parts))


func tick(delta: float) -> void:
	for w in walkers:
		var r = w["r"]
		if is_instance_valid(r):
			r.tick(delta, float(world.minutes))


# A guest's stops for the day: [minute, area, x, y, talk radius, facing, what they do].
func _day(i: int, g: Dictionary, room: Dictionary, rng: RandomNumberGenerator) -> Array:
	var bed: Vector2i = _room_spot(room, rng)
	if bed == Vector2i(-1, -1):
		bed = _zone_spot("corridor", rng)
	if bed == Vector2i(-1, -1):
		return []
	var out: bool = i >= IN_HOTEL or (i + int(world.day)) % 3 == 0
	var j: int = rng.randi_range(0, 40)
	# The Friday they arrive they start the day in the lobby, just off the transport (2 Dec); on Saturday and
	# Sunday, in their room.
	var first: Vector2i = bed
	if (int(world.day) - 1) % 7 == 4:
		var lobby: Vector2i = _zone_spot("lobby", rng)
		if lobby != Vector2i(-1, -1):
			first = lobby
	var stops: Array = [
		[0, "hotel", first],
		[7 * 60 + 30 + j, "hotel", _zone_spot(["lobby", "corridor"][rng.randi() % 2], rng)],
		[9 * 60 + j, "hotel", _zone_spot(["lounge", "lobby"][rng.randi() % 2], rng)],
		[12 * 60 + j, "hotel", _zone_spot("dining", rng)],
	]
	if out:
		stops.append([13 * 60 + 30 + j] + _out_spot(rng))
		stops.append([16 * 60 + j] + _out_spot(rng))
	else:
		stops.append([13 * 60 + 30 + j, "hotel", _zone_spot(["lounge", "lobby", "corridor"][rng.randi() % 3], rng)])
		stops.append([16 * 60 + j, "hotel", _zone_spot(["lounge", "dining"][rng.randi() % 2], rng)])
	stops.append([18 * 60 + 30 + j, "hotel", _zone_spot(["lounge", "dining", "lobby"][rng.randi() % 3], rng)])
	stops.append([21 * 60 + 30 + j, "hotel", bed])
	var entries: Array = []
	for s in stops:
		var at: Vector2i = s[2]
		if at == Vector2i(-1, -1):
			continue
		# Keep the same seeded stops and directions. The location supplies a
		# daily activity, including a little recreation after breakfast.
		var activity := "idle"
		if s[0] == 12 * 60 + j:
			activity = "eat"
		elif s[0] == 9 * 60 + j:
			activity = "work" # each guest look has its own pastime
		elif s[0] == 16 * 60 + j and s[1] == "hotel":
			activity = "drink"
		elif s[1] != "hotel":
			activity = {"mess": "eat", "bar": "drink", "library": "read", "museum": "observe"}.get(s[1], "idle")
		entries.append([float(s[0]), str(s[1]), at.x, at.y, 26.0, ["d", "l", "r", "u"][rng.randi() % 4] if s[0] != 0 else "d", activity])
	return entries


func _reserve(area: String, t: Vector2i) -> bool:
	if (area == "hotel" and not _connected.has(t)) or _taken.get(area, {}).has(t):
		return false
	if not world._npc_walkable(area, t, {}) or world.blocked.get(area, {}).has(t):
		return false
	if not _taken.has(area):
		_taken[area] = {}
	_taken[area][t] = true
	return true


# The room finder has already followed the lobby-to-bed route. Check
# every possible spot from a seeded offset, even in a very full room.
func _room_spot(room: Dictionary, rng: RandomNumberGenerator) -> Vector2i:
	var spots: Array = room.get("places", [])
	if not spots.is_empty():
		var start := rng.randi_range(0,spots.size()-1)
		for i in spots.size():
			var t: Vector2i = spots[(start+i) % spots.size()]
			if _reserve("hotel", t):
				return t
	return Vector2i(-1, -1)


func _zone_spot(key: String, rng: RandomNumberGenerator) -> Vector2i:
	var zone_name: String = HOTEL_ZONES[key]
	for z in MapData.AREAS["hotel"]["zones"]:
		if str(z[0]) != zone_name:
			continue
		for _try in 40:
			var t := Vector2i(rng.randi_range(int(z[1]) + 1, int(z[3]) - 1), rng.randi_range(int(z[2]) + 1, int(z[4]) - 1))
			if _reserve("hotel", t):
				return t
	return Vector2i(-1, -1)


# Somewhere public out on the station: next to one of the residents' own stops (a bench, a table, the bar), so it's
# a place people stand, without standing on them.
func _out_spot(rng: RandomNumberGenerator) -> Array:
	if _out_spots.is_empty():
		var theirs := {}
		for who in MapData.SCHEDULES:
			for e in MapData.SCHEDULES[who]:
				if OUT_AREAS.has(str(e[1])) and e.size() > 6 and OUT_ACTS.has(str(e[6])):
					theirs[[str(e[1]), Vector2i(int(e[2]), int(e[3]))]] = true
		for k in theirs:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var t: Vector2i = k[1] + d
				if not theirs.has([k[0], t]) and world._npc_walkable(str(k[0]), t, {}):
					_out_spots.append([str(k[0]), t])
					break
	if _out_spots.is_empty():
		return ["hotel", _zone_spot("lounge", rng)]
	var start := rng.randi_range(0,_out_spots.size()-1)
	for j in _out_spots.size():
		var pick: Array = _out_spots[(start+j) % _out_spots.size()]
		if _reserve(pick[0], pick[1]):
			return [pick[0], pick[1]]
	return ["hotel", _zone_spot("lounge", rng)]


# The booking index tells apart two guests with the same display name.
func on_map(area: String) -> Array:
	var out: Array = []
	for w in walkers:
		var r = w["r"]
		if is_instance_valid(r) and str(r.area) == area:
			out.append([Vector2(r.tile.x * 16 + 8, r.tile.y * 16 + 8), str(w["thing"]["name"]) + " (guest)", w["i"]])
	return out


# ---------------------------------------------------------------- talking

# What a guest says (main.gd _interact, kind "guest"): a text box with their name, from their mood and the best
# and worst parts of today (room out of 2.5, lunch out of 1.5, things to do out of 1).
func talk(i: int) -> void:
	if i < 0 or i >= hotel.guests.size():
		return
	var g: Dictionary = hotel.guests[i]
	var parts := {
		"room": float(g.get("room_stars", 0.0)) / 2.5,
		"lunch": float(g.get("lunch", 0.0)) / 1.5,
		"fun": float(g.get("fun", 0.0)) / 1.0,
	}
	var worst := "room"
	var best := "room"
	for k in parts:
		if float(parts[k]) < float(parts[worst]):
			worst = k
		if float(parts[k]) > float(parts[best]):
			best = k
	var mood: String = str(g.get("mood", "Neutral"))
	var lines: Array = []
	match mood:
		"Ecstatic":
			lines = ["Best stay I've had anywhere. I'm telling everyone on the transport.", _praise(best, g)]
		"Happy":
			lines = [_praise(best, g), "If I'm picky: " + _gripe(worst, g, false).to_lower()]
		"Neutral":
			lines = ["It's fine. It's a moon.", _gripe(worst, g, false)]
		_:
			lines = [_gripe(worst, g, true), "I'll be writing to the transport company about this."]
	world._say("%s, %s guest" % [str(g["name"]), str(g.get("race", ""))], lines)


func _praise(part: String, _g: Dictionary) -> String:
	match part:
		"lunch":
			var dish: String = str(ItemData.ITEMS.get(hotel.lunch_today.get("dish", hotel.lunch_dish), {}).get("name", "lunch")).to_lower()
			return "That %s at lunch! Whoever your cook is, keep them." % dish
		"fun":
			if world.station_fixed.has("ponds"):
				return "The hot springs! I'm going back tomorrow, and the day after."
			if hotel.lounge_stars() >= hotel.LOUNGE_MAX * 0.75:
				return "I could sit in that lounge all day. I nearly did."
			return "There's always something going on. I haven't been bored once."
	return "My room's lovely. I could live in it."


func _gripe(part: String, g: Dictionary, cross: bool) -> String:
	match part:
		"lunch":
			if float(g.get("lunch", 0.0)) <= 0.0:
				return "Lunch was a ration pack. A RATION PACK." if cross else "Lunch was a ration pack, which was... a choice."
			return "Lunch was filling, I'll give it that." if not cross else "Lunch was grim. Does anyone here cook?"
		"fun":
			if hotel.lounge_stars() < 0.1:
				return "The lounge is empty. There's nowhere to sit but the floor." if cross else "The lounge could do with some chairs."
			return "There's nothing to do once lunch is over." if cross else "I wish there were more to do in the afternoons."
	var room: Dictionary = {}
	for r in hotel.rooms():
		if str(r["id"]) == str(g["room"]):
			room = r
	if room.is_empty():
		return "I haven't even got a room any more!"
	var gr: Dictionary = hotel.grade(room)
	if not gr.rentable:
		return "There's no way to get to my bed. Could you check the door?"
	var size: float = float(gr["size"]) / hotel.SIZE_MAX
	var comfort: float = float(gr["comfort"]) / hotel.COMFORT_MAX
	var decor: float = float(gr["decor"]) / hotel.DECOR_MAX
	if size <= comfort and size <= decor:
		return "My room's a cupboard. I keep hitting my elbows." if cross else "My room's a bit snug."
	if comfort <= decor:
		return "The bed's like sleeping on a hull plate." if cross else "The bed could be comfier."
	return "My room's so bare it echoes." if cross else "My room could use something to look at."

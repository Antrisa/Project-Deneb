extends RefCounted
const MapData = preload("res://scripts/map_data.gd")
## Surprise overnight events (25 Dec; Zachary: "overnight events yes"). Now and then something happens while everyone
## sleeps: a short night scene plays over the day summary (scripts/night_scene.gd) and the morning is different.
## The host's game decides, in main.gd _next_day before the save, so a co-op guest wakes to the same thing.
##
## For anything that wants to react (residents' lines, mail, quests):
##   night_events.last_night()       the event's id, "" after an ordinary night
##   night_events.nights_since(id)   0 on the morning after it, 1 the next day...; -1 if it has never happened
##   night_events.where()            the area it touched ("" after an ordinary night)

const FIRST_DAY := 6                 # nothing happens before this morning
const QUIET_NIGHTS := 3              # at least this many days from one event to the next
const CHANCE := 0.12                 # on the first night after that...
const CHANCE_STEP := 0.06            # ...and this much more each night nothing happens: about one event a week
const SAME_AGAIN := 14               # days before the same kind can come round again
const METEOR_SLOTS := 5
const METEOR_HITS := 3
const METEOR_DAYS := 10              # an uncut meteorite crumbles after this

# weight: how often, against the others that could happen tonight. sky: scripts/lounge_sky.gd's names, for the night
# scene and (lingers) the lounge's window the day after. land and show: the skyline, and what passes over it.
# "night" is the night scene's caption; "news" is S.A.R.A.'s in the morning ({place} is filled in).
const EVENTS := {
	"meteors": {"weight": 3, "sky": "meteors", "lingers": true, "show": "meteors", "land": "station", "sound": "crash_impact", "name": "Meteor shower",
		"night": "The sky comes down in streaks of light. Something strikes the ground, and then something else.",
		"news": "S.A.R.A.: meteorites came down {place} last night. A mining laser will cut them."},
	"night_bloom": {"weight": 2, "sky": "aurora", "land": "farm", "sound": "constellation_done", "name": "The green light",
		"night": "A green light moves slowly along the rows. Nobody is carrying it.",
		"news": "S.A.R.A.: some of your crops {place} ripened overnight. I have no explanation."},
	"lost_cargo": {"weight": 3, "sky": "clear", "show": "crates", "land": "station", "sound": "crash_impact", "name": "Lost cargo",
		"night": "A hauler passes too close and too fast. A few of its crates do not go with it.",
		"news": "S.A.R.A.: a hauler dropped cargo in the Spaceport terminal. It's yours if you get there today."},
	"power_surge": {"weight": 2, "sky": "storm", "land": "station", "sound": "custodian_call", "name": "The hum",
		"night": "Deep under the station, something old wakes for a moment. Every machine runs hot.",
		"news": "S.A.R.A.: a power surge ran through the station overnight. Your machines have finished early."},
	"tremor": {"weight": 3, "sky": "clear", "land": "station", "shake": true, "sound": "rock_break", "name": "Tremor",
		"night": "The floor shivers. Far below, rock splits along seams nobody has ever cut.",
		"news": "S.A.R.A.: a tremor opened the mine's ore veins. They'll give twice as much today."},
	"night_visitor": {"weight": 1, "sky": "clear", "land": "station", "show": "ship", "sound": "shuttle_land", "name": "A visitor in the night",
		"night": "A ship with no lights and no name sets down, waits a little while, and leaves.",
		"news": "S.A.R.A.: a ship docked at three this morning. It isn't in my log. Something was left {place}."},
	"field_pests": {"weight": 2, "sky": "clear", "land": "farm", "sound": "crawler_skitter", "name": "Something in the field",
		"night": "Small feet, a great many of them, in among the crops.",
		"news": "S.A.R.A.: something chewed a few of your crops {place} down to sprouts. It left its shells behind."},
	"wild_aurora": {"weight": 2, "sky": "aurora", "lingers": true, "show": "curtains", "land": "forest", "sound": "constellation_done", "name": "Aurora over Everlight",
		"night": "Curtains of green light hang over Everlight until dawn, and the forest leans toward them.",
		"news": "S.A.R.A.: an aurora stood over Everlight all night. Wild forage will give double today."},
	"windfall": {"weight": 2, "sky": "storm", "lingers": true, "land": "forest", "shake": true, "sound": "tree_fall", "name": "Storm over Everlight",
		"night": "A storm comes in off the dark side of Everlight. In Timber Reach, branches come down.",
		"news": "S.A.R.A.: last night's storm brought timber down in Timber Reach. It's there for the taking today."},
}
const PLACES := {"agri": "in the Agri dome", "springfarm": "at Wellspring Farm"}

var world                    # main.gd
var record := {}            # saved: {"id", "day", "area", "log": {id: the last day it happened}, "meteors": [...]}
var force := ""             # the next night's event, whatever the odds (debug and tests)
var enabled := true         # false: no event happens by chance (tests that run many days)
var slots: Array = []       # the meteorites' ore nodes: indices in main.gd ore_nodes, always there, mostly unused


func last_night() -> String:
	return str(record.get("id", "")) if world != null and int(record.get("day", -1)) == int(world.day) else ""


func nights_since(id: String) -> int:
	var history: Dictionary = record.get("log", {})
	return int(world.day) - int(history[id]) if history.has(id) else -1


func where() -> String:
	return str(record.get("area", "")) if last_night() != "" else ""


# The lounge's window today, when last night's sky hasn't cleared yet ("" otherwise).
func sky_today() -> String:
	var info: Dictionary = EVENTS.get(last_night(), {})
	return str(info["sky"]) if bool(info.get("lingers", false)) else ""


func news() -> String:
	var id := last_night()
	if id == "":
		return ""
	var place: String = "at your door" if id == "night_visitor" else str(PLACES.get(where(), ""))
	return str(EVENTS[id]["news"]).replace("{place}", place)


# ---------------------------------------------------------------- the night

# From _next_day, once the new day is set up and before it is saved. The host's game only.
func overnight() -> void:
	_age_meteors()
	var id := force
	force = ""
	if id == "" or not _possible(id):
		id = _roll()
	if id == "":
		return
	var history: Dictionary = record.get("log", {})
	history[id] = int(world.day)
	record["log"] = history
	record["id"] = id
	record["day"] = int(world.day)
	record["area"] = ""
	match id:
		"meteors": _meteors()
		"night_bloom": _night_bloom()
		"lost_cargo": _lost_cargo()
		"power_surge": _power_surge()
		"tremor": _tremor()
		"night_visitor": _night_visitor()
		"field_pests": _field_pests()
		"wild_aurora": record["area"] = "tidelight"
		"windfall": _windfall()


func _roll() -> String:
	var day := int(world.day)
	# holidays, and the morning of your wedding, are surprise enough
	if not enabled or day < FIRST_DAY or world.festival_today() != "" or int(world.wedding_day) == day:
		return ""
	if world.season_news != "":       # one piece of news a morning: the turn of the season comes first
		return ""
	var gap: int = day - int(record.get("day", FIRST_DAY - QUIET_NIGHTS))
	if gap < QUIET_NIGHTS or randf() >= CHANCE + CHANCE_STEP * (gap - QUIET_NIGHTS):
		return ""
	var pool: Array = []
	for id in EVENTS:
		var since := nights_since(id)
		if (since < 0 or since >= SAME_AGAIN) and _possible(id):
			for i in int(EVENTS[id]["weight"]):
				pool.append(id)
	return str(pool.pick_random()) if not pool.is_empty() else ""


# Whether it would mean anything to this station yet.
func _possible(id: String) -> bool:
	match id:
		"meteors": return int(world.job_quest) >= 1 and _live_meteors() == 0 and _meteor_area() != ""
		"night_bloom": return not _bloom_patch().is_empty()
		"power_surge": return not _busy_machines().is_empty()
		"tremor": return int(world.job_quest) >= 1
		"field_pests": return _pest_area() != ""
		"wild_aurora", "windfall": return world.events_seen.has("tidelight_arrival")
	return EVENTS.has(id)


# ---------------------------------------------------------------- what each one does

# Plots of this field with a living crop in it that isn't a tree: tile -> plot.
func _crops(area: String) -> Dictionary:
	var out := {}
	var plots: Dictionary = world.plots_in(area)
	for tile in plots:
		var c: Dictionary = world.CROPS.get(str(plots[tile].get("crop", "")), {})
		if not c.is_empty() and not bool(c.get("tree", false)) and not bool(plots[tile].get("dead", false)):
			out[tile] = plots[tile]
	return out


func _growing(plot: Dictionary) -> bool:
	return int(plot["age"]) < int(world.CROPS[str(plot["crop"])]["days"])


# The 5 x 5 patch, over both fields, with the most unripe crops: {"area", "tiles"}, or {} with fewer than four.
func _bloom_patch() -> Dictionary:
	var best := {}
	var most := 3
	for area in world.FARM_AREAS:
		var crops := _crops(area)
		for middle in crops:
			var tiles: Array = []
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var t: Vector2i = middle + Vector2i(dx, dy)
					if crops.has(t) and _growing(crops[t]):
						tiles.append(t)
			if tiles.size() > most:
				most = tiles.size()
				best = {"area": area, "tiles": tiles}
	return best


func _night_bloom() -> void:
	var patch := _bloom_patch()
	var plots: Dictionary = world.plots_in(patch["area"])
	for t in patch["tiles"]:
		plots[t]["age"] = int(world.CROPS[str(plots[t]["crop"])]["days"])
	record["area"] = patch["area"]
	world.sync_fields(patch["area"])


# Growing crops in open soil (nothing climbs into a hydroponic bed): two or three go back to sprouts.
func _pest_food(area: String) -> Array:
	var crops := _crops(area)
	return crops.keys().filter(func(t): return int(crops[t]["age"]) > 0 and not bool(crops[t].get("bed", false)))


func _pest_area() -> String:
	var best := ""
	var most := 7                    # a small first field is left alone
	for area in world.FARM_AREAS:
		var n: int = _pest_food(area).size()
		if n > most:
			most = n
			best = area
	return best


func _field_pests() -> void:
	var area := _pest_area()
	var food := _pest_food(area)
	food.shuffle()
	var plots: Dictionary = world.plots_in(area)
	var chewed: Array = food.slice(0, randi_range(2, 3))
	for t in chewed:
		plots[t]["age"] = 0
	record["area"] = area
	world.sync_fields(area)
	world.spills.scatter(world, area, chewed[0], {"chitin": randi_range(2, 4)})


func _busy_machines() -> Array:
	var now: float = world.clock_now()
	return world.machines.keys().filter(func(k):
		return str(world.machines[k].get("kind", "")) != "rig" and float(world.machines[k].get("ready", 0.0)) > now)


func _power_surge() -> void:
	for k in _busy_machines():
		world.machines[k]["ready"] = world.clock_now()
	record["area"] = "eng"


# The veins hold twice the cuts today (main.gd _node_hits asks last_night).
func _tremor() -> void:
	record["area"] = "mine"
	fill_veins()


func fill_veins() -> void:
	if last_night() != "tremor":
		return
	for i in int(world.cav_static_nodes):
		if slots.has(i):
			continue
		var node: Dictionary = world.ore_nodes[i]
		node["hits"] = world._node_hits(str(node["item"]))
		node["sprite"].frame = 0


func _lost_cargo() -> void:
	record["area"] = "west"
	var goods := {"scrap": randi_range(4, 7), "circuit_board": randi_range(1, 3), "lithium_cell": randi_range(1, 2)}
	goods[["rare_earths", "helium_3", "aluminium_ore", "cavern_geode"].pick_random()] = 2
	world.spills.scatter(world, "west", world.SHUTTLE_GATE + Vector2i(3, 2), goods)


const GIFTS := ["void_sapphire", "helium_3", "cavern_geode"]

func _night_visitor() -> void:
	var farmhouse: bool = world._flag("slept_at_wellspring")
	var area := "springfarm" if farmhouse else "agri"
	var gift: Dictionary = {str(GIFTS.pick_random()): 1}
	if not world._flag("night_visitor_came"):
		gift = {"crystal_spire": 1}          # the first time: a piece nobody on the station could have made
		world.story_flags["night_visitor_came"] = true
	record["area"] = area
	world.spills.scatter(world, area, Vector2i(26, 23) if farmhouse else Vector2i(59, 59), gift)


func _windfall() -> void:
	record["area"] = "timber"
	var open: Array = []
	var rows: Array = MapData.AREAS["timber"]["floor"]
	# within an easy walk of the way in from the village
	for y in range(18, 38):
		for x in range(6, 48):
			if str(rows[y]).substr(x, 1) in ["u", "e"] and not world._solid_in("timber", Vector2i(x, y)) and not world.blocked["timber"].has(Vector2i(x, y)):
				open.append(Vector2i(x, y))
	open.shuffle()
	var drops := [{"hardwood": randi_range(3, 5)}, {"hardwood": randi_range(2, 4), "resin": 1}, {"hardwood": randi_range(2, 4), "duskwood_sapling": 1}]
	for i in mini(drops.size(), open.size()):
		world.spills.scatter(world, "timber", open[i], drops[i])


# ---------------------------------------------------------------- meteorites
# Each is an ore node like the mine's, so cutting one, and a co-op partner seeing it cut, is the same code. The nodes
# are made with the map (both games number them alike) and wait out of sight until a shower brings them down.
# record["meteors"][slot] = [area, x, y, ore, cuts left, the day it fell]

func add_slots() -> void:
	for i in METEOR_SLOTS:
		slots.append(world.ore_nodes.size())
		var s := Sprite2D.new()
		s.texture = load("res://art/meteorite.png")
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.hframes = 2
		s.centered = false
		world._fit_sprite(s, 2, 1, 16.0)
		s.visible = false
		world.actors.add_child(s)
		var entry := [s, ""]
		world.area_sprites.append(entry)
		var thing := {"kind": "ore", "name": "Meteorite", "hint": "Hold to cut the meteorite", "area": "", "pos": Vector2.ZERO,
			"radius": 26.0, "who": "", "node": world.ore_nodes.size(), "cav": false, "picture": s}
		world.things.append(thing)
		world.ore_nodes.append({"item": "meteorite", "give": "iron_ore", "yield": 2, "hits": 0, "sprite": s, "every": 1,
			"cav": false, "gone": true, "tile": Vector2i(-1, -1), "slot": i, "thing": thing, "entry": entry})


func _rows() -> Array:
	return record.get("meteors", [])


func _live_meteors() -> int:
	return _rows().filter(func(m): return int(m[4]) > 0).size()


# Bare soil in the field, clear of crops, beds and anything set down.
func _meteor_spots(area: String) -> Array:
	var out: Array = []
	var rows: Array = MapData.AREAS[area]["floor"]
	var plots: Dictionary = world.plots_in(area)
	var bounds := Rect2i(0, 0, str(rows[0]).length(), rows.size())
	if MapData.FARM_FIELDS.has(area):
		var f: Array = MapData.FARM_FIELDS[area]
		bounds = Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3]))
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var t := Vector2i(x, y)
			if str(rows[y]).substr(x, 1) == "a" and not plots.has(t) and not world.blocked[area].has(t) and not world._solid_in(area, t):
				out.append(t)
	return out


func _meteor_area() -> String:
	if world._flag("spring_farm_open") and _meteor_spots("springfarm").size() >= METEOR_SLOTS:
		return "springfarm"
	return "agri" if _meteor_spots("agri").size() >= METEOR_SLOTS else ""


func _meteors() -> void:
	var area := _meteor_area()
	record["area"] = area
	var spots := _meteor_spots(area)
	spots.shuffle()
	var ores := ["iron_ore", "iron_ore", "copper_ore"]
	if int(world.cav_deepest) > 15:
		ores = ["iron_ore", "gold_ore", "gold_ore"]
	if int(world.cav_deepest) > 30:
		ores = ["gold_ore", "titanium_ore", "titanium_ore"]
	var fell: Array = []
	for i in METEOR_SLOTS:
		if i < 3 or randf() < 0.5:
			var t: Vector2i = spots[i]
			fell.append([area, t.x, t.y, str(ores.pick_random()), METEOR_HITS, int(world.day)])
	record["meteors"] = fell
	place_meteors()


func _age_meteors() -> void:
	for m in _rows():
		if int(world.day) - int(m[5]) >= METEOR_DAYS:
			m[4] = 0
	place_meteors()


# Set every slot to what the record says: after loading, and each night.
func place_meteors() -> void:
	var rows := _rows()
	for i in slots.size():
		_lift(i)
		if i < rows.size() and int(rows[i][4]) > 0 and world.area_nodes.has(str(rows[i][0])):
			_set_down(i, rows[i])


func _set_down(i: int, m: Array) -> void:
	var node: Dictionary = world.ore_nodes[slots[i]]
	var area := str(m[0])
	var tile := Vector2i(int(m[1]), int(m[2]))
	var s: Sprite2D = node["sprite"]
	node["give"] = str(m[3])
	node["hits"] = int(m[4])
	node["tile"] = tile
	s.frame = 0
	s.position = Vector2(tile.x * 16 + 8, tile.y * 16 + 16)
	s.visible = area == world.current_area
	node["entry"][1] = area
	node["thing"]["area"] = area
	node["thing"]["pos"] = s.position - Vector2(0, 8)
	world.blocked[area][tile] = true
	world.fixed[area][tile] = true
	if not world.ore_spot.has(area):
		world.ore_spot[area] = {}
	world.ore_spot[area][tile] = world._ore_base(s)


func _lift(i: int) -> void:
	var node: Dictionary = world.ore_nodes[slots[i]]
	var area := str(node["thing"]["area"])
	if area != "":
		world._free_ore_tiles(area, node)
	node["hits"] = 0
	node["sprite"].visible = false
	node["entry"][1] = ""
	node["thing"]["area"] = ""


# A cut landed on this ore node, yours (main.gd _mine) or your partner's (apply_node_hits): remember it, and clear the
# ground once the meteorite is used up.
func node_cut(index: int) -> void:
	var i := slots.find(index)
	if i < 0 or i >= _rows().size():
		return
	var left := int(world.ore_nodes[index]["hits"])
	_rows()[i][4] = left
	if left <= 0:
		_lift(i)


# The heart of a meteorite, for whoever makes the last cut: a geode, and from the last one down a chunk to keep.
func cracked(at: Vector2) -> void:
	var finds: Array = ["cavern_geode"]
	if _live_meteors() == 0:
		finds.append("meteorite_chunk")
	for id in finds:
		world._give(id, 1)
		world._pop_item(id, at + Vector2(0, -16))
	world._toast("Inside: " + " and ".join(finds.map(func(id): return world._item_name(id).to_lower())))


# ---------------------------------------------------------------- saving

# Mid-day saves too: cuts left are kept, so a co-op guest who joins now sees the same rocks.
func restore(saved: Variant) -> void:
	record = saved if saved is Dictionary else {}
	if not record.get("log") is Dictionary:
		record["log"] = {}
	if not record.get("meteors") is Array:
		record["meteors"] = []
	if not EVENTS.has(str(record.get("id", ""))):
		record.erase("id")
		record.erase("day")
	place_meteors()
	fill_veins()

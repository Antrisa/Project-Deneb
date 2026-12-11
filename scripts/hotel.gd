extends Node
# The hotel (Zachary, 24 Nov 2026; design: claude/echo-landing-hotel-design.md in the Project).
#
# Stage 1 (this file so far): S.A.R.A.'s call, building guest rooms and grading them, and the management desk.
#   - The first Monday after Ivan falls, S.A.R.A. gets a call: a civilian transport is coming, due on Friday.
#     Running a hotel is her dream, and she asks you to help.
#   - Guest rooms are built RimWorld-style in the hotel's two guest wings: walls on every side and a door make a
#     room. Hotel walls, doors and furniture are crafted (scripts/item_data.gd RECIPES) and set down from the
#     hotbar like the furnace (main.gd _build; FURNITURE below joins main.gd PLACEABLE).
#   - Each room is graded out of 2.5 stars on size, comfort and decoration (grade()). A guest's whole day is out
#     of 5: room 2.5, lunch 1.5, activities 1 (lunch and activities come in later stages).
#   - The management desk (the desk in your office) lists the rooms with their grades, what's holding each back,
#     and an open/closed switch: on Thursday you choose how many rooms to rent out.
# Stage 2: the weekly transport, guests, nightly pay and the end-of-night star screen.
#   - Every Friday from first_guests_day, the transport brings guests_for(rating) guests, one to each open room that
#     can be rented (the best rooms first). They stay Friday, Saturday and Sunday and leave on Sunday night.
#   - Each guest day is scored at 06:00 (everything has to be done in advance): room grade + lunch + activities,
#     out of 5. The score sets the guest's mood, the mood sets their pay for the night (MOOD_PAY), and the night's
#     moods move the hotel's star rating (MOOD_RATING). The pay goes in the day's account as "Hotel guests", and the
#     day summary shows the moods and the rating (datapad recap).
#   - Things to do (stage 4, 30 Nov) is activity_stars(): the lounge's furniture (up to 0.4) and the station's places a
#     guest can enjoy (up to 0.65: Rusk's bar, the hot springs, the museum, the garden dome, the Spaceport kiosks,
#     Everlight Falls; the whole is capped at 1).
# Stage 3 (29 Nov): lunch. Zachary: "you select a recipe in the kitchen and it will tell you how many guests are
# coming and how many ingredients you need."
#   - The stoves in the hotel kitchen open the Kitchen page (kitchen_tabs): every dish you know how to cook
#     (scripts/shops.gd known_recipes), its lunch stars, how many guests are coming and how many lunches that is,
#     and what those take against what's in the pantry. Pick one; it's served every guest day until you change it.
#   - The pantry is the kitchen's shelves and its cold store: one store you fill by hand (main.gd chests[PANTRY],
#     the datapad's Storage page). Ready-made dishes count too.
#   - First thing each guest day (_score_day, 06:00, like the rooms) the kitchen bot cooks lunch for as many guests
#     as the pantry allows, the guests in the best rooms first (_cook_lunch). A served guest's lunch scores
#     lunch_score(dish), up to 1.5 stars; anyone it can't feed eats a ration pack (0). So the pantry has to be
#     stocked by Thursday night for Friday. The day summary says how lunch went.
# Build mode (30 Nov): "Build" on the desk's Rooms tab pulls the camera back over the whole hotel to build and
#   furnish from there (scripts/hotel_builder.gd), with pieces from your pack and the desk's own storage (DESK_STORE),
#   or made on the spot from materials. Every closed room shows its grade in a box over it.
# F2 (debug builds): the hotel test kit (see debug_kit), then F2 again ends the day, to step through a weekend.
#
# Not run in Godot yet; written to be checked by Zachary.

const ItemData = preload("res://scripts/item_data.gd")
const MapData = preload("res://scripts/map_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")

# Furniture for guest rooms, set down like the furnace. art: art/lunar/<art>.png; w, h in tiles.
# comfort and beauty feed grade(); "bed" makes a room rentable; "walk" means you can walk over it.
const FURNITURE := {
	"hotel_wall": {"art": "hotel_wall_piece", "w": 1, "h": 1, "name": "Hotel wall", "station": "", "decor": true, "wall": true},
	"hotel_door": {"art": "inner_door_s_frame", "w": 1, "h": 1, "name": "Hotel door", "station": "", "decor": true, "door": true, "walk": true},
	"guest_bed": {"art": "bed", "w": 2, "h": 3, "name": "Guest bed", "station": "", "decor": true, "bed": true, "comfort": 0.5},
	"fine_guest_bed": {"art": "bed_double_steel", "w": 3, "h": 3, "name": "Fine guest bed", "station": "", "decor": true, "bed": true, "comfort": 0.8},
	"guest_armchair": {"art": "armchair", "w": 2, "h": 2, "name": "Armchair", "station": "", "decor": true, "comfort": 0.2},
	"guest_dresser": {"art": "dresser_steel", "w": 2, "h": 2, "name": "Dresser", "station": "", "decor": true, "comfort": 0.15},
	"guest_wardrobe": {"art": "wardrobe", "w": 2, "h": 3, "name": "Wardrobe", "station": "", "decor": true, "comfort": 0.15},
	"guest_desk": {"art": "desk_steel", "w": 3, "h": 2, "name": "Writing desk", "station": "", "decor": true, "comfort": 0.1, "beauty": 0.05},
	"bedside_lamp": {"art": "bedside_lamp", "w": 1, "h": 2, "name": "Bedside lamp", "station": "", "decor": true, "comfort": 0.1, "beauty": 0.15},
	"guest_bookshelf": {"art": "bookshelf_steel", "w": 2, "h": 3, "name": "Bookshelf", "station": "", "decor": true, "beauty": 0.2},
	"potted_plant": {"art": "potted_plant", "w": 1, "h": 2, "name": "Potted plant", "station": "", "decor": true, "beauty": 0.2},
	"small_fern": {"art": "fern", "w": 1, "h": 1, "name": "Small fern", "station": "", "decor": true, "beauty": 0.1},
	"berry_rug": {"art": "rug_berry", "w": 3, "h": 2, "name": "Berry rug", "station": "", "decor": true, "beauty": 0.3, "walk": true},
	# Tobbin's 8 (24 Nov): his first real-wood chair, and the ones you make once he's taught you
	"heirloom_chair": {"art": "heirloom_chair", "w": 1, "h": 2, "name": "Heirloom chair", "station": "", "decor": true, "comfort": 0.3, "beauty": 0.3},
	# Corvin's goods from Everlight (30 Nov; art from tools/dev/everlight/corvin_goods.py)
	"dusk_table": {"art": "dusk_table", "w": 2, "h": 2, "name": "Duskwood table", "station": "", "decor": true, "beauty": 0.2},
	"dusk_chair": {"art": "dusk_chair", "w": 1, "h": 2, "name": "Duskwood chair", "station": "", "decor": true, "comfort": 0.2},
	"dusk_bed": {"art": "dusk_bed", "w": 2, "h": 3, "name": "Cabin bed", "station": "", "decor": true, "bed": true, "comfort": 0.7},
	"dusk_wardrobe": {"art": "dusk_wardrobe", "w": 2, "h": 3, "name": "Duskwood wardrobe", "station": "", "decor": true, "comfort": 0.15, "beauty": 0.15},
	"dusk_bench": {"art": "dusk_bench", "w": 2, "h": 1, "name": "Duskwood bench", "station": "", "decor": true, "comfort": 0.15},
	# the gloak set (4 Dec; art from tools/dev/everlight/gloak.py)
	"gloak_table": {"art": "gloak_table", "w": 2, "h": 2, "name": "Gloak table", "station": "", "decor": true, "beauty": 0.3},
	"gloak_chair": {"art": "gloak_chair", "w": 1, "h": 2, "name": "Gloak chair", "station": "", "decor": true, "comfort": 0.25},
	"gloak_bed": {"art": "gloak_bed", "w": 2, "h": 3, "name": "Gloak bed", "station": "", "decor": true, "bed": true, "comfort": 0.8},
	"gloak_bookcase": {"art": "gloak_bookcase", "w": 2, "h": 3, "name": "Gloak bookcase", "station": "", "decor": true, "comfort": 0.1, "beauty": 0.3},
	"gloak_nightstand": {"art": "gloak_nightstand", "w": 1, "h": 2, "name": "Gloak nightstand", "station": "", "decor": true, "comfort": 0.15, "beauty": 0.1},
	"gloak_lamp": {"art": "gloak_lamp", "w": 1, "h": 2, "name": "Gloak floor lamp", "station": "", "decor": true, "beauty": 0.25},
	"gloak_planter": {"art": "gloak_planter", "w": 1, "h": 2, "name": "Gloak planter", "station": "", "decor": true, "beauty": 0.3},
	"lantern_post": {"art": "lantern_post", "w": 1, "h": 2, "name": "Lantern post", "station": "", "decor": true, "beauty": 0.2},
	"moss_lamp": {"art": "moss_lamp", "w": 1, "h": 2, "name": "Glow-moss lamp", "station": "", "decor": true, "comfort": 0.1, "beauty": 0.2},
	"crystal_lamp": {"art": "crystal_lamp", "w": 1, "h": 2, "name": "Crystal lamp", "station": "", "decor": true, "beauty": 0.35},
	"ward_lamp": {"art": "ward_lamp", "w": 1, "h": 2, "name": "Ward-lamp replica", "station": "", "decor": true, "beauty": 0.3},
	"flower_frame": {"art": "flower_frame", "w": 1, "h": 1, "name": "Pressed-flower frame", "station": "", "decor": true, "beauty": 0.2},
	"silk_curtains": {"art": "silk_curtains", "w": 2, "h": 2, "name": "Shade-silk curtains", "station": "", "decor": true, "comfort": 0.2, "beauty": 0.2},
	"everlight_painting": {"art": "everlight_painting", "w": 2, "h": 2, "name": "Everlight landscape", "station": "", "decor": true, "beauty": 0.4},
	"firefly_jar": {"art": "firefly_jar", "w": 1, "h": 1, "name": "Firefly jar", "station": "", "decor": true, "beauty": 0.15},
	"derby_trophy": {"art": "derby_trophy", "w": 1, "h": 1, "name": "Derby trophy", "station": "", "decor": true, "beauty": 0.4},  # the Fishing Derby (30 Nov)
	"fish_tank": {"art": "fish_tank", "w": 2, "h": 2, "name": "Fish tank", "station": "", "decor": true, "beauty": 0.5},  # Moro sells it (30 Nov)
	"wind_chime": {"art": "wind_chime", "w": 1, "h": 2, "name": "Crystal wind chime", "station": "", "decor": true, "beauty": 0.25},
	"nightwood_carving": {"art": "nightwood_carving", "w": 1, "h": 2, "name": "Nightwood carving", "station": "", "decor": true, "beauty": 0.5},
	"glowmoth_case": {"art": "glowmoth_case", "w": 2, "h": 2, "name": "Glowmoth case", "station": "", "decor": true, "beauty": 0.5},
	"singing_crystal": {"art": "singing_crystal", "w": 1, "h": 2, "name": "Singing crystal", "station": "", "decor": true, "beauty": 0.6},
	"kindler_spark": {"art": "kindler_spark", "w": 1, "h": 1, "name": "Kindler's spark", "station": "", "decor": true, "beauty": 0.5},  # the Glare (9 Dec)
	"sun_lamp": {"art": "sun_lamp", "w": 1, "h": 2, "name": "Sun-crystal lamp", "station": "", "decor": true, "beauty": 0.4},
}

const ROOM_MAX := 2.5
const SIZE_MAX := 0.5
const COMFORT_MAX := 1.0
const DECOR_MAX := 1.0
const MIN_TILES := 6                # smaller than this is a cupboard, not a room
const FULL_SIZE_TILES := 30         # this many floor tiles earns the whole size half-star
const FLOOD_LIMIT := 160            # a space bigger than this isn't closed in (it leaks into the corridor)
const GUEST_WINGS := ["West guest wing", "East guest wing"]
const TIERS := [[2.0, "Luxurious"], [1.4, "Comfortable"], [0.8, "Decent"], [0.0, "Shabby"]]

const MOODS := ["Angry", "Neutral", "Happy", "Ecstatic"]
const MOOD_FROM := [0.0, 2.0, 3.0, 4.25]                  # a day's score (out of 5) for each mood, low to high
const MOOD_PAY := {"Angry": 0.25, "Neutral": 0.75, "Happy": 1.0, "Ecstatic": 1.5}
const MOOD_RATING := {"Angry": -0.3, "Neutral": 0.0, "Happy": 0.1, "Ecstatic": 0.4}   # stars per guest-night, averaged
const RATING_START := 2.5
const BASE_PAY_AT_3 := 200.0        # a guest's pay for a night at a 3-star hotel; it scales with the rating
const GUESTS_BY_STARS := [0, 2, 4, 8, 14, 20]              # how many come each week at 0..5 stars
const FIVE_STAR_PERK := 1.2         # Stu's 8, Five-Star Partner: base pay x1.2 (your share of the tips)
const LINENS_COMFORT := 0.2         # Sesska's 8, Void-Silk Linens: every guest bed's room is this much comfier
const PANTRY := "hotel:pantry"      # the kitchen's store, in main.gd chests (saved and shared like the chests)
const DESK_STORE := "hotel:desk"    # the desk's own storage: materials and pieces for build mode (scripts/hotel_builder.gd)
const LUNCH_MAX := 1.5
# The Grand Hotel Inspection (10 Dec, Zachary: "like Grandpa coming back to inspect the farm in stardew ... after one
# year of doing the hotel an inspector comes to officially rate it. based on how many guests you have served and the
# average star rating"). A year (121 days) after the first guests, the Merrow Line's Grand Inspector stays a weekend.
# S.A.R.A. hears on the Monday before. Each of his three days he takes the guests' average score; the Starlight
# Soufflé at lunch earns him SOUFFLE_INSPECTION more that day. On the Monday after, his mark is his stay (60%) and the
# hotel's rating (40%), out of 5. A mark of INSPECTION_PASS, with INSPECTION_GUESTS guests served, is Accredited:
# ACCREDITED_PAY on every night's base pay and ACCREDITED_PURSE in his letter of credit. Short of it, he comes back a
# year on.
const INSPECTION_AFTER := 121
const INSPECTION_PASS := 3.75
const INSPECTION_GUESTS := 60
const SOUFFLE_INSPECTION := 0.75
const ACCREDITED_PAY := 1.15
const ACCREDITED_PURSE := 3000
# Jasper & Evarra's 10 (10 Dec): the Starlight Soufflé is "a big boost" past even the bourguignon
const SOUFFLE := "starlight_souffle"
const SOUFFLE_BONUS := 0.5
const TOP_DISH := "space_bourguignon"   # the whole 1.5 stars (Zachary: "beuf borgingion best dish in the game")
# Stage 4 (30 Nov): things to do, up to 1 star. The lounge up to LOUNGE_MAX for the furniture in it, the rest from
# places on the station a guest can enjoy (station_fun).
const LOUNGE := "Lounge"            # the hotel zone (map_data.gd) whose furniture counts
const LOUNGE_MAX := 0.4
const LOUNGE_FULL := 3.0            # comfort + beauty points of lounge furniture that earn all of LOUNGE_MAX
const GuestsScript = preload("res://scripts/hotel_guests.gd")   # the guests you see walking about (30 Nov)

var world                           # main.gd
var rating := RATING_START          # the hotel's stars, 1 to 5
var guests_served := 0              # every guest who has checked in, all told (the Neutral Zone Summit, scripts/summit.gd)
var guests: Array = []              # this weekend's: [{"room", "look", "race", "name", "score", "mood", "room_stars", "lunch", "fun"}]
var people                          # scripts/hotel_guests.gd: the guests out walking
var last_night: Dictionary = {}     # the night just paid, for the day summary: {"moods", "pay", "from", "to", "left"}
var _news := ""
var stage := 0                      # 0 before S.A.R.A.'s call, 1 after it (guests from first_guests_day)
var first_guests_day := -1          # the Friday the first transport arrives
var room_open: Dictionary = {}      # room id -> false when closed (rooms are open by default)
var plan: Dictionary = {}           # the blueprint (30 Nov): tile -> "hotel_wall" or "hotel_door", planned but not built
var lunch_dish := ""                # what the kitchen bot cooks for the guests; "" for nothing (rations)
var lunch_today: Dictionary = {}    # how today's lunch went: {"dish", "served", "short"}
var _call_due := false
var inspection_day := -1            # the Friday the Grand Inspector arrives (-1 before the hotel has had guests)
var inspector_days: Array = []      # his three days' scores, this inspection weekend
var accredited := false
var inspections := 0                # how many times he has come
var _inspect_say: Array = []        # what S.A.R.A. has to tell you (his coming, his verdict), said at the next tick


func setup(main_world) -> void:
	world = main_world
	people = GuestsScript.new()
	people.setup(world, self)
	add_child(people)


func tick(_delta: float) -> void:
	if world.dialogue.active:
		return
	if _call_due:
		_call_due = false
		_sara_call()
	elif not _inspect_say.is_empty():
		world._say("Sara", _inspect_say)
		world.sfx("quest")
		_inspect_say = []
	elif _news != "":
		world._toast(_news)
		_news = ""


# ---------------------------------------------------------------- the call

# main.gd _next_day: the first Monday after Ivan falls, S.A.R.A. gets the call.
func new_day() -> void:
	var weekday: int = (int(world.day) - 1) % 7
	if stage == 0 and int(world.artie_found_day) >= 0 and int(world.day) > int(world.artie_found_day) and weekday == 0:
		stage = 1
		first_guests_day = int(world.day) + 4
		_call_due = true
		world.send_mail("jasper_french", 1)       # his French recipes go on sale with the kitchen (shops.gd unlocked)
	if stage < 1 or int(world.day) < first_guests_day:
		return
	_inspection_new_day(weekday)
	if weekday == 4:
		_check_in()
	if weekday >= 4 and not guests.is_empty():
		_score_day()
		if inspecting():
			_inspector_day()


# ---------------------------------------------------------------- guests

static func guests_for(stars: float) -> int:
	var i: int = clampi(int(floor(stars)), 0, 5)
	if i >= 5:
		return GUESTS_BY_STARS[5]
	return int(round(lerpf(GUESTS_BY_STARS[i], GUESTS_BY_STARS[i + 1], stars - i)))


func base_pay() -> int:
	var pay: float = BASE_PAY_AT_3 * rating / 3.0
	if world._flag("perk_five_star_partner"):
		pay *= FIVE_STAR_PERK
	if accredited:
		pay *= ACCREDITED_PAY
	return int(round(pay))


# Friday 06:00: the transport docks. One guest to each open room that can be rented, best rooms first.
func _check_in() -> void:
	guests.clear()
	var ready: Array = []
	for room in rooms():
		var g: Dictionary = grade(room)
		if bool(g["rentable"]) and is_open(str(room["id"])):
			ready.append([float(g["total"]), str(room["id"])])
	ready.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	var n: int = mini(ready.size(), guests_for(rating))
	for i in n:
		guests.append({"room": str(ready[i][1]), "score": 0.0, "mood": "Neutral"})
	people.dress(guests)                    # a look, a race and a name each (scripts/hotel_guests.gd)
	guests_served += n
	if n == 0:
		_news = "The transport docked, but the hotel had no rooms open. Its passengers stayed aboard."
	else:
		_news = "The transport docked: %d guest%s checked in at the hotel, until Sunday." % [n, "" if n == 1 else "s"]


# Each guest day at 06:00: score every guest on the hotel as it is now, and cook their lunch from the pantry.
# The guests are in check-in order, best rooms first, so those are the ones fed if the pantry runs short.
func _score_day() -> void:
	var by_id := {}
	for room in rooms():
		by_id[str(room["id"])] = room
	lunch_today = _cook_lunch(guests.size())
	var lunch: float = lunch_score(lunch_dish)
	for i in guests.size():
		var g: Dictionary = guests[i]
		var room_stars := 0.0
		if by_id.has(str(g["room"])):
			var gr: Dictionary = grade(by_id[str(g["room"])])
			room_stars = float(gr["total"]) if bool(gr["rentable"]) else 0.0
		g["lunch"] = lunch if i < int(lunch_today["served"]) else 0.0
		g["room_stars"] = room_stars             # the parts, for what they say when you talk to them
		g["fun"] = activity_stars()
		var score: float = room_stars + float(g["lunch"]) + activity_stars()
		g["score"] = score
		g["mood"] = mood_for(score)


static func mood_for(score: float) -> String:
	var mood: String = MOODS[0]
	for i in MOODS.size():
		if score >= float(MOOD_FROM[i]):
			mood = MOODS[i]
	return mood


# ---------------------------------------------------------------- lunch

# How filling and healing a dish is: its energy and the health it mends (scripts/item_data.gd; health was hearts until
# 11 Dec, worth 10 each here, and is 100 points now).
static func dish_points(dish: String) -> float:
	var info: Dictionary = ItemData.ITEMS.get(dish, {})
	return float(info.get("energy", 0)) + float(info.get("heal", 0))


# A dish's lunch stars, up to 1.5: on a curve, so any proper lunch is a long way up from a ration pack and the last
# stretch takes the best French cooking. Bread 0.6, the mess hall's stew 0.9, cassoulet 1.15, bourguignon 1.5.
static func lunch_score(dish: String) -> float:
	if dish == "" or dish == "ration" or not ItemData.ITEMS.has(dish):
		return 0.0
	if dish == SOUFFLE:
		return LUNCH_MAX + SOUFFLE_BONUS
	var share: float = clampf(dish_points(dish) / dish_points(TOP_DISH), 0.0, 1.0)
	return snappedf(LUNCH_MAX * sqrt(share), 0.05)


# What one lunch of the dish takes (scripts/shop_data.gd COOKING), or {} if it isn't a recipe.
static func recipe_needs(dish: String) -> Dictionary:
	for r in ShopData.COOKING:
		if str(r["makes"]) == dish:
			return r["needs"]
	return {}


# The dishes you could serve: the recipes you know, in the cookbook's order.
func known_dishes() -> Array:
	var out: Array = []
	for r in ShopData.COOKING:
		if world.shops.known_recipes.has(str(r["makes"])):
			out.append(str(r["makes"]))
	return out


# How many lunches the pantry can give of the dish: ready-made ones first, then cooked from the ingredients.
static func lunches_in(pantry: Dictionary, dish: String) -> int:
	var needs: Dictionary = recipe_needs(dish)
	var can: int = 1 << 30
	for item in needs:
		can = mini(can, ShopData.pool_count(pantry, str(item)) / maxi(1, int(needs[item])))
	if needs.is_empty():
		can = 0
	return ShopData.pool_count(pantry, dish) + can      # ready-made ones of any quality (10 Dec)


# The kitchen bot cooks lunch for n guests from the pantry: {"dish", "served", "short"}.
func _cook_lunch(n: int) -> Dictionary:
	var out := {"dish": lunch_dish, "served": 0, "short": n}
	if lunch_dish == "" or n <= 0:
		return out
	var pantry: Dictionary = world.chest_items(PANTRY).duplicate()
	var ready: int = ShopData.pool_take(pantry, lunch_dish, n)
	var cook: int = mini(n - ready, lunches_in(pantry, lunch_dish) - ShopData.pool_count(pantry, lunch_dish))
	var needs: Dictionary = recipe_needs(lunch_dish)
	for item in needs:
		ShopData.pool_take(pantry, str(item), int(needs[item]) * cook)
	for item in pantry.keys():
		if int(pantry[item]) <= 0:
			pantry.erase(item)
	world.chests[PANTRY] = pantry
	out["served"] = ready + cook
	out["short"] = n - ready - cook
	return out


# Today's lunch, for the day summary: "Lunch: mess hall stew for all 4", "... for 2, rations for 2", "Lunch: ration
# packs, the pantry ran out".
func lunch_text() -> String:
	if lunch_today.is_empty():
		return ""
	var fed: int = int(lunch_today.get("served", 0))
	var short: int = int(lunch_today.get("short", 0))
	var dish: String = str(lunch_today.get("dish", ""))
	if dish == "":
		return "Lunch: ration packs (no dish chosen)"
	if fed == 0:
		return "Lunch: ration packs, the pantry ran out"
	if short == 0:
		return "Lunch: %s for all %d" % [_item_name(dish).to_lower(), fed]
	return "Lunch: %s for %d, rations for %d" % [_item_name(dish).to_lower(), fed, short]


# The lunches to plan for: [guests, guest days, what that's for]. While guests are staying, the days still to come
# this weekend; otherwise the next weekend, with as many guests as are likely to come (the rating, the open rooms).
func lunch_plan() -> Array:
	var weekday: int = (int(world.day) - 1) % 7
	if not guests.is_empty() and weekday >= 4 and weekday < 6:
		var days: int = 6 - weekday
		return [guests.size(), days, "This weekend: %d guest%s, lunch on %s" % [guests.size(), "" if guests.size() == 1 else "s",
			"Saturday and Sunday" if days == 2 else "Sunday"]]
	var ready := 0
	for room in rooms():
		if bool(grade(room)["rentable"]) and is_open(str(room["id"])):
			ready += 1
	var n: int = mini(ready, guests_for(rating))
	return [n, 3, "Next weekend: about %d guest%s (%d room%s ready), Friday to Sunday" % [n, "" if n == 1 else "s",
		ready, "" if ready == 1 else "s"]]


# The Kitchen page (scripts/shops.gd shop "Kitchen", from the stoves): the dishes and the pantry.
func kitchen_tabs() -> Array:
	var plan: Array = lunch_plan()
	var lunches: int = int(plan[0]) * int(plan[1])
	var pantry: Dictionary = world.chest_items(PANTRY)
	var stocked: Dictionary = pantry.duplicate()       # what the ticks count from: "any fish" is every fish (10 Dec)
	stocked[ShopData.ANY_FISH] = ShopData.pool_count(pantry, ShopData.ANY_FISH)
	var rows: Array = [["guest_bed", "%d lunch%s to cook" % [lunches, "" if lunches == 1 else "es"], str(plan[2]), "", []]]
	for dish in known_dishes():
		# what that many lunches take; the pantry's count is on the Pantry tab
		var parts: Array = []
		for item in recipe_needs(dish):
			parts.append("%d %s" % [int(recipe_needs(dish)[item]) * lunches, _item_name(str(item)).to_lower()])
		var have: int = lunches_in(pantry, dish)
		var serving: bool = dish == lunch_dish
		var right: String = "Pantry: enough" if have >= lunches else "Pantry: %d of %d" % [have, lunches]
		# (30 Nov) the row shows each ingredient for that many lunches against the pantry, with ticks and crosses
		# (ready-made ones in the pantry count first, so only the rest need cooking)
		var to_cook: int = maxi(0, maxi(1, lunches) - int(pantry.get(dish, 0)))
		var need_all: Dictionary = {}
		if to_cook > 0:
			for item in recipe_needs(dish):
				need_all[str(item)] = int(recipe_needs(dish)[item]) * to_cook
		var line: String = "Needs " + ", ".join(parts) if to_cook > 0 else "%d ready-made in the pantry" % int(pantry.get(dish, 0))
		rows.append([dish, _item_name(dish), line, right,
			[["lunch/" + dish, "Serving" if serving else "Serve", not serving]], [lunch_score(dish), 2],
			{"needs": need_all, "have": stocked, "have_label": "In the pantry / to cook %d" % to_cook}])
	if known_dishes().is_empty():
		rows.append(["ration", "No recipes yet", "Jasper sells recipes at the mess hall. Until then, guests eat ration packs", "", []])
	rows.append(["ration", "No lunch", "Ration packs: no lunch stars, and the guests notice", "Serving" if lunch_dish == "" else "",
		[["lunch/none", "Choose", lunch_dish != ""]]])
	var stock: Array = []
	var ids: Array = pantry.keys()
	ids.sort()
	var needs: Dictionary = recipe_needs(lunch_dish)
	for id in ids:
		if int(pantry[id]) <= 0:
			continue
		var note: String = "Lunch needs %d" % (int(needs[id]) * lunches) if needs.has(id) else ""
		if note == "" and needs.has(ShopData.ANY_FISH) and ItemData.ITEMS.get(id, {}).has("fish"):
			note = "Counts as any fish"
		if str(id) == lunch_dish:
			note = "Ready to serve"
		stock.append([str(id), _item_name(str(id)), note, "x%d" % int(pantry[id]), []])
	for id in needs:                     # what the chosen dish needs that the pantry has none of
		if int(stocked.get(id, 0)) <= 0:
			stock.append([str(id), _item_name(str(id)), "Lunch needs %d" % (int(needs[id]) * lunches), "x0", []])
	if stock.is_empty():
		stock.append(["ration", "The pantry is empty", "Fill it at the pantry shelves or the cold store, by the stoves", "", []])
	return [["Lunch", rows], ["Pantry", stock]]


static func _item_name(id: String) -> String:
	return str(ItemData.ITEMS.get(id, {}).get("name", id))


# Things to do (stage 4, 30 Nov; it was a stand-in 0.5): the lounge's furniture, then the station's places.
func activity_stars() -> float:
	var total: float = lounge_stars()
	for p in station_fun():
		if bool(p[2]):
			total += float(p[1])
	return snappedf(minf(total, 1.0), 0.01)


# Every piece of hotel furniture set down in the lounge, but walls, doors and beds: its comfort and beauty.
func lounge_points() -> float:
	var r := Rect2i()
	for z in MapData.AREAS["hotel"]["zones"]:
		if str(z[0]) == LOUNGE:
			r = Rect2i(int(z[1]), int(z[2]), int(z[3]) - int(z[1]) + 1, int(z[4]) - int(z[2]) + 1)
	var points := 0.0
	for e in world.placed:
		var spec: Dictionary = FURNITURE.get(str(e["item"]), {})
		if str(e["area"]) != "hotel" or spec.is_empty() or spec.get("wall", false) or spec.get("door", false) \
				or spec.get("bed", false):
			continue
		if r.has_point(Vector2i(int(e["x"]), int(e["y"]))):
			points += float(spec.get("comfort", 0.0)) + float(spec.get("beauty", 0.0))
	return points


func lounge_stars() -> float:
	return minf(LOUNGE_MAX, lounge_points() / LOUNGE_FULL * LOUNGE_MAX)


# The places on the station a guest can enjoy: [name, stars, open, how it opens or what's there]. Up to 0.65 in all.
# Rusk's bar is there from the start; the rest open as the story and the station's repairs go on.
func station_fun() -> Array:
	var relics: int = world.museum_gifts.size() + world.aquarium_fish.size()     # the aquarium wall's fish count too (10 Dec)
	return [
		["Rusk's bar", 0.1, true, "Open from the start"],
		["The hot springs", 0.15, world.station_fixed.has("ponds"),
			"Repaired" if world.station_fixed.has("ponds") else "S.A.R.A. can repair them once the Leviathan is gone"],
		["The museum", snappedf(minf(0.15, 0.01 * relics), 0.01), relics > 0,
			"%d piece%s and fish on show (0.01 each, up to 15)" % [relics, "" if relics == 1 else "s"]],
		["The garden dome", 0.1, world._flag("east_dome"),
			"Open" if world._flag("east_dome") else "The Harbinger's blast brings the sea to it"],
		["The Spaceport kiosks", 0.05, world._flag("kiosks"),         # (11 Dec) lit by the Chancellor's Hearth bundle
			"Open" if world._flag("kiosks") else "The Chancellor of Hearths can light them"],
		["Everlight Falls", 0.1, world._flag("gates") and world._flag("storm_ends"),
			"By shuttle from Gate 2" if world._flag("gates") and world._flag("storm_ends") else "The shuttle at Gate 2 opens later in the story"],
	]


# main.gd _end_day, before the day's account is added up: pay for tonight if guests are staying, move the rating,
# and on Sunday night see them off.
func night_pay() -> void:
	last_night = {}
	var weekday: int = (int(world.day) - 1) % 7
	if guests.is_empty() or weekday < 4:
		return
	var moods := {"Angry": 0, "Neutral": 0, "Happy": 0, "Ecstatic": 0}
	var pay := 0
	var change := 0.0
	var base := base_pay()
	for g in guests:
		var mood: String = str(g["mood"])
		moods[mood] = int(moods[mood]) + 1
		pay += int(round(base * float(MOOD_PAY[mood])))
		change += float(MOOD_RATING[mood])
	var before := rating
	rating = clampf(rating + change / guests.size(), 1.0, 5.0)
	if pay > 0:
		world._money(pay, "Hotel guests")
	last_night = {"moods": moods, "pay": pay, "from": before, "to": rating, "left": weekday == 6,
		"lunch_text": lunch_text(), "lunch_short": int(lunch_today.get("short", 0)) > 0}
	if weekday == 6:
		guests.clear()


func _sara_call() -> void:
	world._say("Sara", [
		"[happy] Pilot! Pilot, are you awake? I just took a call. A civilian transport, the Merrow Line. It's coming here.",
		"Passengers! Real travellers, who want to stop at the Landing for the weekend. They asked if we have rooms.",
		"We have a hotel. We have always had a hotel. It has just been... empty. For a very long time.",
		"[bashful] I have wanted to run it since before anyone lived here. Would you help me? I can't carry a bed. I don't have hands.",
		"The guest wings are bare. Build rooms there: four walls and a door make a room, and every guest needs a bed.",
		"Craft walls, doors and furniture, set them down, then check your desk in the hotel office. It will tell you what the guests will think.",
		"And lunch! Pick a dish at a stove in the hotel kitchen and fill the pantry. My kitchen bot will cook it for every guest.",
		"The ship arrives on Friday. That gives us a week. [happy] Oh, this is going to be wonderful.",
	])
	world.sfx("quest")


# ---------------------------------------------------------------- the Grand Hotel Inspection (10 Dec)

# Is the inspector staying this weekend (Friday to Sunday of the inspection)?
func inspecting() -> bool:
	return inspection_day >= 0 and int(world.day) >= inspection_day and int(world.day) <= inspection_day + 2


func _inspection_new_day(weekday: int) -> void:
	if accredited:
		return
	if inspection_day < 0:                       # first set a year on from the first guests, on a Friday
		inspection_day = _friday_on_or_after(maxi(first_guests_day + INSPECTION_AFTER, int(world.day) + 5))
	if int(world.day) == inspection_day - 4:      # the Monday before: S.A.R.A. hears he's coming
		inspector_days = []
		_inspect_say = [
			"[surprised] Pilot! A message from the Merrow Line. Their Grand Inspector is coming. This Friday!",
			"He stays the whole weekend and rates the hotel for their guide. If he accredits us, every traveller on the lanes will know our name.",
			"He'll look at everything: the rooms, lunch, things to do. And how many guests we've looked after, and how they've rated us.",
			"[happy] Make the rooms lovely. And lunch... if Jasper and Evarra ever taught you anything special, this is the weekend for it.",
		]
	if int(world.day) == inspection_day + 3 and weekday == 0:      # the Monday after: his verdict
		_inspection_verdict()


static func _friday_on_or_after(d: int) -> int:
	while (d - 1) % 7 != 4:
		d += 1
	return d


# His day: the guests' average score, and the soufflé's extra if it was lunch and there was enough for him.
func _inspector_day() -> void:
	var total := 0.0
	for g in guests:
		total += float(g.get("score", 0.0))
	var day_score: float = total / maxf(1.0, float(guests.size()))
	if lunch_dish == SOUFFLE and int(lunch_today.get("served", 0)) > 0:
		day_score += SOUFFLE_INSPECTION
	inspector_days.append(minf(5.0, day_score))


# His mark out of 5: his stay (60%) and the rating (40%). A weekend with no guests counts as nothing.
func inspection_mark() -> float:
	var stay := 0.0
	for d in inspector_days:
		stay += float(d)
	stay /= 3.0
	return snappedf(0.6 * stay + 0.4 * rating, 0.01)


func _inspection_verdict() -> void:
	inspections += 1
	var mark: float = inspection_mark()
	var served_ok: bool = guests_served >= INSPECTION_GUESTS
	if mark >= INSPECTION_PASS and served_ok:
		accredited = true
		world._money(ACCREDITED_PURSE, "The Grand Inspection")
		world.story_flags["hotel_accredited"] = true
		_inspect_say = [
			"[happy] Pilot! His report came in. %.2f out of five!" % mark,
			"We're Accredited! The Echo Landing Hotel, in the Merrow Line's guide, with a star by our name.",
			"There was a letter of credit with it: %d scrip. And the guide says Accredited houses may charge more. So we shall." % ACCREDITED_PURSE,
			"[bashful] I've wanted this since before anyone lived here. Thank you.",
		]
	else:
		var why: String = "We hadn't looked after enough guests yet: %d of the %d he wants to see." % [guests_served, INSPECTION_GUESTS] \
				if not served_ok else "He gave us %.2f out of five. He needed %.2f." % [mark, INSPECTION_PASS]
		inspection_day = _friday_on_or_after(inspection_day + INSPECTION_AFTER)
		_inspect_say = [
			"[sad] Pilot... the Grand Inspector's report came in. Not accredited. Not yet.",
			why,
			"He was kind about it. He says he'll be back in a year. [happy] Then we'll be ready.",
		]
	inspector_days = []


func inspection_text() -> String:
	if accredited:
		return "Accredited by the Merrow Line. Base pay +%d%%" % int(round((ACCREDITED_PAY - 1.0) * 100.0))
	if inspection_day < 0 or stage < 1:
		return "A year after the first guests, the Merrow Line's Grand Inspector comes"
	if inspecting():
		return "The Grand Inspector is staying this weekend"
	return "The Grand Inspector comes on day %d. Guests so far: %d of %d" % [inspection_day, guests_served, INSPECTION_GUESTS]


# ---------------------------------------------------------------- rooms

# Every closed room in the guest wings: [{"id", "tiles": {Vector2i: true}, "doors": [Vector2i], "things": [item]}].
# with_plan: count the blueprint's walls and doors too, to see the rooms a plan would make (build mode)
func rooms(with_plan := false) -> Array:
	var walls := {}
	var doors := {}
	if with_plan:
		for t in plan:
			if str(plan[t]) == "hotel_door":
				doors[t] = true
			else:
				walls[t] = true
	for e in world.placed:
		if str(e["area"]) != "hotel":
			continue
		var spec: Dictionary = FURNITURE.get(str(e["item"]), {})
		var at := Vector2i(int(e["x"]), int(e["y"]))
		if spec.get("wall", false):
			walls[at] = true
		elif spec.get("door", false):
			doors[at] = true
	var found: Array = []
	var seen := {}
	for d in doors:
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var start: Vector2i = d + step
			if seen.has(start) or _barrier(start, walls, doors):
				continue
			var tiles: Dictionary = _flood(start, walls, doors)
			for t in tiles:
				seen[t] = true
			if tiles.is_empty() or tiles.size() > FLOOD_LIMIT or not _in_wings(tiles):
				continue
			found.append(_room_from(tiles, doors))
	found.sort_custom(func(a, b): return str(a["id"]) < str(b["id"]))
	return found


func _flood(start: Vector2i, walls: Dictionary, doors: Dictionary) -> Dictionary:
	var tiles := {start: true}
	var todo: Array = [start]
	while not todo.is_empty() and tiles.size() <= FLOOD_LIMIT:
		var t: Vector2i = todo.pop_back()
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = t + step
			if not tiles.has(n) and not _barrier(n, walls, doors):
				tiles[n] = true
				todo.append(n)
	return tiles


# Map walls, hotel walls and doors close a room in; furniture doesn't.
func _barrier(t: Vector2i, walls: Dictionary, doors: Dictionary) -> bool:
	if walls.has(t) or doors.has(t):
		return true
	var rows: Array = MapData.AREAS["hotel"]["floor"]
	if t.y < 0 or t.y >= rows.size() or t.x < 0 or t.x >= str(rows[t.y]).length():
		return true
	return MapData.SOLID_FLOOR.contains(str(rows[t.y])[t.x])


func _in_wings(tiles: Dictionary) -> bool:
	for z in MapData.AREAS["hotel"]["zones"]:
		if not GUEST_WINGS.has(str(z[0])):
			continue
		if str(z[0]) == "East guest wing" and world.wing_sealed:
			continue                         # sealed until the Chancellor's framing bundle (main.gd _sync_hotel_wing)
		var inside := true
		for t in tiles:
			if t.x < int(z[1]) or t.x > int(z[3]) or t.y < int(z[2]) or t.y > int(z[4]):
				inside = false
				break
		if inside:
			return true
	return false


func _room_from(tiles: Dictionary, doors: Dictionary) -> Dictionary:
	var first := Vector2i(9999, 9999)
	for t in tiles:
		if t.y < first.y or (t.y == first.y and t.x < first.x):
			first = t
	var room_doors: Array = []
	for d in doors:
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if tiles.has(d + step):
				room_doors.append(d)
				break
	var inside: Array = []
	for e in world.placed:
		if str(e["area"]) != "hotel" or not FURNITURE.has(str(e["item"])):
			continue
		var spec: Dictionary = FURNITURE[str(e["item"])]
		if spec.get("wall", false) or spec.get("door", false):
			continue
		if tiles.has(Vector2i(int(e["x"]), int(e["y"]))):
			inside.append(str(e["item"]))
	return {"id": "%d_%d" % [first.x, first.y], "tiles": tiles, "doors": room_doors, "things": inside}


# A room's stars: {"size", "comfort", "decor", "total", "tier", "rentable", "note"}.
func grade(room: Dictionary) -> Dictionary:
	var n: int = room["tiles"].size()
	var size: float = SIZE_MAX * clampf(float(n - MIN_TILES) / float(FULL_SIZE_TILES - MIN_TILES), 0.0, 1.0)
	var comfort := 0.0
	var beauty := 0.0
	var bed := 0.0
	for item in room["things"]:
		var spec: Dictionary = FURNITURE[item]
		if spec.get("bed", false):
			bed = maxf(bed, float(spec.get("comfort", 0.0)))      # one guest, one bed: the best one counts
		else:
			comfort += float(spec.get("comfort", 0.0))
		beauty += float(spec.get("beauty", 0.0))
	comfort = minf(COMFORT_MAX, bed + comfort)
	if bed > 0.0 and world._flag("perk_void_silk_linens"):
		comfort = minf(COMFORT_MAX, comfort + LINENS_COMFORT)
	# bigger rooms need more decoration to look finished
	var decor: float = minf(DECOR_MAX, beauty / (0.5 + n / 40.0))
	var total: float = size + comfort + decor
	var rentable: bool = n >= MIN_TILES and bed > 0.0
	var note := ""
	if n < MIN_TILES:
		note = "Too small: needs %d floor tiles" % MIN_TILES
	elif bed <= 0.0:
		note = "No bed: every guest needs one"
	else:
		var gaps := {"size": SIZE_MAX - size, "comfort": COMFORT_MAX - comfort, "decoration": DECOR_MAX - decor}
		var worst := ""
		for k in gaps:
			if worst == "" or float(gaps[k]) > float(gaps[worst]):
				worst = k
		if float(gaps[worst]) < 0.05:
			note = "Guests will love it"
		else:
			note = {"size": "Cramped: build it bigger",
				"comfort": "Needs comfort: chair, dresser, better bed",
				"decoration": "Bare: add plants, a rug, a lamp"}[worst]
	return {"size": size, "comfort": comfort, "decor": decor, "total": total, "tier": tier_name(total),
		"rentable": rentable, "note": note}


static func tier_name(stars: float) -> String:
	for t in TIERS:
		if stars >= float(t[0]):
			return str(t[1])
	return "Shabby"


func is_open(id: String) -> bool:
	return bool(room_open.get(id, true))


func toggle(id: String) -> void:
	room_open[id] = not is_open(id)
	world.sfx("click")


# ---------------------------------------------------------------- the desk

# The datapad page for the management desk (opened through scripts/shops.gd as shop "Hotel").
func desk_tabs() -> Array:
	var rows: Array = []
	var list: Array = rooms()
	var ready := 0
	for i in list.size():
		var room: Dictionary = list[i]
		var g: Dictionary = grade(room)
		var id: String = str(room["id"])
		if bool(g["rentable"]) and is_open(id):
			ready += 1
		var label := "Open" if is_open(id) else "Closed"
		rows.append(["guest_bed" if bool(g["rentable"]) else "hotel_wall", "Room %d" % (i + 1),   # the tier shows as a badge beside the stars (30 Nov)
			"%d tiles. Size %.1f, comfort %.1f, decor %.1f. %s" % [room["tiles"].size(), float(g["size"]), float(g["comfort"]), float(g["decor"]), str(g["note"])],
			label if bool(g["rentable"]) else "Not rentable",
			[["room/" + id, "Close" if is_open(id) else "Open", bool(g["rentable"])]], [float(g["total"]), 3],
			{"badge": str(g["tier"])} if bool(g["rentable"]) else {}])     # the tier as a badge (datapad, 30 Nov)
	if rows.is_empty():
		rows.append(["hotel_wall", "No guest rooms yet", "Build in the guest wings: walls on every side, a door, and a bed inside", "", []])
	# build mode (30 Nov): the whole hotel from here, with what's in your pack and the desk's storage
	var stored := 0
	var desk: Dictionary = world.chest_items(DESK_STORE)
	for id in desk:
		stored += int(desk[id])
	rows.insert(0, ["hotel_door", "Build and furnish", "Build from here, with your pack and the desk",
		"Desk: %d thing%s" % [stored, "" if stored == 1 else "s"], [["build/open", "Build", true], ["build/plan", "Plan", true],
		["deskstore/open", "Storage", true]]])
	var about: Array = [
		["guest_bed", "%d room%s ready for guests" % [ready, "" if ready == 1 else "s"],
			_arrival_text(), "", []],
		["hotel_wall", "How rooms are graded (2.5 stars)", "Size up to 0.5, comfort up to 1, decoration up to 1", "", []],
		["potted_plant", "A guest's day (5 stars)", "Room 2.5, lunch 1.5, things to do 1", "", []],
		["guest_armchair", "Things to do", "Lounge %.2f of %.1f, the station %.2f of 0.65" % [lounge_stars(), LOUNGE_MAX,
			activity_stars() - lounge_stars()], "", [], [activity_stars(), 1]],
		["ration" if lunch_dish == "" else lunch_dish, "Lunch: " + ("ration packs" if lunch_dish == "" else _item_name(lunch_dish).to_lower()),
			"Pick it at a stove in the hotel kitchen, and stock the pantry", "", [], [lunch_score(lunch_dish), 2]],
	]
	about.append(["guest_bed", "The Grand Inspection", inspection_text(), "Accredited" if accredited else "",
		[], [inspection_mark() if not inspector_days.is_empty() else 0.0, 5]])
	about.insert(0, ["potted_plant", "Hotel rating",
		"%.1f stars. Base pay %d a guest a night; about %d guests a week" % [rating, base_pay(), guests_for(rating)], "", [], [rating, 5]])
	if not guests.is_empty():
		var counts := {}
		for g in guests:
			counts[g["mood"]] = int(counts.get(g["mood"], 0)) + 1
		var parts: Array = []
		for m in MOODS:
			if counts.has(m):
				parts.append("%d %s" % [int(counts[m]), str(m).to_lower()])
		about.insert(1, ["guest_bed", "%d guest%s staying" % [guests.size(), "" if guests.size() == 1 else "s"],
			"Today: " + ", ".join(parts), "", []])
	var fun: Array = [["guest_armchair", "The lounge: %.2f of %.1f" % [lounge_stars(), LOUNGE_MAX],
		"Furniture: %.1f of %.1f points. Armchairs, shelves, plants, rugs" % [lounge_points(), LOUNGE_FULL],
		"", [], [lounge_stars(), LOUNGE_MAX]]]
	for p in station_fun():
		fun.append(["potted_plant" if bool(p[2]) else "hotel_wall", "%s: %s" % [str(p[0]), ("%.2f" % float(p[1])) if bool(p[2]) else "not yet"],
			str(p[3]), "Open" if bool(p[2]) else "", []])
	var lunch: Array = kitchen_tabs()[0][1]      # the lunch, as at the kitchen's stoves (30 Nov: the desk's Lunch tab)
	if guests.is_empty():
		return [["Rooms", rows], ["Hotel", about], ["Lunch", lunch], ["Things to do", fun]]
	# who's staying (30 Nov): each guest's name, race, room and mood
	var number := {}
	for i in list.size():
		number[str(list[i]["id"])] = i + 1
	var who: Array = []
	people.dress(guests)
	for g in guests:
		var room_n: int = int(number.get(str(g["room"]), 0))
		who.append(["guest_bed", str(g["name"]), "%s, room %s. %s today" % [str(g["race"]),
			str(room_n) if room_n > 0 else "gone", str(g["mood"])], "", [], [float(g.get("score", 0.0)), 5],
			{"mood": str(g["mood"])}])     # a mood face on the row (datapad, 30 Nov)
	return [["Rooms", rows], ["Hotel", about], ["Lunch", lunch], ["Things to do", fun], ["Guests", who]]


func _arrival_text() -> String:
	if stage == 0:
		return "The hotel is closed. Nobody is coming yet"
	var weekday: int = (int(world.day) - 1) % 7
	if int(world.day) < first_guests_day:
		return "The first transport arrives on Friday (day %d)" % first_guests_day
	if weekday <= 3:
		return "Guests arrive on Friday. Thursday is the day to open or close rooms"
	return "Guests stay Friday to Sunday"


func on_action(verb: String, id: String) -> void:
	if verb == "build":
		world.hotel_builder.start(id == "plan")      # "plan": straight into the blueprint
	elif verb == "deskstore":
		world._open_chest(DESK_STORE, "Desk storage")
	elif verb == "room":
		toggle(id)
	elif verb == "lunch":
		lunch_dish = "" if id == "none" else id
		world.sfx("click")
		world._toast("The guests' lunch: %s." % ("ration packs" if lunch_dish == "" else _item_name(lunch_dish).to_lower()))


# ---------------------------------------------------------------- journal and saving

func journal() -> Array:
	if stage == 0:
		return []
	var ready := 0
	for room in rooms():
		if bool(grade(room)["rentable"]) and is_open(str(room["id"])):
			ready += 1
	return [["S.A.R.A.'s hotel", [
		"Build guest rooms in the hotel's guest wings: walls on every side, a door, and a bed. Craft them at a manufacturing hub.",
		"Check each room at your desk in the hotel office. Rooms ready for guests: %d." % ready,
		"Pick the guests' lunch at a stove in the hotel kitchen, and stock the pantry by Thursday night. Lunch now: %s." % ("ration packs" if lunch_dish == "" else _item_name(lunch_dish).to_lower()),
		_arrival_text() + ".",
	], false]]


# F2 (debug builds): start the hotel, jump to Thursday morning and hand over enough to build two rooms. After
# that, F2 ends the day (as if you slept), so you can step through a weekend: check-in, three nights, check-out.
func debug_kit() -> void:
	if stage > 0:
		world._end_day()
		# (2 Dec) what the guests' walking code did this morning, so a test shows whether the figures were made
		world._toast("Debug, hotel " + str(people.last_report))
		return
	if int(world.artie_found_day) < 0:
		world.artie_found_day = int(world.day)
	var weekday: int = (int(world.day) - 1) % 7
	world.day = int(world.day) + (3 - weekday + 7) % 7          # the coming Thursday (or today)
	stage = 1
	first_guests_day = int(world.day) + 1
	var kit := {"hotel_wall": 60, "hotel_door": 2, "guest_bed": 1, "fine_guest_bed": 1, "guest_armchair": 1,
			"bedside_lamp": 2, "potted_plant": 2, "berry_rug": 1, "guest_bookshelf": 1}
	for item in kit:
		world._give(str(item), int(kit[item]))
	# lunch: the stew, and enough in the pantry for two guests' weekend
	if not world.shops.known_recipes.has("mess_hall_stew"):
		world.shops.known_recipes.append("mess_hall_stew")
	lunch_dish = "mess_hall_stew"
	world.chests[PANTRY] = {"crater_potato": 6, "star_tomato": 6, "moon_wheat": 6}
	# the French kitchen (29 Nov): Jasper's letter, and a vat and a synthesizer with plankton to try them
	world.send_mail("jasper_french", 1)
	var french := {"plankton_vat": 1, "protein_synthesizer": 1, "bio_plankton": 6}
	for item in french:
		world._give(str(item), int(french[item]))
	world._toast("Debug: hotel started, it's Thursday (day %d). Build rooms in a guest wing, then F2 to sleep." % int(world.day))


func save(cfg: ConfigFile) -> void:
	cfg.set_value("hotel", "rating", rating)
	cfg.set_value("hotel", "guests_served", guests_served)
	cfg.set_value("hotel", "guests", guests)
	cfg.set_value("hotel", "stage", stage)
	cfg.set_value("hotel", "first_guests_day", first_guests_day)
	cfg.set_value("hotel", "room_open", room_open)
	var plan_list: Array = []
	for t in plan:
		plan_list.append([int(t.x), int(t.y), str(plan[t])])
	cfg.set_value("hotel", "plan", plan_list)
	cfg.set_value("hotel", "lunch_dish", lunch_dish)
	cfg.set_value("hotel", "lunch_today", lunch_today)
	cfg.set_value("hotel", "inspection_day", inspection_day)
	cfg.set_value("hotel", "inspector_days", inspector_days)
	cfg.set_value("hotel", "accredited", accredited)
	cfg.set_value("hotel", "inspections", inspections)


func load_from(cfg: ConfigFile) -> void:
	stage = int(cfg.get_value("hotel", "stage", 0))
	rating = clampf(float(cfg.get_value("hotel", "rating", RATING_START)), 1.0, 5.0)
	guests_served = int(cfg.get_value("hotel", "guests_served", 0))
	var saved_guests = cfg.get_value("hotel", "guests", [])
	guests = saved_guests if saved_guests is Array else []
	first_guests_day = int(cfg.get_value("hotel", "first_guests_day", -1))
	var saved = cfg.get_value("hotel", "room_open", {})
	room_open = saved if saved is Dictionary else {}
	plan = {}
	var saved_plan = cfg.get_value("hotel", "plan", [])
	if saved_plan is Array:
		for e in saved_plan:
			if e is Array and (e as Array).size() == 3:
				plan[Vector2i(int(e[0]), int(e[1]))] = str(e[2])
	lunch_dish = str(cfg.get_value("hotel", "lunch_dish", ""))
	var saved_lunch = cfg.get_value("hotel", "lunch_today", {})
	lunch_today = saved_lunch if saved_lunch is Dictionary else {}
	inspection_day = int(cfg.get_value("hotel", "inspection_day", -1))
	var saved_days = cfg.get_value("hotel", "inspector_days", [])
	inspector_days = saved_days if saved_days is Array else []
	accredited = bool(cfg.get_value("hotel", "accredited", false))
	inspections = int(cfg.get_value("hotel", "inspections", 0))

extends Node
## The Friday transport books one guest per open, accessible room.
## Each morning fixes the room score, meal and activities for that night.
## Sunday night settles the last bill and sends the guests home.
##
## HotelFloor checks routes from the lobby to beds. HotelRegister shares
## the same math between the office forecast and the nightly receipts.
## HotelBuilder handles construction from the pack and desk. The kitchen
## uses a separate pantry, stocked by hand or with the Lunch tab.
##
## See docs/HOTEL.md and the hotel trade and capacity tests.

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
const Register := preload("res://scripts/hotel_register.gd")
const MOOD_PAY := {"Angry": 0.30, "Neutral": 0.80, "Happy": 1.0, "Ecstatic": 1.2}
const MOOD_RATING := {"Angry": -0.16, "Neutral": 0.0, "Happy": 0.1, "Ecstatic": 0.22}   # stars per guest-night, averaged
const RATING_START := 2.5
const BASE_PAY_AT_3 := 150.0        # a guest's pay for a night at a 3-star hotel; it scales with the rating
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

const GuestFloor := preload("res://scripts/hotel_floor.gd")
var guest_floor := GuestFloor.new()
var world                           # main.gd
var rating := RATING_START          # the hotel's stars, 1 to 5
var guests_served := 0              # every guest who has checked in, all told (the Neutral Zone Summit, scripts/summit.gd)
var guests: Array = []              # this weekend's: [{"room", "look", "race", "name", "score", "mood", "room_stars", "lunch", "fun"}]
var people                          # scripts/hotel_guests.gd: the guests out walking
var last_night: Dictionary = {}     # the night just paid, for the day summary: {"moods", "pay", "from", "to", "left"}
var receipts: Array = []            # up to three paid nights from the most recent transport
var _last_paid := -1
var _last_service := -1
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
	if _last_service == int(world.day):
		return
	_last_service = int(world.day)
	lunch_today = {}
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


func base_pay(stars: float = -1.0) -> int:
	# Keep a small hotel viable while a poor rating recovers.
	if stars < 0.0:
		stars = rating
	var pay: float = BASE_PAY_AT_3 * maxf(1.75,stars) / 3.0
	if world._flag("perk_five_star_partner"):
		pay *= FIVE_STAR_PERK
	if accredited:
		pay *= ACCREDITED_PAY
	return roundi(pay)


func bookings(list: Array, stars: float) -> Array:
	var ready := []
	for room in list:
		var g := grade(room)
		if g.rentable and is_open(room.id):
			ready.append({"room": room.id, "room_stars": g.total, "score": 0.0, "mood": "Neutral"})
	ready.sort_custom(func(a, b):
		if a.room_stars == b.room_stars:
			return a.room < b.room
		return a.room_stars > b.room_stars)
	ready.resize(mini(ready.size(), guests_for(stars)))
	return ready


func room_scores(list: Array) -> Dictionary:
	var scores := {}
	for room in list:
		var g := grade(room)
		if g.rentable:
			scores[room.id] = g.total
	return scores


# Friday's bookings are fixed for the stay. Closing a room at the
# desk stops future bookings without turning out its current guest.
func _check_in() -> void:
	receipts = []
	guests = bookings(rooms(), rating)
	people.dress(guests)
	var n := guests.size()
	guests_served += n
	if n == 0:
		_news = "The transport docked, but the hotel had no rooms open. Its passengers stayed aboard."
	else:
		_news = "The transport docked. %d guest%s checked in at the hotel until Sunday." % [n, "" if n == 1 else "s"]


# Rehearse a day on copies for a forecast or use the actual party at
# breakfast. A room removed during the stay can't charge rent or use food.
func serve(party: Array, scores: Dictionary, pantry: Dictionary, fun: float) -> Dictionary:
	var n := 0
	for guest in party:
		if scores.has(guest.room):
			n += 1
	var meal := _serve_from(pantry, n)
	var remaining := int(meal.served)
	var stars := lunch_score(lunch_dish)
	for guest in party:
		var valid := scores.has(guest.room)
		var fed := valid and remaining > 0
		if fed:
			remaining -= 1
		guest["usable"] = valid
		guest["lunch"] = stars if fed else 0.0
		guest["room_stars"] = float(scores.get(guest.room,0.0))
		guest["fun"] = fun
		guest["score"] = snappedf(minf(5.0,guest.room_stars + guest.lunch + fun), 0.0001) if valid else 0.0
		guest["mood"] = mood_for(guest.score)
	return meal


func _score_day() -> void:
	var pantry: Dictionary = world.chest_items(PANTRY).duplicate()
	lunch_today = serve(guests, room_scores(rooms()), pantry, activity_stars())
	world.chests[PANTRY] = pantry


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


# Prepared plates come first, followed by complete recipes. Record the
# shipping value of exactly what went into the meal, down to its quality.
# This is an alternative use of the stock, never a second charge.
func _serve_from(pantry: Dictionary, n: int) -> Dictionary:
	var out := {"dish":lunch_dish, "served":0, "short":n, "stock":0, "price":Register.menu_price(self,lunch_dish)}
	if lunch_dish == "" or n <= 0:
		return out
	var taken := {}
	var ready := ShopData.pool_take(pantry, lunch_dish, n, taken)
	var cook := mini(n-ready, lunches_in(pantry, lunch_dish)) if ready < n else 0
	var needs := recipe_needs(lunch_dish)
	for item in needs:
		ShopData.pool_take(pantry, str(item), int(needs[item])*cook, taken)
	for item in taken:
		out.stock += world.ship_each(item) * int(taken[item])
		if int(pantry.get(item,0)) <= 0:
			pantry.erase(item)
	out.served = ready + cook
	out.short = n - ready - cook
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


# Meals still to cook. Sunday's kitchen prepares for the next transport
# using the rating expected after tonight's stay.
func lunch_plan() -> Array:
	var weekday: int = (int(world.day) - 1) % 7
	var list := rooms()
	if not guests.is_empty() and weekday >= 4 and weekday < 6:
		var days: int = 6 - weekday
		var scores := room_scores(list)
		var staying := 0
		for guest in guests:
			if scores.has(guest.room):
				staying += 1
		return [staying, days, "Still to cook for %s" % ("Saturday and Sunday" if days == 2 else "Sunday")]
	var expected := rating
	if weekday == 6 and not guests.is_empty():
		expected = Register.bill(self, guests, lunch_today, rating).to
	var n := bookings(list, expected).size() if stage == 1 else 0
	return [n, 3, "Friday through Sunday" if stage == 1 else "S.A.R.A. will call before the first transport"]


# Offer only complete portions. Ready-made meals go in first. Fish and
# starred ingredients need to be put on the shelves deliberately.
func pack_order(lunches: int) -> Dictionary:
	var order := {}
	if lunch_dish.is_empty() or lunches <= 0 or not lunch_dish in known_dishes():
		return order
	var pantry: Dictionary = world.chest_items(PANTRY)
	var short := maxi(0, lunches - lunches_in(pantry,lunch_dish))
	if short == 0:
		return order
	var ready := mini(short, world._own(lunch_dish))
	if ready > 0:
		order[lunch_dish] = ready
	var cook := lunches - ready - ShopData.pool_count(pantry,lunch_dish)
	var needs := recipe_needs(lunch_dish)
	var addable := {}
	for item in needs:
		var held := ShopData.pool_count(pantry,item)
		var in_pack: int = 0 if item == ShopData.ANY_FISH or ItemData.ITEMS.get(item,{}).has("fish") else world._own(item)
		addable[item] = held
		cook = mini(cook, (held+in_pack)/int(needs[item]))
	for item in needs:
		var missing := cook * int(needs[item]) - int(addable[item])
		if missing > 0:
			order[item] = missing
	return order


func _stock_from_pack() -> void:
	var plan_now := lunch_plan()
	var order := pack_order(int(plan_now[0]) * int(plan_now[1]))
	if order.is_empty():
		return
	for item in order:
		world.chest_move(PANTRY, item, true, order[item])
	world.sfx("click")
	world._toast("Lunch stocked. Fish and starred ingredients stay in your pack.")


func kitchen_tabs() -> Array:
	var service := lunch_plan()
	var lunches: int = int(service[0]) * int(service[1])
	var pantry: Dictionary = world.chest_items(PANTRY)
	var stocked: Dictionary = pantry.duplicate()
	var headline := "%d lunches for %d guests" % [lunches, int(service[0])]
	if int(service[0]) == 1:
		headline = "%d lunch%s for one guest" % [lunches, "" if lunches==1 else "es"]
	var rows: Array = [["guest_bed", headline, service[2], "", []]]
	if lunch_dish != "":
		var have := lunches_in(pantry, lunch_dish)
		var order := pack_order(lunches)
		var planned := pantry.duplicate()
		for id in order:
			planned[id] = int(planned.get(id,0)) + int(order[id])
		var gain := lunches_in(planned,lunch_dish) - have
		var action := "Add %d" % gain if gain > 0 else "Stock"
		var hint := "Fill from your pack. Fish and starred crops stay with you."
		if gain == 0:
			hint = "Set for every guest" if have >= lunches else "Put ingredients or finished meals in the pantry"
		var price := Register.menu_price(self,lunch_dish)
		rows.append([lunch_dish, _item_name(lunch_dish), hint, "%d per meal" % price,
			[["stock/pack",action,gain > 0]]])
	var dishes := known_dishes()
	for dish in dishes:
		var in_stock := lunches_in(pantry, dish)
		var serving: bool = dish == lunch_dish
		var ready := ShopData.pool_count(pantry,dish)
		var to_cook := maxi(0,lunches-ready)
		var needs := recipe_needs(dish)
		var need_all := {}
		var parts := PackedStringArray()
		for item in needs:
			stocked[item] = ShopData.pool_count(pantry,item)
			if to_cook > 0:
				need_all[item] = int(needs[item])*to_cook
				parts.append("%d %s" % [int(need_all[item]), _item_name(item).to_lower()])
		var line := "Needs " + ", ".join(parts) if to_cook > 0 else "%d prepared meals" % ready
		if not lunches:
			line = "No guests due"
		var right := "%d scrip" % Register.menu_price(self, dish)
		if lunches:
			right += "   %d/%d" % [in_stock,lunches]
		rows.append([dish, _item_name(dish), line, right,
			[["lunch/" + dish, "Serving" if serving else "Serve", not serving]], [lunch_score(dish), 2],
			{"needs": need_all, "have": stocked, "have_label": "In the pantry / to cook %d" % to_cook}])
	if dishes.is_empty():
		rows.append(["ration", "No recipes yet", "Jasper sells recipes at the mess hall", "", []])
	rows.append(["ration", "Ration packs", "No meal charge. Guests notice the difference", "Serving" if lunch_dish == "" else "",
		[["lunch/none", "Choose", lunch_dish != ""]]])

	# The storage tab shows the physical stacks, with a separate list of
	# shortages. A silver onion must count toward a plain onion recipe.
	var stock := []
	var needs := recipe_needs(lunch_dish)
	var cook := maxi(0, lunches - ShopData.pool_count(pantry,lunch_dish))
	for item in needs:
		var missing := int(needs[item])*cook - ShopData.pool_count(pantry,item)
		if missing > 0:
			stock.append([item, _item_name(item), "Still needed for lunch", "Short %d" % missing, []])
	var ids := pantry.keys()
	ids.sort()
	for id in ids:
		if int(pantry[id]) <= 0:
			continue
		var note := ""
		if needs.has(ItemData.base_of(id)):
			note = "For the current menu"
		elif needs.has(ShopData.ANY_FISH) and ItemData.ITEMS.get(id,{}).has("fish"):
			note = "Counts as any fish"
		elif str(id) == lunch_dish:
			note = "Ready to serve"
		stock.append([str(id), _item_name(str(id)), note, "x%d" % int(pantry[id]), []])
	if stock.is_empty():
		stock.append(["ration", "The pantry is empty", "Fill it at the shelves or the cold store by the stoves", "", []])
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
	if _last_paid == int(world.day):
		return
	last_night = {}
	var weekday: int = (int(world.day) - 1) % 7
	if guests.is_empty() or weekday < 4:
		return
	_last_paid = int(world.day)
	last_night = Register.bill(self, guests, lunch_today, rating)
	rating = float(last_night.to)
	last_night["day"] = _last_paid
	last_night["left"] = weekday == 6
	last_night["lunch_text"] = lunch_text()
	last_night["lunch_short"] = int(lunch_today.get("short",0)) > 0
	receipts.append(last_night)
	if receipts.size() > 3:
		receipts.pop_front()
	if last_night.pay > 0:
		world._money(last_night.pay, "Hotel guests")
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
		"The ship arrives on Friday. Set the rooms and stock lunch by Thursday night. [happy] Oh, this is going to be wonderful.",
	])
	world.sfx("quest")


# ---------------------------------------------------------------- the Grand Hotel Inspection (10 Dec)

# Is the inspector staying this weekend (Friday to Sunday of the inspection)?
func inspecting() -> bool:
	return inspection_day >= 0 and int(world.day) >= inspection_day and int(world.day) <= inspection_day + 2


# Each visiting pilot gets a call of their own. The inspection and its payout remain shared.
func greet_inspector() -> void:
	if stage < 1 or accredited or not inspecting() or world.current_area != "hotel":
		return
	if world.dialogue.active or world.me.busy or (world.cutscene != null and world.cutscene.running):
		return
	var visit := "inspector_%d" % inspection_day
	if world.events_seen.has(visit):
		return
	world.events_seen.append(visit)
	world._say("Grand Inspector (comm)", [
		"Pilot? Merrow Line. Thank you for the room. I have a little favour to ask.",
		"[happy] If the cook asks, I'm just another guest. I want to know what lunch is like on an ordinary day.",
	], Callable(), "", Callable(), "Not now", "Inspector")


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
	if not found.is_empty():
		var accessible := guest_floor.connected(world, walls)
		for room in found:
			room.places = GuestFloor.places(room, accessible)
	found.sort_custom(func(a, b):
		var at: Vector2i = a.first
		var bt: Vector2i = b.first
		return at.y < bt.y or (at.y == bt.y and at.x < bt.x))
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
	var beds := {}
	for e in world.placed:
		if str(e["area"]) != "hotel" or not FURNITURE.has(str(e["item"])):
			continue
		var spec: Dictionary = FURNITURE[str(e["item"])]
		if spec.get("wall", false) or spec.get("door", false):
			continue
		var anchor := Vector2i(int(e["x"]), int(e["y"]))
		if tiles.has(anchor):
			inside.append(str(e["item"]))
			if spec.get("bed", false):
				for dy in int(spec.h):
					for dx in int(spec.w):
						beds[anchor + Vector2i(dx,dy)] = true
	return {"id": "%d_%d" % [first.x, first.y], "first": first, "tiles": tiles,
		"doors": room_doors, "things": inside, "beds": beds}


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
	var rentable: bool = n >= MIN_TILES and bed > 0.0 and not room.places.is_empty()
	var note := ""
	if n < MIN_TILES:
		note = "Too small: needs %d floor tiles" % MIN_TILES
	elif bed <= 0.0:
		note = "Every guest needs a bed"
	elif not rentable:
		note = "Clear a path from the lobby to the bed"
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

# The same room numbers appear in the building view, booking list and
# guest bills. The occupied marker belongs to the current transport only.
func desk_tabs() -> Array:
	var rows := []
	var list := rooms()
	var ready := 0
	var occupied := {}
	var number := {}
	for guest in guests:
		occupied[guest.room] = true
	for i in list.size():
		var room: Dictionary = list[i]
		var g := grade(room)
		var id: String = room.id
		number[id] = i + 1
		if g.rentable and is_open(id):
			ready += 1
		var label := "Open" if is_open(id) else "Closed"
		if not g.rentable:
			label = "Unavailable"
		elif occupied.has(id):
			label = "Occupied" if is_open(id) else "Last stay"
		var info: String = g.note
		if g.rentable:
			info = "%d tiles   %s" % [room.tiles.size(),g.note]
		rows.append(["guest_bed" if g.rentable else "hotel_wall", "Room %d" % (i+1), info, label,
			[["room/"+id, "Close" if is_open(id) else "Open", g.rentable]], [g.total, 3],
			{"badge":g.tier} if g.rentable else {}])
	if rows.is_empty():
		rows.append(["hotel_wall", "No guest rooms yet", "Enclose a bed in a guest wing. Leave a path to the door.", "", []])
	var stored := 0
	var desk: Dictionary = world.chest_items(DESK_STORE)
	for id in desk:
		stored += int(desk[id])
	rows.insert(0, ["hotel_door", "Build and furnish", "Use your pack and desk supplies", "%d stored" % stored,
		[["build/open", "Build", true], ["build/plan", "Plan", true], ["deskstore/open", "Storage", true]]])

	var about := [
		["guest_bed","%d room%s open" % [ready, "" if ready == 1 else "s"], _arrival_text(), "", []],
		["potted_plant","Hotel rating","Stars drive the number of visitors and the room rate", "", [], [rating, 5]],
		["hotel_wall","Room scores","Size up to 0.5, comfort up to 1, decoration up to 1","",[]],
		["guest_dresser","Guest scores","Room 2.5, meal 1.5, things to do 1. A soufflé can add a bonus.","",[]],
		["guest_armchair","The lounge","Add armchairs, shelves, rugs and plants", "%.2f of %.1f" % [lounge_stars(),LOUNGE_MAX],[]],
		["derby_trophy","The Grand Inspection",inspection_text(),"Accredited" if accredited else "",
			[],[inspection_mark() if not inspector_days.is_empty() else 0.0,5]],
		["fish_tank","Things to do","See the next page for station activities", "%.2f of 1" % activity_stars(),[]],
	]
	for p in station_fun():
		about.append(["potted_plant" if p[2] else "hotel_wall", p[0], p[3], "+%.2f" % float(p[1]) if p[2] else "Closed", []])
	var tabs := [["Rooms",rows], ["Income",Register.income(self,list,ready)],
		["Lunch",kitchen_tabs()[0][1]], ["Hotel",about]]
	if guests.is_empty():
		return tabs
	var who := []
	people.dress(guests)
	for g in guests:
		var index := int(number.get(g.room,0))
		var meal := int(lunch_today.get("price",Register.menu_price(self,str(lunch_today.get("dish",""))))) if float(g.get("lunch",0.0)) > 0 else 0
		var room_fee := Register.room_pay(self,g,base_pay())
		var line := "Room %s    %s    %d lodging + %d lunch" % [str(index) if index > 0 else "removed", g.mood, room_fee, meal]
		if not g.get("usable", true):
			line = "Bed unavailable this morning. No charge."
		who.append(["guest_bed", "%s   /   %s" % [g.name,g.race],line,"%d scrip" % (room_fee+meal),[],
			[g.get("score",0.0),5],{"mood":g.mood}])
	tabs.append(["Guests",who])
	return tabs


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
	elif verb == "stock" and id == "pack":
		_stock_from_pack()
	elif verb == "lunch":
		if id != "none" and not id in known_dishes():
			return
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
		"You have %d rooms open. Check Income at the hotel desk for expected earnings." % ready,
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
	cfg.set_value("hotel", "call_due", _call_due)
	cfg.set_value("hotel", "inspection_speech", _inspect_say)
	cfg.set_value("hotel", "receipts", receipts)
	cfg.set_value("hotel", "last_paid", _last_paid)
	cfg.set_value("hotel", "last_service", _last_service)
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
	_call_due = bool(cfg.get_value("hotel", "call_due", false))
	var pending = cfg.get_value("hotel", "inspection_speech", [])
	_inspect_say = pending if pending is Array else []
	_last_paid = int(cfg.get_value("hotel","last_paid",-1))
	_last_service = int(cfg.get_value("hotel","last_service",-1))
	var history = cfg.get_value("hotel","receipts",[])
	receipts = history.duplicate(true) if history is Array else []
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
	# Older saves have the dish and number served but no service date or
	# cost breakdown. Keep today's meal without consuming it a second time.
	if _last_service < 0 and not guests.is_empty() and not lunch_today.is_empty():
		_last_service = int(world.day)
	inspection_day = int(cfg.get_value("hotel", "inspection_day", -1))
	var saved_days = cfg.get_value("hotel", "inspector_days", [])
	inspector_days = saved_days if saved_days is Array else []
	accredited = bool(cfg.get_value("hotel", "accredited", false))
	inspections = int(cfg.get_value("hotel", "inspections", 0))

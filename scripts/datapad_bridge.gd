extends Node
# Connects the Terran datapad (datapad/, from Echo_Landing_Complete_UI.zip, 20 Nov) to the game.
#
# The datapad draws the HUD (health and energy, the clock and scrip, the eight quick slots) and its pages:
# Inventory, Crafting, Skills, NPC relations, Map, Quests, Settings and Relics, plus the station menu (Escape),
# the emote picker (V) and the end-of-day summary. The game keeps its own dialogue box, shops and character
# screen. This script feeds the datapad the game's state and turns its signals into game actions.
#
# The datapad lays itself out in screen pixels (2x at 1080p, 3x at 1440p, 5x at 4K: ui/pixel_grid.gd), so it
# sits on its own CanvasLayer at scale 1 rather than on the old 2x UI layer.

const PAD_SCENE := "res://datapad/datapad.tscn"
const DialogueBox = preload("res://scripts/dialogue_box.gd")
const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const CODEX_ICON := 414                  # art/items.png slot of the lore codex (no item uses it)
const PerkData = preload("res://scripts/perk_data.gd")
const MapDataRef = preload("res://scripts/map_data.gd")
const PortalScript = preload("res://scripts/lunar_portal.gd")
const SkillDataRef = preload("res://scripts/skill_data.gd")
const CustodianDataRef = preload("res://scripts/custodian_data.gd")
const HEART_POINTS := 100          # friendship points per heart (main.gd FRIEND_PER_HEART, 22 Nov)
const SEASONS := [["Spring", 28], ["Summer", 31], ["Autumn", 31], ["Winter", 31]]   # NPC master doc, section 2

# From the NPC master doc's roster: role, a short note, birthday (Claude's placeholder birthdays).
const RESIDENTS := {
	"Sara": ["Steward and concierge", "The station's AI. She looks after everyone on the Landing.", "Winter 1"],
	"Freya": ["Junior shipwright", "Human.", "Summer 2"],
	"Artie": ["Stasis survivor", "Human. Frozen for centuries; found in Ivan's wreck.", "Autumn 18"],
	"Stu": ["Hotel lobby boy", "Moogli. Stowed away on the first visitor transport.", "Spring 17"],
	"Eshu": ["Courier and bounty pilot", "Arachnay. Runs the Post & Privateer Dispatch.", "Spring 27"],
	"Ana": ["Flight navigator", "Human. Ivan's sister.", "Winter 23"],
	"Tikka": ["Chief engineer", "Arachnay. Married to Sesska.", "Winter 9"],
	"Sesska": ["Master weaver", "Arachnay. Married to Tikka.", "Autumn 10"],
	"Jasper": ["Head chef", "Ervani. Evarra's adoptive brother.", "Spring 3"],
	"Evarra": ["Chief baker and gardener", "Vuultam. Jasper's adoptive sister.", "Spring 3"],
	"Job": ["Heavy miner", "Human.", "Summer 18"],
	"Zaas": ["Water reclamation officer", "Scyldar.", "Summer 9"],
	"Tar'Besh": ["Cleric and curator", "Zaa'sh.", "Winter 18"],
	"Vzz'ket": ["Cavern hunter", "Zaa'sh.", "Autumn 26"],
	"Bram": ["Salvage broker", "Moogli.", "Summer 26"],
	"Maren": ["Doctor", "Human. Pip's grandmother.", "Autumn 28"],
	"Owen": ["Librarian", "Human. Pip's grandfather.", "Winter 5"],
	"Pip": ["Maren and Owen's grandson", "Human, nine years old.", "Spring 6"],
	"Quill": ["Medical assistant", "Vuultam.", "Spring 11"],
	"Rusk": ["Bartender", "Ervani. Saffi's uncle.", "Autumn 3"],
	"Tobbin": ["Furniture maker", "Moogli. Nub's father.", "Autumn 7"],
	"Merrow": ["Hydroponics", "Moogli. Nub's mother; she also does Zaas's water work.", "Spring 9"],
	"Nub": ["Tobbin and Merrow's kid", "Moogli.", "Spring 22"],
	"Garrick": ["Security chief and quartermaster", "Human. Kit's father.", "Winter 12"],
	"Saffi": ["Community host", "Ervani. Kit's mother.", "Autumn 23"],
	"Kit": ["Garrick and Saffi's kid", "Ervani.", "Summer 12"],
	"Ix'ali": ["Armourer", "Zaa'sh.", "Summer 5"],
	"Ooma": ["Curio trader", "Scyldar. Visits on Wednesdays and Saturdays.", "Summer 20"],
	# Everlight Falls (29 Nov, docs: echo-landing-everlight-cast; Claude's placeholder birthdays, none shared)
	"Wren": ["Hiker and mapmaker", "Ervani. Lives in Everlight Falls.", "Summer 15"],
	"Tav'rin": ["Hunter (in training)", "Zaa'sh. Moro raised him; lives in Everlight Falls.", "Autumn 14"],
	"Okko": ["Lumberjack", "Arachnay. Runs the saw shed in Everlight Falls.", "Winter 26"],
	"Moro": ["Fisherman", "Scyldar. Runs the stream bar in Everlight Falls; Tav'rin's father.", "Spring 25"],
	"Garo": ["Veteran explorer", "Scyldar. Knows Nightfall better than anyone alive.", "Winter 2"],
	"Ilvessa": ["Village elder", "Vuultam. Kept Everlight's beacon lit through the storm.", "Autumn 1"],
	"Corvin": ["Merchant", "Vuultam. Sells only what Everlight makes.", "Summer 24"],
}

# The datapad's map is a schematic of the station with seven places. Each game map belongs to one of them.
const PLACES := [
	["Town square", 181, 102, "Main level", "The Community Concourse: shops, the bar, the library, the medbay, the Survey building and the lounge."],
	["Engineering", 74, 117, "Engineering Level", "Ore processing, the furnaces, the geothermal core, Tikka's workshop and the shuttle bay."],
	["Spaceport", 84, 53, "Spaceport District", "Arrivals, customs, the viewing deck and the hotel."],
	["Agri dome", 192, 38, "Agri Complex", "Your apartment and mailbox, your crop beds, the front porch and the workshop."],
	["East complex", 284, 82, "East Complex", "The mess hall gardens, the park, the gym and the laundry."],
	["Apartments", 253, 151, "East Complex", "The eight homes off the East Complex ring."],
	["Mine", 49, 31, "Mining sector", "Job's dig, the North Cave above it and the cavern gate at its west end."],
]
const AREA_PLACE := {
	"eng": "Engineering", "bay": "Engineering", "west": "Spaceport", "hotel": "Spaceport", "agri": "Agri dome", "aptPlayer": "Agri dome", "aptCoop": "Agri dome",
	"east": "East complex", "mine": "Mine", "tunnels": "Mine",
}
# Which person or place each journal entry belongs to (scripts/main.gd journal()).
const QUEST_GIVER := {
	"Get off this moon": ["Tikka", "Engineering"], "A hand in the mine": ["Job", "Mine"],
	"Clear the north tunnels": ["Job", "Mine"], "This week's notes": ["Bulletin board", "Town square"],
	"Everlight's notes": ["Ilvessa", "Spaceport"],
"The caverns": ["Vzz'ket", "Mine"],
	# the Custodians' story (main.gd _story_journal); a Custodian shows its crystal's portrait (art/portrait_<id>.png)
	"Tar'Besh's museum": ["Tar'Besh", "Town square"], "The Custodians": ["Tar'Besh", "Town square"],
	"In the stone": ["Tar'Besh", "Mine"], "The Harbinger": ["Harbinger", "Mine"],
	"In the storm": ["Tar'Besh", "Engineering"], "The Shepherd of Storms": ["Shepherd", "Engineering"],
	"Between day and night": ["Tar'Besh", "Spaceport"], "The Warden of Solsetra": ["Warden", "Spaceport"],
	"The sunward waystone": ["Garo", "Spaceport"], "The Glare": ["Garo", "Spaceport"],     # (9 Dec; the shuttle to Tidelight)
	"All six": ["Tar'Besh", "Town square"],
	"Refugee Night": ["Sara", "Spaceport"], "The Secret of Annex 4": ["Owen", "Town square"],
}

var world                    # main.gd
var pad                      # datapad/datapad.gd, or null if the datapad folder is missing
var _sent := {}              # what the datapad was last given, so it only redraws when something changes
var _max_hp := 100           # main.gd MAX_HP
var _layer: CanvasLayer


func setup(game) -> bool:
	world = game
	if not ResourceLoader.exists(PAD_SCENE):
		return false
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	var consts: Dictionary = world.get_script().get_script_constant_map()
	_max_hp = int(consts.get("MAX_HP", 100))
	pad = load(PAD_SCENE).instantiate()
	pad.base_health = _max_hp                                    # the HUD bars grow past these (11 Dec)
	pad.base_energy = int(consts.get("MAX_ENERGY", 270))
	# The game's content replaces the pack's sample content before the datapad first draws.
	pad.catalog = {}
	pad.extra_textures = {}
	for id in ItemData.ITEMS:
		var info: Dictionary = ItemData.ITEMS[id]
		pad.catalog[id] = [str(info["name"]), _category(info), _kind(id, info), str(info.get("desc", ""))]
		pad.extra_textures[id] = _icon(int(info["icon"])) if int(info.get("quality", 0)) == 0 \
				else _starred_icon(int(info["icon"]), int(info["quality"]))
	pad.extra_textures["codex"] = _icon(CODEX_ICON)      # the Lore page's codex (tools/dev/perk_item_icons.py)
	# the Skills tab's icons: the datapad's own where it has one, else the skill's item as a plain shape
	for sk in SkillDataRef.SKILLS:
		var own: String = str(SkillDataRef.SKILLS[sk].get("pad_icon", ""))
		if own == "":
			pad.extra_textures["i_skill_" + sk] = _silhouette(int(ItemData.ITEMS[str(SkillDataRef.SKILLS[sk]["icon"])]["icon"]))
	# The Perks tab's icons (art/perks.png, 24-pixel cells in scripts/perk_data.gd's "icon" order)
	var perk_sheet: Texture2D = load("res://art/perks.png")
	for kind in [["perk_", PerkData.PERKS], ["keepsake_", PerkData.KEEPSAKES]]:
		for id in kind[1]:
			var pic := AtlasTexture.new()
			pic.atlas = perk_sheet
			pic.region = Rect2(int(kind[1][id]["icon"]) * 24, 0, 24, 24)
			pad.extra_textures[str(kind[0]) + str(id)] = pic
	pad.recipes = _recipes()
	pad.produce_items = []
	# What fits each gear-page slot (23 Nov): armour, boots, and the clothes that show over them (ShopData.WEAR).
	pad.gear_types = {}
	for id in ShopData.WEAR:
		pad.gear_types[id] = str(ShopData.WEAR[id][0])
	pad.skills = []                # filled from main.gd skill_xp when the Skills tab opens (_skills)
	pad.crew = []
	pad.jobs = []
	pad.places = PLACES.duplicate(true)
	pad.known_gifts = {}
	pad.inventory_capacity = int(consts.get("SLOT_COUNT", 24))
	pad.location_name = ""
	_layer.add_child(pad)
	pad.item_used.connect(_on_item_used)
	pad.craft_requested.connect(_on_craft)
	pad.repair_pinned.connect(_pin_repair)
	pad.hotbar_changed.connect(_on_hotbar_changed)
	pad.menu_changed.connect(_on_menu_changed)
	pad.recap_closed.connect(_on_recap_closed)
	pad.emote_selected.connect(_on_emote)
	pad.discard_requested.connect(_on_discard)
	pad.quit_requested.connect(_on_quit.bind(true))
	pad.title_requested.connect(_on_quit.bind(false))
	pad.slots_swapped.connect(_on_slots_swapped)
	pad.ship_action.connect(_on_ship_action)
	pad.volume_changed.connect(func(which: String, v: float) -> void: world.set_volume(which, v))
	pad.perk_chosen.connect(_on_perk_chosen)
	pad.perk_offer.connect(func(skill: String) -> void: offer_perk(skill))
	pad.hotbar_row.connect(func(step: int) -> void: world.next_hotbar_row(step))
	pad.storage_moved.connect(_on_storage_moved)
	pad.equipment_changed.connect(_on_equipment_changed)
	pad.armour_visibility_changed.connect(_on_armour_visibility_changed)
	if pad.has_signal("ui_sound"):
		pad.field_note.connect(_on_field_note)
		pad.ui_sound.connect(_on_ui_sound)
	if pad.has_signal("calendar_turn"):
		pad.calendar_turn.connect(_on_calendar_turn)
	return true


func _on_equipment_changed(slots: Dictionary) -> void:
	if world.shops != null:
		world.shops.set_wearing(slots)
		pad.set_equipment(world.shops.wearing)
		world.refresh_worn_look()
		_inventory_stats()
		set_player_picture(world.player.front_sheet())
		_sent.erase("bag")
		sync(false)


func _on_armour_visibility_changed(hidden: bool) -> void:
	world.set_armour_hidden(hidden)
	set_player_picture(world.player.front_sheet())


# True while a datapad page, the station menu, the emote picker or the day summary is open: the game pauses.
func blocking() -> bool:
	return pad != null and str(pad.page) != "HUD"


func open_page(page_name: String) -> void:
	if pad != null:
		pad.show_page(page_name)


# Called every frame by main.gd. modal: one of the game's own windows (title, dialogue, character screen,
# community game, calendar) is open, so the datapad stops taking keys and clicks until it closes.
# An open datapad page always keeps the keys and sits above those windows: passing out shows the day summary
# with S.A.R.A.'s wake-up lines waiting under it, and the summary has to close first.
func sync(modal: bool) -> void:
	if pad == null:
		return
	if world.link != null:
		pad.session_role = ("guest" if world.link.is_guest() else "host") if world.link.together() else ""
	var page_open: bool = blocking()
	if pad.straw_hat_target == 0 or pad.crops_shipped != world.crops_shipped() or pad.armour_hidden != world.armour_hidden():
		pad.straw_hat_target = world.STRAW_HAT_TARGET
		pad.crops_shipped = world.crops_shipped()
		pad.armour_hidden = world.armour_hidden()
		pad.refresh()
	pad.set_process_input(page_open or not modal)
	# The donation bars, hotel palette and dialogue occupy the HUD edges.
	# Other input locks, like filling a watering can, still need the hotbar.
	var scene_on: bool = (world.cutscene != null and world.cutscene.running) \
			or (world.hotel_builder != null and world.hotel_builder.open) \
			or (world.museum_view != null and world.museum_view.open) \
			or (world.aquarium_view != null and world.aquarium_view.open) \
			or (not page_open and world.dialogue != null and world.dialogue.active)
	_layer.layer = 20 if page_open else 8
	var changed := false
	if bool(pad.hud_hidden) != scene_on:
		pad.hud_hidden = scene_on
		changed = true
	# A lock can change while the player is standing still. Only redraw on
	# a different caption or repair count. location_name is the wider map area.
	var zone: String = world._zone_name()
	var route_label := _floor_label()
	if route_label!="":
		zone += "  /  "+route_label
	if zone != pad.zone_caption or pad.repairs_done != world.repair_stage or pad.repairs_total != world.REPAIRS.size():
		pad.zone_caption = zone
		pad.repairs_done = world.repair_stage
		pad.repairs_total = world.REPAIRS.size()
		if not page_open or str(pad.page) in ["Pause", "Emotes"]:
			changed = true
	var counts := {}
	for id in world.items:
		if int(world.items[id]) > 0 and ItemData.ITEMS.has(id):
			counts[id] = int(world.items[id])
	if int(pad.hotbar_row_at) != int(world.hotbar_row) or int(pad.hotbar_rows) != maxi(1, world.slots.size() / 8):
		pad.hotbar_row_at = int(world.hotbar_row)
		pad.hotbar_rows = maxi(1, world.slots.size() / 8)
		changed = true
	var quick: Array = world.slots.slice(0, 8)
	var bag: Array = world.slots.duplicate()
	if counts != _sent.get("counts") or bag != _sent.get("bag") or int(world.selected) != int(_sent.get("selected", -1)):
		_sent["counts"] = counts
		_sent["quick"] = quick
		_sent["bag"] = bag
		_sent["selected"] = int(world.selected)
		pad.bag_slots = bag
		pad.set_inventory(counts, quick, int(world.selected))
		# What you wear comes from the save the first time the bag is known (scripts/shops.gd wearing).
		if not bool(_sent.get("gear", false)) and world.shops != null:
			_sent["gear"] = true
			pad.set_equipment(world.shops.wearing)
	# How full the watering can is, as a bar on its hotbar slot (main.gd item_bars).
	var bars: Dictionary = world.item_bars() if world.has_method("item_bars") else {}
	if var_to_str(bars) != str(_sent.get("bars", "")):
		_sent["bars"] = var_to_str(bars)
		pad.item_bars = bars
		pad.refresh()
	if str(pad.page) == "Map":
		var spot := [str(world.current_area), world.player_tile(), int(world.minutes)]
		if spot != _sent.get("map_spot"):
			_sent["map_spot"] = spot
			_sector_refresh()
			pad.refresh()
	# Recipes the story teaches (the "learn" flags: Tobbin's chair, the Custodians' sprinklers) show once learned.
	var learned: Array = []
	for recipe in ItemData.RECIPES:
		if recipe.has("learn") and world._flag(str(recipe["learn"])):
			learned.append(str(recipe["makes"]))
	if learned != _sent.get("learned", []):
		_sent["learned"] = learned
		pad.recipes = _recipes()
		if str(pad.page) == "Crafting":
			changed = true
	# While open, notice the other player's contributions too.
	if pad.page == "Relics":
		_sync_relics()
	var perks: Array = _perks()
	if perks != _sent.get("perks"):
		_sent["perks"] = perks
		pad.perks = perks
		if str(pad.page) == "Inventory":
			changed = true
	var vitals := [int(world.hp), int(world._max_hp()), int(world.energy), int(world.max_energy)]
	if vitals != _sent.get("vitals"):
		_sent["vitals"] = vitals
		pad.set_vitals(vitals[0], vitals[1], vitals[2], vitals[3])
	var minute_block: int = int(world.minutes) / 10 * 10
	var clock := [minute_block, int(world.day)]
	if clock != _sent.get("clock"):
		_sent["clock"] = clock
		var date: Array = season_date(int(world.day))
		var week: String = str(world.WEEKDAYS[posmod(int(world.day) - 1, 7)]).substr(0, 3)
		pad.set_clock(minute_block, int(date[1]), str(date[0]), week)
	if int(world.credits) != int(_sent.get("credits", -1)):
		_sent["credits"] = int(world.credits)
		pad.station_scrip = int(world.credits)
	# The drink working on you (30 Nov): its name and time left, for the timer under the vitals (in 2% steps)
	if world.shops != null:
		var d: String = str(world.shops.drink)
		var total: float = float(ShopData.DRINK_EFFECTS[d][0]) if ShopData.DRINK_EFFECTS.has(d) else 1.0
		var left: float = clampf(float(world.shops.drink_left) / total, 0.0, 1.0) if d != "" else 0.0
		var drink := [d, int(ceil(left * 50.0)), int(ceil(float(world.shops.drink_left)))]
		if drink != _sent.get("drink"):
			_sent["drink"] = drink
			pad.drink_id = d
			pad.drink_left = left
			pad.drink_seconds = int(drink[2])
			if str(pad.page) in ["HUD", "Pause", "Emotes", "Dialogue"]:
				changed = true
	# Crafting stations within reach (main.gd nearby_stations): station recipes are only made beside them.
	var stations: Array = world.nearby_stations()
	if stations != _sent.get("stations"):
		_sent["stations"] = stations
		pad.nearby_crafting_stations = stations
		if str(pad.page) == "Crafting":
			changed = true
	var place: String = _place_for(str(world.current_area))
	if place != str(_sent.get("place", "")):
		_sent["place"] = place
		pad.location_name = place
		changed = true
	if changed:
		pad.refresh()


# A chest's Storage page (main.gd _open_chest): your bag and the chest, as [item id, count] lists.
func open_storage(title: String) -> void:
	if pad != null:
		pad.show_storage(title, _chest_list(), _bag_list())


func _chest_list() -> Array:
	var out: Array = []
	var c: Dictionary = world.chest_items(world.open_chest)
	var ids: Array = c.keys()
	ids.sort()
	for id in ids:
		if ItemData.ITEMS.has(id) and int(c[id]) > 0:
			out.append([str(id), int(c[id])])
	return out


func _bag_list() -> Array:
	var out: Array = []
	var seen := {}
	for id in world.slots:
		if str(id) != "" and int(world.items.get(id, 0)) > 0 and not seen.has(id):
			seen[id] = true
			out.append([str(id), int(world.items[id])])
	for id in world.items:                 # anything that did not fit a slot
		if not seen.has(id) and int(world.items[id]) > 0 and ItemData.ITEMS.has(id):
			out.append([str(id), int(world.items[id])])
	return out


func _on_storage_moved(id: String, to_chest: bool, amount: int) -> void:
	world.chest_move(world.open_chest, id, to_chest, amount)
	world.sfx("item_pickup", 1.1 if to_chest else 0.9, -3.0)
	pad.set_storage(_chest_list(), _bag_list())


func notify(message: String) -> void:
	if pad != null:
		pad.notify_player(message)


func show_recap(finished_day: int, lines: Array, _net: int, _total: int, _talked: int) -> void:
	var earned := 0
	var spent := 0
	for entry in lines:
		var amount: int = int(entry[1])
		if amount > 0:
			earned += amount
		else:
			spent -= amount
	var date: Array = season_date(finished_day)
	world.ui.recap_open = true
	pad.recap_hotel = world.hotel.last_night if world.hotel != null else {}
	# (30 Nov, Zachary: Stardew's breakdown, shipping crate and hotel only; shop sales aren't counted)
	var cats: Array = []
	for c in [["Farming", "moon_wheat"], ["Foraging", "sun_lily"], ["Fishing", "moon_carp"], ["Mining", "iron_ore"]]:
		cats.append({"name": c[0], "icon": c[1], "total": 0, "lines": []})
	var hotel_pay: int = int(pad.recap_hotel.get("pay", 0)) if not pad.recap_hotel.is_empty() else 0
	cats.append({"name": "Hotel", "icon": "guest_bed", "total": hotel_pay, "lines": [], "hotel": not pad.recap_hotel.is_empty()})
	cats.append({"name": "Other", "icon": "scrap", "total": 0, "lines": []})
	var shipped: Dictionary = world.shipped_today
	var harvest := 0
	for item in shipped:
		if int(shipped[item][1]) > 0 and world._harvested_crop(str(item)):
			harvest += int(shipped[item][0])
		var cat: String = world.ship_category(str(item))
		for c in cats:
			if c["name"] == cat:
				c["total"] = int(c["total"]) + int(shipped[item][1])
				c["lines"].append([str(item), int(shipped[item][0]), int(shipped[item][1])])
	pad.crops_shipped = world.crops_shipped()
	pad.straw_hat_target = world.STRAW_HAT_TARGET
	pad.recap_straw_hat = pad.crops_shipped >= pad.straw_hat_target and pad.crops_shipped - harvest < pad.straw_hat_target
	for c in cats:
		(c["lines"] as Array).sort_custom(func(a, b): return int(a[2]) > int(b[2]))
	pad.recap_cats = cats
	pad.show_recap("%s %d (day %d)" % [date[0], int(date[1]), finished_day], earned, spent)


func close_recap() -> void:
	if pad != null and str(pad.page) == "Recap":
		pad.show_page("HUD")
	world.ui.recap_open = false


# The player's front-facing picture for the gear page: the first frame of their walk sheet.
func set_player_picture(sheet: Texture2D) -> void:
	if pad == null or sheet == null:
		return
	var front := AtlasTexture.new()
	front.atlas = sheet
	front.region = Rect2(0, 0, sheet.get_width() / 4.0, sheet.get_width() / 2.0)
	pad.set_player_portrait(front)


# Day 1 is Spring 1. Spring has 28 days; Summer, Autumn and Winter have 31 each (121 days a year).
static func season_date(day: int) -> Array:
	var d: int = posmod(day - 1, 121)
	for s in SEASONS:
		if d < int(s[1]):
			return [s[0], d + 1]
		d -= int(s[1])
	return ["Winter", 31]


func _place_for(area: String) -> String:
	area = str(MapDataRef.FLAT_BASE.get(area, area))     # a flat's bigger version is the flat (home expansion, 3 Dec)
	if AREA_PLACE.has(area):
		return AREA_PLACE[area]
	if area.begins_with("home"):
		return "Apartments"
	if area.begins_with("cav_"):
		return "Mine"
	return "Town square"


# The perks and keepsakes you have, for the datapad's Perks tab (scripts/perk_data.gd), perks first.
func _perks() -> Array:
	var out: Array = []
	for id in PerkData.PERKS:
		if world._flag("perk_" + str(id)):
			var p: Dictionary = PerkData.PERKS[id]
			out.append(["perk_" + str(id), str(p["name"]), "Perk", str(p["from"]), str(p["desc"]), bool(p["works"])])
	for id in PerkData.KEEPSAKES:
		if world._flag("keepsake_" + str(id)):
			var k: Dictionary = PerkData.KEEPSAKES[id]
			out.append(["keepsake_" + str(id), str(k["name"]), "Keepsake", str(k["from"]), str(k["desc"]), true])
	return out


func _icon(index: int) -> Texture2D:
	var tex: Texture2D = world.items_tex
	var cell: float = tex.get_height()
	var pic := AtlasTexture.new()
	pic.atlas = tex
	pic.region = Rect2(index * cell, 0, cell, cell)
	return pic


# A silver or gold food's icon (10 Dec): the plain icon with a star in its lower-left corner. Cached per icon.
var _starred := {}
var _sheet_img: Image = null
func _starred_icon(index: int, q: int) -> Texture2D:
	var key := "%d:%d" % [index, q]
	if _starred.has(key):
		return _starred[key]
	if _sheet_img == null:
		_sheet_img = world.items_tex.get_image()
		if _sheet_img.is_compressed():
			_sheet_img.decompress()
	var sheet: Image = _sheet_img
	var cell: int = sheet.get_height()
	var img: Image = sheet.get_region(Rect2i(index * cell, 0, cell, cell))
	img.convert(Image.FORMAT_RGBA8)
	var fill := Color(0.86, 0.9, 0.97) if q == 1 else Color(1.0, 0.78, 0.2)
	var dark := Color(0.12, 0.08, 0.05)
	# a 7x7 pixel star, outlined
	var star := ["...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", "##...##"]
	var ox := 0
	var oy := cell - 7
	for y in 7:
		for x in 7:
			if star[y][x] == "#":
				for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var p: Vector2i = Vector2i(ox + x, oy + y) + d
					if p.x >= 0 and p.y >= 0 and p.x < cell and p.y < cell:
						var yy: int = p.y - oy
						var xx: int = p.x - ox
						if yy < 0 or yy >= 7 or xx < 0 or xx >= 7 or star[yy][xx] != "#":
							img.set_pixelv(p, dark)
	for y in 7:
		for x in 7:
			if star[y][x] == "#":
				img.set_pixel(ox + x, oy + y, fill)
	var tex := ImageTexture.create_from_image(img)
	_starred[key] = tex
	return tex


func _category(info: Dictionary) -> String:
	if info.has("wear"):
		return "Gear"
	match str(info.get("use", "")):
		"mine", "weapon", "blaster", "hoe", "water", "chop", "fish":
			return "Tools"
		"eat", "plant":
			return "Supplies"
	return "Materials"


func _kind(id: String, info: Dictionary) -> String:
	id = ItemData.base_of(id)
	match str(info.get("use", "")):
		"hoe", "water":
			return "Farm tool"
		"chop":
			return "Axe"
		"fish":
			return "Fishing rod"
		"plant":
			return "Seeds" if id.ends_with("seeds") else "Planting stock"
		"build", "place":
			return "Placeable"
		"paper":
			return "Wall covering"
		"mine":
			return "Mining tool"
		"weapon", "blaster":
			return "Weapon"
		"eat":
			if bool(info.get("drink", false)):
				return "Drink"
			return "Food" if int(info.get("energy", 0)) > 0 else "Medicine"
	if info.has("wear"):
		if str(info["wear"]) == "ring":
			return "Ring"
		return "Armour" if str(info["wear"]) in ["head", "armor", "boots"] else "Clothing"
	if id.ends_with("_ore"):
		return "Raw material"
	if id.ends_with("_bar"):
		return "Refined metal"
	if id in ["hull_plate", "coil_wire"]:
		return "Component"
	if id in ["chitin", "hide", "leviathan_scale"]:
		return "Creature part"
	if info.has("fish"):
		return "Fish"
	if info.has("relic"):
		return "Relic"
	if ItemData.MINERALS.has(id):
		return "Mineral"
	if ItemData.artisan_good(id):
		return "Artisan goods"
	if id in ["moon_wheat","flour","milk_powder"]:
		return "Ingredient"
	return "Material"


# The game's recipes ({"makes", "n", "needs"}) in the datapad's form: [output, first material, its amount,
# amount made, station, all materials]. "Pocket" = made anywhere; otherwise at that station (main.gd nearby_stations).
func _recipes() -> Array:
	var out: Array = []
	for recipe in ItemData.RECIPES:
		var needs: Dictionary = recipe["needs"]
		var first: String = needs.keys()[0]
		var station: String = str(recipe.get("station", "Pocket"))
		if recipe.has("learn") and not world._flag(str(recipe["learn"])):
			station = "Learn from " + str(recipe.get("teacher", "someone"))     # not taught yet (Tobbin's 8)
		# its group, for the Crafting page's filters (10 Dec: with the decorations and rings there are 150 recipes)
		var info: Dictionary = ItemData.ITEMS.get(str(recipe["makes"]), {})
		var group: String = "Rings" if str(info.get("wear", "")) == "ring" else ("Decor" if bool(info.get("decor", false)) else "")
		out.append([str(recipe["makes"]), first, int(needs[first]), int(recipe["n"]), station, needs.duplicate(), group])
	return out


const ROMANCE := ["Jasper", "Evarra", "Freya", "Job", "Quill", "Ix'ali", "Artie", "Stu", "Ana", "Wren", "Tav'rin"]


func _known_gifts() -> Dictionary:
	var out := {}
	if not world.has_method("gift_tastes_known"):
		return out
	for who in world.persons:
		var k: Dictionary = world.gift_tastes_known(str(who))
		if not k.is_empty():
			out[str(who)] = k
	return out


# Residents the player has met, for the NPC relations page.
func _crew() -> Array:
	var out: Array = []
	for who in world.persons:
		var st: Dictionary = world.persons[who]
		if not st.get("met", false):
			continue
		var facts: Array = RESIDENTS.get(who, ["Resident", "", "Unknown"])
		var hearts: int = int(st.get("friendship", 0)) / HEART_POINTS
		# romance: the nine who can be dated show ten hearts, the last two locked until you are (NPC master 3.5)
		out.append([who, facts[0], facts[1], hearts, {"birthday": facts[2], "romance": who in ROMANCE,
				"dating": str(world.partner) == str(who), "talked": bool(st.get("talked_today", false))}])
		var key: String = "p_" + str(who)
		if not pad.extra_textures.has(key) and st.get("portrait") != null:
			var face: Texture2D = _small_portrait(st["portrait"])
			if face != null:
				pad.extra_textures[key] = face
	return out


# ---------------------------------------------------------------- the station calendar (29 Nov)
# The community board's calendar opens the datapad's Calendar page on today's season: birthdays (RESIDENTS) with
# the resident's own head from their walking sheet, festivals (scripts/festival_data.gd), and the day's goings-on
# (scripts/station_calendar.gd events_for: visitors, days off, what's in the sky). < and > turn the seasons.
const StationCalendar = preload("res://scripts/station_calendar.gd")
const NpcDataRef = preload("res://scripts/npc_data.gd")
var _cal_season := 0          # the season shown: 0 Spring .. 3 Winter
var _cal_year := 0            # the year shown, from 0


func open_calendar(today: int) -> void:
	if pad == null:
		return
	_cal_to(today)
	pad.cal_pick = 0
	pad.show_page("Calendar")


func _cal_to(day: int) -> void:
	var d: int = maxi(day, 1) - 1
	_cal_year = d / 121
	var left: int = d % 121
	_cal_season = 0
	for i in SEASONS.size():
		if left < int(SEASONS[i][1]):
			_cal_season = i
			break
		left -= int(SEASONS[i][1])
	_cal_fill()


func _on_calendar_turn(offset: int) -> void:
	if offset == 0:
		_cal_to(int(world.day))
	else:
		_cal_season += offset
		if _cal_season < 0:
			if _cal_year == 0:
				_cal_season = 0
			else:
				_cal_season = 3
				_cal_year -= 1
		elif _cal_season > 3:
			_cal_season = 0
			_cal_year += 1
		_cal_fill()
	pad.refresh()


func _cal_fill() -> void:
	var season_name: String = SEASONS[_cal_season][0]
	var length: int = int(SEASONS[_cal_season][1])
	var start: int = _cal_year * 121 + 1
	for i in _cal_season:
		start += int(SEASONS[i][1])
	var today: int = int(world.day)
	var days := {}
	for date in range(1, length + 1):
		var day: int = start + date - 1
		var heads: Array = []
		var lines: Array = []
		for who in RESIDENTS:
			if str(RESIDENTS[who][2]) == "%s %d" % [season_name, date]:
				lines.append("%s's birthday" % who)
				var key: String = _head_icon(who)
				if key != "":
					heads.append(key)
		var fest: String = world.festival_on(day)
		var sky := false
		for line in StationCalendar.events_for(day, fest):
			if str(line).begins_with("18:00"):
				continue                          # the community dinner is every day
			if str(line).ends_with("Observation Lounge") or str(line).ends_with("Shuttle Bay"):
				sky = true
			lines.append(str(line))
		var gold: bool = world.holidays.gold_pennant(fest)
		if gold:
			lines.append("You earned the gold pennant.")
		days[date] = {"heads": heads, "festival": fest != "", "gold": gold, "sky": sky, "lines": lines}
	pad.calendar = {
		"season": season_name, "year": _cal_year + 1, "first": (start - 1) % 7, "length": length,
		"today": (today - start + 1) if (today >= start and today < start + length) else 0, "days": days,
	}


# A resident's head and shoulders from the first (front-facing) frame of their walking sheet, for the calendar
# ("cal_<who>", 24 x 22 pixels, registered once). "" if they have no sheet.
func _head_icon(who: String) -> String:
	var key: String = "cal_" + who
	if pad.extra_textures.has(key):
		return key
	if not NpcDataRef.PEOPLE.has(who):
		return ""
	var path: String = "res://art/npc_%s.png" % str(NpcDataRef.PEOPLE[who]["id"])
	if not ResourceLoader.exists(path):
		return ""
	var img: Image = (load(path) as Texture2D).get_image()
	if img == null:
		return ""
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var fw: int = img.get_width() / 4                # four facings across, frames down
	var fh: int = fw * 2
	var top: int = 0
	while top < fh - 22:
		var seen := false
		for x in fw:
			if img.get_pixel(x, top).a > 0.1:
				seen = true
				break
		if seen:
			break
		top += 1
	var head := Image.create_empty(24, 22, false, Image.FORMAT_RGBA8)
	head.blit_rect(img, Rect2i((fw - 24) / 2, top, 24, 22), Vector2i.ZERO)
	pad.extra_textures[key] = ImageTexture.create_from_image(head)
	return key


# The datapad id of a resident's face ("p_<who>"), registering it the first time. "" if they have no portrait.
func portrait_key(who: String) -> String:
	var key: String = "p_" + who
	if pad.extra_textures.has(key):
		return key
	if world.persons.has(who) and world.persons[who].get("portrait") != null:
		var face: Texture2D = _small_portrait(world.persons[who]["portrait"])
		if face != null:
			pad.extra_textures[key] = face
			return key
	return ""


# The same neutral cel appears in a square journal frame and wider shop and crew
# frames. Preserve its true aspect here. The datapad fits it at the final size.
func _small_portrait(strip: Texture2D) -> Texture2D:
	var img: Image = strip.get_image()
	if img == null:
		return null
	if img.is_compressed() and img.decompress() != OK:
		return null
	var side := DialogueBox.portrait_side(strip)
	return ImageTexture.create_from_image(img.get_region(Rect2i(0, 0, side, side)))


func _sync_relics() -> void:
	var relics: Array = world.reliquary_list()
	var shared: bool = world.link != null and world.link.together()
	if relics != _sent.get("relics") or shared != pad.shared_bundles:
		_sent["relics"] = relics
		for c in relics:
			_crystal_face(str(c.get("id", "")))
		pad.set_relics(relics, shared)


func _pin_repair(key: String) -> void:
	world.RelicGuide.pin(world, key)
	_sync_relics()
	if world._flag(world.RelicGuide.PIN + key):
		pad.job_index = 0
	world._save_game()


# The journal (main.gd journal(): [title, [lines], done]) as the datapad's requests.
func _jobs() -> Array:
	var out: Array = []
	for entry in world.journal():
		var title: String = entry[0]
		var lines: Array = entry[1]
		var done: bool = entry[2]
		var who: Array = QUEST_GIVER.get(title, world.space_quest_giver(title))     # space quests (2 Dec) name their own
		var info: Dictionary = entry[3] if entry.size() > 3 and entry[3] is Dictionary else {}
		if info.has("giver"):
			who = [info.giver, info.place]
		elif title == "The Shepherd of Storms" and world._flag("storm_ends"):
			who = ["Shepherd", "Precursor Sanctum"]
		_giver_face(str(who[0]))
		var objective: String = "Done" if done else str(lines[1] if lines.size() > 1 else lines[0])
		out.append([title, who[0], str(lines[0]), objective, "", {"place": who[1], "lines": lines, "done": done}.merged(info)])
	return out


# A journal entry's face ("p_<who>"): a resident's portrait, or a Custodian's crystal (art/portrait_<who>.png).
func _giver_face(who: String) -> void:
	if portrait_key(who) != "":
		return
	var path := "res://art/portrait_%s.png" % who.to_lower()
	if not ResourceLoader.exists(path):
		return
	var face: Texture2D = _small_portrait(load(path))
	if face != null:
		pad.extra_textures["p_" + who] = face


# ---------------------------------------------------------------- the Map page: the sector you are in
# The level's own baked floor and walls, shrunk to fit, with its labelled places and doorways numbered,
# the residents who are there, and you (22 Nov). Built once per level; the dots move as people do.
const SECTOR_BOX := Vector2(364, 200)     # the datapad's map frame, in its own pixels
const SECTOR_MARGIN := 24.0               # world units of ground kept round the deck
const SECTOR_SHARP := 2.0                 # the picture is made at twice that, so it stays crisp
var _sector_area := ""
var _sector_marks: Array = []  # fixed doors and ladders, never a discovered shaft
var _sector_title := ""
var _sector_tiles_to_map := 1.0          # datapad pixels per world unit
var _sector_origin := Vector2.ZERO       # the world point at the picture's top left corner


func _local_floor() -> Dictionary:
	# In co-op the actor can temporarily be the other traveller. The map
	# and caption always describe the floor on this screen.
	if world.me != null and int(world.me.cav_floor)>0:
		var floor_data: Dictionary = world.cav_floors.get(int(world.me.cav_floor),{})
		if str(floor_data.get("key",""))==str(world.current_area):
			return floor_data
	return {}


func _floor_label() -> String:
	if _local_floor().is_empty():
		return ""
	var n := int(world.me.cav_floor)
	return "Leg %d" % (n-world.SUN_BASE) if n>world.SUN_BASE else "Floor %d" % n


func _sector_refresh() -> void:
	var area: String = str(world.current_area)
	var data: Dictionary = MapDataRef.AREAS.get(area, {})
	if data.is_empty():
		return
	var rows: Array = data["floor"]
	var cols: int = str(rows[0]).length()
	var world_size := Vector2(cols * 16, rows.size() * 16)
	if area != _sector_area:
		_sector_area = area
		var title := str(data.get("title", area))
		var key := str(data.get("lunar", MapDataRef.LUNAR_AREAS.get(title, area)))
		var img := _sector_picture(key, rows, data["obj"], area)
		# leave out the empty ground round a deck, so the deck itself fills the frame
		var k: float = img.get_width() / world_size.x
		var used := img.get_used_rect().grow(roundi(SECTOR_MARGIN * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		_sector_origin = Vector2(used.position) / k
		world_size = Vector2(used.size) / k
		var fit: float = minf(SECTOR_BOX.x / world_size.x, SECTOR_BOX.y / world_size.y)
		var shown := (world_size * fit).floor().max(Vector2.ONE)
		img = _shrunk(img.get_region(used), Vector2i((shown * SECTOR_SHARP).floor()))
		pad.extra_textures["sector_map"] = ImageTexture.create_from_image(img)
		# Keep layout variants (mirrored, rock, steam) out of the chart title.
		if (area.begins_with("cav_") or area.begins_with("sun_")) and not data.zones.is_empty():
			title = str(data.zones[0][0])
		_sector_title = title
		pad.sector_size = shown
		_sector_tiles_to_map = fit
		var marks: Array = []
		for m in MapDataRef.MAP_MARKS:
			if str(m[1]) == area:
				_add_mark(marks, (Vector2(float(m[2]) * 16 + 8, float(m[3]) * 16 + 8) - _sector_origin) * fit, str(m[4]))
		for e in MapDataRef.ENTRANCES:
			if str(e[0]) == area:
				_add_mark(marks, (Vector2(float(e[1]) * 16 + 8, float(e[2]) * 16 + 8) - _sector_origin) * fit, str(e[7]))
		# the ways out to other levels (lifts, airlocks, ramps), named for where they lead
		for w in data.get("warps", []):
			var to: Dictionary = MapDataRef.AREAS.get(str(w[2]), {})
			var at := (Vector2(float(w[0]) * 16 + 8, float(w[1]) * 16 + 8) - _sector_origin) * fit
			var taken := false
			for m in marks:
				if (m[0] as Vector2).distance_to(at) < 6.0:
					taken = true
			if not taken and not to.is_empty():
				_add_mark(marks, at, "To " + str(to.get("title", w[2])))
		# Use the actual interaction point, not the adjacent spawn tile.
		for point in MapDataRef.THINGS:
			if point[0]=="cav_up" and point[3]==area:
				var exit_at := Vector2(point[4][0],point[4][1])
				_add_mark(marks,(exit_at-_sector_origin)*fit,str(point[1]))
		_sector_marks = marks
		pad.sector_panel.reset()
	# A revisited layout may have a different floor number and a new,
	# undiscovered route. Never put the previous floor's shaft on the chart.
	var floor_data := _local_floor()
	var route_label := _floor_label()
	pad.sector_title = _sector_title + ("  /  "+route_label if route_label!="" else "")
	pad.sector_marks = _sector_marks.duplicate()
	if floor_data.get("shaft",false):
		var at: Vector2i = floor_data["shaft_at"]
		if at.x>=0 and at.y>=0:
			var name := "The way on" if int(world.me.cav_floor)>world.SUN_BASE else "Shaft down"
			_add_mark(pad.sector_marks, (Vector2(at*16)+Vector2(8,8)-_sector_origin)*_sector_tiles_to_map, name)
	var here: Vector2i = world.player_tile()
	pad.sector_you = (Vector2(here.x * 16 + 8, here.y * 16 + 8) - _sector_origin) * _sector_tiles_to_map
	var people: Array = []
	for r in world.residents:
		if str(r.area) == area and not r.away:
			people.append([(Vector2(r.tile.x * 16 + 8, r.tile.y * 16 + 8) - _sector_origin) * _sector_tiles_to_map, str(r.who)])
	# the hotel's guests too, in gold (30 Nov)
	for g in world.hotel.people.on_map(area):
		people.append([((g[0] as Vector2) - _sector_origin) * _sector_tiles_to_map, str(g[1]), "guest"])
	pad.sector_people = people
	# Travellers and forage can change index between visits.
	if pad.sector_panel.layer != 0:
		pad.sector_panel.reset()
	# (30 Nov) whose each place is, and whether they're in now, for the Map page's hover cards
	var open := {}
	for label in MARK_KEEPER:
		var k: String = MARK_KEEPER[label]
		open[label] = [k, world._in_shop(k) if world.SHOP_AT.has(k) else world._at_workplace(k)]
	pad.sector_open = open
	# Wren's Trailblazer perk: the forage that's ready to pick, as small green dots
	var forage: Array = []
	if world._flag("perk_trailblazer"):
		for t in world.things:
			if str(t.get("kind", "")) == "forage" and str(t.get("area", "")) == area \
					and int(world.forage_taken.get(world._forage_key(t), -1)) != int(world.day):
				var nm: String = str(t["name"])
				var label: String = str(ItemData.ITEMS[nm]["name"]) if ItemData.ITEMS.has(nm) else nm
				forage.append([((t["pos"] as Vector2) - _sector_origin) * _sector_tiles_to_map, label])
	# Artie's 4, Junior Scout Reports (10 Dec): the scouts' reports mark the rare veins and caches still uncut where
	# you are (the caverns, the Glare), as gold dots
	if world._flag("perk_junior_scout_reports"):
		for f in scout_finds(world, area):
			forage.append([((f[0] as Vector2) - _sector_origin) * _sector_tiles_to_map, "Scouts' report: " + str(f[1]), "rare"])
	pad.sector_forage = forage


# What the Junior Scouts mark: [position, name] for each rare vein or cache not yet cut out in the area.
const SCOUT_VALUE := 40           # a vein worth this much a piece is a rare find (gems), and so is a geode
const SCOUT_RARE := ["gold_ore", "titanium_ore", "lithium_salts", "cobalt_60", "basalt_core", "precursor_ore"]   # ore is cheap since the 10 Dec economy pass
static func scout_finds(w, area: String) -> Array:
	var out: Array = []
	for t in w.things:
		if str(t.get("kind", "")) != "ore" or str(t.get("area", "")) != area or not t.has("node"):
			continue
		var idx: int = int(t["node"])
		if idx < 0 or idx >= w.ore_nodes.size() or int(w.ore_nodes[idx].get("hits", 0)) <= 0:
			continue
		var item: String = str(w.ore_nodes[idx]["item"])
		if item in ["geode", "sun_cache"] or item in SCOUT_RARE or ShopData.value(item) >= SCOUT_VALUE:
			out.append([t["pos"], str(t["name"])])
	return out


# The places on the map that are somebody's: the Map page's cards say who and whether they're in.
const MARK_KEEPER := {"Bram's supplies": "Bram", "Sesska's textiles": "Sesska", "Rusk's bar": "Rusk",
	"Tobbin's workshop": "Tobbin", "Armoury": "Ix'ali", "Medbay": "Maren", "Mess hall": "Jasper",
	"Engineering bay": "Tikka", "Library": "Owen", "Iron bay": "Job"}


# One label per place: a doorway and a map mark with the same name, or two ends of one wide door, once.
func _add_mark(marks: Array, at: Vector2, label: String) -> void:
	for m in marks:
		if str(m[1]) == label and (m[0] as Vector2).distance_to(at) < 24.0:
			return
	marks.append([at, label])


func _sector_picture(key: String, rows: Array, objs: Array, area := "") -> Image:
	var floor_path := "res://art/lunar/floor_%s.png" % key
	if ResourceLoader.exists(floor_path):
		var img: Image = _plain(load(floor_path))
		var walls_path := "res://art/lunar/walls_%s.png" % key
		if ResourceLoader.exists(walls_path):
			var walls: Image = _plain(load(walls_path))
			if walls.get_size() != img.get_size():
				walls.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_NEAREST)
			img.blend_rect(walls, Rect2i(Vector2i.ZERO, walls.get_size()), Vector2i.ZERO)
		# the shop and home fronts are their own pictures, not part of the baked walls
		for e in MapDataRef.ENTRANCES:
			if str(e[0]) == area:
				var front = PortalScript.new()
				front.setup(e)
				front.stamp(img, img.get_width() / (str(rows[0]).length() * 16.0))
				front.free()
		return img
	# No baked picture: draw the tiles plainly (walls dark, furniture mid, floor light).
	var tiles := Image.create(str(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var frow: String = rows[y]
		var orow: String = objs[y] if y < objs.size() else ""
		for x in frow.length():
			var c := Color("d8d2c2")
			if MapDataRef.SOLID_FLOOR.contains(frow[x]):
				c = Color("3a3f3a")
			elif x < orow.length() and orow[x] != " " and not MapDataRef.OPEN_OBJ.contains(orow[x]):
				c = Color("9a9484")
			tiles.set_pixel(x, y, c)
	return tiles


# A picture made smaller by halves first, so a big deck shrinks evenly instead of skipping rows.
func _shrunk(img: Image, px: Vector2i) -> Image:
	if px.x > img.get_width():
		img.resize(px.x, px.y, Image.INTERPOLATE_NEAREST)
		return img
	while img.get_width() >= px.x * 2 and img.get_height() >= px.y * 2:
		img.shrink_x2()
	img.resize(px.x, px.y, Image.INTERPOLATE_BILINEAR)
	return img


# An item's icon as a plain white shape, for the datapad's tinted side-tab icons.
func _silhouette(index: int) -> Texture2D:
	var img: Image = _plain(world.items_tex)
	var cell: int = img.get_height()
	var out: Image = img.get_region(Rect2i(index * cell, 0, cell, cell))
	for y in cell:
		for x in cell:
			var a: float = out.get_pixel(x, y).a
			out.set_pixel(x, y, Color(1, 1, 1, 1.0 if a > 0.5 else 0.0))
	return ImageTexture.create_from_image(out)


# The Skills tab (30 Nov): each skill's level and experience toward the next (scripts/skill_data.gd).
func _skills() -> Array:
	var out: Array = []
	for sk in SkillDataRef.ORDER:
		var info: Dictionary = SkillDataRef.SKILLS[sk]
		var xp: int = int(world.skill_xp.get(sk, 0))
		var lvl: int = SkillDataRef.level(xp)
		var prev: int = 0 if lvl == 0 else int(SkillDataRef.LEVELS[lvl - 1])
		var desc: String = str(info["desc"])
		var into: int
		var goal: int
		if lvl >= SkillDataRef.MAX_LEVEL:
			into = 1
			goal = 1
			desc += " Mastered."
		else:
			into = xp - prev
			goal = int(SkillDataRef.LEVELS[lvl]) - prev
		var own: String = str(info.get("pad_icon", ""))
		# (30 Nov) the perks chosen at 5 and 10 ([name, what it does]), and a choice waiting (5 or 10, or 0)
		var perks: Array = []
		for id in world.skill_perks.get(sk, []):
			perks.append(SkillDataRef.PERK.get(str(id), [str(id), ""]))
		var waiting: Array = world.pending_perk_for(sk)
		out.append({"icon": own if own != "" else "i_skill_" + sk, "name": str(info["name"]), "level": lvl, "xp": into, "goal": goal,
			"description": desc, "id": sk, "perks": perks, "pending": int(waiting[1]) if not waiting.is_empty() else 0,
			"total": xp})
	return out


# The Fish page (30 Nov): every fish that bites somewhere, in the order the waters list them (scripts/fishing.gd FISH),
# with how many you've caught, where and when it bites, its fight and its description.
const WATER_NAMES := {"pond": "the agri and East Dome ponds", "lake": "the underground lake",
	"stream": "Everlight's streams and Timber Reach", "upper": "the Upper Lake"}
const WHEN_NAMES := {"": "Any time", "night": "At night (8 pm to 6 am)", "deep": "Any time, in deep open water",
	"warm": "Spring and summer", "cold": "Autumn and winter"}


# Owen's Lore Compendium (10 Dec): [id, title, found, where, text] for every codex, in scripts/codex_data.gd order.
func _lore_log() -> Array:
	var CodexRef = load("res://scripts/codex_data.gd")
	var out: Array = []
	for id in CodexRef.ORDER:
		var c: Dictionary = CodexRef.CODEXES[id]
		out.append([id, str(c["title"]), world.codexes_found.has(id), str(c["where"]), str(c["text"])])
	return out


func _fish_log() -> Array:
	var FishingRef = load("res://scripts/fishing.gd")
	var order: Array = []
	var where: Dictionary = {}
	var when: Dictionary = {}
	for water in FishingRef.FISH:
		for f in FishingRef.FISH[water]:
			var id: String = str(f[0])
			if not ItemData.ITEMS.has(id):
				continue
			if not where.has(id):
				order.append(id)
				where[id] = []
				when[id] = []
			var place: String = str(WATER_NAMES.get(water, water))
			if not (where[id] as Array).has(place):
				where[id].append(place)
			var w: String = str(WHEN_NAMES.get(str(f[2]), str(f[2])))
			if not (when[id] as Array).has(w):
				when[id].append(w)
	var out: Array = []
	for id in order:
		var info: Dictionary = ItemData.ITEMS[id]
		var places: String = ", ".join(where[id])
		out.append([id, str(info["name"]), int(world.fish_caught.get(id, 0)), places.substr(0, 1).to_upper() + places.substr(1),
			"; ".join(when[id]), int(info.get("fish", 1)), str(info.get("desc", ""))])
	return out


func _plain(tex: Texture2D) -> Image:
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _inventory_stats() -> void:
	var lv := 0
	for sk in SkillDataRef.ORDER:
		lv += int(world.skill_level(sk))
	var eats := {}
	for id in world.items:
		if str(ItemData.ITEMS.get(id, {}).get("use", "")) == "eat":
			eats[str(id)] = true
	pad.player_stats = {"hearts": int(world._max_hp()), "energy": int(world._max_energy()),
		"defence": int(world.shops.defence()) if world.shops != null else 0, "skills": lv, "eats": eats}


func _on_menu_changed(page_name: String) -> void:
	if page_name == "Field book":
		pad.notebook.info = world.field_book.summary(world)
		pad.refresh()
	if page_name == "Map":
		_sector_refresh()
		pad.refresh()
	if page_name == "Inventory":
		_inventory_stats()
	if page_name in ["Crew", "Journal", "Inventory", "Map"]:
		pad.crew = _crew()
		pad.known_gifts = _known_gifts()   # what you've learned of their tastes (main.gd gift_tastes_known)
		if page_name == "Crew":
			# show_page composes the page before asking for the latest residents.
			pad.refresh()
	if page_name == "System":
		pad.volumes = world.volumes.duplicate()
		pad.refresh()
	if page_name == "Skills":
		pad.skills = _skills()
		pad.refresh()
	if page_name in ["Journal", "Inventory", "Fish"]:
		# A pinned bundle, or a job finishing, can change every row index.
		var followed := str(pad.jobs[pad.tracked][0]) if pad.tracked >= 0 and pad.tracked < pad.jobs.size() else ""
		pad.tracked = -1
		pad.jobs = _jobs()        # the Quests page counts what you carry now (30 Nov: it showed 0 of 3 ore you had)
		for i in pad.jobs.size():
			if pad.jobs[i][0] == followed and not pad._job_done(pad.jobs[i]):
				pad.tracked = i
				break
		if page_name == "Journal":
			pad.refresh()
	if page_name in ["Lore", "Inventory", "Fish"]:
		pad.lore_open = world._flag("perk_library_lore_compendium")     # Owen's 8 (10 Dec)
		pad.set_lore_log(_lore_log())
		if page_name == "Lore":
			pad.refresh()
	if page_name in ["Fish", "Inventory"]:
		pad.set_fish_log(_fish_log())
		if world.player != null and world.player.has_method("front_sheet"):
			set_player_picture(world.player.front_sheet())
		pad.refresh()
	if page_name == "Relics":
		_sync_relics()
		world.sfx("reliquary_open", 1.0, -2.0)        # the Reliquary's own shimmer (30 Nov)
	if page_name == "Journal":
		world.sfx("page_turn", randf_range(0.96, 1.04), -2.0)      # the journal opens like a book
	elif page_name != "HUD":
		world.sfx("click")


# The datapad's own little sounds (25 Nov, tools/cozy_sfx.py): page ticks, picking up and putting down in the bag,
# hotbar slots, choosing things in a list. Each a touch quieter than a page change, with a little pitch wobble.
const UI_SOUND_DB := {"page_tick": -3.0, "inv_pick": -2.0, "inv_drop": -2.0, "hotbar": -4.0, "ui_select": -5.0, "click": -2.0,
		"type_tick": -12.0, "coin": -5.0, "recipe_new": -3.0, "money_tally": -6.0}     # the day summary's tally (30 Nov)
func _on_field_note(pitch: float) -> void:
	world.sfx("relic_place", pitch, -5.0)


func _on_ui_sound(sound_name: String) -> void:
	world.sfx(sound_name, randf_range(0.97, 1.03), float(UI_SOUND_DB.get(sound_name, -3.0)))


func _on_item_used(id: String) -> void:
	var info: Dictionary = ItemData.ITEMS.get(id, {})
	if str(info.get("use", "")) == "eat":
		pad.show_page("HUD")
		world._eat(id)
	else:
		pad.notify_player("Put it on a quick slot, then press Space to use it")


func _on_craft(index: int) -> void:
	if index < 0 or index >= ItemData.RECIPES.size():
		return
	if world.craft(index):
		var makes: String = ItemData.RECIPES[index]["makes"]
		pad.notify_player("Made: " + str(ItemData.ITEMS[makes]["name"]))


# The datapad pins an item to a quick slot or picks a slot. In the game each item sits in exactly one slot,
# so a pinned item swaps places with whatever was in that slot.
func _on_hotbar_changed(wanted: Array, active: int) -> void:
	world.selected = clampi(active, 0, 7)
	for i in mini(8, wanted.size()):
		var want: String = str(wanted[i]) if wanted[i] != null else ""
		if want == "" or str(world.slots[i]) == want:
			continue
		var j: int = world.slots.find(want)
		if j != -1:
			world.swap_slots(i, j)
	_sent.erase("bag")


# ---------------------------------------------------------------- the shipping crate's screen (30 Nov)
func open_shipping() -> void:
	if pad == null:
		return
	world.sfx("chest_open" if world.sounds.has("chest_open") else "click")
	pad.show_shipping(world._shipping_value(), str(world.ship_last[0]), int(world.ship_last[1]), _ship_prices())


func _ship_prices() -> Dictionary:
	var out := {}
	for id in world.items:
		var each: int = world.ship_each(str(id))      # with the skill perks
		if each > 0:
			out[str(id)] = each
	return out


func _on_ship_action(action: String) -> void:
	if action.begins_with("ship/"):
		world.ship_slot(int(action.get_slice("/", 1)))
	elif action == "undo":
		world.unship_last()
	elif action == "all":
		world._ship_all()
	_sent.erase("bag")
	pad.set_shipping(world._shipping_value(), str(world.ship_last[0]), int(world.ship_last[1]), _ship_prices())


# An item moved in the bag (picked up and put down on the Inventory page).
func _on_slots_swapped(a: int, b: int) -> void:
	if a >= 0 and b >= 0 and a < world.slots.size() and b < world.slots.size():
		world.swap_slots(a, b)
	_sent.erase("bag")


func _on_recap_closed() -> void:
	world.ui.recap_open = false
	world.recap_closed()
	offer_perk()


# A perk choice waiting (a skill reached 5 or 10): the choice page, after the day summary or from the Skills tab.
func offer_perk(skill: String = "") -> void:
	var p: Array = world.pending_perk() if skill == "" else world.pending_perk_for(skill)
	if p.is_empty() or pad == null:
		return
	var sk: String = str(p[0])
	var tier: int = int(p[1])
	var opts: Array = []
	for id in SkillDataRef.perk_options(sk, tier, world.skill_perks.get(sk, [])):
		opts.append([str(id), str(SkillDataRef.PERK[id][0]), str(SkillDataRef.PERK[id][1])])
	var info: Dictionary = SkillDataRef.SKILLS[sk]
	var own: String = str(info.get("pad_icon", ""))
	pad.show_perk_choice({"skill": sk, "name": str(info["name"]), "level": tier, "icon": own if own != "" else "i_skill_" + sk,
		"options": opts})


func _on_perk_chosen(skill: String, id: String) -> void:
	world.choose_perk(skill, id)
	pad.skills = _skills()
	if not world.pending_perk().is_empty():
		offer_perk()                      # another waiting (two skills crossed a line the same day)
	else:
		pad.show_page(str(pad._return_page))     # back to the Skills tab, or the game


func _on_emote(id: String) -> void:
	if world.player != null and world.player.has_method("show_emote"):
		world.player.show_emote(StringName(id), true)


func _on_discard(id: String, amount: int) -> void:
	var info: Dictionary = ItemData.ITEMS.get(id, {})
	if str(info.get("use", "")) in ["mine", "weapon"]:
		pad.notify_player("You can't throw that away")
		return
	world._give(id, -amount)
	pad.notify_player("Discarded %d %s" % [amount, str(info.get("name", id)).to_lower()])


func _on_quit(desktop: bool) -> void:
	world.link.end_session(desktop)


# Relics uses transparent emblems from the two central Aseprite layers.
# Opening the list should never load all six animated portraits.
func _crystal_face(cid: String) -> void:
	var key := "crystal_" + cid
	if cid == "" or pad.extra_textures.has(key):
		return
	pad.custodian_total = CustodianDataRef.ORDER.size()
	var path := "res://art/lunar/custodians/mark_%s.png" % cid
	if ResourceLoader.exists(path):
		pad.extra_textures[key] = load(path)

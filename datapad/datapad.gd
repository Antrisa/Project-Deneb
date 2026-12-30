extends Control

signal item_used(item_id: String)
signal craft_requested(recipe_index: int)
signal purchase_requested(item_id: String, unit_price: int)
# Echo Landing shops (23 Nov): a button on the Shop page was pressed; action is "<verb>/<key>" (scripts/shops.gd).
signal shop_action(action: String)
signal hotbar_changed(slots: Array, selected_slot: int)
signal menu_changed(page_name: String)
signal setting_changed(setting: String, enabled: bool)
signal dialogue_advanced
signal recap_closed
signal journal_tracked(index: int)
signal repair_pinned(key: String)
signal field_note(pitch: float)
signal sounding_note(notch: int)
signal sounding_recorded(level: int)
signal emote_selected(id: String)
signal equipment_changed(slots: Dictionary)
signal armour_visibility_changed(hidden: bool)
signal discard_requested(item_id: String, amount: int)
signal quit_requested
signal title_requested
signal resume_requested
signal slots_swapped(a: int, b: int)
signal storage_moved(item_id: String, to_chest: bool, amount: int)   # amount -1: the whole stack
# A little interface sound for a press that doesn't already make one (25 Nov): page turns, picking an item up and
# putting it down in the bag, hotbar slots, choosing things in a list. Page changes click through menu_changed.
signal ui_sound(sound_name: String)
signal ship_action(action: String)
signal volume_changed(which: String, value: float)   # the Settings page's volumes (30 Nov)
signal perk_chosen(skill: String, perk_id: String)   # the level 5 / 10 choice (30 Nov)
signal perk_offer(skill: String)                     # "Choose a perk" on the Skills tab      # the shipping crate's screen: "ship/<bag slot>", "undo", "all" (30 Nov)
signal hotbar_row(step: int)            # the hotbar's row button: show the next (1) or last (-1) row of the pack
signal calendar_turn(offset: int)     # the calendar's < Today > buttons: a season back (-1), on (1), or today's (0)

const Art = preload("res://datapad/art.gd")
const Sample = preload("res://datapad/catalog.gd")
const PixelGrid = preload("res://ui/pixel_grid.gd")
const INK := "#373b36"
const MUTED := "#595e55"
const RULE := "#cbc7ba"
const IVORY := "#fffdf7"
const PAPER := "#f7f6f0"
const OCHRE := "#a45736"
const ORANGE := "#ac5c36"
const APRICOT := "#deaa80"
const DARK := "#363d36"
const TEAL := "#69877d"
const TABS := ["Inventory","Crafting","Skills","Crew","Map","Journal","System"]
const TAB_LINERS := {"Inventory":"inventory_liner","Crafting":"page_liner","Skills":"page_liner","Crew":"page_liner","Map":"mod_navigation","Journal":"page_liner","System":"mod_preferences","Relics":"mod_custodians","Fish":"page_liner","Lore":"page_liner"}
const TAB_NAMES := ["Inventory","Crafting","Skills","Residents","Map","Quests","Settings"]
const TAB_ICONS := ["inventory","craft","skills","crew","map","journal","system"]
# Weapons and tools live on the quick slots (the hotbar), so the gear page has no slots for them (22 Nov).
# Echo Landing (23 Nov): armour on the left (head, body, boots), clothes that show over it on the right (hat,
# outfit), two rings and the laser parts below. Wearables are in scripts/shop_data.gd WEAR.
const GEAR_SLOTS := [
	["head","Head","head","Head armour"],["armor","Armour","armor","Body armour"],["boots","Boots","boots","Boots"],
	["hat","Hat","hat","Hat or scarf"],["outfit","Outfit","outfit","Outfit"],
	["ring1","Ring","ring","Ring"],["ring2","Ring","ring","Ring"],      # two ring slots, as in Stardew (2 Dec)
	["lens","Lens","lens","Laser lens"],["power","Power pack","power","Laser power pack"]]
var gear_types: Dictionary = Sample.GEAR_TYPES.duplicate()
var equipment: Dictionary = {}
var armour_hidden := false
var crops_shipped := 0
var straw_hat_target := 0
var player_sprite := "player_front"
var skills: Array = Sample.SKILLS.duplicate(true)
var skill_index := 0
var custodians: Array = []     # the Custodians you've found and their bundles (main.gd reliquary_list, by the bridge)
var relic_index := 0
var relic_detail := -1
var shared_bundles := false
var notebook = preload("res://datapad/field_panel.gd").new()
var sounder = preload("res://datapad/sounding_panel.gd").new()
var fish_log: Array = []                 # the Fish page (30 Nov): [id, name, caught, where, when, fight, desc]
var fish_index := 0
var lore_log: Array = []                 # the Lore page (10 Dec): [id, title, found, where, text]
var lore_index := 0
var lore_open := false                   # Owen's 8, the Library Lore Compendium: the Lore side tab works
var _lore_parent := "Inventory"
var _fish_parent := "Inventory"
var bundle_index := 0
var _relic_parent := "Inventory"
var _overlay := ""
var _overlay_id := ""
var _choice_page := 0
var _pressed_item := ""

var catalog: Dictionary = Sample.ITEMS.duplicate(true)
var recipes: Array = Sample.RECIPES.duplicate(true)
var crew: Array = Sample.CREW.duplicate(true)
var jobs: Array = Sample.JOBS.duplicate(true)
var places: Array = Sample.PLACES.duplicate(true)
var item_counts: Dictionary = {}
var item_bars: Dictionary = {}     # item id -> 0..1: how much is left in it (the watering can's water), drawn on its hotbar slot
var hotbar: Array = ["","","","","","","",""]
var active_slot := 0
var health := 10
var max_health := 100
var base_health := 100      # the starting max (main.gd MAX_HP, MAX_ENERGY): the HUD bars grow past these (11 Dec)
var base_energy := 270
var energy := 100
var max_energy := 100
var station_scrip := 0:
	set(value):
		station_scrip = value
		if is_node_ready():
			refresh()
var minutes := 610
var calendar_day := 6
var season := "Spring"
var weekday := ""          # "Mon".."Sun", shown on the clock beside the date (25 Nov)
var location_name := "Engineering"
var zone_caption := ""
var repairs_done := 0
var repairs_total := 0
var page := "HUD"
var bag_filter := "All"
var item_selection := ""
# The Perks tab (24 Nov 2026, scripts/perk_data.gd): perks and keepsakes you have, set by the game:
# [[texture id, name, "Perk" or "Keepsake", who gave it, what it does, whether it works yet], ...]
var perks: Array = []
var perk_selection := ""
var recipe_filter := "All"
var material_page := 0
var nearby_crafting_stations: Variant = null
var produce_items: Array = ["berry"]
var known_gifts: Dictionary = {}
var gift_page := 0
var control_scheme := "Keys"
var _map_parent := "HUD"
var recipe_index := 0
var place_index := 1
# The sector map (the level you are on), set by the game: its picture is extra_textures["sector_map"].
var sector_title := ""
var sector_size := Vector2.ZERO          # the picture's size here, in datapad pixels
var sector_marks: Array = []             # [position on the picture, label]
var sector_people: Array = []            # [position, name]
var sector_forage: Array = []            # [position, item name]: ripe forage, with Wren's Trailblazer perk
var sector_open: Dictionary = {}         # place label -> [whose it is, in now] (30 Nov: the Map page's cards)
var sector_you := Vector2(-1, -1)
var sector_panel := preload("res://datapad/sector_panel.gd").new()
var crew_index := 0
var job_index := 0
var tracked := -1
@export var hud_use_shortcut := false
var hints := true
var scenery := true
var bag_page := 0
var inventory_capacity := 24
# The bag as the game keeps it (main.gd slots): which item is in each slot, the first 8 being the quick
# slots. Click an item to pick it up, click another slot to put it there (swapping), as in Stardew.
var bag_slots: Array = []
var _held := -1              # the bag slot whose item is being carried by the pointer (-1: none)
var _mouse_ui := Vector2.ZERO
# Echo Landing shops (23 Nov): tabs of rows, filled by scripts/shops.gd. Each tab is [name, rows]; each row is
# [icon id, title, subtitle, price text, buttons], each button [action, label, enabled].
var shop_tabs: Array = []
# Echo Landing (24 Nov): who runs the shop, shown beside the tabs: a face id (extra_textures "p_<who>") and a line.
var shop_portrait := ""
var shop_greeting := ""
# Echo Landing (24 Nov): the hotel's night for the day summary (scripts/hotel.gd last_night), or {} for none.
var recap_hotel: Dictionary = {}
var recap_straw_hat := false
var shop_tab := 0
# A chest you built (23 Nov): the Storage page lists your bag and the chest side by side, four rows a page;
# Store / Take move a whole stack across (main.gd chest_move).
var storage_name := ""
var storage_chest: Array = []     # [[item id, count], ...]
var storage_bag: Array = []
var storage_page_bag := 0
var storage_page_chest := 0
var shop_page := 0
var shop_name := "Station supplies"
var dialogue: Dictionary = {}
# Echo Landing (24 Nov): the game's talk box, drawn in the datapad's style by a second datapad that shows nothing
# else (scripts/dialogue_box.gd sets it): {"speaker", "text", "shown" (characters typed so far), "portrait" (a
# texture key), "frame", "frames", "options" (choices listed inside the box), "at" (the highlighted one), "top"
# (the box at the top of the screen, so it doesn't hide the people in a scene), "done" (the line is all typed)}.
var talk: Dictionary = {}
var hud_hidden := false        # the HUD isn't drawn: the talk box's own datapad, and the HUD during cutscenes
var _talk_rows: Array = []     # each listed choice's rectangle, in UI pixels, for the mouse
var recap: Dictionary = {}
var _toast := ""
var _toast_seconds := 0.0
var _layout := Transform2D.IDENTITY
var _bounds := Rect2i(0, 0, 768, 432)
var _target := SubViewport.new()
var _raster := Node2D.new()
var _focus_id := ""
var _hover_id := ""
var _focus_by_page := {}
var _overlay_return := ""
var _pointer_active := false
var _focus_moved := false
var _controls_view := "Keys"
var _return_page := "HUD"
var commands: Array = []
var hits: Array = []
# Every pair of Prev / Next buttons drawn this refresh (25 Nov): their name ("crew_pages", "bag", "materials"...)
# and the rectangle the pair covers, so the mouse wheel can page whichever list it is over.
var _pagers := {}
var extra_textures: Dictionary = {}
# Echo Landing: text is drawn with a real font at the screen's own pixel size, so it stays sharp. The pack's
# bitmap fonts were smoothed at 7 to 9 pixels tall and looked fuzzy once enlarged. Use the micro bitmap
# at integer scales only. Sizes and baselines (UI pixels) match each bitmap font's capital
# height and baseline, and each glyph is centred in the bitmap font's advance, so every layout measurement
# (_width, _wrap_lines) still holds.
const TEXT_SIZE := {"label": 11.2, "body": 12.6, "strong": 14.0, "mid": 18.2, "title": 25.2, "clock": 21.0}
const TEXT_BASE := {"label": 12, "body": 14, "strong": 15, "mid": 20, "title": 27, "clock": 20}
const TEXT_BOLD := ["strong", "title", "clock"]
var _px := 1.0                 # screen pixels per UI pixel; the off-screen picture is drawn at this size
var _font: Font
var _font_bold: Font
const EMOTES := ["surprise","question","love","joy","sad","frustrated","hello","ready","no","wait","help","follow","cute"]
var _system_parent := "HUD"
var session_role := ""
# The station calendar (Echo Landing, 29 Nov), filled by scripts/datapad_bridge.gd open_calendar(): {"season",
# "year", "first" (the weekday, 0 Monday, of its day 1), "length", "today" (today's date in it, or 0), "days": date
# -> {"heads": [texture ids], "festival": bool, "sky": bool, "lines": [what's on]}}. Point at a day for its lines.
var calendar: Dictionary = {}
var cal_pick := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Compose all bitmap glyphs, strokes and thumbnail resizes on the same native grid.
	_target.disable_3d = true
	_target.transparent_bg = true
	_target.gui_disable_input = true
	_target.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_target)
	_target.add_child(_raster)
	_raster.draw.connect(_paint_native)
	_font = ThemeDB.fallback_font
	var bold := FontVariation.new()
	bold.base_font = _font
	bold.variation_embolden = 0.6
	_font_bold = bold
	var composite := CanvasItemMaterial.new()
	composite.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = composite
	resized.connect(refresh)
	get_viewport().size_changed.connect(refresh)
	refresh()

func set_vitals(hp: int, hp_max: int, charge: int, charge_max: int) -> void:
	max_health = maxi(1,hp_max)
	health = clampi(hp,0,max_health)
	max_energy = maxi(1,charge_max)
	energy = clampi(charge,0,max_energy)
	refresh()

func set_clock(total_minutes: int, day: int, season_name: String, day_of_week: String = "") -> void:
	minutes = posmod(total_minutes,1440)
	calendar_day = maxi(1,day)
	season = season_name
	weekday = day_of_week
	refresh()

func set_inventory(counts: Dictionary, slots: Array, selected: int = 0) -> void:
	item_counts = counts.duplicate()     # (worn gear isn't in these: it leaves the bag when put on, 6 Dec)
	hotbar = slots.duplicate()
	hotbar.resize(8)
	for i in 8:
		if hotbar[i] == null or not catalog.has(hotbar[i]) or int(item_counts.get(hotbar[i],0)) <= 0:
			hotbar[i] = ""
	active_slot = clampi(selected,0,7)
	if int(item_counts.get(item_selection,0)) <= 0:
		item_selection = ""
	refresh()

func add_item_definition(id: String, name_text: String, category: String, kind: String, description: String, icon: Texture2D) -> void:
	catalog[id] = [name_text,category,kind,description]
	extra_textures[id] = icon
	refresh()

func show_page(key: String) -> void:
	key = {"Quests":"Journal","NPC relations":"Crew","Settings":"System"}.get(key,key)
	if key != "HUD" and key!="Relics" and key!="Soundings" and key!="Field book" and key!="Fish" and key!="Lore" and not key in TABS and not key in ["Shop","Storage","Recap","Dialogue","Pause","Emotes","Calendar","Shipping","Perk","Controls"]:
		return
	if key=="HUD":
		_focus_by_page.clear()
		sector_panel.reset()
	elif page!="HUD" and _focus_id!="" and _overlay=="":
		_focus_by_page[page] = _focus_id
	_overlay=""
	_overlay_return=""
	_pressed_item=""
	_held=-1
	if key!="Shop": geode_finds=[]
	if page=="Relics" and key!="Relics":
		relic_detail = -1
		_relic_mark_seen()     # the stars you've seen full stop flaring
	if key=="Relics" and page!="Relics": _rel_t=0.0
	page = key
	_focus_id = ""
	_hover_id = ""
	_focus_moved = false
	if page == "Inventory":
		_ensure_item()
	if page == "Controls":
		_controls_view = control_scheme
	refresh()
	menu_changed.emit(page)
	# The bridge fills lists during menu_changed. Choose from the finished
	# screen, never from the previous page or an empty placeholder list.
	var preferred := str(_focus_by_page.get(page,""))
	if not _focus_exists(preferred):
		preferred = _entry_focus()
	if preferred != _focus_id:
		_focus_id = preferred
		refresh()

func show_dialogue(speaker: String, message: String, portrait_key: String = "") -> void:
	_return_page = page if (page in TABS or page=="Relics" or page=="Fish" or page=="Lore") else "HUD"
	dialogue = {"speaker":speaker,"lines":_dialogue_pages(message),"index":0,"portrait":portrait_key}
	show_page("Dialogue")

func show_shop(merchant: String, tabs: Array, keep_place := false) -> void:
	if page!="Shop":
		_return_page = page if (page in TABS or page=="Relics" or page=="Fish" or page=="Lore") else "HUD"
	shop_name = merchant
	shop_tabs = tabs.duplicate(true)
	if not keep_place:
		shop_tab=0
		shop_page=0
		shop_sel=-1
		shop_qty=1
	shop_tab=clampi(shop_tab,0,maxi(0,shop_tabs.size()-1))
	shop_page=clampi(shop_page,0,maxi(0,ceili(_shop_rows().size()/float(SHOP_ROWS))-1))
	if shop_sel>=_shop_rows().size(): shop_sel=-1
	if page=="Shop": refresh()
	else: show_page("Shop")

func _shop_rows() -> Array:
	if shop_tab<0 or shop_tab>=shop_tabs.size(): return []
	return shop_tabs[shop_tab][1]

func show_storage(title: String, chest_list: Array, bag_list: Array) -> void:
	_return_page = page if (page in TABS or page=="Relics" or page=="Fish" or page=="Lore") else "HUD"
	storage_name = title
	storage_page_bag = 0
	storage_page_chest = 0
	set_storage(chest_list, bag_list)
	show_page("Storage")

func set_storage(chest_list: Array, bag_list: Array) -> void:
	storage_chest = chest_list.duplicate(true)
	storage_bag = bag_list.duplicate(true)
	storage_page_bag = clampi(storage_page_bag, 0, maxi(0, ceili(storage_bag.size()/4.0)-1))
	storage_page_chest = clampi(storage_page_chest, 0, maxi(0, ceili(storage_chest.size()/float(CHEST_COLS*CHEST_ROWS))-1))
	if page == "Storage": refresh()

var _recap_t := 0.0
# The tally (30 Nov, Zachary: "so its not static ... you see the money go up and hear sounds"): each line counts up
# in turn with a ticking sound and lands with a coin; then the total counts up and lands with a chime. A click on
# Continue while it runs shows it all at once. The hotel's stars move once the tally is done.
var _tally_t := 0.0
var _tally_tick := 0.0
const TALLY_GAP := 0.45
const TALLY_LINE := 0.4
const TALLY_TOTAL := 0.8

func _tally_start(i: int) -> float:
	return 0.3+(recap_cats.size()*TALLY_GAP+0.2 if i<0 else i*TALLY_GAP)
func _tally_dur(i: int) -> float:
	return TALLY_TOTAL if i<0 else TALLY_LINE
func _tally_end() -> float:
	return _tally_start(-1)+TALLY_TOTAL
func _tally_k(i: int) -> float:
	return clampf((_tally_t-_tally_start(i))/_tally_dur(i),0.0,1.0)
func _tally_shown(i: int, amount: int) -> int:
	return roundi(amount*(1.0-pow(1.0-_tally_k(i),3.0)))
func _recap_total() -> int:
	var total:=0
	for c in recap_cats: total+=int(c["total"])
	return total

func _recap_tick(delta: float) -> void:
	if _tally_t<_tally_end():
		var before:=_tally_t
		_tally_t+=delta
		var counting:=false
		for i in range(-1,recap_cats.size()):
			var amount:=_recap_total() if i<0 else int(recap_cats[i]["total"])
			if amount<=0: continue
			var land:=_tally_start(i)+_tally_dur(i)
			if before<land and _tally_t>=land: ui_sound.emit("recipe_new" if i<0 else "coin")
			var k:=_tally_k(i)
			if k>0.0 and k<1.0: counting=true
		if counting and _tally_t-_tally_tick>=0.07:
			_tally_tick=_tally_t
			ui_sound.emit("money_tally")
		refresh()
		return
	if recap_hotel.is_empty() or _recap_t>1.6 or recap_open<0 or recap_open>=recap_cats.size() or not bool(recap_cats[recap_open].get("hotel",false)): return
	_recap_t+=delta
	refresh()

func show_recap(day_label: String, earned: int, spent: int) -> void:
	_recap_t=0.0
	_tally_t=0.0
	_tally_tick=0.0
	recap_page=0
	recap_open=-1
	for i in recap_cats.size():
		if bool(recap_cats[i].get("hotel",false)): recap_open=i     # a hotel night: open the hotel's line
	_return_page = page if (page in TABS or page=="Relics" or page=="Fish" or page=="Lore") else "HUD"
	recap = {"day":day_label,"earned":earned,"spent":spent}
	show_page("Recap")

func notify_player(message: String) -> void:
	_toast = message
	_toast_seconds = 2.0
	refresh()

func _draw_notice() -> void:
	if page in ["Dialogue","Soundings","Field book","Relics","Recap"]:
		return
	# Above the tool tag in play. On datapad pages the spare header space
	# stays clear of the contents, buttons and navigation hints.
	var in_play := page in ["HUD","Emotes","Pause"]
	var lines := _wrap_lines(_toast,438 if in_play else 330,"label")
	var w := 0
	for line in lines:
		w = maxi(w,_width(line,"label"))
	w += 28
	var h := 8+lines.size()*16
	var x := (384 if in_play else 406)-w/2
	var y := _bounds.end.y-85-h if in_play else 36-h/2
	if page=="Emotes":
		y = 180-h
	_status_strip(x,y,w,h)
	_rect(x+5,y+5,2,h-10,HUD_GOLD)
	for i in lines.size():
		var line: String = lines[i]
		_txt(x+(w-_width(line,"label"))/2,y+4+i*16,line,"label",IVORY)

func _process(delta: float) -> void:
	if page=="Relics": _reliquary_tick(delta)
	if page=="Field book": notebook.tick(self, delta)
	if page=="Soundings": sounder.tick(self, delta)
	if page=="Shop": _geode_tick(delta)
	if page=="Recap": _recap_tick(delta)
	if _toast_seconds > 0:
		_toast_seconds -= delta
		if _toast_seconds <= 0:
			_toast = ""
			refresh()

func refresh() -> void:
	if not is_node_ready():
		return
	_layout = PixelGrid.layout(self)
	var extent := _layout.affine_inverse() * Rect2(Vector2.ZERO, size)
	var first := Vector2i(extent.position.floor())
	var last := Vector2i(extent.end.ceil())
	_bounds = Rect2i(first, (last - first).max(Vector2i.ONE))
	# At a 640 x 360 viewport the 768 x 432 layout runs at 5/6 scale.
	# Rasterize at the real pixel density so a 128 px face stays exactly 128 px.
	_px = (get_viewport_transform() * get_global_transform() * _layout).get_scale().x
	if _px <= 0.0:
		_px = 1.0
	var native := Vector2i((Vector2(_bounds.size) * _px).ceil())
	if _target.size != native:
		_target.size = native
	_raster.scale = Vector2(_px, _px)
	_raster.position = -Vector2(_bounds.position) * _px
	commands.clear()
	hits.clear()
	_pagers.clear()
	if page in ["HUD","Dialogue","Pause","Emotes"]:
		if not hud_hidden: _hud()
		if not talk.is_empty() and page == "HUD": _talk()
		if page == "Dialogue": _dialog()
		if page == "Pause": _pause_menu()
		if page == "Emotes": _emotes()
	elif page=="Field book":
		notebook.draw(self)
	elif page=="Soundings":
		sounder.draw(self)
	elif page=="Relics":
		_reliquary()             # the Custodians' own screen, not the datapad's (30 Nov)
	else:
		_shell()
		match page:
			"Inventory": _inventory()
			"Skills": _skills_page()
			"Fish": _fish_page()
			"Lore": _lore_page()
			"Crafting": _craft()
			"Map": _map_page()
			"Journal": _journal()
			"Crew": _crew()
			"System": _system()
			"Shop":
				_shop()
				if not geode_finds.is_empty(): _geode_draw()
			"Storage": _storage()
			"Recap": _recap()
			"Calendar": _calendar()
			"Shipping": _shipping()
			"Controls": _controls_page()
			"Perk": _perk_page()
	if _toast != "" and not hud_hidden and _overlay == "" and talk.is_empty():
		_draw_notice()
	if _overlay!="": _overlay_draw()
	_draw_focus()
	if page=="Inventory" and _held>=0 and _overlay=="" and _bag_item(_held)!="":
		if _pointer_active:
			_img(_bag_item(_held),int(_mouse_ui.x)-14,int(_mouse_ui.y)-14,29,29)
		else:
			_preview_move()
	if _overlay=="" and page in ["Crafting","Inventory","Crew","Shop","Shipping","Storage","Skills","Relics","Map"] and geode_finds.is_empty(): _page_tip()
	_raster.queue_redraw()
	_target.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _rect(x,y,w,h,col) -> void:
	if w>0 and h>0: commands.append(["r",int(x),int(y),int(w),int(h),col])
func _outline(x,y,w,h,col) -> void:
	_rect(x,y,w,1,col); _rect(x,y+h-1,w,1,col); _rect(x,y,1,h,col); _rect(x+w-1,y,1,h,col)
# A one-pixel inside bevel, shared by keycaps, recessed equipment slots and list rows.
func _bevel(x:int,y:int,w:int,h:int,top_left:String,bottom_right:String) -> void:
	_rect(x+1,y,w-2,1,top_left)
	_rect(x,y+1,1,h-2,top_left)
	_rect(x+1,y+h-1,w-2,1,bottom_right)
	_rect(x+w-1,y+1,1,h-2,bottom_right)

func _img(id,x,y,w,h,col="#ffffff") -> void:
	if extra_textures.has(id) and str(id).begins_with("p_"):
		# Journal, shop, and resident frames differ in shape. Give the portrait
		# the same number of screen pixels along both axes. Seat it on the sill.
		var side := maxf(1.0, floorf(minf(w, h) * _px)) / _px
		var left := _on_screen_grid(x + (w - side) / 2.0, _bounds.position.x)
		var top := _on_screen_grid(y + h - side, _bounds.position.y)
		commands.append(["i", id, left, top, side, side, col])
	elif Art.TEXTURES.has(id) or extra_textures.has(id):
		commands.append(["i",id,int(x),int(y),int(w),int(h),col])
func _txt(x,y,s,font="body",col=INK) -> void: commands.append(["t",int(x),int(y),str(s),font,col])
func _width(s: String,font: String) -> int:
	var total := 0
	for i in s.length():
		total += int(Art.FONTS[font].advance[clampi(s.unicode_at(i)-32,0,94)])
	return total
func _right(edge,y,s,font="body",col=INK) -> void: _txt(edge-_width(str(s),font),y,s,font,col)
func _wrap_lines(s: String, w: int, font: String) -> Array:
	var lines: Array = []
	for para in s.split("\n"):
		var ln := ""
		for word in para.split(" ", false):
			if ln!="" and _width(ln+" "+word,font)>w:
				lines.append(ln)
				ln=word
			else: ln=word if ln=="" else ln+" "+word
		lines.append(ln)
	return lines
func _wrap(x,y,w,s,font="body",col=INK,gap=18) -> void:
	for ln in _wrap_lines(s,w,font):
		_txt(x,y,ln,font,col)
		y+=gap
func _dialogue_pages(message: String) -> Array:
	var lines := _wrap_lines(message,410,"body")
	var pages: Array=[]
	for i in range(0,lines.size(),2):
		pages.append("\n".join(lines.slice(i,mini(i+2,lines.size()))))
	return pages
func _hit(id,x,y,w,h) -> void: hits.append([str(id),int(x),int(y),int(w),int(h)])
func _btn(id,x,y,w,h,label,primary=false,enabled=true) -> void:
	var hovered: bool = enabled and id == _hover_id
	var color := ORANGE if primary else "#f1eee7"
	if hovered: color = "#964828" if primary else "#fae2c6"
	if not enabled: color = "#e6e4de"
	_rect(x,y,w,h,color)
	if enabled:
		_outline(x,y,w,h,"#864c35" if primary else "#aa917c")
		_bevel(x+1,y+1,w-2,h-2,"#e6ac84" if primary else IVORY,"#8a4528" if primary else "#d4ccbe")
	else:
		_outline(x,y,w,h,"#d1cec5")
	var col := (IVORY if primary else INK) if enabled else MUTED
	_txt(x+(w-_width(label,"label"))/2,y+(h-16)/2,label,"label",col)
	if enabled: _hit(id,x,y,w,h)
	var sid := str(id)
	if sid.ends_with("/prev") or sid.ends_with("/next") or sid == "prev" or sid == "next":
		var name := sid.get_slice("/", 0) if sid.contains("/") else ""
		var r := Rect2(x, y, w, h)
		_pagers[name] = (_pagers[name] as Rect2).merge(r) if _pagers.has(name) else r

func _draw() -> void:
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		return
	draw_set_transform_matrix(_layout)
	draw_texture_rect(_target.get_texture(), Rect2(_bounds), false)

func _paint_native() -> void:
	for c in commands:
		match c[0]:
			"r": _raster.draw_rect(Rect2(c[1],c[2],c[3],c[4]),Color(c[5]))
			"g":
				# part of a picture: ["g", id, x, y, w, h, from x, from y, from w, from h, colour]
				var part: Texture2D=extra_textures.get(c[1],Art.TEXTURES.get(c[1]))
				if part != null:
					_raster.draw_texture_rect_region(part,Rect2(c[2],c[3],c[4],c[5]),Rect2(c[6],c[7],c[8],c[9]),Color(c[10]))
			"i":
				# Echo Landing: pictures the game registers (add_item_definition, set_player_portrait) win over the
				# pack's sample art with the same name (laser, ration, quartz), so the game's own icons show.
				var tx: Texture2D=extra_textures.get(c[1],Art.TEXTURES.get(c[1]))
				_raster.draw_texture_rect(tx,Rect2(c[2],c[3],c[4],c[5]),false,Color(c[6]))
			"l": _raster.draw_line(c[1],c[2],Color(c[3]),float(c[4]))
			"p": _raster.draw_colored_polygon(c[1],Color(c[2]))
			"t":
				var x: int=c[1]
				var value: String=c[3]
				var f: Dictionary=Art.FONTS[c[4]]
				var color:=Color(c[5])
				if c[4] == "micro" and _font != null and not is_equal_approx(_px,roundf(_px)):
					# A fractional resize can erase a stroke from a bitmap digit.
					# Typeset once at native resolution within the original advance.
					var tiny := maxi(7,roundi(8.5*_px))
					var width := roundi(_width(value,"micro")*_px)
					var natural := _font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,tiny).x
					if natural>width+2:
						tiny = maxi(7,roundi(tiny*width/natural))
						natural = _font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,tiny).x
					var origin := Vector2(roundf(x*_px+(width-natural)*0.5),roundf((c[2]+9)*_px))
					_raster.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE/_px)
					_raster.draw_string(_font,origin,value,HORIZONTAL_ALIGNMENT_LEFT,-1,tiny,color)
					_raster.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
				elif TEXT_SIZE.has(c[4]) and _font != null:
					var font: Font = _font_bold if c[4] in TEXT_BOLD else _font
					var font_size: int = maxi(1, roundi(float(TEXT_SIZE[c[4]]) * _px))
					var base_y: float = roundf((float(c[2]) + float(TEXT_BASE[c[4]])) * _px)
					_raster.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 / _px, 1.0 / _px))
					for i in value.length():
						var idx:=clampi(value.unicode_at(i)-32,0,94)
						var advance: int = int(f.advance[idx])
						if idx!=0:
							var w: float = font.get_char_size(value.unicode_at(i), font_size).x
							_raster.draw_char(font, Vector2(roundf(x * _px + (advance * _px - w) / 2.0), base_y), value[i], font_size, color)
						x+=advance
					_raster.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					var atlas: Texture2D=Art.TEXTURES["f_"+c[4]]
					for i in value.length():
						var idx:=clampi(value.unicode_at(i)-32,0,94)
						if idx!=0:
							var area:=Rect2((idx%16)*f.cw,floori(idx/16.0)*f.ch,f.cw,f.ch)
							_raster.draw_texture_rect_region(atlas,Rect2(x,c[2],f.cw,f.ch),area,color)
						x+=int(f.advance[idx])

func _period() -> String:
	if minutes < 360 or minutes >= 1200: return "night"
	if minutes < 480: return "dawn"
	if minutes < 1020: return "day"
	return "dusk"
func _time() -> String:
	var h:= floori(minutes/60.0)%12
	return "%d:%02d" % [12 if h==0 else h, floori((minutes%60)/10.0)*10]
func _ampm() -> String: return "PM" if minutes>=720 else "AM"
func _energy_color() -> String:
	if energy * 5 <= max_energy: return "#c3554a"
	if energy * 2 <= max_energy: return "#d2a138"
	return "#528666"

const VITALS_H := 68       # the vitals plate's height (its art is 60)
const VITAL_W := 119        # a vital bar's inner length at the starting max; it grows to twice that (11 Dec)
func _vital_width(maximum: int, base: int) -> int:
	return clampi(roundi(float(VITAL_W) * maximum / maxi(1,base)),VITAL_W,VITAL_W*2)
const HUD_INK := "#182235"
const HUD_FACE := "#263b4d"
const HUD_TRIM := "#628584"
const HUD_LIGHT := "#92e1ce"
const HUD_GOLD := "#ffd294"

# Edges are stepped on the same pixel grid as the copper cases.
func _status_strip(x: int, y: int, w: int, h: int) -> void:
	_rect(x+3,y+3,w-6,h-1,"#10172999")
	_rect(x+2,y,w-4,h,HUD_INK)
	_rect(x,y+2,w,h-4,HUD_INK)
	_rect(x+2,y+1,w-4,h-2,HUD_FACE)
	_rect(x+1,y+2,w-2,h-4,HUD_FACE)
	_rect(x+3,y+1,w-6,1,HUD_TRIM)

func _vital_bar(x: int, y: int, label: String, icon: String, current: int, maximum: int, fill: String, inner: int) -> void:
	var low := current * 5 <= maximum
	var caption := ("Low " + label.to_lower()) if low else label
	var warning := "#a03d36"
	_img(icon,x-17,y+4,14,14,warning if low else fill)
	_txt(x,y-2,caption,"label",warning if low else INK)
	_right(x+inner+2,y-2,"%d/%d" % [current,maximum],"label",warning if low else INK)
	_rect(x,y+13,inner+2,8,"#625f58")
	_rect(x+1,y+14,inner,6,"#d7d7ca")
	_rect(x+1,y+14,inner,1,"#b8b7a9")
	var length := roundi(float(inner) * current / maximum)
	if current > 0 and current < maximum:
		length = clampi(length,1,inner-1)
	if length > 0:
		_rect(x+1,y+14,length,6,fill)
		_rect(x+1,y+14,length,1,"#ffffff62")
		_rect(x+1,y+19,length,1,"#2a243146")
	for i in range(1,4):
		_rect(x+1+roundi(inner*i/4.0),y+14,1,2,"#37324282")

func _stack_count(right: int, y: int, count: int) -> void:
	var digits := str(count)
	var width := _width(digits,"micro")
	_rect(right-width-1,y+1,width+2,10,DARK)
	_right(right,y,digits,"micro",IVORY)

func _belt(x,y,small=false) -> void:
	var side:=32 if small else 36
	var step:=35 if small else 38
	for i in 8:
		var xx:int=x+i*step
		var selected:=i==active_slot
		_img("slot_selected" if selected else "slot_rest",xx,y,side,side)
		if selected:
			_outline(xx-1,y-1,side+2,side+2,"#713e30")
			_outline(xx,y,side,side,ORANGE)
			_rect(xx+3,y-2,side-6,2,"#e79549")
			_rect(xx+3,y+side-1,side-6,2,ORANGE)
		var id=str(hotbar[i])
		if catalog.has(id):
			_img(id,xx+(side-26)/2,y+(side-26)/2,26,26)
			if int(item_counts.get(id,0))>1:
				_stack_count(xx+side-3,y+side-12,int(item_counts[id]))
			if item_bars.has(id):
				# how much is left in it (Zachary, 29 Nov: the watering can's water): a bar along the foot of the slot
				var bar_w:int=side-10
				var filled:int=int(round(bar_w*clampf(float(item_bars[id]),0.0,1.0)))
				_rect(xx+4,y+side-8,bar_w+2,5,"#2c3330")
				_rect(xx+5,y+side-7,bar_w,3,"#59645e")
				_rect(xx+5,y+side-7,filled,3,"#5fb4e6")
		if hints: _txt(xx+3,y+1,str((i+1)%10),"micro",OCHRE if selected else MUTED)
		_hit("slot/"+str(i),xx,y,side,side)
func _hud() -> void:
	var left := _bounds.position.x + 13
	var top := _bounds.position.y + 12
	var right := _bounds.end.x - 13
	var base := top + VITALS_H
	var clock_x := right - 154
	# Each capacity still grows independently, up to twice its starting width.
	var hp_w := _vital_width(max_health,base_health)
	var en_w := _vital_width(max_energy,base_energy)
	var plate_w := 154 + maxi(hp_w,en_w) - VITAL_W
	if zone_caption != "":
		var zone_w := maxi(142,_width(zone_caption,"label")+31)
		_status_strip(left+6,base-4,zone_w,24)
		_img("i_map",left+13,base+2,14,14,HUD_LIGHT)
		_txt(left+32,base+1,zone_caption,"label",IVORY)
	if repairs_total > 0:
		var x := clock_x + 6
		_status_strip(x,base-4,142,24)
		_img("i_mark",x+5,base+2,13,13,HUD_GOLD)
		_txt(x+21,base+1,"Ship repairs","label",IVORY)
		_right(x+136,base+1,"%d/%d" % [repairs_done,repairs_total],"label",HUD_GOLD)
		if repairs_total <= 3:
			for i in repairs_total:
				var sx := x+90+i*8
				_rect(sx,base+6,6,6,HUD_LIGHT if i<repairs_done else "#87a59f")
				_rect(sx+1,base+7,4,4,HUD_LIGHT if i<repairs_done else HUD_INK)
	_nine("case_vitalsplate",left,top,plate_w,VITALS_H,10,true)
	_vital_bar(left+24,top+8,"Health","i_heart",health,max_health,"#c45752",hp_w)
	_vital_bar(left+24,top+35,"Energy","i_bolt",energy,max_energy,_energy_color(),en_w)
	if drink_id!="":
		_drink_timer(left+6,base+(23 if zone_caption!="" else 2))

	_nine("case_clockplate",clock_x,top,154,VITALS_H,10,true)
	if scenery:
		_img(_period(),clock_x+11,top+10,32,27)
	else:
		_img("i_mark",clock_x+18,top+12,18,18,OCHRE)
	_txt(clock_x+51,top+4,_time(),"clock",INK)
	_right(right-11,top+10,_ampm(),"label",INK)
	var date := (weekday+", " if weekday!="" else "")+season+" "+str(calendar_day)
	_txt(clock_x+52,top+26,date,"label" if _width(date,"label")<=92 else "micro",INK)
	_rect(clock_x+11,top+42,132,1,"#d9c2af")
	_img("i_scrip",clock_x+11,top+46,13,13,OCHRE)
	_txt(clock_x+29,top+44,"Scrip","label",INK)
	var balance := str(station_scrip)
	_right(right-11,top+(44 if balance.length()<11 else 46),balance,"label" if balance.length()<11 else "micro",INK)
	if page in ["HUD","Emotes"]:
		var shell_size := Vector2i(322,52)
		var grid_size := Vector2i(7*38+36,36)
		var housing := Vector2i((768-shell_size.x)/2,_bounds.end.y-shell_size.y-7)
		var inset := (shell_size-grid_size)/2
		_row_button(housing.x+shell_size.x-2,housing.y+8)
		if catalog.has(hotbar[active_slot]):
			var label := str(catalog[hotbar[active_slot]][0])
			var width := _width(label,"label")+28
			_status_strip(384-width/2,housing.y-21,width,25)
			_txt(384-width/2+14,housing.y-18,label,"label",IVORY)
		_img("case_beltplate",housing.x,housing.y,shell_size.x,shell_size.y)
		_belt(housing.x+inset.x,housing.y+inset.y)

func _shell() -> void:
	_rect(_bounds.position.x,_bounds.position.y,_bounds.size.x,_bounds.size.y,"#252a26aa")
	_img("housing_shadow",27,17,720,406)
	_img("housing",24,13,720,406)
	_img(TAB_LINERS.get(page,"page_liner"),53,94,662,284)
	_img("i_mark",51,28,18,18,OCHRE);_txt(76,27,"TERRAN","strong");_rect(140,31,1,11,"#9d927c")
	_txt(149,29,"FIELD DATAPAD","micro",MUTED)
	_rect(598,35,4,4,TEAL);_right(705,28,_time()+" "+_ampm()+"   "+season.to_upper()+" "+str(calendar_day),"micro",INK)
	# The recap must finish through Continue so the next morning can start.
	if page=="Recap":
		_rect(55,61,656,25,HUD_FACE)
		_img("i_journal",63,66,14,14,HUD_GOLD)
		_txt(82,65,"Overnight report","label",IVORY)
		if hints:
			_txt(171,390,"A  CONTINUE     B  SKIP COUNT" if control_scheme=="Pad" else "ENTER  CONTINUE     ESC  SKIP COUNT","micro",MUTED)
		return
	var tabx:=55
	for i in TABS.size():
		var wid: int=[99,97,76,116,71,88,110][i]
		var selected: bool = page==TABS[i] or (page=="Controls" and TABS[i]=="System")
		var id: String = "open/"+TABS[i]
		var start := tabx+(wid-3-18-_width(TAB_NAMES[i],"label"))/2
		_rect(tabx,61,wid-3,25,HUD_FACE if selected else ("#fae2c6" if id==_hover_id else "#f0eee7"))
		_bevel(tabx,61,wid-3,25,HUD_TRIM if selected else IVORY,HUD_INK if selected else "#d5cfc1")
		_img("i_"+TAB_ICONS[i],start,66,14,14,HUD_GOLD if selected else MUTED)
		_txt(start+18,65,TAB_NAMES[i],"label",IVORY if selected else INK)
		if selected: _rect(tabx,84,wid-3,2,"#d78450")
		_hit(id,tabx,61,wid-3,25)
		tabx+=wid
	_rect(53,90,661,1,RULE)
	if hints:
		var hint := "LB RB  TABS     A  SELECT     B  BACK" if control_scheme=="Pad" else "ARROWS  MOVE     ENTER  SELECT     ESC  BACK"
		if page == "Inventory":
			if _held >= 0:
				hint = "A  PLACE ITEM     B  CANCEL" if control_scheme=="Pad" else "CLICK / ENTER  PLACE ITEM     RIGHT-CLICK / ESC  CANCEL"
			else:
				hint = "LB RB  TABS     A  PICK UP / PLACE     B  BACK" if control_scheme=="Pad" else "1-8  QUICK SLOT     TAB  DATAPAD     ESC  BACK"
		elif page in ["Shop","Storage","Shipping","Calendar","Perk","Controls"]:
			hint = "D-PAD  MOVE     A  SELECT     B  BACK" if control_scheme=="Pad" else "ARROWS  MOVE     ENTER  SELECT     ESC  BACK"
		_txt(171,390,hint,"micro",MUTED)
	if page != "Controls":
		_btn("back",642,388,65,19,"Later" if page=="Perk" else "Close")
	_side_tab("relictab",142,"relic","Relics",page=="Relics")
	_side_tab("fishtab",190,"fishing","Fish",page=="Fish")
	_side_tab("loretab",238,"journal","Lore",page=="Lore",lore_open)     # Owen's Compendium (10 Dec)
	if page=="Inventory":
		_side_tab("trash",290,"trash","Trash",false,item_selection!="")

func _side_tab(id: String,y: int,icon: String,label: String,selected: bool,enabled: bool=true) -> void:
	_img("case_sidetab",718,y,48,47)
	_img("i_"+icon,733,y+7,19,19,OCHRE if enabled else "#a9a499")
	_txt(743-_width(label,"micro")/2,y+27,label,"micro",INK if enabled else MUTED)
	if selected: _rect(721,y+10,3,27,ORANGE)
	if enabled: _hit(id,718,y,48,47)
# A row of little pixel stars (Echo Landing, 24 Nov): `value` of them lit, halves allowed, `out_of` in all.
const STAR_ROWS := ["....#....", "...###...", "#########", ".#######.", "..#####..", ".###.###.", ".##...##."]
func _stars(x:int,y:int,value:float,out_of:int,lit:=OCHRE,dim:="#cfc8b8") -> void:
	for i in out_of:
		var fill:=clampf(value-i,0.0,1.0)
		for r in STAR_ROWS.size():
			var row:String=STAR_ROWS[r]
			for c in row.length():
				if row[c]=="#":
					var on:=fill>=1.0 or (fill>=0.5 and c<=4)
					_rect(x+i*11+c,y+r,1,1,lit if on else dim)

func _heading(title,meta="") -> void:
	_txt(68,97,title,"title")
	if meta!="":
		_right(697,112,meta,"micro",MUTED)
func _tab_titles(left:String,right:String,right_x:int) -> void:
	_txt(68,97,left,"title")
	_txt(right_x,103,right,"mid")
	_rect(69,130,right_x-98,1,RULE)
	_rect(right_x,130,697-right_x,1,RULE)

func _items() -> Array:
	var a:Array=[]
	for id in catalog:
		if int(item_counts.get(id,0))>0 and (bag_filter=="All" or catalog[id][1]==bag_filter):
			a.append(id)
	return a
func _ensure_item() -> void:
	var a:=_items()
	if not item_selection in a: item_selection="" if a.is_empty() else str(a[0])
	bag_page=clampi(bag_page,0,maxi(0,ceili(a.size()/24.0)-1))
func _inventory() -> void:
	_ensure_item()
	_txt(66,96,"Inventory","title")
	var used := 0
	for count in item_counts.values():
		if int(count)>0: used+=1
	_right(390,111,"%d / %d SLOTS"%[used,inventory_capacity],"micro",MUTED)
	_txt(421,101,"Player gear","mid")
	_img("i_scrip",619,111,13,13,OCHRE)
	_right(700,111,str(station_scrip)+" SCRIP","micro",MUTED)
	var fx := 66
	for group in ["All","Tools","Supplies","Materials","Gear","Perks"]:
		var fw := _width(group,"label")+16
		if bag_filter==group:
			_rect(fx,136,fw,19,"#eed8bf")
			_rect(fx,153,fw,2,ORANGE)
		_txt(fx+8,137,group,"label",OCHRE if group==bag_filter else MUTED)
		_hit("filter/"+group,fx,136,fw,19)
		fx += fw+2
	if bag_filter=="Perks":
		_perk_grid()
		_gear_side()
		return
	var items := _items()
	var by_slot := _by_slot()
	for k in 24:
		var index := bag_page*24+k
		var x := 66+(k%8)*41
		var y := 160+floori(k/8.0)*39
		var id := str(items[index]) if index<items.size() else ""
		if by_slot:
			id = _bag_item(k)
		var selected := (id!="" and id==item_selection and _held<0) or k==_held and by_slot
		_img("slot_selected" if selected else ("slot_empty" if id=="" else "slot_rest"),x,y,38,36)
		if by_slot and k<8 and hints:
			_txt(x+3,y+1,str(k+1),"micro",MUTED)
		if id!="" and not (by_slot and k==_held):
			_img(id,x+4,y+2,29,29)
			if int(item_counts[id])>1: _stack_count(x+35,y+23,int(item_counts[id]))
		if by_slot:
			_hit("bagslot/"+str(k),x,y,38,36)
		elif id!="":
			_hit("item/"+id,x,y,38,36)
	if items.size()>24 and not by_slot:
		_btn("bag/prev",260,275,60,18,"Previous",false,bag_page>0)
		_btn("bag/next",328,275,60,18,"Next",false,(bag_page+1)*24<items.size())
	# (30 Nov) the picked item in one line (its card shows when you point at it), its buttons, and your stats
	var detail_y := 293 if items.size()>24 else 284
	_rect(66,detail_y-4,325,1,RULE)
	if item_selection!="":
		var obj:Array=catalog[item_selection]
		_img(item_selection,66,detail_y+1,22,22)
		var usable: bool = item_selection in ["ration","stamina","healing"] or bool(player_stats.get("eats",{}).get(item_selection,false))
		_txt(93,detail_y-1,_clip(str(obj[0]),103 if usable else 170,"strong"),"strong")
		_txt(93,detail_y+16,str(obj[2]).to_upper(),"micro",MUTED)
		if gear_types.has(item_selection):
			_btn("wear",270,detail_y+2,120,20,"Equip",true)
		else:
			_btn("equip",270,detail_y+2,120,20,"Pin to slot "+str(active_slot+1),true)
		if usable:
			_btn("use",200,detail_y+2,64,20,"Use")
	else:
		_txt(66,detail_y+3,"No items in this group","body",MUTED)
	var sy := detail_y+32
	_rect(66,sy,325,40,"#efece4")
	_bevel(66,sy,325,40,"#fffdf5","#d8d1c3")
	var stats:=[["i_heart","HEALTH",str(player_stats.get("hearts",max_health))],["i_bolt","ENERGY",str(player_stats.get("energy",max_energy))],
		["i_armor","DEFENCE",str(player_stats.get("defence",0))],["i_skills","SKILL LEVELS",str(player_stats.get("skills",0))]]
	for si in stats.size():
		var x := 74+si*77
		_img(str(stats[si][0]),x,sy+12,14,14,OCHRE)
		_txt(x+19,sy+5,str(stats[si][1]),"micro",MUTED)
		_txt(x+19,sy+18,str(stats[si][2]),"strong")
	_gear_side()


# The right half of the inventory: the player figure, what they wear, the laser sockets and the quick slots.
func _gear_side() -> void:
	_img("gear_display",520,136,86,123)
	_img(player_sprite,539,146,48,96)
	# armour on the left of the figure, clothes on the right, the laser parts below
	for i in GEAR_SLOTS.size():
		var slot: Array=GEAR_SLOTS[i]
		var x: int=420 if i<3 else 613
		var y:=139+40*i if i<3 else 139+40*(i-3)
		var width:=94 if i<3 else 88
		var high:=32
		if i==5 or i==6:
			# the two ring slots, side by side under the clothes (2 Dec)
			x=613+(i-5)*45
			y=219
			width=43
		elif i>=7:
			x=420+(i-7)*141
			y=280
			width=138
			high=26
		_gear_cell(slot,x,y,width,high)
	_txt(421,264,"MINING LASER SOCKETS","micro",MUTED)
	_btn("armour_visibility",578,260,123,18,"Show armour" if armour_hidden else "Hide armour")
	_rect(420,316,280,1,RULE)
	_txt(421,320,"QUICK ACCESS","micro",MUTED)
	if crops_shipped < straw_hat_target:
		_right(700,320,"Straw hat   %d/%d crops shipped" % [crops_shipped,straw_hat_target],"micro",OCHRE)
	_belt(421,335,true)


# The Perks tab: every perk and keepsake you have, with what it does and who gave it.
func _perk_grid() -> void:
	if perks.is_empty():
		_txt(66,170,"No perks yet","strong")
		var empty := _wrap_lines("Get to know the residents. At eight hearts most of them give you something to keep.",320,"body")
		for i in empty.size():
			_txt(66,192+13*i,empty[i],"body",MUTED)
		return
	var ids: Array = []
	for p in perks:
		ids.append(str(p[0]))
	if not perk_selection in ids:
		perk_selection=str(ids[0])
	bag_page=clampi(bag_page,0,maxi(0,ceili(ids.size()/24.0)-1))
	for k in 24:
		var index := bag_page*24+k
		var x := 66+(k%8)*41
		var y := 160+floori(k/8.0)*39
		var id := str(ids[index]) if index<ids.size() else ""
		_img("slot_selected" if id!="" and id==perk_selection else ("slot_empty" if id=="" else "slot_rest"),x,y,38,36)
		if id!="":
			_img(id,x+4,y+2,29,29)
			_hit("perk/"+id,x,y,38,36)
	if ids.size()>24:
		_btn("bag/prev",260,275,60,18,"Previous",false,bag_page>0)
		_btn("bag/next",328,275,60,18,"Next",false,(bag_page+1)*24<ids.size())
	var detail_y := 293 if ids.size()>24 else 284
	_rect(66,detail_y-4,325,1,RULE)
	var p: Array = perks[ids.find(perk_selection)]
	_img("slot_selected",66,detail_y+5,37,36)
	_img(perk_selection,70,detail_y+8,29,29)
	_txt(112,detail_y,("%s from %s" % [str(p[2]),str(p[3])]).to_upper(),"micro",MUTED)
	_txt(111,detail_y+11,str(p[1]),"strong")
	var lines := _wrap_lines(str(p[4]),278,"body")
	for i in mini(3,lines.size()):
		_txt(112,detail_y+29+13*i,lines[i],"body",MUTED)
	if not bool(p[5]):
		_txt(112,detail_y+31+13*mini(3,lines.size()),"NOT IN THE GAME YET","micro",OCHRE)


# The "All" view shows the bag slot by slot, so things can be moved; the others list what matches.
func _by_slot() -> bool:
	return bag_filter=="All" and not bag_slots.is_empty()


func _bag_item(k: int) -> String:
	if k<0 or k>=bag_slots.size() or bag_slots[k]==null: return ""
	var id:=str(bag_slots[k])
	return id if catalog.has(id) and int(item_counts.get(id,0))>0 else ""


# Give controller users the same preview as dragging, without painting
# two tool icons on top of each other or changing the slots until confirmed.
func _preview_move() -> void:
	if _focus_id.get_slice("/",0) not in ["bagslot","slot"]:
		return
	var other := _bag_item(_focus_id.get_slice("/",1).to_int())
	for h in hits:
		if h[0] == _focus_id:
			_rect(h[1]+2,h[2]+2,h[3]-4,h[4]-4,"#fff1da")
			_img(_bag_item(_held),h[1]+(h[3]-26)/2,h[2]+(h[4]-26)/2,26,26)
		elif other != "" and h[0] == "bagslot/"+str(_held):
			_img(other,h[1]+6,h[2]+5,26,26,"#ffffffaa")

func _move_held(to: int) -> void:
	if _held<0: return
	if to!=_held and to>=0 and to<bag_slots.size():
		var moved=bag_slots[_held]
		bag_slots[_held]=bag_slots[to]
		bag_slots[to]=moved
		slots_swapped.emit(_held,to)
		item_selection=_bag_item(to)
	_held=-1

func _gear_cell(slot: Array,x: int,y: int,w: int,h: int) -> void:
	var key:String=slot[0]
	var id:String=equipment.get(key,"")
	_rect(x,y,w,h,"#eae7df")
	_outline(x,y,w,h,"#baac9a")
	_bevel(x+1,y+1,w-2,h-2,"#fffcf3","#d7cec0")
	_rect(x+2,y+2,22,h-4,"#dce3d7" if id!="" else "#ded9cc")
	_bevel(x+2,y+2,22,h-4,"#c0b9a7","#efecdf")
	if id!="":
		_img(id,x+1,y+(h-22)/2,23,22)
	else:
		_img("i_"+slot[2],x+4,y+(h-16)/2,16,16,"#8c897d")
	if w>=60:
		_txt(x+28,y+(h-13)/2,slot[1],"micro",INK)      # (a ring slot is too narrow for its name: its picture says)
	_hit("gear/"+key,x,y,w,h)

func set_equipment(assignment: Dictionary) -> void:
	var desired := assignment.duplicate()
	equipment.clear()
	for slot in GEAR_SLOTS:
		var key: String=slot[0]
		var id: String=desired.get(key,"")
		if gear_types.get(id,"")==slot[2]:
			equipment[key]=id          # (the game has already checked you own it)
	refresh()

func _spare_copies(id: String) -> int:
	return maxi(0,int(item_counts.get(id,0)))     # worn gear is out of the bag, so every copy there is spare

func set_player_portrait(sprite: Texture2D) -> void:
	if sprite:
		extra_textures["equipped_player"]=sprite
		player_sprite="equipped_player"
	else:
		player_sprite="player_front"
	refresh()

func _toggle_relics() -> void:
	if page=="Relics":
		show_page(_relic_parent)
	else:
		_relic_parent=page
		show_page("Relics")

# Skills (30 Nov, Stardew-style): all five at once. Each row: the skill's icon and name, ten pips for its levels (5
# and 10 bigger: those are where you pick a perk), the experience toward the next level, and the perks chosen.
# Point at a row for its card: what each level gives, the perks, and the experience. A waiting choice shows a
# "Choose a perk" button on its row.
func _skills_page() -> void:
	_txt(66,96,"Skills","title")
	_rect(76,129,108,7,"#f8f7f1")
	if skills.is_empty():
		_txt(69,153,"No skills recorded","body",MUTED)
		return
	_right(695,108,"Choose a perk at levels 5 and 10","label",MUTED)
	for i in skills.size():
		var sk: Dictionary = skills[i]
		var y := 134+i*47
		var row_id := "skillrow/"+str(i)
		var hovered := _hover_id==row_id or _hover_id.begins_with("skillpip/%d:" % i)
		var level := int(sk.level)
		_rect(66,y,634,43,"#f6e5d0" if hovered else "#f0eee7")
		_bevel(66,y,634,43,IVORY,"#d8d1c3")
		_img(str(sk.icon),74,y+8,26,26,OCHRE)
		_txt(108,y+4,str(sk.name),"strong")
		_txt(108,y+25,"LEVEL %d OF 10" % level,"micro",MUTED)
		# The skill name, ten levels and perk button have separate targets.
		_hit(row_id,66,y,113,43)
		for k in 10:
			var milestone := k==4 or k==9
			var reached := k<level
			var px := 184+k*22
			var edge := OCHRE if milestone else ("#41685b" if reached else "#bdb9a9")
			var fill := ("#9a532d" if milestone else "#436f65") if reached else ("#fae5ca" if milestone else "#e2dfd3")
			_rect(px,y+6,18,17,fill)
			_outline(px,y+6,18,17,edge)
			var number := str(k+1)
			_txt(px+9-_width(number,"micro")/2,y+9,number,"micro",IVORY if reached else INK)
			_hit("skillpip/%d:%d" % [i,k+1],px-1,y+4,20,21)
		var goal := maxi(1,int(sk.goal))
		var into := clampi(int(sk.xp),0,goal)
		_rect(184,y+30,216,5,"#d6d3c5")
		_rect(184,y+30,roundi(216.0*into/goal),5,"#49776c")
		_txt(411,y+8,"MASTERED" if level>=10 else "NEXT LEVEL","micro",MUTED)
		_txt(411,y+23,"%d XP" % int(sk.get("total",0)) if level>=10 else "%d / %d XP" % [into,goal],"micro",INK)
		_rect(498,y+7,1,29,RULE)
		var perks: Array = sk.get("perks",[])
		var pending := int(sk.get("pending",0))>0
		if perks.is_empty() and not pending:
			var activity := str(sk.description).get_slice(".",0)
			_wrap(511,y+(13 if _width(activity,"label")<=181 else 5),181,activity,"label",MUTED,16)
		var px2 := 510
		for pk in perks:
			var name_text := str(pk[0])
			var bw := _width(name_text,"label")+12
			_rect(px2,y+11,bw,20,"#f6e5c9")
			_outline(px2,y+11,bw,20,"#cc9d5e")
			_txt(px2+6,y+13,name_text,"label",INK)
			px2 += bw+5
		if pending:
			_btn("perkoffer/"+str(sk.get("id","")),592,y+10,102,23,"Choose a perk",true)

func _skill_tip(i: int, at_level: int) -> void:
	if i<0 or i>=skills.size(): return
	var sk:Dictionary=skills[i]
	var rows:Array=[["title",str(sk.name)],["sub","LEVEL %d OF 10" % int(sk.level)],["text",str(sk.description),TIP_TEXT]]
	if at_level>0:
		rows.append(["rule"])
		var got:=int(sk.level)>=at_level
		rows.append(["pair","LEVEL %d" % at_level,"Reached" if got else "%d XP in all" % [0,100,380,770,1300,2150,3300,4800,6900,10000,15000][at_level],TIP_GOOD if got else TIP_DIM])
		if at_level==5 or at_level==10:
			rows.append(["text","Pick one of two perks at this level.",APRICOT])
	var perks:Array=sk.get("perks",[])
	if not perks.is_empty():
		rows.append(["rule"])
		for pk in perks:
			rows.append(["sub",str(pk[0]).to_upper(),APRICOT])
			rows.append(["text",str(pk[1]),TIP_TEXT])
	_tip(rows,250)


# ---------------------------------------------------------------- choosing a perk (30 Nov, after Stardew's)
# After the day summary when a skill reached 5 or 10 (or from the Skills tab): two cards side by side, each with the
# perk's name and what it does, and Choose. Esc leaves it for later; the Skills tab offers it again.
var perk_offer_data: Dictionary = {}

func show_perk_choice(data: Dictionary) -> void:
	perk_offer_data=data.duplicate(true)
	if page!="Perk":
		_return_page = page if (page in TABS or page=="Relics") else "HUD"
		show_page("Perk")
	else: refresh()

func _perk_page() -> void:
	var d:=perk_offer_data
	if d.is_empty(): return
	_img(str(d.get("icon","")),66,100,30,30,OCHRE)
	_txt(104,96,"%s level %d!" % [str(d.get("name","")),int(d.get("level",5))],"title")
	_rect(76,129,108,7,"#f8f7f1")
	_txt(66,138,"CHOOSE A PERK. IT STAYS WITH YOU FOR GOOD.","micro",MUTED)
	var opts:Array=d.get("options",[])
	for k in mini(2,opts.size()):
		var o:Array=opts[k]
		var x:=66+k*322
		var on:=_hover_id=="perkpick/"+str(o[0]) or _focus_id=="perkpick/"+str(o[0])
		_rect(x,156,312,196,"#f2ddc8" if on else "#f0eee7")
		_bevel(x,156,312,196,"#fffdf5","#c9a24a" if on else "#d8d1c3")
		_rect(x,156,312,4,"#c9a24a" if on else RULE)
		_img(str(d.get("icon","")),x+140,172,32,32,OCHRE)
		_txt(x+156-_width(str(o[1]),"mid")/2,214,str(o[1]),"mid")
		var lines:=_wrap_lines(str(o[2]),280,"body")
		for li in lines.size():
			_txt(x+156-_width(str(lines[li]),"body")/2,248+li*18,str(lines[li]),"body",MUTED)
		_btn("perkpick/"+str(o[0]),x+96,318,120,24,"Choose",true)
		# The whole card is the button. Keep just one keyboard stop.
		hits.back().assign(["perkpick/"+str(o[0]),x,156,312,196])
func _toggle_fish() -> void:
	if page=="Fish":
		show_page(_fish_parent)
	else:
		_fish_parent=page if page!="Relics" else _relic_parent
		show_page("Fish")

# The fish log (30 Nov): every fish in a grid, dark until you've caught one; where and when each bites on the right.
func _fish_page() -> void:
	_tab_titles("Fish log","Details",420)
	if fish_log.is_empty():
		_txt(69,153,"No fish known","body",MUTED)
		return
	fish_index=clampi(fish_index,0,fish_log.size()-1)
	var caught:=0
	for f in fish_log:
		if int(f[2])>0:caught+=1
	_txt(69,137,"%d / %d CAUGHT" % [caught,fish_log.size()],"micro",MUTED)
	for i in fish_log.size():
		var f:Array=fish_log[i]
		var x:=69+(i%8)*40
		var y:=152+floori(i/8.0)*44
		var on:=i==fish_index
		_rect(x,y,36,40,"#eddbc7" if on else "#eae9df")
		_bevel(x,y,36,40,"#fffdf6","#c9c0ae")
		if on:_rect(x,y+37,36,3,ORANGE)
		_img(str(f[0]),x+3,y+4,30,30,"#ffffff" if int(f[2])>0 else "#3b3833")
		_hit("fish/"+str(i),x,y,36,40)
	var sel:Array=fish_log[fish_index]
	var known:=int(sel[2])>0
	_img("crew_photo",420,146,52,53)
	_img(str(sel[0]),424,150,44,44,"#ffffff" if known else "#3b3833")
	_txt(484,148,str(sel[1]) if known else "???","mid")
	_txt(485,172,("CAUGHT %d" % int(sel[2])) if known else "NOT CAUGHT YET","micro",TEAL if known else MUTED)
	_txt(485,186,"FIGHT","micro",MUTED)
	_stars(520,186,float(sel[5]),5)
	_rect(420,210,277,1,RULE)
	_txt(420,218,"WHERE","micro",MUTED)
	_wrap(420,232,277,str(sel[3]),"label",INK,14)
	_txt(420,266,"WHEN","micro",MUTED)
	_wrap(420,280,277,str(sel[4]),"label",INK,14)
	if known:
		_rect(420,312,277,1,RULE)
		_wrap(420,320,277,str(sel[6]),"label",MUTED,14)

func _toggle_lore() -> void:
	if page=="Lore":
		show_page(_lore_parent)
	else:
		_lore_parent=page if not page in ["Relics","Fish"] else "Inventory"
		show_page("Lore")

# Owen's Lore Compendium (10 Dec, scripts/codex_data.gd): every codex in a grid, dark until found; the one picked is
# read on the right.
func _lore_page() -> void:
	_tab_titles("Lore compendium","Codex",420)
	if lore_log.is_empty():
		_txt(69,153,"No codexes known","body",MUTED)
		return
	lore_index=clampi(lore_index,0,lore_log.size()-1)
	var found:=0
	for c in lore_log:
		if bool(c[2]):found+=1
	_txt(69,137,"%d / %d FOUND" % [found,lore_log.size()],"micro",MUTED)
	for i in lore_log.size():
		var c:Array=lore_log[i]
		var x:=69+(i%8)*40
		var y:=152+floori(i/8.0)*44
		var on:=i==lore_index
		_rect(x,y,36,40,"#eddbc7" if on else "#eae9df")
		_bevel(x,y,36,40,"#fffdf6","#c9c0ae")
		if on:_rect(x,y+37,36,3,ORANGE)
		_img("codex",x+3,y+4,30,30,"#ffffff" if bool(c[2]) else "#3b3833")
		_hit("lore/"+str(i),x,y,36,40)
	var sel:Array=lore_log[lore_index]
	var known:=bool(sel[2])
	_img("crew_photo",420,146,52,53)
	_img("codex",424,150,44,44,"#ffffff" if known else "#3b3833")
	for li in mini(2,_wrap_lines(str(sel[1]) if known else "???",210,"mid").size()):
		_txt(484,148+li*18,str(_wrap_lines(str(sel[1]) if known else "???",210,"mid")[li]),"mid")
	_txt(485,190,"FOUND" if known else "NOT FOUND YET","micro",TEAL if known else MUTED)
	_rect(420,210,277,1,RULE)
	_txt(420,218,"WHERE","micro",MUTED)
	_wrap(420,232,277,str(sel[3]),"label",INK,14)
	if known:
		_rect(420,256,277,1,RULE)
		_wrap(420,264,277,str(sel[4]),"label",INK,14)

func set_lore_log(list: Array) -> void:
	lore_log=list.duplicate(true)
	if page=="Lore":refresh()

func set_fish_log(list: Array) -> void:
	fish_log=list.duplicate(true)
	if page=="Fish":refresh()

func _relic_page() -> void:
	# The Custodians' bundles (24 Nov, docs/story/CUSTODIANS.md). Each item row: [name, needed, given, in your pack].
	_tab_titles("Relic tasks","Restoration",332)
	_txt(69,135,"PRECURSOR CUSTODIANS","micro",MUTED)
	if custodians.is_empty():
		_wrap(69,153,240,"Nothing here yet. Tar'Besh, at the museum on the Survey Level, wants to see you.","body",MUTED,16)
		return
	relic_index=clampi(relic_index,0,custodians.size()-1)
	var first:=floori(relic_index/4.0)*4
	for i in range(first,mini(first+4,custodians.size())):
		var c:Dictionary=custodians[i]
		var sub:String=str(c.wing).to_upper()+("  -  RESTORED" if bool(c.get("complete",false)) else "")
		_listrow("relic/"+str(i),67,151+(i-first)*46,242,str(c.name).trim_prefix("The "),sub,i==relic_index)
	_pager("relic_pages",67,348,custodians.size(),floori(first/4.0),248)
	var selected:Dictionary=custodians[relic_index]
	var bundles:Array=selected.bundles
	if bundles.is_empty():
		_wrap(332,159,362,"It hasn't said what it needs yet.","body",MUTED,16)
		return
	bundle_index=clampi(bundle_index,0,bundles.size()-1)
	var bundle:Dictionary=bundles[bundle_index]
	_txt(332,143,"RESTORATION BUNDLE","micro",MUTED)
	_right(700,143,"%d / %d"%[bundle_index+1,bundles.size()],"micro",MUTED)
	_txt(331,159,bundle.name,"mid")
	var state:String=str(bundle.get("state","open"))
	if state=="done":_right(700,163,"DONE","micro",TEAL)
	elif state=="due":_right(700,163,"MENDED TONIGHT","micro",OCHRE)
	_txt(332,196,"REQUIRED MATERIAL","micro",MUTED)
	_right(699,196,"GIVEN / NEEDED","micro",MUTED)
	for i in bundle.items.size():
		var mat:Array=bundle.items[i]
		var required:=int(mat[1])
		var supplied:=clampi(int(mat[2]),0,required)
		var y:int=213+i*20
		_rect(332,y+17,367,1,RULE)
		_txt(332,y,str(mat[0]),"body")
		if supplied<required and int(mat[3])>0:
			_txt(500,y+3,"YOU HAVE %d"%int(mat[3]),"micro",OCHRE)
		_rect(587,y+6,49,4,"#d6d3c5")
		_rect(587,y+6,roundi(49.0*supplied/maxi(1,required)),4,"#64836f")
		_right(699,y,"%d / %d"%[supplied,required],"label",TEAL if supplied==required else INK)
	_txt(332,299,"WHAT IT MENDS","micro",MUTED)
	_wrap(332,312,362,bundle.reward,"label",INK,13)
	_btn("bundle/prev",332,346,83,21,"Previous",false,bundle_index>0)
	_btn("bundle/next",615,346,84,21,"Next",false,bundle_index+1<bundles.size())

func set_relics(list: Array, shared := false) -> void:
	shared_bundles = shared
	custodians=list.duplicate(true)
	if page=="Relics":refresh()

func _pager(prefix: String,x: int,y: int,total: int,current: int,wide: int) -> void:
	if total<=4:return
	var pages:=ceili(total/4.0)
	_btn(prefix+"/prev",x,y,53,19,"Prev",false,current>0)
	_txt(x+65,y+2,"%d / %d"%[current+1,pages],"micro",MUTED)
	_btn(prefix+"/next",x+wide-53,y,53,19,"Next",false,current+1<pages)

func _listrow(id,x,y,w,title,sub,selected,icon="") -> void:
	_rect(x,y,w,44,"#f2ddc8" if selected else "#f0eee7")
	_bevel(x,y,w,44,"#fffcf3","#d7c4ae" if selected else "#dad4c7")
	if selected:_rect(x,y,3,44,ORANGE)
	var off:=12
	if icon!="":
		_img(icon,x+8,y+5,32,32,OCHRE if str(icon).begins_with("i_") else "#ffffff")
		off=49
	_txt(x+off,y+4,title,"strong");_txt(x+off,y+24,sub,"micro",MUTED);_hit(id,x,y,w,44)
func recipe_materials(index:int) -> Dictionary:
	var recipe:Array=recipes[index]
	if recipe.size()>5 and recipe[5] is Dictionary:return recipe[5]
	return {recipe[1]:int(recipe[2])}

func _material_count(id:String) -> int:
	if id!="produce":return _spare_copies(id)
	var total:=0
	for crop in produce_items:total+=_spare_copies(crop)
	return total

func _station_available(index:int) -> bool:
	var station:String=recipes[index][4]
	return station=="Pocket" or nearby_crafting_stations==null or station in nearby_crafting_stations

func craft_costs(index:int) -> Dictionary:
	if index<0 or index>=recipes.size() or not _station_available(index):return {}
	var required:=recipe_materials(index)
	var costs:Dictionary={}
	for id in required:
		if int(required[id])<=0:return {}
		if id=="produce":continue
		if _spare_copies(id)<int(required[id]):return {}
		costs[id]=int(required[id])
	var left:=int(required.get("produce",0))
	for id in produce_items:
		if left<=0:break
		var take:=mini(left,maxi(0,_spare_copies(id)-int(costs.get(id,0))))
		if take>0:costs[id]=int(costs.get(id,0))+take
		left-=take
	return costs if left==0 else {}

func _recipe_indices() -> Array:
	var result:Array=[]
	for i in recipes.size():
		if recipe_filter=="Pocket" and recipes[i][4]!="Pocket":continue
		if recipe_filter=="Ready" and craft_costs(i).is_empty():continue
		if (recipe_filter=="Decor" or recipe_filter=="Rings") and (recipes[i].size()<7 or str(recipes[i][6])!=recipe_filter):continue
		result.append(i)
	return result

func _current_place() -> int:
	for i in places.size():
		if str(places[i][0])==location_name:return i
	return -1

func _map_page() -> void:
	if extra_textures.has("sector_map") and sector_size.x > 0:
		sector_panel.draw(self)
		return
	_tab_titles("Station map","Location details",458)
	if places.is_empty():
		_txt(69,152,"No locations charted","body",MUTED)
		return
	place_index=clampi(place_index,0,places.size()-1)
	var current:=_current_place()
	_img("station_plan",69,141,368,220)
	for i in places.size():
		var p:Array=places[i]
		var x:=69+int(p[1])
		var y:=141+int(p[2])
		var selected:=i==place_index
		var frame:="#e4a16d" if selected else "#96a48f"
		_rect(x-8,y-8,17,17,frame)
		_rect(x-6,y-6,13,13,"#79563f" if selected else "#52665a")
		var num:=str(i+1)
		_txt(x+1-_width(num,"micro")/2,y-5,num,"micro","#fff9e8")
		if i==current:
			_rect(x-3,y+9,7,2,"#c9edcf")
			_rect(x-1,y+11,3,2,"#c9edcf")
		_hit("place/"+str(i),x-9,y-9,19,22)
	_rect(79,343,6,5,"#d99866")
	_txt(91,340,"SELECTED","micro","#e4e8d9")
	_rect(145,343,6,5,"#c9edcf")
	_txt(157,340,"YOU ARE HERE","micro","#e4e8d9")
	var target:Array=places[place_index]
	_txt(459,142,str(target[3]).to_upper(),"micro",MUTED)
	_txt(458,156,target[0],"mid")
	_wrap(459,183,237,target[4],"body",INK,15)
	_rect(458,231,239,1,RULE)
	_txt(459,238,"DIRECTORY","micro",MUTED)
	var first:=floori(place_index/8.0)*8
	for i in range(first,mini(first+8,places.size())):
		var col:=i%2
		var row:=floori((i-first)/2.0)
		var x:=458+col*120
		var y:=254+row*20
		if i==place_index:_rect(x,y,117,18,"#ead5bc")
		_txt(x+3,y+3,str(i+1),"micro",OCHRE)
		_txt(x+17,y,places[i][0],"label",INK)
		_hit("maprow/"+str(i),x,y,117,18)
	if places.size()>8:
		_btn("map_pages/prev",458,343,48,20,"Prev",false,first>0)
		_btn("map_pages/next",511,343,48,20,"Next",false,first+8<places.size())
	_btn("locate",572,343,125,20,"Locate player",false,current>=0)


# Quests (30 Nov): on the plain page liner (its old two-pane liner split at a different place, so the rows ran
# over its divider and the card sat off its pane). Ten to a page on the left, open ones first and finished ones after, faded with a tick; each row
# has who asked, the quest and where it stands. The one picked shows in full on the right: every line of it, where to
# go, and Track and View on map.
const QUEST_ROWS := 10

func _journal() -> void:
	_txt(66,96,"Quests","title")
	_rect(76,129,108,7,"#f8f7f1")
	if jobs.is_empty():
		_txt(69,153,"No quests yet","body",MUTED)
		return
	var open_n:=0
	for jb in jobs:
		if not _job_done(jb): open_n+=1
	_txt(66,130,"%d OPEN    %d DONE" % [open_n,jobs.size()-open_n],"micro",MUTED)
	job_index=clampi(job_index,0,jobs.size()-1)
	var order:=_job_order()
	var at:=order.find(job_index)
	var pages:=maxi(1,ceili(order.size()/float(QUEST_ROWS)))
	var pg:=clampi(floori(at/float(QUEST_ROWS)),0,pages-1)
	if pages>1:
		_btn("jobs_pages/prev",278,127,28,17,"<",false,pg>0)
		_txt(314,130,"%d/%d"%[pg+1,pages],"micro",MUTED)
		_btn("jobs_pages/next",332,127,28,17,">",false,pg+1<pages)
	for r in range(pg*QUEST_ROWS,mini(order.size(),(pg+1)*QUEST_ROWS)):
		var i:int=order[r]
		var job:Array=jobs[i]
		var done:=_job_done(job)
		var y:=146+(r-pg*QUEST_ROWS)*23
		var on:=i==job_index
		_rect(66,y,294,21,"#f2ddc8" if on else ("#e9e7df" if done else "#f0eee7"))
		_bevel(66,y,294,21,"#fffdf5","#d7c4ae" if on else "#d8d1c3")
		if on: _rect(66,y,3,21,ORANGE)
		var face:="p_"+str(job[1])
		if extra_textures.has(face) or Art.TEXTURES.has(face): _img(face,70,y+1,20,19,"#ffffff" if not done else "#ffffff88")
		else: _img("i_journal",73,y+3,14,14,MUTED)
		_txt(95,y+1,_clip(str(job[0]),238,"label"),"label",MUTED if done else INK)
		if done:
			_mark(340,y+8,true)
		elif tracked==i:
			_rect(340,y+7,7,7,ORANGE)
		_hit("job/"+str(i),66,y,294,21)
	# the one picked
	var j:Array=jobs[job_index]
	var info:Dictionary=j[5] if j.size()>5 else {}
	var giver:String=str(j[1])
	var image_id:="p_"+giver
	if not Art.TEXTURES.has(image_id) and not extra_textures.has(image_id):image_id="i_crew"
	_rect(372,132,328,240,"#f0eee7")
	_bevel(372,132,328,240,"#fffdf5","#d8d1c3")
	_img("crew_photo",382,140,52,53)
	_img(image_id,384,142,48,48,"#ffffff" if image_id!="i_crew" else "#c7cbbd")
	_txt(444,142,("DONE  -  " if _job_done(j) else "")+"FROM "+giver.to_upper(),"micro",TEAL if _job_done(j) else MUTED)
	var tl:Array=_wrap_lines(str(j[0]),246,"strong")
	for t in mini(2,tl.size()): _txt(444,156+t*17,str(tl[t]),"strong")
	var lines:Array=info.get("lines",[str(j[2])])
	var y2:=202
	for ln in lines:
		for part in _wrap_lines(str(ln),306,"label"):
			if y2>316: break
			_txt(382,y2,str(part),"label",INK)
			y2+=15
		y2+=4
	if info.has("place"):
		_rect(382,322,308,1,RULE)
		_img("i_map",382,327,12,12,OCHRE)
		_txt(398,325,str(info.place),"label",MUTED)
	if not _job_done(j):
		_btn("track",382,345,140,24,"Untrack" if tracked==job_index else "Track",true)
	if info.get("field",false):
		_btn("book/journal",530,345,160,24,"Open field book")
	elif info.has("repair"):
		_btn("job_repair/"+str(info.repair),530,345,160,24,"View in Relics")
	elif _quest_place(j)>=0:_btn("quest_map",530,345,160,24,"View on map")

func _job_done(job: Array) -> bool:
	var info:Dictionary=job[5] if job.size()>5 and job[5] is Dictionary else {}
	return bool(info.get("done",false))

# The quests in the order the list shows them: open ones first, then the finished.
func _job_order() -> Array:
	var open_list:Array=[]
	var done_list:Array=[]
	for i in jobs.size():
		if _job_done(jobs[i]): done_list.append(i)
		else: open_list.append(i)
	return open_list+done_list

func _quest_place(job:Array) -> int:
	if job.size()<=5:return -1
	var target:String=job[5].get("place","")
	for i in places.size():
		if places[i][0]==target:return i
	return -1

# Settings (30 Nov): display, the mixer and quitting on the left; every control on the right, paged
# (everything added on 30 Nov included: hotbar rows, blueprint, half stacks...).
var volumes := {"master": 1.0, "music": 0.8, "sounds": 1.0, "ambience": 1.0, "steps": 1.0}
const CONTROLS_KEYS := [["W A S D", "Move (or the arrow keys)"], ["Shift", "Hold to walk slowly"],
	["Right-click", "Talk, use, pick up"], ["Enter", "Talk and use, by keyboard"], ["Space / F", "Use the tool or item held"],
	["1 - 8", "Pick a hotbar slot"], ["R", "Next hotbar row"], ["Shift+R", "Previous hotbar row"],
	["Tab / I", "Open the datapad"], ["J", "Quests"], ["V", "Emotes"], ["M", "Music on or off"],
	["Esc / Q", "Back, or the station menu"], ["Wheel", "Turn a list's pages"], ["Shift-click", "Move half a stack (chests)"],
	["B", "Blueprint in hotel build mode"], ["T", "Rotate a seat before placing it"],
	["C", "Chat and who's here (co-op)"]]
const CONTROLS_PAD := [["Left stick", "Walk (push lightly to walk slowly)"], ["Right stick", "Aim or move the menu pointer"],
	["A", "Talk, use, pick up or select"], ["X / RT", "Use the tool or item held"], ["B", "Go back, reel in or stand up"],
	["Y", "Emotes"], ["LB / RB", "Change hotbar slot or tab"], ["R3", "Next hotbar row"],
	["L3", "Turn a seat before you set it down"], ["LT", "Hand an item to a co-op partner"],
	["Select", "Open the datapad"], ["Start", "Station menu"], ["D-pad", "Walk or navigate menus"],
	["LT / RT", "Turn a list's pages"], ["X in a chest", "Move half a stack"], ["In a fight", "LB / RB pick a gun, Y pauses"]]

func _system() -> void:
	_tab_titles("Settings","Controls",402)
	_txt(69,140,"DISPLAY","micro",MUTED)
	for i in 2:
		var y:=152+i*24
		var enabled:=hints if i==0 else scenery
		var id:="hints" if i==0 else "scenery"
		_txt(69,y+2,"Control hints" if i==0 else "Orbital clock icon","strong")
		_btn("opt/"+id,305,y,60,22,"On" if enabled else "Off",enabled)
		_rect(69,y+23,296,1,RULE)
	_txt(69,201,"SOUND","micro",MUTED)
	var labels:={"master":"Master","music":"Music","sounds":"All SFX","ambience":"Ambience","steps":"Footsteps"}
	var vi:=0
	for k in labels:
		var y2:=213+vi*21
		var submix:bool=k=="ambience" or k=="steps"
		if submix:
			_rect(71,y2+2,1,9,RULE)
			_rect(71,y2+10,5,1,RULE)
		_txt(80 if submix else 69,y2+1,labels[k],"strong")
		var v:=float(volumes.get(k,1.0))
		_btn("vol/%s:down" % k,158,y2,22,19,"-",false,v>0.001)
		for seg in 10:
			var on:=seg<roundi(v*10.0)
			_rect(184+seg*12,y2+4,10,12,TEAL if on else "#d6d3c5")
			_bevel(184+seg*12,y2+4,10,12,"#9fc4b4" if on else "#fffdf5","#4e6a5f" if on else "#b8b2a2")
			_hit("vol/%s:%d" % [k,seg+1],184+seg*12,y2+2,12,16)
		_btn("vol/%s:up" % k,308,y2,22,19,"+",false,v<0.999)
		_right(365,y2+3,"%d%%" % roundi(v*100.0),"label",MUTED)
		vi+=1
	_txt(69,318,"GAME SESSION","micro",MUTED)
	_btn("title",69,334,144,28,"Return to title")
	_btn("quit",221,334,144,28,"Exit to desktop")
	# (30 Nov, Zachary: the list's page switch sat too low) the keys you use most here; all of them on their own page
	_txt(402,140,"MOST USED","micro",MUTED)
	var most := [0,2,3,6,7,10,11] if control_scheme=="Pad" else [0,2,4,5,6,8,12]
	var list := CONTROLS_PAD if control_scheme=="Pad" else CONTROLS_KEYS
	for r in most.size():
		var e: Array = list[most[r]]
		var y3:=156+r*22
		_rect(402,y3,76,18,"#e7e3d8")
		_bevel(402,y3,76,18,"#fffaf1","#c6bba8")
		_txt(402+(76-_width(str(e[0]),"label"))/2,y3,str(e[0]),"label")
		_txt(486,y3,_clip(str(e[1]),210,"label"),"label",INK)
	_btn("controlspage",402,322,200,26,"All controls",true)

# Controls (30 Nov): its own page from Settings. Every key in two columns, keyboard or controller; Back (or Esc)
# returns to Settings.
func _controls_page() -> void:
	_tab_titles("Controls","",697)
	_btn("controls/Keys",69,138,112,22,"Keyboard",_controls_view=="Keys")
	_btn("controls/Pad",186,138,112,22,"Controller",_controls_view=="Pad")
	_btn("back",577,138,120,22,"Back to settings")
	var list:Array=CONTROLS_KEYS if _controls_view=="Keys" else CONTROLS_PAD
	var per_col:=ceili(list.size()/2.0)
	for r in list.size():
		var col:=0 if r<per_col else 1
		var row:=r if r<per_col else r-per_col
		var x:=69+col*318
		var y3:=167+row*mini(24,198/per_col)
		var key:=str(list[r][0])
		_rect(x,y3,84,20,"#e7e3d8")
		_bevel(x,y3,84,20,"#fffaf1","#c6bba8")
		_txt(x+(84-_width(key,"label"))/2,y3+1,key,"label")
		_txt(x+94,y3+1,_clip(str(list[r][1]),214,"label"),"label",INK)

# Echo Landing (23 Nov): a tab per kind of business (Buy, Sell, Crack, Cook), four rows a page, up to two buttons
# a row. scripts/shops.gd builds the rows and acts on the buttons (shop_action), then sends the rows again.
# The station calendar (29 Nov), as in Stardew Valley: the season's days in a grid under the weekdays, today
# marked, each resident's face on their birthday, a pennant on a festival, a little star on a sky event. Point at
# (or pick) a day and a card says what's on.
const CAL_X := 69
const CAL_Y := 150
const CAL_W := 89
func _calendar() -> void:
	if calendar.is_empty():
		return
	_txt(68,97,str(calendar.get("season","")),"title")
	_txt(70+_width(str(calendar.get("season","")),"title")+10,109,"YEAR %d" % int(calendar.get("year",1)),"micro",MUTED)
	_btn("cal/prev",546,101,30,21,"<")
	_btn("cal/today",581,101,74,21,"Today",false,int(calendar.get("today",0))==0)
	_btn("cal/next",660,101,30,21,">")
	_rect(69,128,627,1,RULE)
	var first:int=int(calendar.get("first",0))
	var length:int=int(calendar.get("length",28))
	var rows:int=ceili((first+length)/7.0)
	var ch:int=mini(54,222/rows)                 # four weeks: tall rows; five or six: shorter
	var names:=["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
	for c in 7:
		var n:String=names[c]
		_txt(CAL_X+c*CAL_W+(CAL_W-2-_width(n,"label"))/2,133,n,"label",OCHRE if c>=5 else MUTED)
	var days:Dictionary=calendar.get("days",{})
	var today:int=int(calendar.get("today",0))
	for cell in rows*7:
		var date:=cell-first+1
		var x:=CAL_X+(cell%7)*CAL_W
		var y:=CAL_Y+(cell/7)*ch
		if date<1 or date>length:
			_rect(x,y,CAL_W-2,ch-2,"#e7e3d9")
			continue
		var info:Dictionary=days.get(date,{})
		var is_today:=date==today
		_rect(x,y,CAL_W-2,ch-2,"#f6e2cb" if is_today else ("#f3e9dc" if info.get("festival",false) else "#f0eee7"))
		_bevel(x,y,CAL_W-2,ch-2,"#fffdf5","#d8d1c3")
		_txt(x+5,y+2,str(date),"label",OCHRE if is_today else INK)
		if info.get("sky",false):                       # a small star: something to see from the lounge or the bay
			_stars(x+CAL_W-15,y+5,1.0,1,"#d9a441")
		if info.get("festival",false):                  # a pennant on a pole
			var fx:=x+7
			var fy:=y+ch-24
			var cloth:=["#ffd376","#d18536","#8d4826"] if info.get("gold",false) else ["#c9788a","#a8586c","#7e3f52"]
			_rect(fx-1,fy,1,20,"#8a7766")
			_rect(fx,fy,1,20,"#5b4a3e")
			_rect(fx-2,fy+19,5,1,"#5b4a3e")
			for k in 8:
				var run:=14-int(abs(k-3.5)*3.5)
				_rect(fx+1,fy+1+k,run,1,cloth[0] if k<2 else (cloth[1] if k<6 else cloth[2]))
		var heads:Array=info.get("heads",[])
		for h in heads.size():                           # whoever's birthday it is, a face in the corner
			var hx:=x+CAL_W-28-h*25
			_img(str(heads[h]),hx,y+ch-26,24,22)
		if is_today:
			_outline(x,y,CAL_W-2,ch-2,ORANGE)
			_outline(x+1,y+1,CAL_W-4,ch-4,ORANGE)
		_hit("calday/"+str(date),x,y,CAL_W-2,ch-2)
	# the card for the day pointed at (or picked, or today)
	var shown:=0
	for id in [_hover_id,_focus_id]:
		if str(id).begins_with("calday/"):
			shown=str(id).trim_prefix("calday/").to_int()
			break
	if shown==0: shown=cal_pick
	if shown==0: return
	var info2:Dictionary=days.get(shown,{})
	var lines:Array=info2.get("lines",[])
	var title:="%s %d, %s" % [str(calendar.get("season","")),shown,names[(first+shown-1)%7]]
	var w:=_width(title,"strong")+16
	var wrapped:Array=[]
	for ln in lines:
		for part in _wrap_lines(str(ln),260,"label"): wrapped.append(part)
	if wrapped.is_empty(): wrapped.append("Nothing on.")
	for ln in wrapped: w=maxi(w,_width(str(ln),"label")+16)
	var h:=26+wrapped.size()*16
	var cell2:=shown-1+first
	var cx:=CAL_X+(cell2%7)*CAL_W
	var cy:=CAL_Y+(cell2/7)*ch
	var bx:=cx+CAL_W+2 if cx+CAL_W+2+w<=700 else cx-w-4
	var by:=clampi(cy,96,384-h)
	_rect(bx+3,by+3,w,h,"#25292633")
	_rect(bx,by,w,h,DARK)
	_outline(bx,by,w,h,"#5b6458")
	_txt(bx+8,by+5,title,"strong",APRICOT)
	for i in wrapped.size():
		_txt(bx+8,by+24+i*16,str(wrapped[i]),"label",IVORY)

# A chest (30 Nov, Stardew-style): what's in it as a grid on top, your pack below. Click a stack to move all of it
# across; Shift-click moves half. Hover for its card. "Add matching" puts in everything you carry that the chest
# already holds. The hotel desk's storage and pantry use this too.
const CHEST_COLS := 12
const CHEST_ROWS := 3

func _storage() -> void:
	_heading(storage_name,"")
	_rect(76,129,108,7,"#f8f7f1")
	var per:=CHEST_COLS*CHEST_ROWS
	var pages:=maxi(1,ceili(storage_chest.size()/float(per)))
	storage_page_chest=clampi(storage_page_chest,0,pages-1)
	_txt(66,130,"IN THE CHEST","micro",MUTED)
	_txt(142,130,"CLICK: MOVE THE STACK    SHIFT-CLICK: HALF","micro",MUTED)
	if pages>1:
		_btn("take_pages/prev",604,127,28,17,"<",false,storage_page_chest>0)
		_txt(640,130,"%d/%d"%[storage_page_chest+1,pages],"micro",MUTED)
		_btn("take_pages/next",672,127,28,17,">",false,storage_page_chest+1<pages)
	for k in per:
		var i:=storage_page_chest*per+k
		var x:=66+(k%CHEST_COLS)*53
		var y:=146+floori(k/float(CHEST_COLS))*42
		var has:=i<storage_chest.size()
		_img("slot_rest" if has else "slot_empty",x,y,50,40)
		if not has: continue
		var v:Array=storage_chest[i]
		_img(str(v[0]),x+10,y+5,30,30)
		if int(v[1])>1: _stack_count(x+47,y+27,int(v[1]))
		_hit("take/"+str(i),x,y,50,40)
	if storage_chest.is_empty():
		_txt(70,158,"Empty. Click something in your pack to put it in.","label",MUTED)
	# your pack
	_rect(66,273,636,1,RULE)
	_txt(66,278,"YOUR PACK","micro",MUTED)
	var matching:=false
	for e in storage_chest:
		if int(item_counts.get(str(e[0]),0))>0: matching=true
	_btn("storeall",580,275,120,17,"Add matching",false,matching)
	for k in 24:
		var x:=66+(k%12)*53
		var y:=292+floori(k/12.0)*42
		var id:=_bag_item(k)
		_img("slot_empty" if id=="" else "slot_rest",x,y,50,40)
		if k<8 and hints: _txt(x+3,y+1,str(k+1),"micro",MUTED)
		if id=="": continue
		_img(id,x+10,y+5,30,30)
		var n:=int(item_counts.get(id,0))
		if n>1: _stack_count(x+47,y+27,n)
		_hit("storeslot/"+str(k),x,y,50,40)

func _storage_tip(id: String, n: int, where: String) -> void:
	if id=="" or not catalog.has(id): return
	var obj:Array=catalog[id]
	var rows:Array=[["title",str(obj[0])],["sub",str(obj[2]).to_upper()]]
	if str(obj[3])!="": rows.append(["text",str(obj[3]),TIP_DIM])
	rows.append(["rule"])
	rows.append(["pair",where,str(n),TIP_TEXT])
	_tip(rows,220)

# The day summary (30 Nov, after Stardew's): what the shipping crate and the hotel made overnight, a line per kind
# (shop sales aren't counted), each with a + that opens what made it up on the right. The hotel's line opens on
# its own after a hotel night: the guests' moods, their pay, and the stars climbing (or slipping) to the new rating.
var recap_cats: Array = []        # [{"name", "icon", "total", "lines": [[item, count, scrip]], "hotel"?}]
var recap_open := -1
var recap_page := 0
const RECAP_LINES := 8

func _recap() -> void:
	_heading("Day summary",recap.get("day","").to_upper())
	_rect(76,129,108,7,"#f8f7f1")
	var total:=0
	for i in recap_cats.size():
		var c:Dictionary=recap_cats[i]
		total+=int(c["total"])
		var y:=136+i*33
		var on:=i==recap_open
		_rect(66,y,300,29,"#f2ddc8" if on else "#f0eee7")
		_bevel(66,y,300,29,"#fffdf5","#d7c4ae" if on else "#d8d1c3")
		if on: _rect(66,y,3,29,ORANGE)
		_img(str(c["icon"]),72,y+3,22,22)
		_txt(101,y+4,str(c["name"]),"strong")
		_recap_amount(358,y+5,_tally_shown(i,int(c["total"])),_tally_t-_tally_start(i)-TALLY_LINE)
		var has_more:=not (c["lines"] as Array).is_empty() or bool(c.get("hotel",false))
		if has_more:
			_btn("recapcat/"+str(i),372,y+4,22,21,"-" if on else "+",on)
	var ty:=136+recap_cats.size()*33+4
	_rect(66,ty-3,300,1,RULE)
	_rect(66,ty,300,30,"#eddbc7")
	_bevel(66,ty,300,30,"#fffdf5","#c9b49c")
	_img("i_scrip",74,ty+8,14,14,OCHRE)
	_txt(101,ty+4,"Total","strong")
	_recap_amount(358,ty+5,_tally_shown(-1,total),_tally_t-_tally_start(-1)-TALLY_TOTAL)
	# the right: what the open line was made of
	_rect(410,136,290,240,"#f0eee7")
	_bevel(410,136,290,240,"#fffdf5","#d8d1c3")
	if recap_open<0 or recap_open>=recap_cats.size():
		_wrap(422,150,266,"What Bram's crate run and the hotel made overnight. Press + to see what made up each line.","label",MUTED,15)
		if recap_straw_hat:
			_rect(422,221,266,82,"#f5e3c1")
			_img("straw_hat",429,232,46,46)
			_txt(480,230,"Straw hat earned","strong",OCHRE)
			_wrap(480,251,197,"You shipped %d crops! Find Sesska's gift in your inventory." % straw_hat_target,"label",INK,15)
		elif total==0:
			_wrap(422,200,266,"Nothing shipped last night. Put things in the shipping crate before bed and Bram pays in the morning.","label",MUTED,15)
	else:
		var c2:Dictionary=recap_cats[recap_open]
		_txt(422,142,str(c2["name"]).to_upper(),"micro",MUTED)
		_right(690,142,"%d SCRIP" % int(c2["total"]),"micro",MUTED)
		if bool(c2.get("hotel",false)):
			_recap_hotel_panel()
		else:
			var lines:Array=c2["lines"]
			var pages:=maxi(1,ceili(lines.size()/float(RECAP_LINES)))
			recap_page=clampi(recap_page,0,pages-1)
			for k in range(recap_page*RECAP_LINES,mini(lines.size(),(recap_page+1)*RECAP_LINES)):
				var ln:Array=lines[k]
				var y2:=160+(k-recap_page*RECAP_LINES)*22
				_img(str(ln[0]),422,y2,18,18)
				var nm:=str(catalog[ln[0]][0]) if catalog.has(ln[0]) else str(ln[0]).capitalize()
				_txt(446,y2,_clip("%s  x%d" % [nm,int(ln[1])],170,"label"),"label",INK)
				_right(690,y2,"%d" % int(ln[2]),"label",INK)
				_rect(422,y2+20,268,1,RULE)
			if pages>1:
				_btn("recap_pages/prev",422,343,28,17,"<",false,recap_page>0)
				_txt(458,346,"%d/%d"%[recap_page+1,pages],"micro",MUTED)
				_btn("recap_pages/next",490,343,28,17,">",false,recap_page+1<pages)
	_btn("back",560,343,130,25,"Continue",true)

# A sum in the ledger's style: the number on a recessed strip, right-aligned to `edge`.
# since: seconds since it finished counting (a brief ochre flash as it lands; negative while counting or waiting)
func _recap_amount(edge: int, y: int, amount: int, since: float = 9.0) -> void:
	var t:=str(amount)
	var w:=maxi(72,_width(t,"strong")+14)
	_rect(edge-w,y-2,w,22,"#e6e1d3")
	_bevel(edge-w,y-2,w,22,"#cfc6b4","#fbf8ef")
	if since>=0.0 and since<0.3 and amount>0:
		_outline(edge-w,y-2,w,22,OCHRE)
		_outline(edge-w+1,y-1,w-2,20,OCHRE)
	_right(edge-6,y,t,"strong",INK if amount>0 else MUTED)

func _recap_hotel_panel() -> void:
	var moods:Dictionary=recap_hotel.get("moods",{})
	_txt(422,162,"GUESTS","micro",MUTED)
	if recap_hotel.has("rooms") and recap_hotel.has("meals"):
		_right(684,162,"ROOMS %d   MEALS %d" % [int(recap_hotel.rooms),int(recap_hotel.meals)],"micro",TEAL)
	var my:=178
	for m in ["Ecstatic","Happy","Neutral","Angry"]:
		if int(moods.get(m,0))>0:
			_mood_face(424,my+3,m)
			_txt(442,my,"%d %s" % [int(moods[m]),m.to_lower()],"label",INK)
			my+=19
	if my==178:
		_txt(424,my,"None tonight","label",MUTED)
		my+=19
	if str(recap_hotel.get("lunch_text",""))!="":
		_wrap(422,my+4,266,str(recap_hotel["lunch_text"]),"label",OCHRE if bool(recap_hotel.get("lunch_short",false)) else MUTED,14)
		my+=34
	var before:float=float(recap_hotel.get("from",0.0));var after:float=float(recap_hotel.get("to",0.0))
	var k:=clampf((_recap_t-0.3)/1.2,0.0,1.0)
	var shown:=lerpf(before,after,1.0-pow(1.0-k,3.0))
	_txt(422,my+6,"RATING","micro",MUTED)
	_stars(422,my+22,shown,5,OCHRE)
	var big:=k>=1.0 and absf(after-before)>0.005
	_txt(482,my+18,"%.2f stars" % shown,"strong",(TEAL if after>before else "#b23a2e") if big else INK)
	if k>=1.0:
		var arrow:="up" if after>before+0.005 else ("down" if after<before-0.005 else "steady")
		_txt(422,my+40,"%s from %.2f%s" % [arrow.capitalize(),before,". Guests checked out" if bool(recap_hotel.get("left",false)) else ""],"label",MUTED)

func _dialog() -> void:
	hits.clear()
	var bottom := _bounds.end.y - 432
	_img("case_talkplate",96,339+bottom,575,77)
	var portrait=str(dialogue.get("portrait",""))
	if portrait!="":_img(portrait,109,346+bottom,64,59)
	_txt(183,345+bottom,dialogue.get("speaker",""),"strong",OCHRE)
	var lines:Array=dialogue.get("lines",[""])
	_wrap(184,368+bottom,421,str(lines[int(dialogue.get("index",0))]),"body",INK,16)
	_img("i_mark",643,386+bottom,12,12,OCHRE);_hit("advance",96,339+bottom,575,77)

# ---------------------------------------------------------------- Echo Landing: the talk box (24 Nov)
# The cream dialogue box in the datapad's style, at the foot of the screen or (talk.top) the head, with the
# speaker's portrait, the line typing out, and any choices listed inside it, as in Stardew.
const TALK_W := 640
func _talk_height() -> int:
	var lines: int = maxi(1, _wrap_lines(str(talk.get("text","")), _talk_text_w(), "body").size())
	var h: int = 46 + lines * 18
	var opts: Array = talk.get("options", [])
	if not opts.is_empty():
		h += 6 + opts.size() * 24
	return maxi(h, _talk_face_box() + 28 if str(talk.get("portrait","")) != "" else 70)
func _talk_text_w() -> int:
	return TALK_W - (_talk_face_box() + 38 if str(talk.get("portrait","")) != "" else 34)
# Cast portraits have 128 native pixels. Animated signals use 256 px cells
# with 2 x 2 color blocks. Draw both on the same integer grid. Small props retain
# their own size. Reserve the same space while the picture is loading.
const TALK_FACE_MAX := 160.0
const TALK_FACE_NATIVE := 128.0
func _talk_face_side() -> float:
	var pic: Texture2D = extra_textures.get(str(talk.get("portrait", "")))
	return TALK_FACE_NATIVE if pic == null else minf(TALK_FACE_NATIVE, pic.get_height())
func _talk_face_scale() -> int:
	return maxi(1, floori(TALK_FACE_MAX * _px / _talk_face_side()))
func _talk_face_size() -> float:
	return _talk_face_scale() * _talk_face_side() / _px
# A face sits in a wooden frame lined with old paper, drawn on the same grid with 8 pixels to spare all round
# (tools/dev/talk_portrait_frame.py). Small props keep the plain backing.
const TALK_FRAME_EDGE := 8.0
func _talk_face_framed() -> bool:
	return _talk_face_side() == TALK_FACE_NATIVE
func _talk_face_box() -> int:
	if _talk_face_framed():
		return int(ceil(_talk_face_size() * (TALK_FACE_NATIVE + 2 * TALK_FRAME_EDGE) / TALK_FACE_NATIVE))
	return int(ceil(_talk_face_size())) + 8
# A UI coordinate moved onto the nearest screen pixel, so a picture drawn there lines up with the screen's grid.
func _on_screen_grid(v: float, origin: int) -> float:
	return round((v - origin) * _px) / _px + origin
# The box's rectangle in UI pixels (768 x 432 and any extra width or height the window has).
func talk_rect(top: bool) -> Rect2i:
	var h := _talk_height()
	var x := (768 - TALK_W) / 2
	var y: int = _bounds.position.y + 12 if top else _bounds.end.y - 12 - h
	return Rect2i(x, y, TALK_W, h)
# The same rectangle in the canvas the world is drawn on (scripts/dialogue_box.gd keeps the box off the people).
func talk_canvas_rect(top: bool) -> Rect2:
	var r := talk_rect(top)
	var xf := get_global_transform_with_canvas() * _layout
	return Rect2(xf * Vector2(r.position), xf.basis_xform(Vector2(r.size)))
# Which listed choice is under a point in the canvas, or -1.
func talk_option_at(canvas_pos: Vector2) -> int:
	var ui: Vector2 = _layout.affine_inverse() * (get_global_transform_with_canvas().affine_inverse() * canvas_pos)
	for i in _talk_rows.size():
		if Rect2(_talk_rows[i]).has_point(ui):
			return i
	return -1
func _nine(id: String, x: int, y: int, w: int, h: int, c: int, whole_middle := false) -> void:
	var tx: Texture2D = extra_textures.get(id, Art.TEXTURES.get(id))
	if tx == null: return
	var tw := tx.get_width(); var th := tx.get_height()
	# corners as drawn; the edges and middle from a plain stretch of the art (its notches come after). whole_middle:
	# the art between the corners, for small plates like the vitals one (12 Dec: rows 20-60 ran into its bottom edge)
	var src_x := [[0, c], [c, tw - 2 * c] if whole_middle else [20, 40], [tw - c, c]]
	var src_y := [[0, c], [c, th - 2 * c] if whole_middle else [20, 40], [th - c, c]]
	var dst_x := [[x, c], [x + c, w - 2 * c], [x + w - c, c]]
	var dst_y := [[y, c], [y + c, h - 2 * c], [y + h - c, c]]
	for j in 3:
		for i in 3:
			commands.append(["g", id, dst_x[i][0], dst_y[j][0], dst_x[i][1], dst_y[j][1], src_x[i][0], src_y[j][0], src_x[i][1], src_y[j][1], "#ffffff"])
func _talk() -> void:
	_talk_rows.clear()
	var r := talk_rect(bool(talk.get("top", false)))
	var x := r.position.x; var y := r.position.y; var w := r.size.x; var h := r.size.y
	_nine("case_dialogbox", x, y, w, h, 12)
	# the art's two little notches, at the same distance from the right-hand corners as on the original
	commands.append(["g", "case_dialogbox", x + w - 136, y, 77, 12, 220, 0, 77, 12, "#ffffff"])
	commands.append(["g", "case_dialogbox", x + w - 100, y + h - 12, 58, 12, 256, 193, 58, 12, "#ffffff"])
	var tx := x + 18
	var portrait := str(talk.get("portrait", ""))
	if portrait != "":
		var box := _talk_face_box()
		if _talk_face_framed():
			var unit := _talk_face_size() / TALK_FACE_NATIVE
			var inner := (box - _talk_face_size()) / 2.0
			var full := unit * (TALK_FACE_NATIVE + 2 * TALK_FRAME_EDGE)
			var frame_x := _on_screen_grid(x + 14 + inner, _bounds.position.x) - unit * TALK_FRAME_EDGE
			var frame_y := _on_screen_grid(y + 14 + inner, _bounds.position.y) - unit * TALK_FRAME_EDGE
			commands.append(["g", "talk_portrait_frame", frame_x, frame_y, full, full, 0, 0, 144, 144, "#ffffff"])
		else:
			_rect(x + 14, y + 14, box, box, "#bd896a")
			_outline(x + 14, y + 14, box, box, "#aa917c")
			_bevel(x + 15, y + 15, box - 2, box - 2, "#fffdf5", "#d4ccbe")
		var pic: Texture2D = extra_textures.get(portrait)
		if pic != null:
			var frames: int = maxi(1, int(talk.get("frames", 1)))
			var fw: float = float(pic.get_width()) / frames
			var frame: int = clampi(int(talk.get("frame", 0)), 0, frames - 1)
			var rows := maxi(1, int(talk.get("rows", 1)))
			var fh := float(pic.get_height()) / rows
			var row := clampi(int(talk.get("row", 0)), 0, rows - 1)
			var side := _talk_face_size()
			var px := _on_screen_grid(x + 14 + (box - side) / 2.0, _bounds.position.x)
			var py := _on_screen_grid(y + 14 + (box - side) / 2.0, _bounds.position.y)
			commands.append(["g", portrait, px, py, side, side, frame * fw, row * fh, fw, fh, "#ffffff"])
		tx = x + box + 26
	var speaker := str(talk.get("speaker", ""))
	if speaker != "":
		_txt(tx, y + 13, speaker, "strong", OCHRE)
	# the line, typed out so far: wrapped as a whole, so words don't jump from one row to the next as they come
	var left: int = int(talk.get("shown", 0))
	var ty := y + (35 if speaker != "" else 16)
	for ln in _wrap_lines(str(talk.get("text", "")), _talk_text_w(), "body"):
		if left <= 0: break
		var row_text := str(ln)
		_txt(tx, ty, row_text.substr(0, left), "body", INK)
		left -= row_text.length() + 1
		ty += 18
	var opts: Array = talk.get("options", [])
	if not opts.is_empty() and bool(talk.get("done", false)):
		var oy: int = y + h - 12 - opts.size() * 24
		var at: int = int(talk.get("at", 0))
		for i in opts.size():
			var row := Rect2i(tx - 4, oy + i * 24, x + w - 16 - (tx - 4), 21)
			_talk_rows.append(row)
			var on := i == at
			_rect(row.position.x, row.position.y, row.size.x, row.size.y, ORANGE if on else "#f1eee7")
			_outline(row.position.x, row.position.y, row.size.x, row.size.y, "#864c35" if on else "#cbc7ba")
			_bevel(row.position.x + 1, row.position.y + 1, row.size.x - 2, row.size.y - 2, "#e6ac84" if on else "#fffdf5", "#985434" if on else "#d4ccbe")
			_txt(row.position.x + 8, row.position.y + 3, "%d." % (i + 1), "label", IVORY if on else MUTED)
			_txt(row.position.x + 26, row.position.y + 3, str(opts[i]), "label", IVORY if on else INK)
	elif bool(talk.get("done", false)):
		_img("i_mark", x + w - 26, y + h - 24, 12, 12, OCHRE)

func _pause_menu() -> void:
	hits.clear()
	_rect(_bounds.position.x,_bounds.position.y,_bounds.size.x,_bounds.size.y,"#20272290")
	_img("case_pauseplate",265,132,238,168)
	_img("i_mark",285,150,18,18,OCHRE)
	_txt(311,147,"Station menu","mid")
	_btn("resume",285,176,198,24,"Resume",true)
	_btn("settings",285,204,96,23,"Settings")
	_btn("relictab",387,204,96,23,"Relic tasks")
	_btn("title",285,231,198,23,"Return to title")
	_btn("quit",285,258,198,23,"Exit to desktop")

func _emotes() -> void:
	hits.clear()
	_img("case_emoteplate",212,185,345,180)
	_txt(233,199,"Emotes","mid")
	_btn("back",483,201,52,21,"Close")
	for i in EMOTES.size():
		var x:=232+(i%7)*44;var y:=237+floori(i/7.0)*52
		_img("emote_"+str(i),x+7,y,28,28)
		_txt(x+(43-_width(EMOTES[i].capitalize(),"micro"))/2,y+29,EMOTES[i].capitalize(),"micro",MUTED)
		_hit("emote/"+str(i),x,y,43,44)

func select_slot(index: int) -> void:
	active_slot=clampi(index,0,7)
	refresh()
	hotbar_changed.emit(hotbar.duplicate(),active_slot)
func _back() -> void:
	if page=="Recap" and _tally_t<_tally_end():
		_tally_t=_tally_end()+0.01      # Esc or Tab while it counts: show it all first
		refresh()
		return
	if _held>=0:
		_held=-1
		refresh()
		return
	if _overlay!="":
		_close_overlay()
		return
	match page:
		"Map": show_page(_map_parent);_map_parent="HUD"
		"Field book": notebook.back(self)
		"Soundings": sounder.back(self)
		"Relics":
			if relic_detail >= 0:
				relic_detail = -1
				_focus_id = ""
				_hover_id = ""
				refresh()
			else:
				show_page(_relic_parent)
		"Controls": show_page("System")
		"Fish": show_page(_fish_parent)
		"Lore": show_page(_lore_parent)
		"HUD": show_page("Pause")
		"System":show_page(_system_parent);_system_parent="HUD"
		"Pause","Emotes":show_page("HUD")
		"Dialogue": _advance()
		"Shop","Storage","Shipping","Perk": show_page(_return_page)
		"Recap":
			show_page(_return_page)
			recap_closed.emit()
		_: show_page("HUD")
func _advance() -> void:
	if int(dialogue.get("index",0))+1 < dialogue.get("lines",[]).size():
		dialogue.index+=1
		refresh()
	else:
		show_page(_return_page)
		dialogue_advanced.emit()
func _open_overlay(kind:String,id:String="") -> void:
	_overlay_return=kind if _focus_exists(kind) else _focus_id
	_overlay=kind
	_overlay_id=id
	_choice_page=0
	_focus_id="modal/cancel"
	_hover_id=""
	refresh()

func _close_overlay() -> void:
	_overlay=""
	_overlay_id=""
	_focus_id=_overlay_return
	_overlay_return=""
	_focus_moved=false
	_hover_id=""
	refresh()

func _overlay_draw() -> void:
	hits.clear()
	_rect(_bounds.position.x,_bounds.position.y,_bounds.size.x,_bounds.size.y,"#272c2999")
	_img("case_dialogbox",206,115,356,205)
	_btn("modal/cancel",473,135,69,23,"Cancel")
	if _overlay=="gear":
		var slot:Array=GEAR_SLOTS.filter(func(v):return v[0]==_overlay_id)[0]
		_txt(229,139,slot[3],"mid")
		var fitted:String=equipment.get(slot[0],"")
		_txt(229,169,"Equipped: "+str(catalog[fitted][0]) if catalog.has(fitted) else "Slot empty","body",MUTED)
		var choices:Array=[]
		for id in catalog:
			if gear_types.get(id,"")==slot[2] and _spare_copies(id)>0 and fitted!=id:
				choices.append(id)
		var num_pages:=maxi(1,ceili(choices.size()/2.0))
		_choice_page=clampi(_choice_page,0,num_pages-1)
		if choices.is_empty():
			_txt(229,205,"No other compatible gear in your pack.","body",MUTED)
		for i in range(_choice_page*2,mini(_choice_page*2+2,choices.size())):
			var id:String=choices[i]
			var y:=195+31*(i%2)
			_img(id,230,y,25,25)
			_btn("modal/wear/"+id,263,y,278,24,catalog[id][0])
		if num_pages>1:
			_btn("modal/prev",229,259,66,19,"Previous",false,_choice_page>0)
			_btn("modal/next",303,259,60,19,"Next",false,_choice_page+1<num_pages)
		_btn("modal/remove",229,282,97,21,"Unequip",false,fitted!="")
		if slot[0]=="hat" and straw_hat_target>0:
			var tip:="Straw hat at Sesska's" if crops_shipped>=straw_hat_target else "Straw hat   %d/%d shipped" % [crops_shipped,straw_hat_target]
			_img("straw_hat",334,281,22,22)
			_txt(360,286,tip,"micro",OCHRE)
	elif _overlay=="trash":
		var available:=_spare_copies(_overlay_id)
		_img("i_trash",228,138,22,22,OCHRE)
		_txt(258,136,"Discard item","mid")
		_img(_overlay_id,229,185,48,48)
		_txt(291,184,catalog[_overlay_id][0],"strong")
		_txt(291,208,"%d available"%available if available>0 else "Unequip first to discard.","body",MUTED)
		_btn("modal/discard_one",229,266,145,27,"Discard one",true,available>0)
		_btn("modal/discard_all",382,266,159,27,"Discard stack",false,available>1)
	elif _overlay in ["title","quit"]:
		var label := "Return to title" if _overlay=="title" else "Exit to desktop"
		_txt(229,139,label+"?","mid")
		_txt(229,182,"Save and end this session?","body")
		if session_role=="host":
			_txt(229,207,"Your partner will return to the title.","body",MUTED)
		elif session_role=="guest":
			_txt(229,207,"The host can keep playing.","body",MUTED)
		elif _overlay=="title":
			_txt(229,207,"Echo Landing will stay open.","body",MUTED)
		else:
			_txt(229,207,"Echo Landing will close.","body",MUTED)
		_btn("modal/"+_overlay,373,266,168,27,label,true)

func _modal_action(action:String) -> void:
	match action:
		"cancel":
			_close_overlay()
		"quit","title":
			if _overlay==action:
				_close_overlay()
				if action=="title": title_requested.emit()
				else: quit_requested.emit()
		"prev","next":
			_choice_page+=1 if action=="next" else -1
			refresh()
		"discard_one","discard_all":
			if _overlay!="trash":return
			var id:=_overlay_id
			var amount:=mini(1,_spare_copies(id)) if action=="discard_one" else _spare_copies(id)
			_close_overlay()
			if amount>0:discard_requested.emit(id,amount)
		_:
			if _overlay!="gear":return
			var key:=_overlay_id
			if action=="remove":
				equipment.erase(key)
			elif action.begins_with("wear/"):
				var id:=action.trim_prefix("wear/")
				for slot in GEAR_SLOTS:
					if slot[0]==key and gear_types.get(id,"")==slot[2] and _spare_copies(id)>0:
						equipment[key]=id
						break
			_close_overlay()
			equipment_changed.emit(equipment.duplicate())

func _activate(id: String) -> void:
	if _overlay!="":
		if id.begins_with("modal/"): _modal_action(id.trim_prefix("modal/"))
		return
	var pair:=id.split("/",true,1)
	var arg:=pair[1] if pair.size()>1 else ""
	var sound:=_press_sound(pair[0],arg)
	if sound!="": ui_sound.emit(sound)
	match pair[0]:
		"open":
			_map_parent="HUD"
			_system_parent="HUD"
			show_page(arg)
			return
		"relictab": _toggle_relics();return
		"fishtab": _toggle_fish();return
		"loretab": _toggle_lore();return
		"lore": lore_index=arg.to_int()
		"fish": fish_index=arg.to_int()
		"trash":
			_held=-1
			if page=="Inventory" and catalog.has(item_selection):_open_overlay("trash",item_selection)
			return
		"quit","title":
			if page in ["System","Pause"]:_open_overlay(pair[0])
			return
		"armour_visibility":
			armour_hidden=not armour_hidden
			armour_visibility_changed.emit(armour_hidden)
			refresh()
			return
		"gear": _open_overlay("gear",arg);return
		"skill": skill_index=arg.to_int()
		"relic":
			relic_index = arg.to_int()
			relic_detail = -1
			bundle_index = 0
		"relicstar", "relicbundle":
			relic_detail = arg.get_slice(":", 0).to_int()
			_focus_id = ""
			_hover_id = ""
		"job_repair":
			_relic_parent = "Journal"
			show_page("Relics")
			for i in custodians.size():
				for j in custodians[i].bundles.size():
					if custodians[i].bundles[j].get("key", "") == arg:
						relic_index = i
						relic_detail = j
		"pin_repair":
			repair_pinned.emit(arg)
		"book": notebook.open(self,arg=="journal")
		"leaf": notebook.turn(self,arg.to_int())
		"play_note": notebook.play(self)
		"plate":
			sounder.action(self, arg)
		"bundle": bundle_index+=1 if arg=="next" else -1
		"skill_pages":skill_index=clampi((floori(skill_index/4.0)+(1 if arg=="next" else -1))*4,0,skills.size()-1)
		"perkoffer":
			perk_offer.emit(arg)
			return
		"perkpick":
			if not perk_offer_data.is_empty():
				perk_chosen.emit(str(perk_offer_data.get("skill","")),arg)
			return
		"skillrow","skillpip": pass
		"relic_pages":
			relic_index=clampi((floori(relic_index/4.0)+(1 if arg=="next" else -1))*4,0,custodians.size()-1)
			bundle_index=0
		"resume": show_page("HUD");resume_requested.emit();return
		"settings": _system_parent="Pause";show_page("System");return
		"emote":
			show_page("HUD")
			emote_selected.emit(EMOTES[arg.to_int()])
			return
		"back":
			if page=="Recap" and _tally_t<_tally_end():
				_tally_t=_tally_end()+0.01     # Continue while it counts: show it all now
				if _recap_total()>0: ui_sound.emit("recipe_new")
				refresh()
				return
			_back();return
		"advance": _advance();return
		"cal":
			cal_pick=0
			calendar_turn.emit({"prev":-1,"next":1}.get(arg,0))
			return
		"calday": cal_pick=arg.to_int()
		"shipslot":
			var sk:=arg.to_int()
			var sid:=_bag_item(sk)
			if sid=="": return
			if int(ship_prices.get(sid,0))<=0:
				notify_player("Bram doesn't take that.")
				return
			ship_action.emit("ship/"+str(sk))
			return
		"shipundo":
			if ship_last!="": ship_action.emit("undo")
			return
		"shipall":
			ship_action.emit("all")
			return
		"hotrow":
			hotbar_row.emit(-1 if arg=="prev" else 1)
			return
		"recapcat":
			var ri:=arg.to_int()
			recap_open=-1 if recap_open==ri else ri
			recap_page=0
			if recap_open>=0 and bool(recap_cats[recap_open].get("hotel",false)): _recap_t=0.0
		"recap_pages": recap_page+=1 if arg=="next" else -1
		"slot":
			if page=="Inventory" and _held>=0:
				_move_held(arg.to_int())
			else:
				select_slot(arg.to_int());return
		"bagslot":
			var k:=arg.to_int()
			if _held>=0:
				_move_held(k)
			elif _bag_item(k)!="":
				_held=k
				item_selection=_bag_item(k)
		"item": item_selection=arg
		"perk": perk_selection=arg
		"filter":
			_held=-1
			bag_filter=arg
			bag_page=0
			_ensure_item()
		"bag":
			bag_page+=1 if arg=="next" else -1
			_ensure_item()
			var shown:=_items()
			if bag_page*24<shown.size(): item_selection=shown[bag_page*24]
		"wear":
			var slot := str(gear_types.get(item_selection,""))
			if slot=="ring":
				if equipment.has("ring1") and equipment.has("ring2"):
					notify_player("Choose a ring slot to replace.")
					return
				slot="ring2" if equipment.has("ring1") else "ring1"
			if slot!="" and _spare_copies(item_selection)>0:
				equipment[slot]=item_selection
				equipment_changed.emit(equipment.duplicate())
				refresh()
		"equip":
			if catalog.has(item_selection) and int(item_counts.get(item_selection,0))>0:
				hotbar[active_slot]=item_selection
				hotbar_changed.emit(hotbar.duplicate(),active_slot)
				notify_player("Pinned to slot "+str(active_slot+1))
		"use":
			if catalog.has(item_selection) and int(item_counts.get(item_selection,0))>0:item_used.emit(item_selection)
		"recipe_filter":
			recipe_filter=arg
			craft_page=0
		"craft_pages": craft_page+=1 if arg=="next" else -1
		"craftcell":
			var ci:=arg.to_int()
			if ci>=0 and ci<recipes.size():
				recipe_index=ci
				match _recipe_state(ci):
					"ready": craft_requested.emit(ci)
					"station": notify_player("Needs the "+str(recipes[ci][4]))
					"short": notify_player("Not enough materials")
					_: notify_player("Not learned yet")
		"cbag": pass
		"jobs_pages":
			var order:=_job_order()
			var at:=maxi(0,order.find(job_index))
			var to:=clampi((floori(at/float(QUEST_ROWS))+(1 if arg=="next" else -1))*QUEST_ROWS,0,order.size()-1)
			if not order.is_empty(): job_index=order[to]
		"crew_pages": crew_page+=1 if arg=="next" else -1
		"crewrow": crew_index=arg.to_int()
		"shop_pages":
			shop_page=clampi(shop_page+(1 if arg=="next" else -1),0,maxi(0,ceili(_shop_rows().size()/float(SHOP_ROWS))-1))
			shop_sel=-1
		"shoprow":
			var si2:=arg.to_int()
			shop_sel=-1 if shop_sel==si2 else si2
			shop_qty=1
		"qty":
			var rows2:=_shop_rows()
			if shop_sel>=0 and shop_sel<rows2.size():
				var bulk2:=_bulk(rows2[shop_sel])
				var most2:=int(bulk2[1])
				match arg:
					"down": shop_qty=maxi(1,shop_qty-1)
					"up": shop_qty=mini(most2,shop_qty+1)
					"max": shop_qty=maxi(1,most2)
					"go":
						if str(bulk2[0])!="" and most2>=1:
							shop_action.emit("%s/%s/%d" % [BULK[bulk2[0]],str(rows2[shop_sel][0]),clampi(shop_qty,1,most2)])
							shop_qty=1
		"geode":
			if arg=="skip":
				geode_finds=[]
				refresh()
			else: _geode_next()
			return
		"store_pages":storage_page_bag=clampi(storage_page_bag+(1 if arg=="next" else -1),0,maxi(0,ceili(storage_bag.size()/4.0)-1))
		"take_pages":storage_page_chest=clampi(storage_page_chest+(1 if arg=="next" else -1),0,maxi(0,ceili(storage_chest.size()/float(CHEST_COLS*CHEST_ROWS))-1))
		"take":
			var si:=arg.to_int()
			if si>=0 and si<storage_chest.size():
				var have:=int(storage_chest[si][1])
				storage_moved.emit(str(storage_chest[si][0]),false,maxi(1,have/2) if Input.is_key_pressed(KEY_SHIFT) and have>1 else -1)
		"storeslot":
			var sid:=_bag_item(arg.to_int())
			if sid!="":
				var have2:=int(item_counts.get(sid,0))
				storage_moved.emit(sid,true,maxi(1,have2/2) if Input.is_key_pressed(KEY_SHIFT) and have2>1 else -1)
		"storeall":
			for e in storage_chest.duplicate():
				if int(item_counts.get(str(e[0]),0))>0: storage_moved.emit(str(e[0]),true,-1)
		"materials": material_page+=1 if arg=="next" else -1
		"recipe":
			recipe_index=arg.to_int()
			material_page=0
		"craft":
			if not craft_costs(recipe_index).is_empty():craft_requested.emit(recipe_index)
		"place","maprow": place_index=arg.to_int()
		"mark","person","forage","directory","map_layer","mark_pages":
			sector_panel.activate(self,pair[0],arg)
		"map_pages": place_index=clampi((floori(place_index/8.0)+(1 if arg=="next" else -1))*8,0,maxi(0,places.size()-1))
		"locate":
			var current:=_current_place()
			if current>=0:place_index=current
		"quest_map":
			if job_index<jobs.size():
				var target:=_quest_place(jobs[job_index])
				if target>=0:
					place_index=target
					_map_parent="Journal"
					show_page("Map")
					return
		"controls":
			_controls_view=arg
		"controlspage":
			show_page("Controls")
			return
		"vol":
			var which:=arg.get_slice(":",0)
			var how:=arg.get_slice(":",1)
			var v:=float(volumes.get(which,1.0))
			if how=="down": v-=0.1
			elif how=="up": v+=0.1
			else: v=how.to_int()/10.0
			v=clampf(snappedf(v,0.1),0.0,1.0)
			volumes[which]=v
			volume_changed.emit(which,v)
		"gifts": gift_page+=1 if arg=="next" else -1
		"crew": crew_index=arg.to_int();gift_page=0
		"job": job_index=arg.to_int()
		"track":
			tracked=-1 if tracked==job_index else job_index
			journal_tracked.emit(tracked)
		"opt":
			if arg=="hints": hints=not hints
			elif arg=="scenery": scenery=not scenery
			setting_changed.emit(arg,hints if arg=="hints" else scenery)
		"shop": shop_action.emit(arg)
		"shoptab":
			shop_tab=clampi(arg.to_int(),0,maxi(0,shop_tabs.size()-1))
			shop_page=0
			shop_sel=-1
	refresh()

# Which sound a press makes, worked out before it happens (a bag slot picks up or puts down depending on _held).
# Presses that open a page, use or craft something, or move things to a chest are left to the game, which plays
# its own sound for those.
const QUIET_PRESSES := ["open","resume","settings","emote","back","advance","use","craft","store","take","storeslot","storeall","shop",
		"quest_map","trash","quit","title","gear","relictab"]
func _press_sound(what: String, arg: String) -> String:
	if QUIET_PRESSES.has(what): return ""
	if arg=="next" or arg=="prev": return "page_tick"
	match what:
		"craftcell":
			var ci:=arg.to_int()
			return "" if ci>=0 and ci<recipes.size() and _recipe_state(ci)=="ready" else "click"
		"cbag": return ""
		"bagslot":
			if _held>=0: return "inv_drop"
			return "inv_pick" if _bag_item(arg.to_int())!="" else ""
		"slot":
			return "inv_drop" if page=="Inventory" and _held>=0 else "hotbar"
		"filter","recipe_filter","shoptab","controls","opt","track","equip","locate","shoprow","vol":
			return "click"
		"geode": return ""
		"shipslot","shipundo","shipall": return ""     # the game plays the crate's own sound
		"hotrow": return "hotbar"
		"perkpick","perkoffer": return ""
		"skillrow","skillpip": return ""
		"qty": return "" if arg=="go" else "click"
	return "ui_select"

func _at(p: Vector2) -> String:
	var local: Vector2 = _layout.affine_inverse() * p
	for j in range(hits.size()-1,-1,-1):
		var h:Array=hits[j]
		if Rect2(h[1],h[2],h[3],h[4]).has_point(local):return str(h[0])
	return ""
func _focus_exists(id: String) -> bool:
	if id != "":
		for h in hits:
			if h[0] == id:
				return true
	return false

func _entry_focus() -> String:
	if page == "HUD" or hits.is_empty():
		return ""
	if _overlay != "":
		return "modal/cancel"
	var target := ""
	match page:
		"Pause": target = "resume"
		"Inventory": target = "filter/" + bag_filter
		"Crafting": target = "recipe_filter/" + recipe_filter
		"Skills": target = "skillrow/"
		"Crew": target = "crewrow/"
		"Map": target = "directory/" if _focus_exists("directory/0") else "map_layer/0"
		"Journal": target = "job/"
		"System": target = "opt/hints"
		"Controls": target = "controls/" + _controls_view
		"Emotes": target = "emote/"
		"Shop": target = "shoptab/" + str(shop_tab)
		"Fish": target = "fish/"
		"Lore": target = "lore/"
		"Calendar": target = "calday/" + str(calendar_day)
		"Storage","Shipping","Recap","Perk": target = "back"
	if target != "":
		for h in hits:
			if h[0] == target or (target.ends_with("/") and str(h[0]).begins_with(target)):
				return str(h[0])
	return "back" if _focus_exists("back") else str(hits[0][0])

func _draw_focus() -> void:
	if page!="HUD" and not _focus_exists(_focus_id):
		_focus_id = _entry_focus()
		_focus_moved = false
	if not _focus_exists(_hover_id):
		_hover_id = ""
	for h in hits:
		if h[0] == _hover_id and page != "Relics":
			_outline(h[1]+1,h[2]+1,h[3]-2,h[4]-2,ORANGE)
		elif not _pointer_active and h[0] == _focus_id:
			# Two rims keep the selection visible on ivory paper, filled
			# actions and the dark map, even when colour cues are lost.
			_outline(h[1]-1,h[2]-1,h[3]+2,h[4]+2,HUD_INK)
			_outline(h[1],h[2],h[3],h[4],"#f9bd66")
			for corner in [h[1],h[1]+h[3]-4]:
				_rect(corner,h[2],4,2,"#ffe5a8")
				_rect(corner,h[2]+h[4]-2,4,2,"#ffe5a8")

func _focus_step(d: Vector2) -> void:
	if hits.is_empty():return
	_pointer_active = false
	_focus_moved = true
	if page=="Map" and _overlay=="":
		var linked := sector_panel.linked_focus(_focus_id,d)
		if linked!="":
			_focus_id = linked
			_hover_id = ""
			refresh()
			return
	var here: Array=[]
	for h in hits:
		if h[0]==_focus_id:here=h;break
	if here.is_empty():
		_focus_id=_entry_focus()
	else:
		var origin:=Vector2(here[1]+here[3]*0.5,here[2]+here[4]*0.5)
		var best := INF
		var best_aligned := false
		for h in hits:
			var delta:=Vector2(h[1]+h[3]*0.5,h[2]+h[4]*0.5)-origin
			var forward:=delta.dot(d)
			if forward<1:continue
			# Stay in the same row or column when possible. Compare
			# gaps between edges so a wide neighbour wins over a
			# diagonal button whose centre happens to be closer.
			var lateral := absf(delta.cross(d))
			var span := 0.5*float(h[3]+here[3] if d.y!=0 else h[4]+here[4])
			var aligned := lateral < span
			if best_aligned and not aligned:
				continue
			var reach := 0.5*float(h[4]+here[4] if d.y!=0 else h[3]+here[3])
			var gap := maxf(0.0, forward-reach)
			var score := gap+forward*0.05+lateral*0.25+maxf(0.0,lateral-span)*3.25
			if (aligned and not best_aligned) or score < best:
				best_aligned = aligned
				best = score
				_focus_id = h[0]
	_hover_id=""
	refresh()
# The mouse wheel turns the page of the list it's over (25 Nov): residents, recipes, jobs, the bag, a shop...
# Of the Prev / Next pairs on screen it picks the one nearest the pointer (a page with two lists, like storage
# or crafting's materials, pages the one you point at), and presses its Next (wheel down) or Prev (wheel up)
# if that can go further.
func _wheel(down: bool) -> void:
	if _pagers.is_empty():
		return
	var best := ""
	var near := INF
	for name in _pagers:
		var r: Rect2 = _pagers[name]
		# how far the pointer is from the list above the pair: sideways from its span, and below it if lower
		var dx: float = maxf(0.0, maxf(r.position.x - _mouse_ui.x, _mouse_ui.x - r.end.x))
		var dy: float = maxf(0.0, _mouse_ui.y - r.end.y)
		var d := dx * 2.0 + dy
		if d < near:
			near = d
			best = name
	var id: String = (best + "/" if best != "" else "") + ("next" if down else "prev")
	for h in hits:
		if h[0] == id:
			_focus_id = ""
			_activate(id)
			return

func _pointer(event: InputEvent) -> bool:
	var found := _at(get_global_transform_with_canvas().affine_inverse() * event.position)
	_mouse_ui = _layout.affine_inverse() * (get_global_transform_with_canvas().affine_inverse() * event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and _held>=0:
		_held=-1
		refresh()
		return true
	if event is InputEventMouseMotion:
		# A stick returning the virtual cursor off-screen hands focus back.
		var active: bool = event.position.x >= 0 and event.position.y >= 0
		if found != _hover_id or _held>=0 or _pointer_active != active:
			_pointer_active = active
			_hover_id = found
			refresh()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		if _pressed_item!="" and found=="trash" and page=="Inventory" and _overlay=="" and item_counts.get(_pressed_item,0)>0:
			_held=-1
			item_selection=_pressed_item
			_open_overlay("trash",_pressed_item)
		elif _held>=0 and _pressed_item!="" and page=="Inventory" and _overlay=="":
			# dragged and let go over another slot: it goes there too
			var to:=-1
			if found.begins_with("bagslot/"): to=found.trim_prefix("bagslot/").to_int()
			elif found.begins_with("slot/"): to=found.trim_prefix("slot/").to_int()
			if to>=0 and to!=_held:
				_move_held(to)
				ui_sound.emit("inv_drop")
				refresh()
		_pressed_item=""
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and found != "":
			_pointer_active = true
			_hover_id = found
			_pressed_item=found.trim_prefix("item/") if found.begins_with("item/") else (_bag_item(found.trim_prefix("bagslot/").to_int()) if found.begins_with("bagslot/") else "")
			_focus_id = found if page!="HUD" else ""
			_activate(found)
			return true
		if page == "HUD" and found.begins_with("slot/") and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			select_slot(posmod(active_slot+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),8))
			ui_sound.emit("hotbar")
			return true
		if page != "HUD" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_wheel(event.button_index == MOUSE_BUTTON_WHEEL_DOWN)
			return true
	return page != "HUD" or found != ""

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():return
	# (2 Dec) a text box has the keyboard (the co-op chat, scripts/coop_chat.gd): the keys are its, not the hotbar's
	if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit:return
	var handled:=true
	if event is InputEventMouse:
		if _pointer(event):get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if page!="HUD" and _pointer_active:
			_pointer_active = false
			_hover_id = ""
			if event.keycode in [KEY_ENTER,KEY_SPACE] and page!="Dialogue":
				refresh()
				get_viewport().set_input_as_handled()
				return
		if page=="HUD" and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return
		if page=="HUD" and event.keycode in [KEY_ENTER,KEY_SPACE] and not hud_use_shortcut:return
		match event.keycode:
			KEY_TAB:
				if _overlay!="" or page in ["Soundings","Field book","Dialogue","Shop","Storage","Recap","Shipping","Perk"]: _back()
				else: show_page("Inventory" if page=="HUD" else "HUD")
			KEY_ESCAPE: _back()
			KEY_V:
				if page=="HUD": show_page("Emotes")
				elif page=="Emotes":show_page("HUD")
				else:handled=false
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8:
				if _overlay=="" and page in ["HUD","Inventory"]:select_slot(event.keycode-KEY_1)
				else:handled=false
			KEY_RIGHT: _focus_step(Vector2.RIGHT)
			KEY_LEFT: _focus_step(Vector2.LEFT)
			KEY_UP: _focus_step(Vector2.UP)
			KEY_DOWN: _focus_step(Vector2.DOWN)
			KEY_ENTER,KEY_SPACE:
				if page=="Dialogue":_advance()
				elif _focus_id!="":_activate(_focus_id)
				elif page=="HUD" and hotbar[active_slot]!="":item_used.emit(str(hotbar[active_slot]))
				else: _focus_step(Vector2.ZERO)
			_: handled=false
	elif event is InputEventJoypadButton and event.pressed:
		if page=="HUD" and event.button_index in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:return
		if page=="HUD" and event.button_index==JOY_BUTTON_A and not hud_use_shortcut:return
		match event.button_index:
			JOY_BUTTON_BACK:
				if page=="HUD":show_page("Inventory")
				elif _overlay!="":_close_overlay()
				elif page in ["Soundings","Field book"]:_back()
				elif page in TABS or page=="Relics":show_page("HUD")
				else:handled=false
			JOY_BUTTON_Y:
				if page=="HUD":show_page("Emotes")
				elif page=="Emotes":show_page("HUD")
				else:handled=false
			JOY_BUTTON_START: _back()
			JOY_BUTTON_B: _back()
			JOY_BUTTON_DPAD_RIGHT: _focus_step(Vector2.RIGHT)
			JOY_BUTTON_DPAD_LEFT: _focus_step(Vector2.LEFT)
			JOY_BUTTON_DPAD_UP: _focus_step(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN: _focus_step(Vector2.DOWN)
			JOY_BUTTON_A:
				if page=="Dialogue": _advance()
				elif _focus_id!="": _activate(_focus_id)
				elif page=="HUD" and hotbar[active_slot]!="":item_used.emit(str(hotbar[active_slot]))
				else: _focus_step(Vector2.ZERO)
			_:handled=false
	else:handled=false
	if handled:get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Crafting (30 Nov, Stardew-style)
# Every recipe as an icon in one big grid, your pack underneath. Point at a recipe for what it needs (what you're
# short of in red); click it to make it. Faded: you can't make it here or now. Dark: not learned yet.
const CRAFT_COLS := 15
const CRAFT_ROWS := 3
const CRAFT_TINT := {"ready":"#ffffff","short":"#ffffff5c","station":"#ffffff5c","unknown":"#2e322dd0"}
var craft_page := 0

func _recipe_state(i:int) -> String:
	var station:String=str(recipes[i][4])
	if station.begins_with("Learn from"): return "unknown"
	if not _station_available(i): return "station"
	if craft_costs(i).is_empty(): return "short"
	return "ready"

# What sits in pack slot k (the game's own slot order, or the sample's items in a row).
func _pack_item(k:int) -> String:
	if not bag_slots.is_empty(): return _bag_item(k)
	var a:Array=[]
	for id in catalog:
		if int(item_counts.get(id,0))>0: a.append(str(id))
	return str(a[k]) if k<a.size() else ""

func _craft() -> void:
	var shown:=_recipe_indices()
	_rect(76,129,108,7,"#f8f7f1")      # one full-width panel: hide page_liner's title underline
	_txt(66,96,"Crafting","title")
	# the filters, right of the title
	var fx:=700
	for group in ["Ready","Pocket","Decor","Rings","All"]:
		var fw:=_width(group,"label")+25
		fx-=fw
		_btn("recipe_filter/"+group,fx,102,fw,21,group,recipe_filter==group)
		fx-=4
	var known:=0
	var ready_n:=0
	for i in recipes.size():
		var st:=_recipe_state(i)
		if st!="unknown": known+=1
		if st=="ready": ready_n+=1
	_txt(66,131,"RECIPES","micro",MUTED)
	_txt(128,131,"%d KNOWN    %d READY TO MAKE"%[known,ready_n],"micro",TEAL if ready_n>0 else MUTED)
	var per:=CRAFT_COLS*CRAFT_ROWS
	var pages:=maxi(1,ceili(shown.size()/float(per)))
	craft_page=clampi(craft_page,0,pages-1)
	if pages>1:
		_btn("craft_pages/prev",604,128,28,17,"<",false,craft_page>0)
		_txt(640,131,"%d/%d"%[craft_page+1,pages],"micro",MUTED)
		_btn("craft_pages/next",672,128,28,17,">",false,craft_page+1<pages)
	# the recipe pointed at lights up the pack slots it would use
	var wanted:Dictionary={}
	var tip:=_hover_id if _hover_id!="" else _focus_id
	if tip.begins_with("craftcell/"):
		var ti:=tip.trim_prefix("craftcell/").to_int()
		if ti>=0 and ti<recipes.size() and _recipe_state(ti)!="unknown":
			for m in recipe_materials(ti):
				if m=="produce":
					for crop in produce_items: wanted[str(crop)]=true
				else: wanted[str(m)]=true
	for k in per:
		var at:=craft_page*per+k
		var x:=66+(k%CRAFT_COLS)*42
		var y:=148+floori(k/float(CRAFT_COLS))*39
		if at>=shown.size():
			_img("slot_empty",x,y,38,36)
			continue
		var idx:int=shown[at]
		var r:Array=recipes[idx]
		var state:=_recipe_state(idx)
		_img("slot_rest",x,y,38,36)
		var tint:String=CRAFT_TINT[state]
		_img(r[0],x+4,y+2,29,29,tint)
		if state=="ready":
			_rect(x+3,y+3,4,4,TEAL)
		if int(r[3])>1 and state!="unknown":
			_stack_count(x+35,y+23,int(r[3]))
		_hit("craftcell/"+str(idx),x,y,38,36)
	if shown.is_empty():
		_txt(66,160,"No matching recipes","body",MUTED)
	# your pack, two rows of twelve
	_rect(66,272,634,1,RULE)
	_txt(66,278,"YOUR PACK","micro",MUTED)
	for k in 24:
		var x:=66+(k%12)*35
		var y:=294+floori(k/12.0)*35
		var id:=_pack_item(k)
		_img("slot_empty" if id=="" else "slot_rest",x,y,34,32)
		if id=="":
			continue
		if wanted.has(id):
			_outline(x,y,34,32,OCHRE)
			_outline(x+1,y+1,32,30,OCHRE)
		_img(id,x+5,y+4,24,24)
		var n:=int(item_counts.get(id,0))
		if n>1: _stack_count(x+32,y+20,n)
		_hit("cbag/"+str(k),x,y,34,32)
	# where you are: which benches are in reach
	_txt(504,278,"STATIONS IN REACH","micro",MUTED)
	var near:="Any (test build)"
	if nearby_crafting_stations is Array:
		near="Pocket recipes only" if (nearby_crafting_stations as Array).is_empty() else ", ".join(nearby_crafting_stations)
	_wrap(504,294,196,near,"label",INK,15)
	_wrap(504,334,196,"Point at a recipe to see what it needs. Click it to make it.","label",MUTED,15)


# ---------------------------------------------------------------- NPC relations (30 Nov, Stardew-style)
# Sixteen residents a page in two columns: face, name, hearts, and whether you've talked today. Point at one for
# their birthday and the gifts you've learned they love, like and hate.
const CREW_ROWS := 8
var crew_page := 0
const HEART_ROWS := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]

func _heart(x:int,y:int,col:String) -> void:
	for r in HEART_ROWS.size():
		var row:String=HEART_ROWS[r]
		for c in row.length():
			if row[c]=="#": _rect(x+c,y+r,1,1,col)

# `shown` hearts in a row: `n` lit, the ones past `cap` locked (a romance before dating), the rest dim.
func _hearts(x:int,y:int,n:int,cap:int,shown:int,dim:="#cfc8b8",locked:="#a8957c") -> void:
	for i in shown:
		_heart(x+i*9,y,"#c0503d" if i<n else (locked if i>=cap else dim))

func _crew_facts(c:Array) -> Dictionary:
	return c[4] if c.size()>4 and c[4] is Dictionary else {}

func _crew() -> void:
	_rect(76,129,108,7,"#f8f7f1")
	_txt(66,96,"Residents","title")
	var per:=CREW_ROWS*2
	var pages:=maxi(1,ceili(crew.size()/float(per)))
	crew_page=clampi(crew_page,0,pages-1)
	# the key, and the pages
	_rect(330,111,9,9,"#f7f4ec");_outline(330,111,9,9,"#9d927c")
	_txt(344,109,"TALKED TODAY","micro",MUTED)
	_stars(420,110,1,1)
	_txt(432,109,"BIRTHDAY TODAY","micro",MUTED)
	_txt(518,109,"%d MET"%crew.size(),"micro",MUTED)
	if pages>1:
		_btn("crew_pages/prev",604,105,28,17,"<",false,crew_page>0)
		_txt(640,108,"%d/%d"%[crew_page+1,pages],"micro",MUTED)
		_btn("crew_pages/next",672,105,28,17,">",false,crew_page+1<pages)
	if crew.is_empty():
		_txt(66,150,"No residents met yet","body",MUTED)
		return
	for k in per:
		var i:=crew_page*per+k
		if i>=crew.size(): break
		var c:Array=crew[i]
		var info:=_crew_facts(c)
		var x:=66+floori(k/float(CREW_ROWS))*320
		var y:=134+(k%CREW_ROWS)*30
		var on:=i==crew_index
		_rect(x,y,314,28,"#f2ddc8" if on else "#f0eee7")
		_bevel(x,y,314,28,"#fffcf3","#d7c4ae" if on else "#dad4c7")
		_img("p_"+str(c[0]),x+3,y+2,26,24)
		_txt(x+34,y,str(c[0]),"label")
		var sub:=str(c[1])
		if info.get("romance",false): sub="dating" if info.get("dating",false) else "single"
		_txt(x+34,y+14,sub.to_upper(),"micro",MUTED)
		var romance:bool=info.get("romance",false)
		var cap:=10 if info.get("dating",false) else 8
		_hearts(x+173,y+5,clampi(int(c[3]),0,cap),cap,10 if romance else 8)
		_rect(x+273,y+9,10,10,"#f7f4ec")
		_outline(x+273,y+9,10,10,"#9d927c")
		if info.get("talked",false):
			_rect(x+275,y+11,6,6,TEAL)
		if str(info.get("birthday",""))=="%s %d"%[season,calendar_day]:
			_stars(x+293,y+10,1,1)
		_hit("crewrow/"+str(i),x,y,314,28)


# ---------------------------------------------------------------- the pointer's card (30 Nov)
# A dark card by the pointer (or by the slot the keys are on) for whatever it's over on the crafting, inventory and
# relations pages, in the calendar's style.
const TIP_TEXT := "#f3efe2"
const TIP_DIM := "#b9b6a6"
const TIP_GOOD := "#a9d1bf"
const TIP_BAD := "#f2937c"

func _page_tip() -> void:
	if _held>=0 or (_hover_id=="" and (_pointer_active or not _focus_moved)): return
	var id:=_hover_id if _hover_id!="" else _focus_id
	if id=="": return
	var kind:=id.get_slice("/",0)
	var arg:=id.get_slice("/",1)
	if page=="Crafting" and kind=="craftcell": _recipe_tip(arg.to_int())
	elif page=="Crafting" and kind=="cbag": _item_tip(_pack_item(arg.to_int()))
	elif page=="Inventory" and kind=="bagslot": _item_tip(_bag_item(arg.to_int()))
	elif page=="Inventory" and kind=="item": _item_tip(arg)
	elif page=="Crew" and kind=="crewrow": _crew_tip(arg.to_int())
	elif page=="Shop" and kind=="shoprow": _shop_tip(arg.to_int())
	elif page=="Shipping" and kind=="shipslot": _ship_tip(arg.to_int())
	elif page=="Map" and kind in ["mark","person","forage","directory"]:
		sector_panel.tip(self,id)
	elif page=="Relics" and kind=="relicstar": _relic_star_tip(arg.get_slice(":",0).to_int(),arg.get_slice(":",1).to_int())
	elif page=="Relics" and kind=="relicbundle": _relic_bundle_tip(arg.to_int())
	elif page=="Skills" and kind=="skillrow": _skill_tip(arg.to_int(),0)
	elif page=="Skills" and kind=="skillpip": _skill_tip(arg.get_slice(":",0).to_int(),arg.get_slice(":",1).to_int())
	elif page=="Storage" and kind=="take":
		var ti:=arg.to_int()
		if ti<storage_chest.size(): _storage_tip(str(storage_chest[ti][0]),int(storage_chest[ti][1]),"IN THE CHEST")
	elif page=="Storage" and kind=="storeslot":
		var bid:=_bag_item(arg.to_int())
		_storage_tip(bid,int(item_counts.get(bid,0)),"IN YOUR PACK")

func _item_tip(id:String) -> void:
	if id=="" or not catalog.has(id): return
	var obj:Array=catalog[id]
	_tip([["title",str(obj[0])],["sub",str(obj[2]).to_upper()],["text",str(obj[3])],["rule"],
		["pair","IN PACK",str(int(item_counts.get(id,0))),TIP_TEXT]],210)

func _recipe_tip(idx:int) -> void:
	if idx<0 or idx>=recipes.size(): return
	var r:Array=recipes[idx]
	var state:=_recipe_state(idx)
	if state=="unknown":
		_tip([["title","???"],["sub",str(r[4]).to_upper(),APRICOT],["text","Not learned yet.",TIP_DIM]],200)
		return
	var name_text:=str(catalog[r[0]][0]) if catalog.has(r[0]) else str(r[0])
	if int(r[3])>1: name_text+="  x%d"%int(r[3])
	var rows:Array=[["title",name_text],["sub",str(r[4]).to_upper()]]
	if catalog.has(r[0]) and str(catalog[r[0]][3])!="": rows.append(["text",str(catalog[r[0]][3]),TIP_DIM])
	rows.append(["rule"])
	var req:=recipe_materials(idx)
	for m in req:
		var have:=_material_count(m)
		var need:=int(req[m])
		var label:="Crops or berries" if m=="produce" else (str(catalog[m][0]) if catalog.has(m) else str(m).capitalize())
		rows.append(["mat","berry" if m=="produce" else m,label,"%d / %d"%[have,need],TIP_GOOD if have>=need else TIP_BAD])
	rows.append(["rule"])
	match state:
		"ready": rows.append(["text","Click to craft",TIP_GOOD])
		"station": rows.append(["text","Needs the "+str(r[4]),TIP_BAD])
		_: rows.append(["text","Missing materials",TIP_BAD])
	_tip(rows,230)

func _crew_tip(i:int) -> void:
	if i<0 or i>=crew.size(): return
	var c:Array=crew[i]
	var info:=_crew_facts(c)
	var cap:=10 if info.get("dating",false) else 8
	var hearts:=clampi(int(c[3]),0,cap)
	var bday:=str(info.get("birthday","Unknown"))
	var today:=bday=="%s %d"%[season,calendar_day]
	var rows:Array=[["title",str(c[0])],["sub",str(c[1]).to_upper()]]
	if str(c[2])!="": rows.append(["text",str(c[2]),TIP_DIM])
	rows.append_array([
		["hearts",hearts,cap,10 if info.get("romance",false) else 8],
		["pair","BIRTHDAY",bday+("  - today!" if today else ""),APRICOT if today else TIP_TEXT],
		["pair","TALKED","Today" if info.get("talked",false) else "Not today",TIP_TEXT],["rule"]])
	var known:Dictionary=known_gifts.get(str(c[0]),{})
	var any:=false
	for tone in [["Loved","LOVES",TIP_GOOD],["Liked","LIKES",TIP_TEXT],["Disliked","DISLIKES",TIP_DIM],["Hated","HATES",TIP_BAD]]:
		var list:Array=known.get(tone[0],[])
		any=any or not list.is_empty()
		rows.append(["pair",tone[1],"???" if list.is_empty() else ", ".join(list),TIP_DIM if list.is_empty() else tone[2]])
	if not any:
		rows.append(["rule"])
		rows.append(["text","Give gifts to learn what they like.",TIP_DIM])
	_tip(rows,230)

# rows: ["title", text] ["sub", text, colour?] ["text", text, colour?] ["rule"]
#       ["mat", icon, name, "have / need", colour] ["pair", label, value, colour] ["hearts", lit, cap, shown]
func _tip(rows:Array,w:int) -> void:
	var lines:Array=[]
	for r in rows:
		match str(r[0]):
			"title": lines.append([r,20])
			"sub": lines.append([r,14])
			"text":
				for ln in _wrap_lines(str(r[1]),w-16,"label"):
					lines.append([["line",ln,r[2] if r.size()>2 else TIP_TEXT],16])
			"rule": lines.append([r,8])
			"mat": lines.append([r,19])
			"pair":
				var vals:=_wrap_lines(str(r[2]),w-80,"label")
				lines.append([["pair",r[1],vals[0],r[3]],16])
				for more in vals.slice(1): lines.append([["pair","",more,r[3]],16])
			"hearts": lines.append([r,16])
	var h:=10
	for l in lines: h+=int(l[1])
	var bx:int
	var by:int
	if page=="Map":
		# Put the card across from the highlighted pin, clear of the directory.
		var at := sector_panel.tip_at
		bx = 74 if at.x>253 else 432-w
		by = 142 if at.y>238 else 336-h
	elif _hover_id!="":
		bx=int(_mouse_ui.x)+16
		if bx+w>712: bx=int(_mouse_ui.x)-w-10
		by=int(_mouse_ui.y)+10
	else:
		bx=700-w
		by=140
		for hit in hits:
			if hit[0]==_focus_id:
				bx=int(hit[1])+int(hit[3])+4
				if bx+w>712: bx=int(hit[1])-w-4
				by=int(hit[2])
	bx=clampi(bx,56,712-w)
	by=clampi(by,96,384-h)
	_rect(bx+3,by+3,w,h,"#25292640")
	_rect(bx,by,w,h,DARK)
	_outline(bx,by,w,h,"#5b6458")
	var y:=by+5
	for l in lines:
		var r:Array=l[0]
		match str(r[0]):
			"title": _txt(bx+8,y,str(r[1]),"strong",APRICOT)
			"sub": _txt(bx+8,y,str(r[1]),"micro",r[2] if r.size()>2 else TIP_DIM)
			"line": _txt(bx+8,y,str(r[1]),"label",r[2])
			"rule": _rect(bx+8,y+3,w-16,1,"#5b6458")
			"mat":
				_img(r[1],bx+8,y+1,16,16)
				_txt(bx+29,y,str(r[2]),"label",r[4])
				_right(bx+w-8,y,str(r[3]),"label",r[4])
			"pair":
				_txt(bx+8,y+2,str(r[1]),"micro",TIP_DIM)
				_txt(bx+72,y,str(r[2]),"label",r[3])
			"hearts":
				_hearts(bx+8,y+5,int(r[1]),int(r[2]),int(r[3]),"#5d665a","#7c6c58")
				_right(bx+w-8,y,"%d / %d"%[int(r[1]),int(r[2])],"micro",TIP_DIM)
		y+=int(l[1])


# ---------------------------------------------------------------- the shop page (30 Nov, Stardew-style)
# Every counter, the kitchenette, Job's bench, the hotel desk and kitchen share it. The keeper on the left (face and
# greeting); on the right the tabs and seven compact rows a page: picture (with how many you have), name, a short
# line, the price, the buttons. Point at a row for the full card; click a row to pick it, and if it can be bought,
# sold, cooked or cracked in bulk, a quantity picker shows along the foot.
# Rows (scripts/shops.gd, scripts/hotel.gd): [picture, name, line, price, [[action, label, enabled]...], stars?,
# extra?] where stars is [value, out of] and extra a Dictionary: "needs" {item: n} (shown as ticks and crosses),
# "badge" (a hotel room's tier), "mood" (a guest's mood face).
const SHOP_ROWS := 7
const BULK := {"buy1":"buyn","sell1":"selln","cook1":"cookn","crack1":"crackn"}
const BULK_VERB := {"buy1":"Buy","sell1":"Sell","cook1":"Cook","crack1":"Crack"}
const TIER_COLOURS := {"Shabby":"#8d7a6a","Decent":"#69877d","Comfortable":"#5f7fa6","Luxurious":"#b3862f"}
var shop_sel := -1
var shop_qty := 1

func _clip(s: String, w: int, font: String) -> String:
	if _width(s,font)<=w: return s
	while s.length()>1 and _width(s+"..",font)>w: s=s.substr(0,s.length()-1)
	return s.strip_edges()+".."

func _row_extra(v: Array) -> Dictionary:
	return v[6] if v.size()>6 and v[6] is Dictionary else {}

# The first number in a price ("25 scrip", "40 scrip each"), or 0.
func _price_of(v: Array) -> int:
	var digits:=""
	for ch in str(v[3]):
		if ch>="0" and ch<="9": digits+=ch
		elif digits!="": break
	return digits.to_int()

# The bulk action a row allows ("buy1" ...) and how many at most, or ["",0].
func _bulk(v: Array) -> Array:
	var buttons:Array=v[4]
	if buttons.size()<2: return ["",0]
	var first:Array=buttons[0]
	var verb:=str(first[0]).get_slice("/",0)
	if not BULK.has(verb) or not bool(first[2]): return ["",0]
	var id:=str(v[0])
	var have:=int(item_counts.get(id,0))
	var each:=_price_of(v)
	var most:=99
	match verb:
		"buy1": most=99 if each<=0 else mini(99,station_scrip/each)
		"sell1": most=have
		"crack1": most=mini(have,99 if each<=0 else station_scrip/each)
		"cook1":
			var needs:Dictionary=_row_extra(v).get("needs",{})
			for m in needs:
				if int(needs[m])>0: most=mini(most,int(item_counts.get(str(m),0))/int(needs[m]))
	return [verb,maxi(0,most)]

func _shop() -> void:
	_heading(shop_name,str(station_scrip)+" SCRIP")
	# the keeper
	_rect(66,132,132,242,"#f0eee7")
	_bevel(66,132,132,242,"#fffdf5","#d8d1c3")
	var gy:=140
	if shop_portrait!="" and extra_textures.has(shop_portrait):
		_rect(73,139,118,111,"#e2ddd0")
		_img(shop_portrait,74,140,116,109)
		gy=258
	if shop_greeting!="":
		var glines:Array=_wrap_lines(shop_greeting,116,"label")
		for gl in mini((372-gy)/14,glines.size()):
			_txt(74,gy+gl*14,str(glines[gl]),"label",MUTED)
	# the tabs and the pages
	var tx:=210
	for t in shop_tabs.size():
		var tw:=maxi(70,_width(str(shop_tabs[t][0]),"label")+24)
		_btn("shoptab/"+str(t),tx,132,tw,21,str(shop_tabs[t][0]),t==shop_tab)
		tx+=tw+4
	var rows:=_shop_rows()
	var pages:=maxi(1,ceili(rows.size()/float(SHOP_ROWS)))
	shop_page=clampi(shop_page,0,pages-1)
	if pages>1:
		_btn("shop_pages/prev",612,134,28,17,"<",false,shop_page>0)
		_txt(648,137,"%d/%d"%[shop_page+1,pages],"micro",MUTED)
		_btn("shop_pages/next",672,134,28,17,">",false,shop_page+1<pages)
	if rows.is_empty():
		_txt(212,170,"Nothing here right now.","body",MUTED)
	var first:=shop_page*SHOP_ROWS
	for i in range(first,mini(first+SHOP_ROWS,rows.size())):
		_shop_row(i,rows[i],206,160+(i-first)*28,494)
	# the foot: a quantity picker for the picked row
	if shop_sel>=0 and shop_sel<rows.size():
		var v:Array=rows[shop_sel]
		var bulk:=_bulk(v)
		if str(bulk[0])!="" and int(bulk[1])>=1:
			var most:=int(bulk[1])
			shop_qty=clampi(shop_qty,1,most)
			_rect(206,359,494,1,RULE)
			_txt(208,365,"QUANTITY","micro",MUTED)
			_btn("qty/down",262,362,22,19,"-",false,shop_qty>1)
			_rect(288,362,34,19,IVORY);_outline(288,362,34,19,"#aa917c")
			_txt(305-_width(str(shop_qty),"label")/2,363,str(shop_qty),"label")
			_btn("qty/up",326,362,22,19,"+",false,shop_qty<most)
			_btn("qty/max",352,362,40,19,"Max",false,shop_qty<most)
			var each:=_price_of(v)
			var label:="%s %d" % [BULK_VERB[bulk[0]],shop_qty]
			if each>0 and str(bulk[0]) in ["buy1","sell1","crack1"]:
				label+="  (%s%d scrip)" % ["+" if bulk[0]=="sell1" else "",each*shop_qty]
			var bw:=_width(label,"label")+26
			_btn("qty/go",700-bw,361,bw,21,label,true)

func _shop_row(i: int, v: Array, x: int, y: int, w: int) -> void:
	var id:=str(v[0])
	var extra:=_row_extra(v)
	var on:=i==shop_sel
	_rect(x,y,w,26,"#f2ddc8" if on else "#f0eee7")
	_bevel(x,y,w,26,"#fffdf5","#d7c4ae" if on else "#d8d1c3")
	if on: _rect(x,y,3,26,ORANGE)
	_hit("shoprow/"+str(i),x,y,w,26)
	if catalog.has(id) or extra_textures.has(id) or Art.TEXTURES.has(id): _img(id,x+5,y+2,22,22)
	var have:=int(item_counts.get(id,0))
	if have>0 and catalog.has(id): _stack_count(x+29,y+14,have)
	# the buttons, from the right edge in
	var bx:=x+w-4
	var buttons:Array=v[4]
	for b in range(buttons.size()-1,-1,-1):
		var bt:Array=buttons[b]
		var bw:=maxi(44,_width(str(bt[1]),"label")+14)
		bx-=bw
		_btn("shop/"+str(bt[0]),bx,y+3,bw,20,str(bt[1]),b==0,bool(bt[2]))
		bx-=4
	# a guest's mood, or the price
	if extra.has("mood"):
		_mood_face(bx-14,y+7,str(extra["mood"]))
		bx-=20
	var price:=str(v[3])
	if price!="":
		_right(bx-4,y+4,price,"label",MUTED)
		bx-=_width(price,"label")+12
	var tx:=x+34
	var room:=bx-tx
	var title:=_clip(str(v[1]),room,"label")
	_txt(tx,y,title,"label")
	var after:=tx+_width(title,"label")+6
	if v.size()>5 and v[5] is Array and after+60<bx:
		_stars(after,y+5,float(v[5][0]),int(v[5][1]))
		after+=int(v[5][1])*11+4
	if extra.has("badge") and after+60<bx:
		var tier:=str(extra["badge"])
		var bw2:=_width(tier.to_upper(),"micro")+8
		_rect(after,y+3,bw2,11,TIER_COLOURS.get(tier,MUTED))
		_txt(after+4,y+2,tier.to_upper(),"micro",IVORY)
	var needs:Dictionary=extra.get("needs",{})
	if not needs.is_empty():
		# what it takes: each ingredient's picture, what you have of what's needed, and a tick or a cross
		var nx:=tx
		var stock:Dictionary=extra.get("have",item_counts)     # a row can count from elsewhere (the hotel pantry)
		for m in needs:
			var held:=int(stock.get(str(m),0))
			var ok:=held>=int(needs[m])
			var cell:="%d/%d"%[held,int(needs[m])]
			if nx+30+_width(cell,"micro")>bx: break
			_img(str(m),nx,y+14,11,11)
			_mark(nx+13,y+17,ok)
			_txt(nx+20,y+12,cell,"micro",TEAL if ok else "#b23a2e")
			nx+=26+_width(cell,"micro")
	else:
		_txt(tx,y+13,_clip(str(v[2]),room,"micro"),"micro",MUTED)

# A 5 x 5 tick (green) or cross (red), drawn in pixels.
func _mark(x: int, y: int, ok: bool) -> void:
	var rows:Array=["....#","...#.","#.#..",".#...","....."] if ok else ["#...#",".#.#.","..#..",".#.#.","#...#"]
	for r in 5:
		for c in 5:
			if str(rows[r])[c]=="#": _rect(x+c,y+r,1,1,TEAL if ok else "#b23a2e")

# A guest's mood as a little pixel face (11 x 11): Angry, Neutral, Happy, Ecstatic.
const MOOD_COLOURS := {"Angry":"#c0503d","Neutral":"#a39c8c","Happy":"#69877d","Ecstatic":"#c99a2e"}
const MOOD_MOUTHS := {"Angry":["..###..",".#...#."],"Neutral":["","#######"],"Happy":[".#...#.","..###.."],"Ecstatic":["#######",".#####."]}
func _mood_face(x: int, y: int, mood: String) -> void:
	var col:String=MOOD_COLOURS.get(mood,"#a39c8c")
	var face:=["..#######..",".#.......#.","#.........#","#.........#","#.........#","#.........#","#.........#","#.........#","#.........#",".#.......#.","..#######.."]
	for r in face.size():
		var row:String=face[r]
		for c in row.length():
			if row[c]=="#": _rect(x+c,y+r,1,1,col)
	_rect(x+2,y+2,7,7,col)
	_rect(x+1,y+3,9,5,col)
	_rect(x+3,y+1,5,9,col)
	# eyes, brows and mouth in the paper colour
	_rect(x+3,y+4,1,2,IVORY);_rect(x+7,y+4,1,2,IVORY)
	if mood=="Angry": _rect(x+2,y+3,2,1,IVORY);_rect(x+7,y+3,2,1,IVORY)
	var mouth:Array=MOOD_MOUTHS.get(mood,["","#######"])
	for r in 2:
		var mrow:String=mouth[r]
		for c in mrow.length():
			if mrow[c]=="#": _rect(x+2+c,y+7+r,1,1,IVORY)

func _shop_tip(i: int) -> void:
	var rows:=_shop_rows()
	if i<0 or i>=rows.size(): return
	var v:Array=rows[i]
	var id:=str(v[0])
	var extra:=_row_extra(v)
	var tip:Array=[["title",str(v[1])]]
	if extra.has("badge"): tip.append(["sub",str(extra["badge"]).to_upper(),APRICOT])
	if v.size()>5 and v[5] is Array: tip.append(["pair","STARS","%.1f of %d" % [float(v[5][0]),int(v[5][1])],TIP_TEXT])
	if extra.has("mood"): tip.append(["pair","MOOD",str(extra["mood"]),TIP_TEXT])
	var needs:Dictionary=extra.get("needs",{})
	if needs.is_empty() and str(v[2])!="": tip.append(["text",str(v[2]),TIP_TEXT])
	if catalog.has(id) and str(catalog[id][3])!="" and str(catalog[id][3])!=str(v[2]):
		tip.append(["text",str(catalog[id][3]),TIP_DIM])
	if not needs.is_empty():
		tip.append(["rule"])
		if extra.has("have_label"): tip.append(["sub",str(extra["have_label"]).to_upper()])
		var stock:Dictionary=extra.get("have",item_counts)
		for m in needs:
			var held:=int(stock.get(str(m),0))
			var need:=int(needs[m])
			tip.append(["mat",str(m),str(catalog[m][0]) if catalog.has(m) else str(m).capitalize(),"%d / %d"%[held,need],TIP_GOOD if held>=need else TIP_BAD])
	tip.append(["rule"])
	if str(v[3])!="": tip.append(["pair","PRICE" if _price_of(v)>0 else "",str(v[3]),TIP_TEXT])
	if catalog.has(id): tip.append(["pair","IN PACK",str(int(item_counts.get(id,0))),TIP_TEXT])
	if tip.back()[0]=="rule": tip.pop_back()
	_tip(tip,240)


# ---------------------------------------------------------------- Job's bench: one geode at a time (30 Nov)
# shops.gd _crack hands over what came out of each geode; each one shakes, cracks and opens in turn. A click shows
# the next (or opens this one at once); Skip shows the lot.
var geode_id := ""
var geode_finds: Array = []       # [[item, count], ...], one per geode cracked
var geode_at := 0
var geode_t := 0.0
const GEODE_OPEN := 0.9

func show_geodes(id: String, finds: Array) -> void:
	geode_id=id
	geode_finds=finds.duplicate(true)
	geode_at=0
	geode_t=0.0
	if page=="Shop": refresh()

func _geode_tick(delta: float) -> void:
	if geode_finds.is_empty(): return
	var before:=geode_t
	geode_t+=delta
	if before<GEODE_OPEN and geode_t>=GEODE_OPEN: ui_sound.emit("geode_crack")
	if geode_t<GEODE_OPEN+0.6: refresh()

func _geode_next() -> void:
	if geode_t<GEODE_OPEN:
		geode_t=GEODE_OPEN
		ui_sound.emit("geode_crack")
	elif geode_at+1<geode_finds.size():
		geode_at+=1
		geode_t=0.0
	else:
		geode_finds=[]
	refresh()

func _geode_draw() -> void:
	hits.clear()
	_rect(_bounds.position.x,_bounds.position.y,_bounds.size.x,_bounds.size.y,"#272c2999")
	var bx:=234
	var by:=126
	_rect(bx+3,by+3,300,190,"#25292640")
	_rect(bx,by,300,190,DARK)
	_outline(bx,by,300,190,"#5b6458")
	_txt(bx+12,by+8,"JOB'S BENCH","micro",TIP_DIM)
	_right(bx+288,by+8,"GEODE %d OF %d" % [geode_at+1,geode_finds.size()],"micro",TIP_DIM)
	var cx:=bx+150
	var cy:=by+86
	var find:Array=geode_finds[geode_at]
	if geode_t<GEODE_OPEN:
		# the geode shakes harder as Job's hammer goes in, and cracks spread across it
		var k:=geode_t/GEODE_OPEN
		var shake:=int(round(sin(geode_t*46.0)*(1.0+3.0*k)))
		_img(geode_id,cx-28+shake,cy-28,56,56)
		var cracks:=[[Vector2(0,-1),11],[Vector2(0.8,0.5),9],[Vector2(-0.9,0.3),10],[Vector2(0.3,0.9),8],[Vector2(-0.4,-0.8),8]]
		for c in mini(cracks.size(),int(k*6.0)):
			var dir:Vector2=cracks[c][0]
			for s in int(cracks[c][1]):
				var p:=Vector2(cx+shake,cy)+dir*s+Vector2(int(s/3)%2,0)
				_rect(int(p.x),int(p.y),2,2,"#1a1e1b")
		_txt(cx-_width("Tap, tap...","label")/2,by+150,"Tap, tap...","label",TIP_DIM)
	else:
		var k2:=clampf((geode_t-GEODE_OPEN)/0.35,0.0,1.0)
		var item:=str(find[0])
		var n:=int(find[1])
		# a burst of light, then what was inside
		var glow:=int(40.0*(1.0-k2))
		if glow>0: _rect(cx-glow,cy-glow,glow*2,glow*2,"#f6e7b833")
		var isz:=int(lerpf(20.0,48.0,k2))
		_img(item,cx-isz/2,cy-isz/2-4,isz,isz)
		if n>1: _stack_count(cx+24,cy+12,n)
		var name_text:=str(catalog[item][0]) if catalog.has(item) else item.capitalize()
		if n>1: name_text="%s x%d" % [name_text,n]
		_txt(cx-_width(name_text,"strong")/2,by+128,name_text,"strong",APRICOT)
		if catalog.has(item):
			_txt(cx-_width(str(catalog[item][2]).to_upper(),"micro")/2,by+148,str(catalog[item][2]).to_upper(),"micro",TIP_DIM)
	var last:=geode_at+1>=geode_finds.size()
	var label:="Crack it" if geode_t<GEODE_OPEN else ("Done" if last else "Next geode")
	_btn("geode/next",bx+300-12-96,by+190-30,96,21,label,true)
	if not last: _btn("geode/skip",bx+12,by+190-30,60,21,"Skip")
	_hit("geode/next",bx,by+18,300,130)


# ---------------------------------------------------------------- a drink at work (30 Nov)
# Under the vitals plate while a drink lasts: its picture, its name, the time left and a bar running down.
var drink_id := ""
var drink_left := 0.0          # 0..1 of the drink's time
var drink_seconds := 0

func _drink_timer(x: int, y: int) -> void:
	var name_text := str(catalog[drink_id][0]) if catalog.has(drink_id) else drink_id.capitalize()
	var t := "%d:%02d" % [drink_seconds/60,drink_seconds%60]
	var w := maxi(142,37+_width(name_text,"label")+_width(t,"label"))
	_status_strip(x,y,w,24)
	_img(drink_id,x+4,y+4,16,16)
	_txt(x+23,y+2,name_text,"label",IVORY)
	_right(x+w-6,y+2,t,"label",HUD_GOLD)
	_rect(x+23,y+18,w-29,2,HUD_INK)
	_rect(x+23,y+18,roundi((w-29)*clampf(drink_left,0.0,1.0)),2,HUD_LIGHT)


# ---------------------------------------------------------------- the hotbar's rows (30 Nov)
# Zachary: "hotbar needs a button to switch to next bar so like if your food ... is on the next line in inventory
# you can switch to that line and eat without opening inventory". Beside the hotbar: which row of the pack it shows
# (1 to 3), and arrows; click for the next row (or R; Shift+R goes back). main.gd next_hotbar_row turns the rows.
var hotbar_rows := 3
var hotbar_row_at := 0

func _row_button(x: int, y: int) -> void:
	_status_strip(x-2,y,29,36)
	# an up and a down chevron, and the row's number between them
	for i in 4:
		_rect(x+8+i,y+7-i,1,1,APRICOT);_rect(x+15-i,y+7-i,1,1,APRICOT)
		_rect(x+8+i,y+28+i,1,1,APRICOT);_rect(x+15-i,y+28+i,1,1,APRICOT)
	var t:=str(hotbar_row_at+1)
	_txt(x+12-_width(t,"label")/2,y+9,t,"label",IVORY)
	_hit("hotrow/prev",x,y,24,16)
	_hit("hotrow/next",x,y+16,24,20)


# ---------------------------------------------------------------- the shipping crate (30 Nov, after Stardew's)
# Your pack, two rows of twelve: click a stack and all of it goes in the crate. What went in last sits in its own
# slot above; click it to take it back out (a mistake). Things Bram won't buy are faded. Ship all puts in
# everything that sells. Bram pays overnight; the day summary shows it.
var ship_value := 0
var ship_last := ""
var ship_last_n := 0
var ship_prices: Dictionary = {}     # item -> what Bram pays for one

func show_shipping(value: int, last: String, last_n: int, prices: Dictionary) -> void:
	if page!="Shipping":
		_return_page = page if (page in TABS or page=="Relics") else "HUD"
	set_shipping(value,last,last_n,prices)
	if page!="Shipping": show_page("Shipping")

func set_shipping(value: int, last: String, last_n: int, prices: Dictionary) -> void:
	ship_value=value
	ship_last=last
	ship_last_n=last_n
	ship_prices=prices.duplicate()
	if page=="Shipping": refresh()

func _shipping() -> void:
	_heading("Shipping crate","")
	_rect(76,129,108,7,"#f8f7f1")
	# the crate: what went in last, to take back
	_rect(66,134,212,112,"#f0eee7")
	_bevel(66,134,212,112,"#fffdf5","#d8d1c3")
	_txt(76,140,"LAST PUT IN","micro",MUTED)
	_img("slot_selected" if ship_last!="" else "slot_empty",76,158,62,58)
	if ship_last!="":
		_img(ship_last,82,162,50,50)
		if ship_last_n>1: _stack_count(136,202,ship_last_n)
		_hit("shipundo",76,158,62,58)
		var nm:=str(catalog[ship_last][0]) if catalog.has(ship_last) else ship_last.capitalize()
		_wrap(148,160,124,nm,"label",INK,14)
		_wrap(148,194,124,"Click it to take it back out","micro",OCHRE,12)
	else:
		_wrap(148,170,124,"Empty. Click something in your pack to put it in.","label",MUTED,14)
	# tonight's worth
	_rect(290,134,410,112,"#f0eee7")
	_bevel(290,134,410,112,"#fffdf5","#d8d1c3")
	_txt(302,140,"IN THE CRATE TONIGHT","micro",MUTED)
	_img("i_scrip",302,162,16,16,OCHRE)
	_txt(324,156,"%d scrip" % ship_value,"mid",INK)
	_wrap(302,190,390,"Bram empties the crate overnight and pays full value. Click a stack in your pack to put all of it in.","label",MUTED,14)
	var any:=false
	for k in bag_slots.size():
		var id:=_bag_item(k)
		if id!="" and int(ship_prices.get(id,0))>0: any=true
	_btn("shipall",580,140,110,22,"Ship all",true,any)
	# the pack
	_txt(66,256,"YOUR PACK","micro",MUTED)
	for k in mini(24,maxi(24,bag_slots.size())):
		var x:=66+(k%12)*53
		var y:=272+floori(k/12.0)*50
		var id:=_bag_item(k)
		_img("slot_empty" if id=="" else "slot_rest",x,y,50,46)
		if k<8 and hints: _txt(x+3,y+1,str(k+1),"micro",MUTED)
		if id=="": continue
		var sells:=int(ship_prices.get(id,0))>0
		_img(id,x+8,y+5,34,34,"#ffffff" if sells else "#ffffff59")
		var n:=int(item_counts.get(id,0))
		if n>1: _stack_count(x+47,y+33,n)
		_hit("shipslot/"+str(k),x,y,50,46)

func _ship_tip(k: int) -> void:
	var id:=_bag_item(k)
	if id=="" or not catalog.has(id): return
	var each:=int(ship_prices.get(id,0))
	var n:=int(item_counts.get(id,0))
	var rows:Array=[["title",str(catalog[id][0])],["sub",str(catalog[id][2]).to_upper()],["rule"]]
	if each>0:
		rows.append(["pair","EACH","%d scrip" % each,TIP_TEXT])
		rows.append(["pair","ALL %d" % n,"%d scrip" % (each*n),TIP_GOOD])
		rows.append(["text","Click to put them all in",TIP_DIM])
	else:
		rows.append(["text","Bram doesn't buy this",TIP_BAD])
	_tip(rows,200)

# ---------------------------------------------------------------- the Reliquary (30 Nov)
# Zachary: "not the terran datapad style but a more magical kind of purple and sparkely, looking kind of alien";
# he picked mock-ups A and C together (docs/mockups/relic_AC.png). The Custodians' own screen, flush to the window's
# edges: a violet lattice under a starfield, a glowing frame with gold filigree inside it, glyphs by the title. The
# Custodians are crystal tabs down the left (three small stars: their bundles done; the ones not found yet "still
# asleep"). The one picked: its crystal, name, how many are mended and what it says. Each bundle is a panel with
# what it mends and a constellation of its items: a star lights gold once that item is all given, a line lights once
# both its ends are, and a finished bundle's panel glows gold. Stars just completed flare the first time you look.
# Point at a star for its card. No circles anywhere (Zachary's rule): diamonds, octagons and four-point stars.
const REL_VIOLET := "#c9a8ff"
const REL_GOLD := "#e8c77a"
const REL_PALE := "#ffe9b8"
const REL_INK := "#f2e8ff"
const REL_SOFT := "#cbb8f2"
const REL_DIM := "#8f7fc8"
const REL_STARS := {1: [Vector2(0.5, 0.5)], 2: [Vector2(0.28, 0.25), Vector2(0.72, 0.78)],
	3: [Vector2(0.22, 0.12), Vector2(0.8, 0.45), Vector2(0.32, 0.9)],
	4: [Vector2(0.2, 0.1), Vector2(0.78, 0.2), Vector2(0.85, 0.82), Vector2(0.28, 0.9)],
	5: [Vector2(0.18, 0.08), Vector2(0.72, 0.12), Vector2(0.9, 0.58), Vector2(0.5, 0.95), Vector2(0.12, 0.62)],
	6: [Vector2(0.18, 0.08), Vector2(0.72, 0.12), Vector2(0.9, 0.58), Vector2(0.5, 0.95), Vector2(0.12, 0.62), Vector2(0.48, 0.48)]}
var custodian_total := 6
var player_stats: Dictionary = {}    # the Inventory's strip (30 Nov): hearts, energy, defence, skills; "eats": usable items
var _rel_t := 0.0
var _rel_acc := 0.0
var _rel_seen: Dictionary = {}      # "custodian/bundle/item" stars already seen full (so the new ones flare)

func _line(x1: float, y1: float, x2: float, y2: float, col: String, w: float = 1.0) -> void:
	commands.append(["l", Vector2(x1, y1), Vector2(x2, y2), col, w])
func _poly(pts: PackedVector2Array, col: String) -> void:
	commands.append(["p", pts, col])
func _octa(x0: float, y0: float, x1: float, y1: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0+c, y0), Vector2(x1-c, y0), Vector2(x1, y0+c), Vector2(x1, y1-c), Vector2(x1-c, y1),
		Vector2(x0+c, y1), Vector2(x0, y1-c), Vector2(x0, y0+c)])
func _loop_line(pts: PackedVector2Array, col: String, w: float = 1.0) -> void:
	for i in pts.size():
		_line(pts[i].x, pts[i].y, pts[(i+1) % pts.size()].x, pts[(i+1) % pts.size()].y, col, w)
# a glowing outline: a wide faint line under a thin bright one
func _glow_loop(pts: PackedVector2Array, col: String, w: float = 1.2) -> void:
	_loop_line(pts, col.substr(0, 7) + "30", w + 5.0)
	_loop_line(pts, col.substr(0, 7) + "55", w + 2.0)
	_loop_line(pts, col, w)
# a four-point star of radius r
func _star4(x: float, y: float, r: float, col: String) -> void:
	var k := r * 0.22
	_poly(PackedVector2Array([Vector2(x, y-r), Vector2(x+k, y-k), Vector2(x+r, y), Vector2(x+k, y+k), Vector2(x, y+r),
		Vector2(x-k, y+k), Vector2(x-r, y), Vector2(x-k, y-k)]), col)
func _alpha(col: String, a: float) -> String:
	return col.substr(0, 7) + "%02x" % clampi(int(a * 255.0), 0, 255)

func _reliquary_tick(delta: float) -> void:
	_rel_t += delta
	_rel_acc += delta
	if _rel_acc >= 0.06:            # the twinkle: about 16 frames a second is plenty
		_rel_acc = 0.0
		refresh()

func _relic_mark_seen() -> void:
	for c in custodians:
		for b in c.bundles:
			for it in b.items:
				if int(it[2]) >= int(it[1]): _rel_seen["%s/%s/%s" % [str(c.get("id", c.name)), str(b.name), str(it[0])]] = true

func _reliquary() -> void:
	var bx := float(_bounds.position.x)
	var by := float(_bounds.position.y)
	var bw := float(_bounds.size.x)
	var bh := float(_bounds.size.y)
	# the sky: a violet fall from top to bottom, the lattice, dust and twinkling stars
	for i in 24:
		var t := i / 23.0
		_rect(bx, by + bh * i / 24.0, bw, bh / 24.0 + 1, "#%02x%02x%02xff" % [int(16 + 22 * t), int(9 + 10 * t), int(36 + 40 * t)])
	var k := -bh
	while k < bw:
		_line(bx + k, by, bx + k + bh, by + bh, "#a078ff12")
		_line(bx + k + bh, by, bx + k, by + bh, "#a078ff12")
		k += 24.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 240:
		_rect(bx + rng.randf() * bw, by + rng.randf() * bh, 1, 1, _alpha("#d2c8ff", rng.randf_range(0.2, 0.6)))
	for i in 46:
		var sx := bx + rng.randf() * bw
		var sy := by + rng.randf() * bh
		var sr: float = [1.4, 1.6, 2.0, 2.6, 3.6, 5.0][rng.randi() % 6]
		var tw := 0.55 + 0.45 * sin(_rel_t * rng.randf_range(1.2, 3.0) + rng.randf() * 6.28)
		var sc: String = ["#ffffff", "#ffe9b8", "#d8c2ff", "#9fe8ff"][rng.randi() % 4]
		if sr > 3.0: _star4(sx, sy, sr * 2.2, _alpha(sc, 0.12 * tw))
		_star4(sx, sy, sr, _alpha(sc, 0.9 * tw))
	# the frame: glowing violet at the window's edge, gold filigree inside it
	_glow_loop(_octa(bx + 3, by + 3, bx + bw - 3, by + bh - 3, 18), REL_VIOLET, 1.2)
	_loop_line(_octa(bx + 9, by + 9, bx + bw - 9, by + bh - 9, 15), _alpha(REL_GOLD, 0.8), 1.0)
	_star4(bx + bw / 2, by + 9, 6, REL_PALE)
	_star4(bx + bw / 2, by + bh - 9, 6, REL_PALE)
	# the title, its glyphs
	_txt(32, 20, "THE RELIQUARY", "title", REL_INK)
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for i in 16:
		var gx := 244.0 + i * 12.0
		for s in 3:
			_line(gx + [0, 5, 10][g.randi() % 3], 26 + [0, 6, 12][g.randi() % 3], gx + [0, 5, 10][g.randi() % 3], 26 + [0, 6, 12][g.randi() % 3], "#9b7ae0a0", 1.2)
	var subtitle := "BOTH PLAYERS SHARE THESE BUNDLES" if shared_bundles else "WHAT THE CUSTODIANS ASK OF YOU"
	_txt(33, 50, subtitle, "micro", REL_GOLD)
	_btn("back", 680, 392, 58, 19, "Back" if relic_detail >= 0 else "Close")
	if custodians.is_empty():
		_wrap(40, 90, 300, "Nothing here yet. Tar'Besh, at the museum on the Survey Level, wants to see you.", "body", REL_SOFT, 16)
		return
	relic_index = clampi(relic_index, 0, custodians.size() - 1)
	# Leave the journal button its own space when a repair is selected.
	var book_label := "My field book" if shared_bundles else "Field book"
	if relic_detail >= 0:
		_btn("book/relic", 444, 24, 122, 25, book_label, true)
	else:
		_btn("book/relic", 567, 24, 167, 25, book_label, true)
	# the Custodians, down the left
	for i in maxi(custodian_total, custodians.size()):
		var y := 70.0 + i * 52.0
		var on := i == relic_index
		var tab := PackedVector2Array([Vector2(28, y), Vector2(172, y), Vector2(184, y + 20), Vector2(172, y + 45), Vector2(28, y + 45)])
		_poly(tab, "#3b2275e6" if on else "#21143fe6")
		if on: _glow_loop(tab, REL_PALE, 1.0)
		else: _loop_line(tab, "#5b3fa0", 1.0)
		if i >= custodians.size():
			_txt(44, y + 14, ". . . still asleep", "label", "#6d5a99")
			continue
		var c: Dictionary = custodians[i]
		var face := "crystal_" + str(c.get("id", ""))
		if extra_textures.has(face): _img(face, 34, y + 6, 24, 33)
		var nm := str(c.name).trim_prefix("The ").get_slice(" of ", 0)      # "Sovereign", "Chancellor"...
		_txt(64, y + 4, _clip(nm, 94, "strong"), "strong", REL_INK)
		_txt(64, y + 27, _clip(str(c.wing).to_upper(), 94, "micro"), "micro", "#b9a3e8")
		var done := 0
		for bdl in c.bundles:
			if str(bdl.get("state", "open")) == "done": done += 1
		for s in 3:       # its bundles done: three small stars down the tab's point
			_star4(167, y + 11 + s * 11, 3.4, REL_PALE if s < done else "#4b3d85")
		_hit("relic/" + str(i), 28, y, 156, 45)
	# the one picked
	var cur: Dictionary = custodians[relic_index]
	var cid := str(cur.get("id", cur.name))
	if extra_textures.has("crystal_" + cid): _img("crystal_" + cid, 208, 64, 44, 61)
	_txt(264, 63, str(cur.name), "mid", "#ffffff")
	var mended := 0
	for bd in cur.bundles:
		if str(bd.get("state", "open")) == "done": mended += 1
	_txt(265, 91, "%s   -   %d OF %d MENDED" % [str(cur.wing).to_upper(), mended, cur.bundles.size()], "micro", REL_GOLD)
	if relic_detail >= 0 and relic_detail < cur.bundles.size():
		_repair_card(cur, cur.bundles[relic_detail])
		return
	_txt(209, 395, "Select a bundle or star for sources and a shopping list.", "label", REL_SOFT)
	var hello := str(cur.get("hello", ""))
	if hello != "":
		var hl := _wrap_lines("\"" + hello + "\"", 460, "label")
		for li in mini(2, hl.size()): _txt(265, 106 + li * 14, str(hl[li]), "label", "#d9c8ff")
	# the bundles: a panel each, with its constellation
	var bundles: Array = cur.bundles
	var n := bundles.size()
	var pw := (528.0 - (n - 1) * 8.0) / maxf(1.0, n)
	for bi in n:
		var b: Dictionary = bundles[bi]
		var x0 := 208.0 + bi * (pw + 8.0)
		var x1 := x0 + pw
		var y0 := 144.0
		var y1 := 384.0
		var finished := str(b.get("state", "open")) == "done"
		var due := str(b.get("state", "open")) == "due"
		_poly(_octa(x0, y0, x1, y1, 10), "#1c1240c0")
		if finished: _glow_loop(_octa(x0, y0, x1, y1, 10), "#ffe3a8", 1.0)
		else: _loop_line(_octa(x0, y0, x1, y1, 10), "#7d5cc4", 1.0)
		var tl := _wrap_lines(str(b.name), int(pw - 20), "strong")
		for li in mini(2, tl.size()): _txt(x0 + 11, y0 + 7 + li * 17, str(tl[li]), "strong", "#ffffff")
		var ty := y0 + 9 + mini(2, tl.size()) * 17
		var state := "MENDED" if finished else ("MENDS TONIGHT" if due else "IT MENDS")
		if b.get("state","") == "held": state = "SET ASIDE"
		if b.get("pinned",false): state = "IN JOURNAL" if state == "IT MENDS" else state + "  +"
		_txt(x0 + 11, ty, state, "micro", "#a690e0" if state == "IT MENDS" else REL_GOLD)
		var rl := _wrap_lines(str(b.reward), int(pw - 22), "label")
		for li in mini(2, rl.size()):
			var rline := str(rl[li])
			if li == 1 and rl.size() > 2: rline = _clip(rline + " " + str(rl[2]), int(pw - 22), "label")   # the rest on its card
			_txt(x0 + 11, ty + 14 + li * 13, rline, "label", REL_SOFT)
		_hit("relicbundle/" + str(bi), x0, y0, pw, ty + 42 - y0)
		# the constellation
		var items: Array = b.items
		var shape: Array = REL_STARS.get(clampi(items.size(), 1, 6), REL_STARS[3])
		var area := Rect2(x0 + 26, ty + 62, pw - 52, y1 - (ty + 62) - 36)
		var pts: Array = []
		for s in mini(items.size(), shape.size()):
			pts.append(area.position + area.size * (shape[s] as Vector2))
		var full: Array = []
		for s in pts.size(): full.append(int(items[s][2]) >= int(items[s][1]))
		var links := pts.size() if pts.size() >= 3 else pts.size() - 1
		for s in maxi(0, links):
			var a: Vector2 = pts[s]
			var e: Vector2 = pts[(s + 1) % pts.size()]
			var lit: bool = full[s] and full[(s + 1) % pts.size()]
			if lit: _line(a.x, a.y, e.x, e.y, _alpha(REL_GOLD, 0.3), 4.0)
			_line(a.x, a.y, e.x, e.y, REL_GOLD if lit else "#4b3d85d0", 1.2)
		for s in pts.size():
			var p: Vector2 = pts[s]
			var it: Array = items[s]
			var lit2: bool = full[s]
			var key := "%s/%s/%s" % [cid, str(b.name), str(it[0])]
			var fresh := lit2 and not _rel_seen.has(key)
			var pulse := 1.0 + (0.35 * maxf(0.0, sin(_rel_t * 5.0)) if fresh else 0.0)
			if lit2:
				_star4(p.x, p.y, 26.0 * pulse, _alpha(REL_PALE, 0.18))
				_star4(p.x, p.y, 20.0 * pulse, _alpha(REL_PALE, 0.85))
			else:
				_star4(p.x, p.y, 17.0, "#5a49a090")
			_poly(PackedVector2Array([Vector2(p.x, p.y - 12), Vector2(p.x + 12, p.y), Vector2(p.x, p.y + 12), Vector2(p.x - 12, p.y)]),
				"#6a4fc0" if lit2 else "#2b1f5c")
			var id := str(it[4]) if it.size() > 4 else ""
			if id != "" and (catalog.has(id) or extra_textures.has(id)):
				_img(id, p.x - 8, p.y - 8, 16, 16, "#ffffff" if lit2 else "#ffffff78")
			else:
				_star4(p.x, p.y, 5.0, REL_PALE if lit2 else REL_DIM)
			# its name and count, on a dark plate so the lines don't run through them
			var nm2 := _clip(str(it[0]), int(pw * 0.62), "label")
			var cnt := "%d / %d" % [mini(int(it[2]), int(it[1])), int(it[1])]
			var plate := maxf(_width(nm2, "label"), _width(cnt, "micro")) + 6.0
			_rect(p.x - plate / 2.0, p.y + 14, plate, 29, "#1c1240d8")
			_txt(p.x - _width(nm2, "label") / 2.0, p.y + 14, nm2, "label", REL_PALE if lit2 else "#b3a1e6")
			_txt(p.x - _width(cnt, "micro") / 2.0, p.y + 28, cnt, "micro", REL_PALE if lit2 else REL_DIM)
			_hit("relicstar/%d:%d" % [bi, s], p.x - 16, p.y - 16, 32, 32)

# A selected constellation opens a readable list on the same page. All
# sources and counts are available without a hover, including on a gamepad.
func _repair_card(cur: Dictionary, b: Dictionary) -> void:
	_txt(265, 109, str(cur.get("site", "")), "label", REL_PALE)
	_poly(_octa(208, 138, 736, 384, 11), "#1c1240ee")
	_loop_line(_octa(208, 138, 736, 384, 11), "#8864c7", 1.0)
	_txt(222, 146, str(b.name), "strong", REL_INK)
	var status: String = {"open":"IN PROGRESS", "done":"MENDED", "due":"MENDS TONIGHT", "held":"SET ASIDE"}.get(b.get("state", ""), "")
	_txt(722 - _width(status, "micro"), 149, status, "micro", REL_GOLD)
	var title := str(b.reward)
	var holds := str(b.get("requires", ""))
	if not holds.is_empty():
		title = ("Set aside until " if b.state == "held" else "Also needs ") + holds + "."
	_wrap(222, 167, 500, title, "label", REL_SOFT, 14)
	var h := int(178 / maxi(1, b.items.size()))
	for i in b.items.size():
		var item: Array = b.items[i]
		var y: int = 199 + h * i
		var id := str(item[4])
		var full := int(item[2]) >= int(item[1])
		var tint := REL_GOLD if full else "#b8a4ff"
		_line(220, y, 724, y, "#4a3374", 1.0)
		var cy := y + int(h / 2)
		_star4(237, cy, 16, _alpha(tint, 0.33))
		if id != "" and (catalog.has(id) or extra_textures.has(id)):
			_img(id, 225, cy - 12, 24, 24)
		else:
			_star4(237, cy, 8, tint)
		_txt(265, cy - 17, str(item[0]), "strong", REL_INK)
		var amount := "%s  %d / %d" % ["DONE" if full else ("BEATEN" if id == "" else "GIVEN"), int(item[2]), int(item[1])]
		if not full and id != "":
			amount += ("     YOUR BAG  %d" if shared_bundles else "     IN BAG  %d") % int(item[3])
		_txt(720 - _width(amount, "micro"), cy - 13, amount, "micro", tint)
		if item.size() > 5:
			_txt(265, cy + 2, _clip(str(item[5]), 457, "label"), "label", REL_SOFT)
	if b.get("state", "") in ["open", "held"] and b.has("key"):
		var pinned := bool(b.get("pinned", false))
		_btn("pin_repair/" + str(b.key), 576, 24, 158, 25, "Remove from journal" if pinned else "Add to journal", true)
		var tip := "In your journal until it's handed in." if pinned else "You can keep one supply list in your journal."
		if not holds.is_empty(): tip = "You can still bring supplies in any order."
		_txt(208, 394, tip, "label", REL_SOFT)
	else:
		_txt(208, 394, "This repair is complete." if b.get("state", "") == "done" else "Sleep to finish this repair.", "label", REL_SOFT)


func _relic_bundle_tip(bi: int) -> void:
	if custodians.is_empty(): return
	var cur: Dictionary = custodians[clampi(relic_index, 0, custodians.size() - 1)]
	if bi < 0 or bi >= cur.bundles.size(): return
	var b: Dictionary = cur.bundles[bi]
	var rows: Array = [["title", str(b.name)], ["sub", "WHAT IT MENDS"], ["text", str(b.reward), TIP_TEXT]]
	if b.get("requires", "") != "":
		rows.append(["text", "Waits for " + str(b.requires) + ".", TIP_DIM])
	_tip(rows, 246)

func _relic_star_tip(bi: int, s: int) -> void:
	if custodians.is_empty(): return
	var cur: Dictionary = custodians[clampi(relic_index, 0, custodians.size() - 1)]
	if bi < 0 or bi >= cur.bundles.size(): return
	var items: Array = cur.bundles[bi].items
	if s < 0 or s >= items.size(): return
	var it: Array = items[s]
	var need := int(it[1])
	var given := mini(int(it[2]), need)
	var rows: Array = [["title", str(it[0])], ["sub", str(cur.bundles[bi].name).to_upper()], ["rule"],
		["pair", "GIVEN", "%d of %d" % [given, need], TIP_GOOD if given >= need else TIP_TEXT]]
	if given < need:
		if str(it[4]) != "":
			rows.append(["pair", "IN BAG", str(int(it[3])), TIP_GOOD if int(it[3]) >= need - given else TIP_TEXT])
		if it.size() > 5:
			rows.append(["text", str(it[5]), TIP_DIM])
	_tip(rows, 238)


# ---------------------------------------------------------------- the Map page's cards (30 Nov)
# Point at a place: whose it is and whether they're in, and who's near it now. Point at someone: who they are,
# their hearts and whether you've talked today (the hotel's guests: just that they're a guest).
func _map_place_tip(k: int) -> void:
	if k<0 or k>=sector_marks.size(): return
	var label:=str(sector_marks[k][1])
	var at:Vector2=sector_marks[k][0]
	var rows:Array=[["title",label]]
	if sector_open.has(label):
		var who:=str(sector_open[label][0])
		var inn:=bool(sector_open[label][1])
		rows.append(["pair",who.to_upper(),"In now" if inn else "Not in",TIP_GOOD if inn else TIP_DIM])
	var near:Array=[]
	for person in sector_people:
		if (person[0] as Vector2).distance_to(at)<26.0: near.append(str(person[1]))
	if not near.is_empty():
		rows.append(["rule"])
		rows.append(["pair","NEAR IT",", ".join(near),TIP_TEXT])
	_tip(rows,220)

func _map_person_tip(who: String) -> void:
	var rows:Array=[["title",who]]
	var guest:=false
	for person in sector_people:
		if str(person[1])==who and person.size()>2 and str(person[2])=="guest": guest=true
	if guest:
		rows.append(["sub","HOTEL GUEST",APRICOT])
		_tip(rows,200)
		return
	for c in crew:
		if str(c[0])==who:
			rows.append(["sub",str(c[1]).to_upper()])
			var info:=_crew_facts(c)
			var cap:=10 if info.get("dating",false) else 8
			rows.append(["hearts",clampi(int(c[3]),0,cap),cap,10 if info.get("romance",false) else 8])
			rows.append(["pair","TALKED","Today" if info.get("talked",false) else "Not today",TIP_TEXT])
			var bday:=str(info.get("birthday",""))
			if bday=="%s %d"%[season,calendar_day]: rows.append(["text","Birthday today!",APRICOT])
			_tip(rows,210)
			return
	rows.append(["sub","NOT MET YET"])
	_tip(rows,200)

extends CanvasLayer
# The ship screen (23 Nov 2026; mock-up upgrades_systems_x2.png / upgrades_hull_x2.png, approved by Zachary: "I like
# the pre upgrade before you set out. Should have a ship selector menu when you get multiple ships so you can
# upgrade each"). Opens from Freya's workbench in the Shuttle Bay, from the crew board there (on the Crew tab, with
# hirelings), or out on a flight as a field refit (no switching ships or hiring out there): the jump map's Upgrade
# ship button, and the same button on the window after a fight or a stop where nothing attacks (30 Nov).
#
# Laid out like FTL's ship screens (7 Dec; Zachary: "its hard to tell what weapons you have equiped, whats in the
# hold ... can we make it a bit more FTL", then "looks better" on docs/mockups/space_ship_*_1080p.png):
#   Upgrades   - each system a column of bars with its price under it (click the price to upgrade); hull plating,
#                the fuel tank and the tether as short columns; the reactor as FTL's long row. The panel on the
#                right says what the next bar does and costs, against what you have.
#   Equipment  - the ship with a numbered tag on each mount; a card per mount; the hold, six at a time; your
#                augments. Click a gun, then a mount or a hold slot, to fit it, take it off or swap two (fitting is
#                free, here or out on a field refit). Right-click lets go of the gun you picked.
#                (7 Dec) The drone bay's slots beside the ship, a slot a bay level; drones move between them and the
#                hold the same way. The hold shows guns, then drones.
#   (7 Dec) Upgrades also offers a drone bay or boarding pods fitted into an empty room (ShipData.INSTALLS), as a
#   column with no bars yet.
#   Crew       - who flies with you on a crewed ship: Freya and Ana at 6 hearts, hired crew, and the board
#   Contracts  - Eshu's bounties and captures: the ones you've taken, and (at the board) new ones
#   Hangar     - every ship you own on one page (it replaced the < > stepper); click one to look at it on the other
#                tabs, and Fly this ship at the bench. Not out on a field refit.
# Freya's 8-heart perk (Master Mechanic) takes 20% off the Scrip.
# main.gd owns the state (ship_ups, ships_owned, crew_roster...) and its helpers (_ups, _ship_def, switch_ship).
# Cards and the description panel: scripts/space_cards.gd (shared with the store).

const ShipData = preload("res://scripts/ship_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")
const ItemData = preload("res://scripts/item_data.gd")
const Cards = preload("res://scripts/space_cards.gd")

const TABS := ["Upgrades", "Equipment", "Crew", "Contracts", "Hangar"]
const SYS_ORDER := ["shields", "engines", "weapons", "life", "pilot", "drones", "pods", "medbay"]
const INK := Color("373b36")
const MUTED := Color("595e55")
const OCHRE := Color("a45736")
const ORANGE := Color("ac5c36")
const BAD := Color("a43a2a")
const GREY := Color("a8a69e")
const ROSTER_MAX := 4
const HOLD_SLOTS := 6                  # the hold on the Equipment tab, a page at a time
const HANGAR_CARDS := 8                # the hangar, a page at a time

var world                          # main.gd
var open := false
var where := "bench"               # "bench" (Freya's workbench), "board" (the crew board), "field" (from the map),
                                   # "restore" (the covered fighter under its tarp: Freya's restoration, stage by stage)
var tab := 0                       # index into _tabs()
var view_ship := "starter"
var picked := 0                    # the upgrade picked (index into _rows())
var hover_row := -1                # the upgrade under the pointer (this frame)
var equip_pick := ""               # picked on Equipment: "m/i" the gun on mount i, "h/j" a gun in the hold, "d/i" the
                                   # drone in bay slot i, "k/j" a drone in the hold (j: its place in drone_stock)
var hover_equip := ""              # the gun under the pointer (this frame)
var hold_page := 0
var hangar_page := 0
var status := ""
var on_leave: Callable = Callable()
var screen: ShipScreen
var icons: Texture2D


func _ready() -> void:
	layer = 9
	visible = false
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	if ResourceLoader.exists("res://art/ui/ship/icons_systems.png"):
		icons = load("res://art/ui/ship/icons_systems.png")


func open_at(place: String, cb: Callable = Callable()) -> void:
	where = place
	on_leave = cb
	view_ship = world.active_ship
	tab = _tabs().find("Crew") if place == "board" else 0
	picked = 0
	equip_pick = ""
	hold_page = 0
	hangar_page = 0
	status = {"bench": "Freya: \"Bring me parts and Scrip and I'll fit anything.\"",
		"board": "Eshu's notice: CREW WANTED, CREW AVAILABLE. Signing fee up front.",
		"field": "Field refit: your drone fits what you've got on board.",
		"restore": "Freya: \"She's a good hull under all that dust. Bring me the parts.\""}.get(place, "")
	open = true
	visible = true
	screen.redraw()


func close() -> void:
	open = false
	visible = false


func _leave() -> void:
	var cb: Callable = on_leave
	close()
	world._save_game()
	if cb.is_valid():
		cb.call()


func _process(_delta: float) -> void:
	if open and visible:
		screen.redraw()


func handle_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("cancel"):
		_leave()


# The tabs here: no Hangar out on a field refit (you fly what you launched in).
func _tabs() -> Array:
	return TABS.filter(func(t): return t != "Hangar") if where == "field" else TABS


func _tab_name() -> String:
	var t: Array = _tabs()
	return str(t[clampi(tab, 0, t.size() - 1)])


func _click(id: String, _p: Vector2, button: int) -> void:
	if world.dialogue.active and button == MOUSE_BUTTON_LEFT:
		world.dialogue.advance()
		return
	if button == MOUSE_BUTTON_RIGHT and _tab_name() == "Equipment" and equip_pick != "":
		equip_pick = ""                 # right-click lets go of the picked gun
		status = "Nothing picked."
		world.sfx("click", 1.3, -6.0)
		return
	if button != MOUSE_BUTTON_LEFT or id == "":
		return
	var action: String = id.get_slice("/", 0)
	var arg: String = id.get_slice("/", 1) if id.contains("/") else ""
	match action:
		"tab":
			tab = int(arg)
			picked = 0
			equip_pick = ""
			world.sfx("click")
		"ship":
			view_ship = arg
			picked = 0
			equip_pick = ""
			hold_page = 0
			status = "Looking at the %s%s." % [ShipData.ship_name(view_ship).to_lower(), " (flying)" if view_ship == world.active_ship else ""]
			world.sfx("click")
		"hangarpage":
			hangar_page = maxi(0, hangar_page + int(arg))
			world.sfx("click", 1.3, -6.0)
		"holdpage":
			hold_page = maxi(0, hold_page + int(arg))
			world.sfx("click", 1.3, -6.0)
		"row":
			picked = int(arg)
			world.sfx("click", 1.3, -6.0)
		"buy":
			picked = int(arg)
			_buy(int(arg))
		"mount":
			_click_mount(int(arg))
		"dslot":
			_click_dslot(int(arg))
		"hold":
			_click_hold(int(arg))
		"equip":
			_equip_button()
		"fly":
			if arg != "":
				view_ship = arg
			world.switch_ship(view_ship)
			status = "The %s is on the launch clamps now." % ShipData.ship_name(view_ship).to_lower()
			world.sfx("quest")
		"take":
			world.crew_taking[arg] = not bool(world.crew_taking.get(arg, false))
			status = ("%s is coming along." if bool(world.crew_taking[arg]) else "%s stays on the station.") % arg
			world.sfx("click")
		"dismiss":
			var i: int = int(arg)
			if i >= 0 and i < world.crew_roster.size():
				status = "%s collects their pay and heads for the next transport." % str(world.crew_roster[i]["name"])
				world.crew_roster.remove_at(i)
				world.sfx("click")
		"hire":
			_hire(int(arg))
		"take_c":
			var offers: Array = world.contract_offers()
			var k: int = int(arg)
			if k >= 0 and k < offers.size():
				status = world.take_contract(offers[k])
		"drop_c":
			world.drop_contract(int(arg))
			status = "Contract dropped. Eshu shrugs all four shoulders."
			world.sfx("click")
		"leave":
			_leave()
		"restore":
			status = world.restore_covered()


# ---------------------------------------------------------------- upgrades and costs

# The upgrades for the ship being viewed: its systems (in SYS_ORDER), then the reactor, hull plating, the fuel tank
# and the tether. Each {key, kind, label, level, max, next, cost, about}.
func _rows() -> Array:
	var out: Array = []
	var d: Dictionary = world._ship_def(view_ship)
	var u: Dictionary = world._ups(view_ship)
	var dock: bool = world._flag("shipyard")       # the dry dock raises the tops (ShipData.DOCK_*)
	for key in SYS_ORDER:
		if not (d["systems"] as Dictionary).has(key):
			continue
		var lv: int = int(d["systems"][key][0])
		var mx: int = ShipData.system_max(key, dock)
		out.append({"key": key, "kind": "sys", "label": str(ShipData.SYSTEM_LABELS[key]), "level": lv, "max": mx,
			"next": "+1 bar: " + str(ShipData.SYSTEM_EFFECTS[key]), "cost": ShipData.system_cost(key, lv + 1) if lv < mx else [],
			"about": str(ShipData.SYSTEM_ABOUT[key])})
	# a drone bay or boarding pods the ship hasn't got, fitted into an empty room (7 Dec)
	for key in ShipData.INSTALLS:
		var room: String = world.install_room(key, view_ship)
		if room == "":
			continue
		var words: String = world.room_words(room, view_ship)
		out.append({"key": key, "kind": "install", "label": str(ShipData.SYSTEM_LABELS[key]), "level": 0,
			"max": ShipData.system_max(key, dock), "next": "Fit into the %s, at level 1" % words, "room": room,
			"cost": ShipData.INSTALL_BENCH[key], "about": str(ShipData.INSTALL_ABOUT[key]) % words})
	var base: Dictionary = ShipData.ship_def(view_ship)
	var radd: int = int(u["reactor"])
	out.append({"key": "reactor", "kind": "reactor", "label": "Reactor", "level": int(d["reactor"]),
		"max": int(base["reactor"]) + ShipData.reactor_max_add(dock), "next": "+1 power to share between systems",
		"cost": ShipData.reactor_cost(radd) if radd < ShipData.reactor_max_add(dock) else [],
		"about": "The reactor's bars are the power you move between systems in a fight."})
	var hl: int = int(u["hull"])
	var hmax: int = ShipData.hull_levels(dock)
	out.append({"key": "hull", "kind": "hull", "label": "Hull plating", "level": hl, "max": hmax,
		"next": "+%d hull (now %d)" % [ShipData.HULL_STEP, int(d["hull"])], "cost": ShipData.hull_cost(hl) if hl < hmax else [],
		"about": "Thicker plating: more hull before she breaks. Freya patches it back to the new top after runs."})
	var tl: int = int(u["tank"])
	out.append({"key": "tank", "kind": "tank", "label": "Fuel tank", "level": 3 + tl, "max": 5,
		"next": "Rings 1-%d open on runs, %d fuel at launch" % [mini(5, 4 + tl), 4 + tl],
		"cost": ShipData.TANK_COSTS[tl] if tl < ShipData.TANK_LEVELS else [],
		"about": "Runs open rings one to three. A bigger tank opens ring four, then ring five, where rare salvage is likeliest. Freya tops the tank up to more fuel at launch."})
	if view_ship != "starter":
		var has_t: bool = bool(u.get("tether", false))
		out.append({"key": "tether", "kind": "tether", "label": "Emergency tether", "level": 1 if has_t else 0, "max": 1,
			"next": "Pulls boarders home when they fall", "cost": [] if has_t else ShipData.TETHER_COST,
			"about": "A line to every boarder. If one goes down over there, it hauls them back to your pod room instead of losing them."})
	return out


# The guns on the ship being looked at: the flying ship's, or the loadout kept for another.
func _guns() -> Array:
	if view_ship == world.active_ship:
		return world.ship_weapons
	if not world.ship_loadouts.has(view_ship):
		world.ship_loadouts[view_ship] = (ShipData.ship_def(view_ship)["weapons"] as Array).duplicate()
	return world.ship_loadouts[view_ship]


func _discount() -> float:
	# Freya's 8, Master Mechanic: "anything you want upgraded, you bring it to me. Family rate."
	return 0.8 if world._flag("perk_master_mechanic") or world._crew_hearts("Freya") >= 8 else 1.0


func _scrip(cost: Array) -> int:
	return int(round(int(cost[0]) * _discount()))


func _can_pay(cost: Array) -> bool:
	if cost.is_empty() or int(world.credits) < _scrip(cost):
		return false
	var items: Dictionary = cost[1]
	for item in items:
		if int(world._count(item)) < int(items[item]):
			return false
	return true


func _missing(cost: Array) -> String:
	if cost.is_empty():
		return ""
	var items: Dictionary = cost[1]
	for item in items:
		var short: int = int(items[item]) - int(world._count(item))
		if short > 0:
			return "Missing %d %s" % [short, _item_name(item).to_lower()]
	if int(world.credits) < _scrip(cost):
		return "Missing %d Scrip" % (_scrip(cost) - int(world.credits))
	return ""


func _item_name(item: String) -> String:
	return str(ItemData.ITEMS[item]["name"]) if ItemData.ITEMS.has(item) else item


func _buy(i: int) -> void:
	var rows: Array = _rows()
	if i < 0 or i >= rows.size():
		return
	var r: Dictionary = rows[i]
	var cost: Array = r["cost"]
	if not _can_pay(cost):
		if not cost.is_empty():
			status = _missing(cost)
		elif str(r["kind"]) in ["sys", "reactor", "hull"] and not world._flag("shipyard"):
			status = "That's as far as Freya can take it without a dry dock."
		else:
			status = "That's as far as it goes."
		world.sfx("deny")
		return
	world._money(-_scrip(cost), "Ship upgrades")
	var items: Dictionary = cost[1]
	for item in items:
		world._give(item, -int(items[item]))
	var u: Dictionary = world._ups(view_ship)
	var flying: bool = view_ship == world.active_ship
	match str(r["kind"]):
		"sys":
			u["systems"][r["key"]] = int(r["level"]) + 1
		"install":
			world.install_system(str(r["key"]), view_ship)
			world.sfx("tool_upgrade")
			status = ("Freya: \"A drone bay in the %s. Now it wants a drone.\"" if str(r["key"]) == "drones" \
					else "Freya: \"Pods in the %s. Give them a bar of power when you board someone.\"") % world.room_words(str(r["room"]), view_ship)
			return
		"reactor":
			u["reactor"] = int(u["reactor"]) + 1
		"hull":
			u["hull"] = int(u["hull"]) + 1
			if flying:
				world.ship_hull = int(world.ship_hull) + ShipData.HULL_STEP
			elif world.ship_hulls.has(view_ship):
				world.ship_hulls[view_ship] = int(world.ship_hulls[view_ship]) + ShipData.HULL_STEP
		"tank":
			u["tank"] = int(u["tank"]) + 1
		"tether":
			u["tether"] = true
	world.sfx("tool_upgrade")
	status = "%s upgraded." % str(r["label"])


# ---------------------------------------------------------------- crew

func _seats() -> int:
	return ShipData.crew_seats(view_ship)


func _hire(i: int) -> void:
	var offers: Array = world.crew_board_offers()
	if i < 0 or i >= offers.size():
		return
	var o: Dictionary = offers[i]
	if world.crew_roster.size() >= ROSTER_MAX:
		status = "You can keep %d hands on the books. Let one go first." % ROSTER_MAX
		world.sfx("deny")
		return
	if int(world.credits) < int(o["fee"]):
		status = "%s wants %d Scrip up front." % [str(o["name"]), int(o["fee"])]
		world.sfx("deny")
		return
	world._money(-int(o["fee"]), "Crew signing fee")
	world.crew_roster.append({"id": str(o["id"]), "name": str(o["name"]), "kind": str(o["kind"])})
	world.board_hired.append(str(o["name"]))
	world.sfx("coin")
	status = "%s signs on. They'll be at the launch clamps when you fly the covered fighter." % str(o["name"])


func _gun_name(wid: String) -> String:
	return str(ShipData.WEAPONS[wid]["name"]) if ShipData.WEAPONS.has(wid) else wid


func _fitted(guns: Array) -> int:
	var n := 0
	for g in guns:
		if str(g) != "":
			n += 1
	return n


# A click on mount i: fit (or swap in) the hold gun you picked, move or swap the mounted gun you picked, or pick
# this one.
func _click_mount(i: int) -> void:
	var guns: Array = _guns()
	if i < 0 or i >= guns.size():
		return
	var kind: String = equip_pick.get_slice("/", 0) if equip_pick != "" else ""
	var j: int = int(equip_pick.get_slice("/", 1)) if equip_pick != "" else -1
	if kind == "h" and j >= 0 and j < world.weapon_stock.size():
		var incoming: String = str(world.weapon_stock[j])
		var outgoing: String = str(guns[i])
		guns[i] = incoming
		if outgoing == "":
			world.weapon_stock.remove_at(j)
			status = "The %s is fitted on mount %d." % [_gun_name(incoming), i + 1]
		else:
			world.weapon_stock[j] = outgoing
			status = "The %s goes on mount %d, and the %s into the hold." % [_gun_name(incoming), i + 1, _gun_name(outgoing)]
		equip_pick = "m/%d" % i
		world.sfx("tool_upgrade")
		return
	if kind == "m" and j >= 0 and j != i and j < guns.size() and str(guns[j]) != "":
		var moved: String = str(guns[j])
		guns[j] = guns[i]
		guns[i] = moved
		status = "The %s moves to mount %d." % [_gun_name(moved), i + 1]
		equip_pick = "m/%d" % i
		world.sfx("click")
		return
	if str(guns[i]) == "":
		equip_pick = ""
		status = "An empty mount. Click a gun in the hold, then this mount."
	else:
		equip_pick = "m/%d" % i
		status = "Click a hold slot to take it off, another mount to move it, or Into the hold."
	world.sfx("click", 1.3, -6.0)


# A click on hold slot j (past the end of the hold: an empty slot): take the mounted gun you picked off into the
# hold, or swap it with the gun in this slot; or pick this one.
func _click_hold(j: int) -> void:
	var guns: Array = _guns()
	var kind: String = equip_pick.get_slice("/", 0) if equip_pick != "" else ""
	var i: int = int(equip_pick.get_slice("/", 1)) if equip_pick != "" else -1
	# (7 Dec) the hold shows the guns, then the drones: j past the guns is a drone's place (or an empty slot)
	var nguns: int = world.weapon_stock.size()
	var jd: int = j - nguns
	if kind == "d":
		var slots: Array = world.drone_slots(view_ship)
		if i >= 0 and i < slots.size() and str(slots[i]) != "":
			var off_d: String = str(slots[i])
			if jd >= 0 and jd < world.drone_stock.size():
				var on_d: String = str(world.drone_stock[jd])
				slots[i] = on_d
				world.drone_stock[jd] = off_d
				status = "The %s goes in bay slot %d, and the %s into the hold." % [_drone_name(on_d), i + 1, _drone_name(off_d)]
				equip_pick = "d/%d" % i
			else:
				slots[i] = ""
				world.drone_stock.append(off_d)
				status = "The %s goes into the hold." % _drone_name(off_d)
				equip_pick = "k/%d" % (world.drone_stock.size() - 1)
			world.sfx("tool_upgrade")
			return
	if kind != "m" and jd >= 0 and jd < world.drone_stock.size():
		equip_pick = "k/%d" % jd
		status = "Now click a drone slot to put it in the bay, or the button in the panel."
		world.sfx("click", 1.3, -6.0)
		return
	if kind == "m" and i >= 0 and i < guns.size() and str(guns[i]) != "":
		var off: String = str(guns[i])
		if j >= 0 and j < world.weapon_stock.size():
			var on: String = str(world.weapon_stock[j])
			guns[i] = on
			world.weapon_stock[j] = off
			status = "The %s goes on mount %d, and the %s into the hold." % [_gun_name(on), i + 1, _gun_name(off)]
			equip_pick = "m/%d" % i
		else:
			if _fitted(guns) <= 1:
				status = "Keep at least one gun fitted."
				world.sfx("deny")
				return
			guns[i] = ""
			world.weapon_stock.append(off)
			status = "The %s goes into the hold." % _gun_name(off)
			equip_pick = "h/%d" % (world.weapon_stock.size() - 1)
		world.sfx("tool_upgrade")
		return
	if j >= 0 and j < world.weapon_stock.size():
		equip_pick = "h/%d" % j
		status = "Now click a mount to fit it there, or Fit in the panel."
	else:
		equip_pick = ""
	world.sfx("click", 1.3, -6.0)


# A click on drone slot i: put the hold drone you picked in (swapping out what's there), move the bay drone you
# picked here, or pick this one.
func _click_dslot(i: int) -> void:
	var slots: Array = world.drone_slots(view_ship)
	if i < 0 or i >= slots.size():
		return
	var kind: String = equip_pick.get_slice("/", 0) if equip_pick != "" else ""
	var j: int = int(equip_pick.get_slice("/", 1)) if equip_pick != "" else -1
	if kind == "k" and j >= 0 and j < world.drone_stock.size():
		var incoming: String = str(world.drone_stock[j])
		var outgoing: String = str(slots[i])
		slots[i] = incoming
		if outgoing == "":
			world.drone_stock.remove_at(j)
			status = "The %s goes in bay slot %d." % [_drone_name(incoming), i + 1]
		else:
			world.drone_stock[j] = outgoing
			status = "The %s goes in bay slot %d, and the %s into the hold." % [_drone_name(incoming), i + 1, _drone_name(outgoing)]
		equip_pick = "d/%d" % i
		world.sfx("tool_upgrade")
		return
	if kind == "d" and j >= 0 and j != i and j < slots.size() and str(slots[j]) != "":
		var moved: String = str(slots[j])
		slots[j] = slots[i]
		slots[i] = moved
		status = "The %s moves to bay slot %d." % [_drone_name(moved), i + 1]
		equip_pick = "d/%d" % i
		world.sfx("click")
		return
	if str(slots[i]) == "":
		equip_pick = ""
		status = "An empty bay slot. Click a drone in the hold, then this slot."
	else:
		equip_pick = "d/%d" % i
		status = "Click a hold slot to take it out, another bay slot to move it, or Into the hold."
	world.sfx("click", 1.3, -6.0)


func _drone_name(did: String) -> String:
	return str(ShipData.DRONES.get(did, {}).get("name", did)).to_lower()


# The panel's button: the picked mounted gun into the hold, or the picked hold gun onto the first free mount; the
# same for drones and the bay's slots.
func _equip_button() -> void:
	var kind: String = equip_pick.get_slice("/", 0) if equip_pick != "" else ""
	if kind == "d":
		_click_hold(world.weapon_stock.size() + world.drone_stock.size())
		return
	if kind == "k":
		var slots: Array = world.drone_slots(view_ship)
		var free_d: int = slots.find("")
		if free_d < 0:
			status = "No free bay slot. Click a drone in the bay to swap it for this one." if not slots.is_empty() \
					else "This ship has no drone bay. Freya can fit one on the Upgrades tab if there's an empty room."
			world.sfx("deny")
			return
		_click_dslot(free_d)
		return
	if kind == "m":
		_click_hold(world.weapon_stock.size() + world.drone_stock.size())
	elif kind == "h":
		var free: int = _guns().find("")
		if free < 0:
			status = "No free mount. Click a mounted gun to swap it for this one."
			world.sfx("deny")
			return
		_click_mount(free)


# ---------------------------------------------------------------- drawing

func _paint() -> void:
	var s := screen
	s.case_fill({"bench": "Freya's bench: dry dock" if world._flag("shipyard") else "Freya's bench", "board": "Crew board", "field": "Field refit", "restore": "Covered fighter"}.get(where, "Ship"))
	s.shift(((s.page - ShipScreen.DESIGN) / 2.0).floor() + Vector2(0, -16))
	if where == "restore":
		_paint_restore()
		s.shift(s.bottom_left())
		s.status(status)
		s.shift(s.bottom_right())
		s.solid_button("leave", Rect2(625, 388, 82, 22), "Leave")
		s.shift(Vector2.ZERO)
		return
	var tabs: Array = _tabs()
	tab = clampi(tab, 0, tabs.size() - 1)
	for i in range(tabs.size()):
		s.button("tab/%d" % i, Rect2(56 + i * 96, 54, 92, 24), str(tabs[i]), tab == i)
	_paint_ship_label()
	match _tab_name():
		"Upgrades":
			_paint_upgrades()
		"Equipment":
			_paint_equipment()
		"Crew":
			_paint_crew()
		"Contracts":
			_paint_contracts()
		"Hangar":
			_paint_hangar()
	s.shift(s.bottom_left())
	s.status(status)
	s.shift(s.bottom_right())
	s.solid_button("leave", Rect2(625, 388, 82, 22), "Leave")
	s.shift(Vector2.ZERO)


# Top right: the ship being looked at, and whether it's the one that flies.
func _paint_ship_label() -> void:
	var s := screen
	var flying: bool = view_ship == world.active_ship
	s.frame(Rect2(544, 54, 171, 24), Color("f8f6ef"))
	s.text_fit(550, 57, 112, ShipData.ship_name(view_ship), "label", INK)
	s.text_right(709, 62, "FLYING" if flying else "LOOKING", "micro", Color("62816e") if flying else MUTED)
	if world.ships_owned.size() > 1 and where != "field":
		s.hit("tab/%d" % _tabs().find("Hangar"), Rect2(544, 54, 171, 24))     # click it for the hangar


# A ship drawn into a scope: its hull and cut-away, or (no art yet) its rooms. Returns the transform from picture
# pixels to the page, or an empty one when there's no picture.
func _ship_scope(sc: Rect2, id: String, d: Dictionary, label := true) -> Transform2D:
	var s := screen
	s.scope(sc, 2)
	var hull_tex: Texture2D = load(str(d["art"])) if ResourceLoader.exists(str(d.get("art", ""))) else null
	var inside: Texture2D = load(str(d["interior"])) if ResourceLoader.exists(str(d.get("interior", ""))) else null
	var area := Rect2(sc.position + Vector2(8, 16 if label else 8), sc.size - Vector2(16, 24 if label else 16))
	var xf := Transform2D()
	if hull_tex != null:
		xf = s.fit_into(Vector2(hull_tex.get_size()), area)
		s.texture_xf(hull_tex, xf)
		if inside != null:
			s.texture_xf(inside, xf)
	else:
		_paint_frame(d, area)
	if label:
		var flying: bool = id == world.active_ship
		var hull_now: int = int(world.ship_hull) if flying else int(world.ship_hulls.get(id, int(d["hull"])))
		s.text(sc.position.x + 12, sc.position.y + 6, ShipData.ship_name(id).to_upper(), "micro", ShipScreen.SCOPE_TEXT)
		s.text_right(sc.end.x - 12, sc.position.y + 6, "HULL %d / %d" % [hull_now, int(d["hull"])], "micro", ShipScreen.SCOPE_TEXT)
	return xf


# ---------------------------------------------------------------- Upgrades

func _paint_upgrades() -> void:
	var s := screen
	var rows: Array = _rows()
	picked = clampi(picked, 0, maxi(0, rows.size() - 1))
	hover_row = -1
	var sys_rows: Array = []
	var other_rows: Array = []
	var reactor_row := -1
	for i in range(rows.size()):
		match str(rows[i]["kind"]):
			"sys", "install":
				sys_rows.append(i)
			"reactor":
				reactor_row = i
			_:
				other_rows.append(i)
	# the systems: a column of bars each, FTL's upgrade screen
	s.panel(Rect2(56, 84, 482, 176), "system", "Systems")
	s.text_right(530, 92, "CLICK A PRICE TO UPGRADE", "micro", MUTED)
	var n: int = maxi(1, sys_rows.size())
	var cw: float = minf(55.0, floorf((470.0 - (n - 1) * 4.0) / n))
	for c in range(sys_rows.size()):
		var i: int = sys_rows[c]
		var r: Dictionary = rows[i]
		var col := Rect2(64 + c * (cw + 4.0), 108, cw, 146)
		_column(col, i)
		var lv: int = int(r["level"])
		var mx: int = int(r["max"])
		Cards.system_icon(s, icons, str(r["key"]), Rect2(floorf(col.get_center().x) - 10, 112, 20, 20), ShipScreen.PIP_ON if lv > 0 else GREY)
		var bh: float = clampf(floorf(84.0 / maxf(1.0, mx)) - 3.0, 3.0, 8.0)
		for b in range(mx):
			_bar(Rect2(col.position.x + 12, 214 - b * (bh + 3.0), col.size.x - 24, bh), b, lv, not (r["cost"] as Array).is_empty())
		var words: String = str(r["label"]).to_upper()
		if s.width(words, "micro") > int(col.size.x - 4):
			words = words.left(8)
		s.text_center(col.get_center().x, 226, words, "micro", INK)
		_price_button(i, r, Rect2(col.position.x + 4, 238, col.size.x - 8, 14))
	# hull plating, the tank and the tether: short columns
	s.panel(Rect2(56, 266, 236, 116), "power", "Hull & tank")
	for c in range(mini(3, other_rows.size())):
		var i: int = other_rows[c]
		var r: Dictionary = rows[i]
		var col := Rect2(64 + c * 75, 290, 71, 86)
		_column(col, i)
		var mx: int = int(r["max"])
		var lv: int = int(r["level"])
		var bw: float = clampf(floorf(55.0 / maxf(1.0, mx)) - 2.0, 3.0, 9.0)
		for b in range(mx):
			_bar(Rect2(col.position.x + 8 + b * (bw + 2.0), 298, bw, 22), b, lv, not (r["cost"] as Array).is_empty())
		var kind: String = str(r["kind"])
		s.text(col.position.x + 8, 326, {"hull": "HULL", "tank": "FUEL TANK", "tether": "TETHER"}.get(kind, kind.to_upper()), "micro", INK)
		var next := ""
		match kind:
			"hull":
				next = "+%d HULL" % ShipData.HULL_STEP
			"tank":
				next = "RING %d" % mini(5, lv + 1) if lv < 5 else "RING 5"
			"tether":
				next = "BOARDERS"
		s.text(col.position.x + 8, 338, next, "micro", MUTED)
		_price_button(i, r, Rect2(col.position.x + 6, 354, 59, 16))
	# the reactor: FTL's long row of bars
	if reactor_row >= 0:
		var r: Dictionary = rows[reactor_row]
		var box := Rect2(298, 266, 240, 116)
		s.panel(box, "bolt", "Reactor")
		s.text_right(530, 274, "%d POWER" % int(r["level"]), "micro", MUTED)
		var mx: int = int(r["max"])
		var lv: int = int(r["level"])
		var bw: float = clampf(floorf(224.0 / maxf(1.0, mx)) - 3.0, 4.0, 12.0)
		var area := Rect2(302, 292, 232, 38)
		if s.hovering(area):
			hover_row = reactor_row
		for b in range(mx):
			_bar(Rect2(306 + b * (bw + 3.0), 296, bw, 30), b, lv, not (r["cost"] as Array).is_empty())
		if picked == reactor_row:
			s.outline(area, ORANGE)
		s.hit("row/%d" % reactor_row, area)
		s.text(306, 334, "POWER TO SHARE BETWEEN SYSTEMS IN A FIGHT", "micro", MUTED)
		var cost: Array = r["cost"]
		var b2 := Rect2(306, 350, 224, 22)
		if cost.is_empty():
			s.button("buy/%d" % reactor_row, b2, "AS MUCH AS SHE TAKES", false, "micro", false)
		else:
			s.button("buy/%d" % reactor_row, b2, "", false, "micro", _can_pay(cost))
			s.text(314, b2.position.y + 7, "+1 POWER", "micro", INK)
			var cx: float = b2.end.x - 8
			var items: Dictionary = cost[1]
			for item in items:
				var t := "x%d" % int(items[item])
				s.text_right(cx, b2.position.y + 7, t, "micro", INK if int(world._count(item)) >= int(items[item]) else BAD)
				cx -= s.width(t, "micro") + 2
				_item_icon(item, Rect2(cx - 13, b2.position.y + 4, 13, 13))
				cx -= 19
			Cards.price_tag(s, cx, b2.position.y + 7, str(_scrip(cost)), OCHRE if int(world.credits) >= _scrip(cost) else BAD)
	# right: the ship, then what the upgrade under the pointer (or the one picked) does and costs
	_ship_scope(Rect2(544, 84, 171, 96), view_ship, world._ship_def(view_ship), false)
	_describe_upgrade(rows, Rect2(544, 186, 171, 196))


# A column's frame (picked: orange; under the pointer: an orange rim) and its hit area above the price button.
func _column(col: Rect2, i: int) -> void:
	var s := screen
	var over: bool = s.hovering(col)
	if over:
		hover_row = i
	var mine: bool = i == picked
	s.frame(col, Color("f8f6ef") if mine else Color("f0ede4"), ORANGE if mine else Color("d0c9bb"))
	if mine:
		s.outline(col, ORANGE, 2.0)
	elif over:
		s.outline(col, ORANGE)
	s.hit("row/%d" % i, Rect2(col.position, Vector2(col.size.x, col.size.y - 20)))


# One bar of a column: owned (green), the next one if it can be bought (pale orange), or not yet (pale).
func _bar(r: Rect2, b: int, level: int, can_grow: bool) -> void:
	var s := screen
	if b < level:
		s.rect(r, ShipScreen.PIP_ON)
		s.outline(r, Color("4d5a4e"))
	elif b == level and can_grow:
		s.rect(r, Color("f0d4b9"))
		s.outline(r, ORANGE)
	else:
		s.rect(r, ShipScreen.PIP_OFF)
		s.outline(r, Color("bdb4a5"))


# The price under a column: a button with the Scrip it costs (the parts are in the panel), or MAX.
func _price_button(i: int, r: Dictionary, b: Rect2) -> void:
	var s := screen
	var cost: Array = r["cost"]
	if cost.is_empty():
		s.text_center(b.get_center().x, b.position.y + 3, "MAX", "micro", MUTED)
		return
	var ok: bool = _can_pay(cost)
	s.button("buy/%d" % i, b, "", false, "micro", ok)
	var t := str(_scrip(cost))
	Cards.price_tag(s, floorf(b.get_center().x + (s.width(t, "micro") + 12) / 2.0), b.position.y + 3, t, OCHRE if ok else GREY)


func _describe_upgrade(rows: Array, box: Rect2) -> void:
	var s := screen
	if rows.is_empty():
		s.panel(box, "system", "Nothing here")
		return
	var i: int = hover_row if hover_row >= 0 else picked
	var r: Dictionary = rows[i]
	var cost: Array = r["cost"]
	var heading: String = str(r["label"]) if cost.is_empty() else "%s: %d to %d" % [str(r["label"]), int(r["level"]), int(r["level"]) + 1]
	if str(r["kind"]) == "tank" and not cost.is_empty():
		heading = "Fuel tank: ring %d" % (int(r["level"]) + 1)
	elif str(r["kind"]) == "install":
		heading = "Fit %s" % str(r["label"]).to_lower()
	var y: float = Cards.describe_panel(s, box, "system", heading)
	if cost.is_empty():
		s.text(553, y, "AS GOOD AS IT GETS" if world._flag("shipyard") or not str(r["kind"]) in ["sys", "reactor", "hull"] else "THE TOP WITHOUT A DRY DOCK", "micro", MUTED)
		y += 16
	else:
		y = Cards.wrap_upto(s, 553, y, 153, str(r["next"]).to_upper(), y + 26, "micro", OCHRE, 12.0) + 4
		s.text(553, y, "COSTS" + ("  (FREYA: 20% OFF)" if _discount() < 1.0 else ""), "micro", MUTED)
		y += 14
		var items: Dictionary = cost[1]
		for item in items:
			_item_icon(item, Rect2(553, y - 2, 12, 12))
			var have: int = int(world._count(item))
			s.text_fit(569, y, 137, "%d %s  HAVE %d" % [int(items[item]), _item_name(item).to_upper(), have], "micro", INK if have >= int(items[item]) else BAD)
			y += 14
		s.img("i_scrip", Rect2(554, y - 1, 10, 10), OCHRE)
		s.text_fit(569, y, 137, "%d SCRIP  HAVE %d" % [_scrip(cost), int(world.credits)], "micro", OCHRE if int(world.credits) >= _scrip(cost) else BAD)
		y += 16
	Cards.rule(s, box, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(r["about"]), box.end.y - 40)
	var b := Rect2(552, box.end.y - 34, 155, 26)
	if cost.is_empty():
		s.button("buy/%d" % i, b, "As far as it goes", false, "label", false)
	elif _can_pay(cost):
		s.solid_button("buy/%d" % i, b, ("Fit for %d" if str(r["kind"]) == "install" else "Upgrade for %d") % _scrip(cost))
	else:
		s.button("buy/%d" % i, b, _missing(cost), false, "label", false)


# ---------------------------------------------------------------- Equipment

func _paint_equipment() -> void:
	var s := screen
	var d: Dictionary = world._ship_def(view_ship)
	var guns: Array = _guns()
	hover_equip = ""
	# the ship, with a numbered tag where each mount sits (the drone bay's slots beside it, 7 Dec)
	var sc := Rect2(56, 84, 300, 112)
	var xf: Transform2D = _ship_scope(sc, view_ship, d)
	var mounts: Array = d.get("mounts", [])
	var a: float = float(d.get("art_scale", 1))
	if xf != Transform2D():
		for i in range(mini(guns.size(), mounts.size())):
			var at: Vector2 = (xf * (Vector2(mounts[i]) * a)).round()
			var tag := Rect2(at - Vector2(5, 5), Vector2(11, 11))
			var lit: bool = equip_pick == "m/%d" % i
			s.rect(tag, Color("f2c94c") if str(guns[i]) != "" else Color("d8d2c2"))
			s.outline(tag, ORANGE if lit else Color("1d201c"))
			s.text_center(at.x + 0.5, tag.position.y + 1, str(i + 1), "micro", Color("1d201c"))
	s.text(sc.position.x + 12, sc.end.y - 14, "TAGS: WHERE EACH MOUNT SITS", "micro", ShipScreen.SCOPE_TEXT)
	_paint_drone_slots(Rect2(362, 84, 176, 112))
	# the mounts
	var power := 0
	for g in guns:
		if str(g) != "" and ShipData.WEAPONS.has(str(g)):
			power += int(ShipData.WEAPONS[g]["power"])
	s.panel(Rect2(56, 202, 482, 96), "blaster", "Weapons")
	s.text_right(530, 210, "%d OF %d MOUNTS FITTED   NEEDS %d POWER" % [_fitted(guns), guns.size(), power], "micro", MUTED)
	var n: int = maxi(1, guns.size())
	var cw: float = minf(154.0, floorf((470.0 - (n - 1) * 4.0) / n))
	var holding: bool = equip_pick.begins_with("h/")
	for i in range(guns.size()):
		var r := Rect2(62 + i * (cw + 4.0), 226, cw, 66)
		var wid: String = str(guns[i])
		if wid == "" or not ShipData.WEAPONS.has(wid):
			Cards.empty_slot(s, r, "MOUNT %d: EMPTY" % (i + 1), "FIT HERE" if holding else "CLICK A HOLD GUN", holding or s.hovering(r))
		else:
			var key := "m/%d" % i
			if Cards.weapon_card(s, r, wid, "", "MOUNT %d" % (i + 1), equip_pick == key):
				hover_equip = key
		s.hit("mount/%d" % i, r)
	# the hold, six at a time: the guns, then the drones
	var hold: Array = world.weapon_stock
	var held_d: Array = world.drone_stock
	var total: int = hold.size() + held_d.size()
	var pages: int = maxi(1, ceili((total + 1) / float(HOLD_SLOTS)))    # (+1: always a free slot to drop into)
	hold_page = clampi(hold_page, 0, pages - 1)
	s.panel(Rect2(56, 304, 482, 78), "inventory", "Hold")
	var counts := "%d GUN%s" % [hold.size(), "" if hold.size() == 1 else "S"]
	if not held_d.is_empty():
		counts += "   %d DRONE%s" % [held_d.size(), "" if held_d.size() == 1 else "S"]
	s.text_right(470 if pages > 1 else 530, 312, counts, "micro", MUTED)
	if pages > 1:
		s.button("holdpage/-1", Rect2(476, 308, 18, 16), "<", false, "micro", hold_page > 0)
		s.text_center(504, 312, "%d/%d" % [hold_page + 1, pages], "micro", MUTED)
		s.button("holdpage/1", Rect2(514, 308, 18, 16), ">", false, "micro", hold_page < pages - 1)
	var taking: bool = equip_pick.begins_with("m/") or equip_pick.begins_with("d/")
	for k in range(HOLD_SLOTS):
		var j: int = hold_page * HOLD_SLOTS + k
		var r := Rect2(62 + k * 79, 328, 75, 48)
		var jd: int = j - hold.size()
		if j < hold.size() and ShipData.WEAPONS.has(str(hold[j])):
			var key := "h/%d" % j
			if Cards.hold_slot(s, r, str(hold[j]), equip_pick == key):
				hover_equip = key
		elif jd >= 0 and jd < held_d.size() and ShipData.DRONES.has(str(held_d[jd])):
			var key2 := "k/%d" % jd
			if Cards.drone_hold_slot(s, r, str(held_d[jd]), equip_pick == key2):
				hover_equip = key2
		else:
			Cards.empty_slot(s, r, "INTO THE HOLD" if taking and j == total else "", "", taking and s.hovering(r))
		s.hit("hold/%d" % j, r)
	# right: augments, supplies, and the gun under the pointer (or the one picked)
	s.panel(Rect2(544, 84, 171, 92), "system", "Augments")
	s.text_right(707, 92, "%d OF %d" % [world.augments.size(), ShipData.AUGMENT_SLOTS], "micro", MUTED)
	for i in range(ShipData.AUGMENT_SLOTS):
		var r := Rect2(550, 108 + i * 22, 159, 19)
		if i < world.augments.size():
			s.frame(r, Color("f8f6ef"))
			s.text_fit(556, r.position.y + 3, 147, str(ShipData.AUGMENTS[world.augments[i]]["name"]), "label", INK)
		else:
			Cards.empty_slot(s, r)
			s.text(556, r.position.y + 6, "EMPTY SLOT (STORES SELL THEM)" if i == world.augments.size() else "EMPTY SLOT", "micro", GREY)
	s.frame(Rect2(544, 182, 171, 24), Color("f8f6ef"))
	s.text_fit(552, 189, 155, "FUEL %d   MISSILES %d   PARTS %d" % [int(world.fuel), int(world.missiles), int(world.drone_parts)], "micro", INK)
	_describe_gun(Rect2(544, 212, 171, 170), guns)


# The drone bay's slots, a row each (a slot a bay level), or why there are none.
func _paint_drone_slots(box: Rect2) -> void:
	var s := screen
	var slots: Array = world.drone_slots(view_ship)
	s.panel(box, "tool", "Drones")
	if slots.is_empty():
		s.text_right(box.end.x - 8, box.position.y + 8, "NO BAY", "micro", MUTED)
		var room: String = world.install_room("drones", view_ship)
		var words: String = ("No drone bay on this ship. Freya can fit one into the %s: Upgrades tab." % world.room_words(room, view_ship)) \
				if room != "" else "No drone bay on this ship, and no empty room to fit one."
		Cards.wrap_upto(s, box.position.x + 9, box.position.y + 28, box.size.x - 18, words, box.end.y - 4, "label", MUTED, 14.0)
		return
	s.text_right(box.end.x - 8, box.position.y + 8, "%d OF %d" % [slots.size() - slots.count(""), slots.size()], "micro", MUTED)
	var n: int = slots.size()
	var h: float = minf(26.0, floorf((box.size.y - 30.0 - (n - 1) * 3.0) / n))
	var putting: bool = equip_pick.begins_with("k/")
	for i in range(n):
		var r := Rect2(box.position.x + 6, box.position.y + 24 + i * (h + 3.0), box.size.x - 12, h)
		var did: String = str(slots[i])
		if did == "" or not ShipData.DRONES.has(did):
			Cards.empty_slot(s, r, "SLOT %d: %s" % [i + 1, "PUT IT HERE" if putting else "EMPTY"], "", putting or s.hovering(r))
		else:
			var key := "d/%d" % i
			if Cards.card(s, r, equip_pick == key):
				hover_equip = key
			var ic: float = minf(20.0, h - 4.0)
			Cards.drone_icon(s, Rect2(r.position.x + 3, r.position.y + floorf((h - ic) / 2.0), ic, ic), did)
			s.text_fit(r.position.x + ic + 7, r.position.y + floorf((h - 12.0) / 2.0), r.size.x - ic - 46, str(ShipData.DRONES[did]["name"]), "label", INK)
			s.text_right(r.end.x - 5, r.position.y + floorf((h - 8.0) / 2.0), "SLOT %d" % (i + 1), "micro", MUTED)
		s.hit("dslot/%d" % i, r)


func _describe_gun(box: Rect2, guns: Array) -> void:
	var s := screen
	var key: String = hover_equip if hover_equip != "" else equip_pick
	if key.begins_with("d/") or key.begins_with("k/"):
		_describe_drone(box, key)
		return
	var wid := ""
	if key.begins_with("m/"):
		var i: int = int(key.get_slice("/", 1))
		wid = str(guns[i]) if i < guns.size() else ""
	elif key.begins_with("h/"):
		var j: int = int(key.get_slice("/", 1))
		wid = str(world.weapon_stock[j]) if j < world.weapon_stock.size() else ""
	if wid == "" or not ShipData.WEAPONS.has(wid):
		var y0: float = Cards.describe_panel(s, box, "blaster", "Fitting guns")
		Cards.wrap_upto(s, 553, y0 + 2, 153, "Click a gun, then a mount or a hold slot: it moves there, or the two swap. Drones go between the bay's slots and the hold the same way. Right-click lets go.", box.end.y - 8)
		return
	var wd: Dictionary = ShipData.WEAPONS[wid]
	var y: float = Cards.describe_panel(s, box, "blaster", str(wd["name"]))
	y = Cards.weapon_stats(s, 553, y, wd) + 2.0
	Cards.rule(s, box, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(wd.get("about", "")), box.end.y - 40)
	var b := Rect2(552, box.end.y - 34, 155, 26)
	if key != equip_pick:
		s.text_center(b.get_center().x, b.position.y + 9, "CLICK IT TO PICK IT", "micro", MUTED)
	elif key.begins_with("m/"):
		s.solid_button("equip", b, "Into the hold", _fitted(guns) > 1)
	else:
		var free: int = guns.find("")
		if free >= 0:
			s.solid_button("equip", b, "Fit on mount %d" % (free + 1))
		else:
			s.button("equip", b, "Click a mount to swap", false, "label", false)


# A drone in the bay or the hold: what it does, and the button that moves it.
func _describe_drone(box: Rect2, key: String) -> void:
	var s := screen
	var i: int = int(key.get_slice("/", 1))
	var slots: Array = world.drone_slots(view_ship)
	var did := ""
	if key.begins_with("d/") and i < slots.size():
		did = str(slots[i])
	elif key.begins_with("k/") and i < world.drone_stock.size():
		did = str(world.drone_stock[i])
	if not ShipData.DRONES.has(did):
		return
	var y: float = Cards.describe_panel(s, box, "tool", str(ShipData.DRONES[did]["name"]))
	y = Cards.drone_stats(s, 553, y, did) + 2.0
	Cards.rule(s, box, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(ShipData.DRONES[did]["about"]), box.end.y - 40)
	var b := Rect2(552, box.end.y - 34, 155, 26)
	if key != equip_pick:
		s.text_center(b.get_center().x, b.position.y + 9, "CLICK IT TO PICK IT", "micro", MUTED)
	elif key.begins_with("d/"):
		s.solid_button("equip", b, "Into the hold")
	else:
		var free: int = slots.find("")
		if free >= 0:
			s.solid_button("equip", b, "Into bay slot %d" % (free + 1))
		else:
			s.button("equip", b, "No bay" if slots.is_empty() else "Click a slot to swap", false, "label", false)


# ---------------------------------------------------------------- Hangar

func _paint_hangar() -> void:
	var s := screen
	var owned: Array = world.ships_owned
	var pages: int = maxi(1, ceili(owned.size() / float(HANGAR_CARDS)))
	hangar_page = clampi(hangar_page, 0, pages - 1)
	s.panel(Rect2(56, 84, 659, 298), "map", "Hangar")
	s.text_right(640 if pages > 1 else 707, 92, "%d SHIP%s   CLICK ONE TO LOOK AT IT" % [owned.size(), "" if owned.size() == 1 else "S"], "micro", MUTED)
	if pages > 1:
		s.button("hangarpage/-1", Rect2(646, 88, 18, 16), "<", false, "micro", hangar_page > 0)
		s.text_center(675, 92, "%d/%d" % [hangar_page + 1, pages], "micro", MUTED)
		s.button("hangarpage/1", Rect2(688, 88, 18, 16), ">", false, "micro", hangar_page < pages - 1)
	for k in range(HANGAR_CARDS):
		var n: int = hangar_page * HANGAR_CARDS + k
		var r := Rect2(62 + (k % 4) * 162, 108 + (k / 4) * 136, 158, 130)
		if n >= owned.size():
			Cards.empty_slot(s, r, "EMPTY BERTH", "CAPTURE OR EARN A SHIP")
			continue
		var id: String = str(owned[n])
		var d: Dictionary = world._ship_def(id)
		var flying: bool = id == world.active_ship
		var looking: bool = id == view_ship
		Cards.card(s, r, looking)
		_ship_scope(Rect2(r.position + Vector2(5, 5), Vector2(148, 70)), id, d, false)
		s.text_fit(r.position.x + 8, r.position.y + 79, 142, ShipData.ship_name(id), "strong", INK)
		var loadout: Array = world.ship_weapons if flying else world.ship_loadouts.get(id, d.get("weapons", []))
		var hull_now: int = int(world.ship_hull) if flying else int(world.ship_hulls.get(id, int(d["hull"])))
		s.text_fit(r.position.x + 8, r.position.y + 97, 142, "HULL %d/%d   %d GUN%s   %d CREW" % [hull_now, int(d["hull"]), _fitted(loadout),
				"" if _fitted(loadout) == 1 else "S", ShipData.crew_seats(id)], "micro", MUTED)
		s.hit("ship/" + id, Rect2(r.position, Vector2(r.size.x, 108)))
		var b := Rect2(r.position.x + 5, r.end.y - 19, 148, 15)
		if flying:
			s.rect(b, Color("62816e"))
			s.text_center(b.get_center().x, b.position.y + 3, "FLYING", "micro", ShipScreen.IVORY)
		elif where == "bench":
			s.button("fly/" + id, b, "Fly this ship", false, "micro")
		else:
			s.text_center(b.get_center().x, b.position.y + 3, "FLY IT FROM FREYA'S BENCH", "micro", GREY)


func _paint_crew() -> void:
	var s := screen
	var seats: int = _seats()
	s.panel(Rect2(56, 84, 412, 298), "power", "Crew")
	if seats <= 0:
		s.wrap_text(66, 116, 392, "Your fighter is a one-seater: just you and the drone. Crew fly with you on a ship with a crew deck, like the covered fighter in the bay.", "label", MUTED, 16.0)
	else:
		s.text(300, 88, "SEATS %d BESIDES YOU" % seats, "micro", MUTED)
	var y: float = 112.0 if seats > 0 else 170.0
	# Freya and Ana
	for who in ["Freya", "Ana"]:
		var hearts: int = world._crew_hearts(who)
		var box := Rect2(60, y, 404, 30)
		s.frame(box, Color("f0ede4"), Color("d0c9bb"))
		s.text(70, y + 4, who, "strong", INK if hearts >= 6 else GREY)
		var role: String = "ENGINEER: REPAIRS TWICE AS FAST" if who == "Freya" else "PILOT: MORE EVASION IN THE COCKPIT"
		if hearts >= 8:
			role = "ENGINEER: REPAIRS 2.5X AS FAST" if who == "Freya" else "PILOT: EVEN MORE EVASION"
		s.text_fit(140, y + 6, 190, role if hearts >= 6 else "JOINS YOU AT 6 HEARTS (%d NOW)" % hearts, "micro", MUTED if hearts >= 6 else GREY)
		if hearts >= 6 and where != "field":
			var going: bool = bool(world.crew_taking.get(who, false))
			s.button("take/" + who, Rect2(box.end.x - 74, y + 7, 70, 16), "Coming" if going else "Stays home", going, "micro")
		y += 34.0
	# hired hands
	s.text(66, y + 4, "HIRED HANDS (%d OF %d)" % [world.crew_roster.size(), ROSTER_MAX], "micro", INK)
	y += 18.0
	if world.crew_roster.is_empty():
		s.text(66, y + 2, "Nobody yet. Eshu pins hirelings to the crew board in the Shuttle Bay.", "label", MUTED)
	for i in range(world.crew_roster.size()):
		var c: Dictionary = world.crew_roster[i]
		var kind: Array = ShipData.HIRE_KINDS.get(str(c["kind"]), ShipData.HIRE_KINDS["human"])
		var box2 := Rect2(60, y, 404, 28)
		s.frame(box2, Color("f0ede4"), Color("d0c9bb"))
		s.text(70, y + 4, str(c["name"]), "strong", INK)
		var sk: Array = world.crew_skill(c)
		var skill_words: String = ""
		if float(sk[0]) >= 0.05 or float(sk[1]) >= 0.05:
			skill_words = "  REPAIRS +%d%%, FIGHTS +%d%%" % [int(float(sk[0]) * 100), int(float(sk[1]) * 100)]
		s.text_fit(150, y + 7, 220, "%s. %s%s" % [str(c["kind"]).capitalize(), str(kind[1]), skill_words], "micro", MUTED)
		if where != "field":
			s.button("dismiss/%d" % i, Rect2(box2.end.x - 64, y + 6, 60, 16), "Let go", false, "micro")
		y += 32.0
	# the board, or a note about it
	var right := Rect2(476, 84, 239, 298)
	if where != "board":
		s.panel(right, "map", "Hiring")
		s.wrap_text(486, 114, 219, "Hire crew at Eshu's crew board in the Shuttle Bay, by launch control. New faces every few days." if bool(world._courier_here()) \
				else "Nobody is hiring out crew on the Landing yet. That should change once the lane is open again.", "label", MUTED, 16.0)
		return
	s.panel(right, "map", "Crew available")
	var offers: Array = world.crew_board_offers()
	var oy: float = 112.0
	if offers.is_empty():
		s.wrap_text(486, oy, 219, "Everyone on the board has signed on with someone. Eshu pins up new names every few days.", "label", MUTED, 16.0)
	for i in range(offers.size()):
		var o: Dictionary = offers[i]
		var card := Rect2(482, oy, 227, 84)
		s.frame(card, Color("f8f6ef"), Color("d0c9bb"))
		s.text(490, oy + 4, str(o["name"]), "strong", INK)
		s.text_right(card.end.x - 8, oy + 7, str(o["kind"]).capitalize().to_upper(), "micro", MUTED)
		s.wrap_text(490, oy + 26, 211, str(o["trait"]), "label", MUTED, 15.0)
		s.text(490, oy + 64, "%d SCRIP" % int(o["fee"]), "micro", OCHRE)
		s.button("hire/%d" % i, Rect2(card.end.x - 64, oy + 60, 58, 18), "Hire", false, "micro", int(world.credits) >= int(o["fee"]))
		oy += 90.0


# Freya's restoration of the covered fighter: the three stages (done, next, still to come) with what each needs and
# what you have, the ship in a scope, and Hand it over for the next stage (main.gd COVERED_REPAIRS).
func _paint_restore() -> void:
	var s := screen
	var stages: Array = world.COVERED_REPAIRS
	var done: int = int(world.covered_stage)
	s.panel(Rect2(56, 54, 412, 328), "power", "Restoring the covered fighter")
	s.text(330, 58, "STAGE %d OF %d" % [mini(done + 1, stages.size()), stages.size()], "micro", MUTED)
	var row_y := 84.0
	for i in range(stages.size()):
		var st: Dictionary = stages[i]
		var box := Rect2(60, row_y, 404, 30 if i < done else 90)     # finished stages fold down to one line
		row_y += box.size.y + 6.0
		var now: bool = i == done
		s.frame(box, Color("f8f6ef") if now else Color("f0ede4"), ORANGE if now else Color("d0c9bb"))
		if now:
			s.outline(box, ORANGE, 2.0)
		var head: String = "%d. %s" % [i + 1, str(st["name"]).capitalize()]
		s.text_fit(box.position.x + 10, box.position.y + 6, 300, head, "strong", INK if i <= done else GREY)
		if i < done:
			s.text_right(box.end.x - 10, box.position.y + 8, "DONE", "micro", ShipScreen.PIP_ON)
			continue
		var y: float = box.position.y + 30
		var needs: Dictionary = st["needs"]
		for item in needs:
			_item_icon(item, Rect2(box.position.x + 12, y - 2, 12, 12))
			var have: int = int(world._count(item))
			s.text(box.position.x + 28, y, "%d %s   YOU HAVE %d" % [int(needs[item]), _item_name(item).to_upper(), have],
					"micro", (INK if have >= int(needs[item]) else BAD) if now else GREY)
			y += 14.0
		s.text(box.position.x + 12, y, "%d SCRIP   YOU HAVE %d" % [int(st["cost"]), int(world.credits)], "micro", OCHRE if now else GREY)
	# the ship
	var sc := Rect2(476, 54, 239, 150)
	s.scope(sc, 2)
	var d: Dictionary = ShipData.COVERED_FIGHTER
	var hull_tex: Texture2D = load(str(d["art"])) if ResourceLoader.exists(str(d["art"])) else null
	if hull_tex != null:
		var xf: Transform2D = s.fit_into(Vector2(hull_tex.get_size()), Rect2(sc.position + Vector2(8, 18), sc.size - Vector2(16, 26)))
		s.texture_xf(hull_tex, xf, Rect2(), Color(1, 1, 1, 0.35 + 0.65 * float(done) / float(stages.size())))
	s.text(sc.position.x + 8, sc.position.y + 6, "COVERED FIGHTER", "micro", ShipScreen.SCOPE_TEXT)
	s.text_right(sc.end.x - 8, sc.position.y + 6, "%d CREW SEATS" % ShipData.crew_seats("covered_fighter"), "micro", ShipScreen.SCOPE_TEXT)
	var box2 := Rect2(476, 210, 239, 172)
	if done >= stages.size():
		s.panel(box2, "power", "She's yours")
		s.wrap_text(486, 238, 219, "Choose which ship flies at Freya's workbench.", "label", MUTED, 16.0)
		return
	var st2: Dictionary = stages[done]
	s.panel(box2, "power", "Next: stage %d" % (done + 1))
	s.wrap_text(486, 238, 219, "Freya fits %s once you bring what's on the list. The rest of the ship waits under the tarp." % str(st2["name"]), "label", MUTED, 16.0)
	var can: bool = int(world.credits) >= int(st2["cost"]) and world._has_all(st2["needs"])
	if can:
		s.solid_button("restore", Rect2(486, 346, 219, 26), "Hand it over (%d)" % int(st2["cost"]))
	else:
		s.button("restore", Rect2(486, 346, 219, 26), "Not enough yet", false, "label", false)


func _paint_contracts() -> void:
	var s := screen
	s.panel(Rect2(56, 84, 412, 298), "map", "Your contracts")
	var y: float = 112.0
	if world.contracts.is_empty():
		s.wrap_text(66, y, 392, "None taken. Eshu posts bounties and capture contracts on the crew board in the Shuttle Bay. The wanted ship shows on your map on every run until it's done.", "label", MUTED, 16.0)
	for i in range(world.contracts.size()):
		var c: Dictionary = world.contracts[i]
		var box := Rect2(60, y, 404, 52)
		s.frame(box, Color("f0ede4"), Color("d0c9bb"))
		s.text(70, y + 4, str(c["target_name"]), "strong", INK)
		s.text_right(box.end.x - 8, y + 6, ("CAPTURE" if str(c["kind"]) == "capture" else "BOUNTY") + "  %d SCRIP" % int(c["reward"]), "micro", OCHRE)
		s.text_fit(70, y + 22, 300, ("Down its crew with the hull whole" if str(c["kind"]) == "capture" else "Destroy or capture it") + ": %s, ring %d" % ["the Reach" if str(c["zone"]) == "Reach" else str(c["zone"]) + " zone", int(c["ring"])], "micro", MUTED)
		if where != "field":
			s.button("drop_c/%d" % i, Rect2(box.end.x - 64, y + 32, 60, 16), "Drop", false, "micro")
		y += 58.0
	var right := Rect2(476, 84, 239, 298)
	if where != "board":
		s.panel(right, "map", "New contracts")
		s.wrap_text(486, 114, 219, "New contracts go up on Eshu's crew board in the Shuttle Bay every few days." if bool(world._courier_here()) \
				else "Nobody is posting contracts on the Landing yet.", "label", MUTED, 16.0)
		return
	s.panel(right, "map", "Posted by Eshu")
	var offers: Array = world.contract_offers()
	var oy: float = 112.0
	if offers.is_empty():
		s.wrap_text(486, oy, 219, "Nothing new. Eshu posts more every few days.", "label", MUTED, 16.0)
	for i in range(offers.size()):
		var o: Dictionary = offers[i]
		var card := Rect2(482, oy, 227, 96)
		s.frame(card, Color("f8f6ef"), Color("d0c9bb"))
		s.text_fit(490, oy + 4, 150, str(o["target_name"]), "strong", INK)
		s.text_right(card.end.x - 8, oy + 7, "CAPTURE" if str(o["kind"]) == "capture" else "BOUNTY", "micro", MUTED)
		var words: String = ("Wanted whole: down its crew without breaking the hull. Needs a ship that can board, or fire and gas."
				if str(o["kind"]) == "capture" else "Wanted: destroyed or taken.")
		s.wrap_text(490, oy + 26, 211, words, "label", MUTED, 15.0)
		s.text(490, oy + 76, "%d SCRIP   RING %d" % [int(o["reward"]), int(o["ring"])], "micro", OCHRE)
		s.button("take_c/%d" % i, Rect2(card.end.x - 64, oy + 72, 58, 18), "Take", false, "micro", world.contracts.size() < 2)
		oy += 102.0


func _item_icon(item: String, r: Rect2) -> void:
	var tex: Texture2D = world.items_tex
	if tex == null or not ItemData.ITEMS.has(item):
		return
	var cell: int = tex.get_height()
	screen.texture(tex, r, Rect2(int(ItemData.ITEMS[item]["icon"]) * cell, 0, cell, cell))


# A ship with no art yet (ShipData.FRAME_SHIPS): its outline and rooms, fitted into r.
func _paint_frame(d: Dictionary, r: Rect2) -> void:
	var s := screen
	var size: Vector2 = d.get("size", Vector2(144, 96))
	var xf: Transform2D = s.fit_into(size, r)
	var k: float = xf.get_scale().x
	for room in d.get("rooms", []):           # the plain hull hugging the rooms
		if room.has("cells"):
			var c0: Rect2i = room["cells"]
			s.rect((xf * Rect2(Vector2(c0.position) * ShipData.CELL, Vector2(c0.size) * ShipData.CELL)).grow(7.0 * k), Color("3c4456"))
	for room in d.get("rooms", []):
		if not room.has("cells"):
			continue
		var c: Rect2i = room["cells"]
		var rr: Rect2 = xf * Rect2(Vector2(c.position) * ShipData.CELL, Vector2(c.size) * ShipData.CELL)
		s.rect(rr, Color(0.92, 0.9, 0.86, 0.95) if str(room["sys"]) == "" else Color(0.78, 0.74, 0.66, 0.95))
		s.outline(rr, Color("282834"))



extends CanvasLayer
# The store window (21 Nov 2026), like FTL's (Zachary, 21 Nov): buy or sell; fuel, missiles and drone parts; hull
# repair one point at a time or all at once. Weapons go into an empty mount on your ship (main.gd ship_weapons), or
# the hold (weapon_stock) when every mount is taken, and sell back for half.
#
# Laid out like FTL's store (7 Dec; Zachary: "its hard to tell what weapons you have equiped, whats in the hold. the
# store page, and item/system descriptions. can we make it a bit more FTL", then "looks better" on the mock-ups
# docs/mockups/space_store_buy_1080p.png, space_store_systems_goods_1080p.png, space_store_sell_1080p.png):
#   Buy and Sell, each in two pages, so nothing scrolls or is cut off:
#     Buy:  Weapons & augments (six weapon cards, three augments) | Systems & goods (a level for Scrip, ten goods)
#     Sell: Guns & augments (your mounts, your hold, your augments) | Salvage & goods (what this store buys)
#   On the left: supplies, hull repair, and Your ship (the guns on your mounts, the hold, augments).
#   On the right: your Scrip, and the description panel: whatever the pointer is on (or the card you picked),
#   with its picture, numbers, words and the Buy or Sell button. Click a card to pick it; a quick second click
#   on the same card buys or sells it.
# (The Crew and Drones & parts tabs went: both were always empty. Drone parts are under Supplies.)
# Drones and fitted systems (7 Dec; Zachary: "if the ships have empty space you should be able to install breachers
# ... lets star with 4 drones"): each side has three pages now.
#     Buy:  Guns & augments | Drones & systems (the drones this store sells; a level for Scrip, and a drone bay or
#           boarding pods fitted into an empty room) | Trade goods
#     Sell: Guns & augments | Drones (in your bay's slots and in the hold) | Salvage & goods
#
# main.gd calls open_store(stock, cb); cb.call() when you leave. Stock is a ShipData.STORES entry.
# Store pictures: art/ships/store/<weapon id>.png (48 x 48). Cards and the panel: scripts/space_cards.gd.

const ShipData = preload("res://scripts/ship_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")
const ItemData = preload("res://scripts/item_data.gd")
const Cards = preload("res://scripts/space_cards.gd")

const INK := Color("373b36")          # as ui/ship_screen.gd
const MUTED := Color("595e55")
const OCHRE := Color("a45736")
const ORANGE := Color("ac5c36")
const BAD := Color("a43a2a")
const GREY := Color("a8a69e")
const PAGES := [["Guns & augments", "Drones & systems", "Trade goods"], ["Guns & augments", "Drones", "Salvage & goods"]]
const WEAPON_CARDS := 6               # two rows of three
const AUG_CARDS := 3
const OFFER_ROWS := 10                # system offers: two columns of five
const DRONE_CARDS := 3
const GOOD_TILES := 10                # trade goods: two rows of five
const HOLD_CARDS := 3                 # the hold when selling: a row of three, in pages
const DOUBLE_CLICK_MS := 400

var world                          # main.gd
var open := false
var stock: Dictionary = {}
var on_leave: Callable = Callable()
var selling := false
var page := 0
var pick := ""                     # the picked card: "w/i" weapon for sale, "a/i" augment for sale, "d/i" drone for
                                   # sale, "s/i" system offer, "g/i" trade good; selling: "m/i" a gun on mount i,
                                   # "h/i" a gun in the hold, "o/i" an augment of yours, "q/i" a drone in bay slot i,
                                   # "k/i" a drone in the hold
var hover_key := ""                # the card under the pointer (this frame)
var hold_page := 0
var status := ""
var screen: ShipScreen
var _last_key := ""
var _last_ms := 0
var _icons: Texture2D                  # the system icons (art/ui/ship/icons_systems.png)


func _ready() -> void:
	layer = 9                      # added after the event layer, so it draws over the stop's scene
	visible = false
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true                  # the whole window, like the battle (Zachary, 22 Nov)
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	if ResourceLoader.exists("res://art/ui/ship/icons_systems.png"):
		_icons = load("res://art/ui/ship/icons_systems.png")


func open_store(new_stock: Dictionary, cb: Callable) -> void:
	stock = new_stock
	on_leave = cb
	selling = false
	page = 0
	pick = ""
	hold_page = 0
	status = "Welcome! Have a look around."
	open = true
	visible = true
	screen.redraw()


func close() -> void:
	open = false
	visible = false
	on_leave = Callable()


func _leave() -> void:
	var cb: Callable = on_leave
	close()
	if cb.is_valid():
		cb.call()


func _process(_delta: float) -> void:
	if open and visible:
		screen.redraw()


func handle_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("cancel"):
		_leave()


func _click(id: String, _p: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	if world.dialogue.active:
		world.dialogue.advance()
		return
	if id == "":
		return
	if id.begins_with("card/"):
		var key: String = id.substr(5)
		var now: int = Time.get_ticks_msec()
		var again: bool = key == _last_key and key == pick and now - _last_ms < DOUBLE_CLICK_MS
		_last_key = key
		_last_ms = now
		pick = key
		world.sfx("click", 1.3, -6.0)
		if again:
			_deal(pick, false)
		return
	var action: String = id.get_slice("/", 0)
	var arg: String = id.get_slice("/", 1) if id.contains("/") else ""
	match action:
		"mode":
			selling = arg == "1"
			page = 0
			pick = ""
			hold_page = 0
			world.sfx("click")
		"page":
			page = int(arg)
			pick = ""
			hold_page = 0
			world.sfx("click")
		"holdpage":
			hold_page = maxi(0, hold_page + int(arg))
			world.sfx("click", 1.3, -6.0)
		"deal":
			_deal(pick, false)
		"dealall":
			_deal(pick, true)
		"fuel":
			if _pay(int(stock.get("fuel", 6)), "Fuel"):
				world.fuel += 1
				status = "One fuel cell. You have %d." % int(world.fuel)
		"missiles":
			if _pay(int(stock.get("missiles", 12)), "Store"):
				world.missiles += 1
				status = "One missile. You have %d. Missile launchers use one a shot." % int(world.missiles)
		"parts":
			if _pay(int(stock.get("drone_parts", 10)), "Store"):
				world.drone_parts += 1
				status = "One drone part. You have %d." % int(world.drone_parts)
		"repair1", "repairall":
			_repair(action == "repairall")
		"leave":
			_leave()


# ---------------------------------------------------------------- what's on offer

func _weapons_for_sale() -> Array:
	return stock.get("weapons", [])


func _weapon_price(wid: String) -> int:
	return int(round(int(ShipData.WEAPONS[wid].get("price", 0)) * float(stock.get("markup", 1.0))))


func _aug_price(a: String) -> int:
	return int(round(int(ShipData.AUGMENTS[a]["price"]) * float(stock.get("markup", 1.0))))


# Trade goods on show: [[item id, price, how many you have]]. Buying: what the store sells. Selling: what it buys
# that you have.
func _goods() -> Array:
	var out: Array = []
	if selling:
		var buys: Dictionary = stock.get("buys", {})
		for item in ShipData.TRADE_VALUE:
			var have: int = int(world._count(item))
			if have <= 0:
				continue
			var mult: float = float(buys.get(item, buys.get("*", 0.0)))
			if mult > 0.0:
				out.append([item, maxi(1, int(round(int(ShipData.TRADE_VALUE[item]) * mult))), have])
	else:
		for item in stock.get("goods", []):
			out.append([str(item), int(round(int(ShipData.TRADE_VALUE[item]) * float(stock.get("sells_at", 2.0)))), int(world._count(item))])
	return out


# System levels a store fits for Scrip alone (no parts), at a markup: [system, level now, price, room]. The flying
# ship's. A drone bay or boarding pods it hasn't got come first, with the empty room they'd go in (level 0).
func _system_offers() -> Array:
	var out: Array = []
	var d: Dictionary = world._ship_def()
	for key in ShipData.INSTALLS:
		var room: String = world.install_room(key)
		if room != "":
			out.append([key, 0, int(round(int(ShipData.INSTALL_STORE[key]) * float(stock.get("markup", 1.0)))), room])
	for key in ShipData.SYSTEM_UPGRADES:
		if not (d["systems"] as Dictionary).has(key):
			continue
		var lv: int = int(d["systems"][key][0])
		if lv >= ShipData.system_max(key, world._flag("shipyard")):
			continue
		var cost: Array = ShipData.system_cost(key, lv + 1)
		var parts := 0
		for item in cost[1]:
			parts += int(ShipData.TRADE_VALUE.get(item, 30)) * int(cost[1][item])
		out.append([key, lv, int(round((int(cost[0]) + parts) * 1.6 * float(stock.get("markup", 1.0)))), ""])
	return out


func _drones_for_sale() -> Array:
	return (stock.get("drones", []) as Array).filter(func(x): return ShipData.DRONES.has(str(x)))


func _drone_price(did: String) -> int:
	return int(round(int(ShipData.DRONES[did]["price"]) * float(stock.get("markup", 1.0))))


func _drone_sells_for(did: String) -> int:
	return int(int(ShipData.DRONES[did]["price"]) * ShipData.DRONE_SELL)


# How many of a drone you have: in the flying ship's bay and in the hold.
func _drones_owned(did: String) -> int:
	return world.drone_slots().count(did) + world.drone_stock.count(did)


# How many of a weapon you have: [on your mounts, in the hold].
func _owned(wid: String) -> Array:
	var on := 0
	for w in world.ship_weapons:
		if str(w) == wid:
			on += 1
	var held := 0
	for w in world.weapon_stock:
		if str(w) == wid:
			held += 1
	return [on, held]


func _fitted_count() -> int:
	var n := 0
	for w in world.ship_weapons:
		if str(w) != "":
			n += 1
	return n


# ---------------------------------------------------------------- buying and selling

# Buy or sell the picked card (all: every one of a trade good, when selling).
func _deal(key: String, all: bool) -> void:
	if key == "":
		return
	var kind: String = key.get_slice("/", 0)
	var i: int = int(key.get_slice("/", 1))
	match kind:
		"w":
			var ws: Array = _weapons_for_sale()
			if i < 0 or i >= ws.size():
				return
			var wid: String = str(ws[i])
			if not _pay(_weapon_price(wid), "Store"):
				return
			var mine: Array = world.ship_weapons
			var free: int = mine.find("")
			if free < 0:
				# no free mount: it goes in the hold, to fit at Freya's bench or a field refit (2 Dec)
				world.weapon_stock.append(wid)
				status = "No free mount, so the %s goes in your hold. Fit it at Freya's bench (Equipment)." % str(ShipData.WEAPONS[wid]["name"])
			else:
				mine[free] = wid
				status = "The %s is fitted on mount %d." % [str(ShipData.WEAPONS[wid]["name"]), free + 1]
		"m":
			var mine2: Array = world.ship_weapons
			if i < 0 or i >= mine2.size() or str(mine2[i]) == "":
				return
			if _fitted_count() <= 1:
				status = "Keep at least one gun fitted."
				world.sfx("deny")
				return
			var sold: String = str(mine2[i])
			mine2[i] = ""
			var price: int = int(ShipData.WEAPONS[sold].get("price", 0)) / 2
			world._money(price, "Sold at a store")
			world.sfx("coin")
			status = "Sold the %s off mount %d for %d Scrip." % [str(ShipData.WEAPONS[sold]["name"]), i + 1, price]
			pick = ""
		"h":
			if i < 0 or i >= world.weapon_stock.size():
				return
			var held: String = str(world.weapon_stock[i])
			world.weapon_stock.remove_at(i)
			var hp: int = int(ShipData.WEAPONS[held].get("price", 0)) / 2 if ShipData.WEAPONS.has(held) else 0
			world._money(hp, "Sold at a store")
			world.sfx("coin")
			status = "Sold the %s from your hold for %d Scrip." % [str(ShipData.WEAPONS.get(held, {}).get("name", held)), hp]
			pick = ""
			hold_page = mini(hold_page, maxi(0, (world.weapon_stock.size() - 1) / HOLD_CARDS))
		"a":
			var augs: Array = stock.get("augments", [])
			if i < 0 or i >= augs.size():
				return
			var a: String = str(augs[i])
			if world.augments.has(a):
				status = "That's already on your ship."
				world.sfx("deny")
			elif world.augments.size() >= ShipData.AUGMENT_SLOTS:
				status = "No room for another augment. Sell one first."
				world.sfx("deny")
			elif _pay(_aug_price(a), "Augment"):
				world.augments.append(a)
				status = "%s fitted." % str(ShipData.AUGMENTS[a]["name"])
		"o":
			if i < 0 or i >= world.augments.size():
				return
			var a2: String = str(world.augments[i])
			world.augments.remove_at(i)
			world._money(int(ShipData.AUGMENTS[a2]["price"]) / 2, "Sold an augment")
			world.sfx("coin")
			status = "Sold the %s." % str(ShipData.AUGMENTS[a2]["name"]).to_lower()
			pick = ""
		"s":
			var offers: Array = _system_offers()
			if i < 0 or i >= offers.size():
				return
			var key2: String = str(offers[i][0])
			if str(offers[i][3]) != "":
				# a drone bay or boarding pods into an empty room
				var words: String = world.room_words(str(offers[i][3]))
				if _pay(int(offers[i][2]), "Store fitting"):
					world.install_system(key2)
					status = ("A drone bay goes into your %s. Buy a drone for it here." if key2 == "drones" \
							else "Boarding pods go into your %s. Give them power in a fight.") % words
					pick = ""
			elif _pay(int(offers[i][2]), "Store fitting"):
				var u: Dictionary = world._ups()
				u["systems"][key2] = int(offers[i][1]) + 1
				if key2 == "drones":
					world.drone_slots()        # (one more slot)
				status = "%s fitted: level %d." % [str(ShipData.SYSTEM_LABELS[key2]), int(offers[i][1]) + 1]
				pick = ""                      # (the offers move: that system's next level, or gone)
		"d":
			var ds: Array = _drones_for_sale()
			if i < 0 or i >= ds.size():
				return
			var did: String = str(ds[i])
			if _pay(_drone_price(did), "Store"):
				var went: String = world.stow_drone(did)
				var dname: String = str(ShipData.DRONES[did]["name"])
				if went != "":
					status = "The %s is in your drone bay, %s." % [dname.to_lower(), went]
				elif world._system_level("drones") <= 0:
					status = "The %s goes in your hold: your ship has no drone bay. Fit one under Systems." % dname.to_lower()
				else:
					status = "Your bay is full, so the %s goes in the hold. Swap it in at Freya's bench (Equipment)." % dname.to_lower()
		"q":
			var slots: Array = world.drone_slots()
			if i < 0 or i >= slots.size() or str(slots[i]) == "":
				return
			var sold_d: String = str(slots[i])
			slots[i] = ""
			world._money(_drone_sells_for(sold_d), "Sold at a store")
			world.sfx("coin")
			status = "Sold the %s from your bay for %d Scrip." % [str(ShipData.DRONES[sold_d]["name"]).to_lower(), _drone_sells_for(sold_d)]
			pick = ""
		"k":
			if i < 0 or i >= world.drone_stock.size():
				return
			var held_d: String = str(world.drone_stock[i])
			world.drone_stock.remove_at(i)
			var dp: int = _drone_sells_for(held_d) if ShipData.DRONES.has(held_d) else 0
			world._money(dp, "Sold at a store")
			world.sfx("coin")
			status = "Sold the %s from your hold for %d Scrip." % [str(ShipData.DRONES.get(held_d, {}).get("name", held_d)).to_lower(), dp]
			pick = ""
			hold_page = mini(hold_page, maxi(0, (world.drone_stock.size() - 1) / HOLD_CARDS))
		"g":
			var before: Array = _goods()
			if i < 0 or i >= before.size():
				return
			var item_id: String = str(before[i][0])
			_trade(i, all)
			var after: Array = _goods()
			if i >= after.size() or str(after[i][0]) != item_id:
				pick = ""                      # sold the last of it: the tiles after it move up


func _trade(i: int, all: bool) -> void:
	var goods: Array = _goods()
	if i < 0 or i >= goods.size():
		return
	var item: String = goods[i][0]
	var price: int = goods[i][1]
	var item_name: String = str(ItemData.ITEMS[item]["name"]) if ItemData.ITEMS.has(item) else item
	if selling:
		var n: int = int(goods[i][2]) if all else 1
		world._give(item, -n)
		world._money(price * n, "Sold at a store")
		world.sfx("coin")
		status = "Sold %d %s for %d Scrip." % [n, item_name.to_lower(), price * n]
	elif _pay(price, "Store"):
		world._give(item, 1)
		status = "Bought 1 %s. You have %d." % [item_name.to_lower(), int(world._count(item))]


func _pay(price: int, ledger: String) -> bool:
	if int(world.credits) < price:
		status = "You need %d Scrip for that." % price
		world.sfx("deny")
		return false
	world._money(-price, ledger)
	world.sfx("coin")
	return true


func _repair(all: bool) -> void:
	var full: int = world._hull_max()
	var missing: int = full - int(world.ship_hull)
	if missing <= 0:
		status = "Your hull is fine."
		return
	var each: int = int(stock.get("repair", 8))
	var n: int = missing if all else 1
	n = mini(n, int(world.credits) / each)
	if n <= 0:
		status = "You need %d Scrip a hull point." % each
		world.sfx("deny")
		return
	world._money(-(n * each), "Ship repairs")
	world.ship_hull = int(world.ship_hull) + n
	world.sfx("coin")
	status = "Patched %d hull. Hull %d of %d." % [n, int(world.ship_hull), full]


func _pay_words() -> String:
	var all: float = float((stock.get("buys", {}) as Dictionary).get("*", 1.0))
	if all >= 1.4:
		return "well over what Bram does, and asks no questions"
	if all > 1.05:
		return "more than Bram does"
	if all < 0.95:
		return "a little less than Bram"
	return "about what Bram does, more for some things" if (stock.get("buys", {}) as Dictionary).size() > 1 else "about what Bram does"


# ---------------------------------------------------------------- drawing

func _paint() -> void:
	var s := screen
	s.case_fill(str(stock.get("name", "Store")))
	s.shift(((s.page - ShipScreen.DESIGN) / 2.0).floor() + Vector2(0, -16))
	hover_key = ""
	s.button("mode/0", Rect2(56, 54, 68, 24), "Buy", not selling, "strong")
	s.button("mode/1", Rect2(128, 54, 68, 24), "Sell", selling, "strong")
	var names: Array = PAGES[1 if selling else 0]
	var tw: float = floorf((336.0 - (names.size() - 1) * 4.0) / names.size())
	for i in range(names.size()):
		s.button("page/%d" % i, Rect2(202 + i * (tw + 4.0), 54, tw, 24), str(names[i]), page == i)
	_paint_scrip()
	_paint_supplies()
	_paint_hull()
	_paint_your_ship()
	if not selling and page == 0:
		_paint_buy_weapons()
		_paint_buy_augments()
	elif not selling and page == 1:
		_paint_buy_drones()
		_paint_offers()
	elif not selling:
		_paint_goods(Rect2(202, 84, 336, 152))
		s.panel(Rect2(202, 242, 336, 140), "map", "Trade goods")
		s.wrap_text(212, 270, 316, "Trade goods are parts: Freya uses them at her bench for upgrades and repairs, and the station's machines want some too.\n\nOn the Sell side, %s pays %s for salvage." % [str(stock.get("name", "this store")), _pay_words()], "label", MUTED, 16.0)
	elif page == 0:
		_paint_sell_guns()
	elif page == 1:
		_paint_sell_drones()
	else:
		_paint_goods(Rect2(202, 84, 336, 152))
		s.panel(Rect2(202, 242, 336, 140), "map", "This store")
		s.wrap_text(212, 270, 316, "%s pays %s for salvage. Systems can't be sold back.\n\nWhat Bram buys on the station sells here too; the shipping crate at home pays Bram's prices." % [str(stock.get("name", "This store")), _pay_words()], "label", MUTED, 16.0)
	_paint_description()
	s.shift(s.bottom_left())
	s.status(status)
	s.shift(s.bottom_right())
	s.solid_button("leave", Rect2(625, 388, 82, 22), "Leave")
	s.shift(Vector2.ZERO)


func _paint_scrip() -> void:
	var s := screen
	s.frame(Rect2(544, 54, 171, 24), Color("f8f6ef"))
	s.img("i_scrip", Rect2(550, 58, 16, 16), OCHRE)
	s.text(570, 58, _commas(int(world.credits)), "strong", INK)
	s.text_right(709, 62, "SCRIP", "micro", MUTED)


func _paint_supplies() -> void:
	var s := screen
	s.panel(Rect2(56, 84, 140, 112), "bolt", "Supplies")
	var rows := [["Fuel", "power", "fuel", int(world.fuel), int(stock.get("fuel", 6))],
		["Missiles", "blaster", "missiles", int(world.missiles), int(stock.get("missiles", 12))],
		["Drone parts", "tool", "parts", int(world.drone_parts), int(stock.get("drone_parts", 10))]]
	for i in range(rows.size()):
		var y: float = 110.0 + i * 28.0
		s.img("i_" + str(rows[i][1]), Rect2(62, y + 2, 14, 14), OCHRE)
		s.text(81, y, str(rows[i][0]), "label", INK)
		s.text(81, y + 13, "YOU HAVE %d" % int(rows[i][3]), "micro", MUTED)
		var price: int = int(rows[i][4])
		var b := Rect2(150, y + 1, 40, 22)
		s.button(str(rows[i][2]), b, "", false, "micro", int(world.credits) >= price)
		Cards.price_tag(s, b.end.x - 6, b.position.y + 7, str(price), OCHRE if int(world.credits) >= price else GREY)


func _paint_hull() -> void:
	var s := screen
	s.panel(Rect2(56, 202, 140, 96), "power", "Hull")
	var full: int = world._hull_max()
	var hull: int = int(world.ship_hull)
	s.text(64, 228, "HULL %d / %d" % [hull, full], "micro", INK if hull >= full else BAD)
	var per_row: int = 15
	var w: float = 6.0
	if full > 30:                               # a big hull: thinner bars, still two rows
		per_row = ceili(full / 2.0)
		w = maxf(2.0, floorf(120.0 / per_row) - 2.0)
	for i in range(full):
		var r := Rect2(64 + (i % per_row) * (w + 2.0), 242 + (i / per_row) * 11, w, 9)
		s.rect(r, ShipScreen.PIP_ON if i < hull else ShipScreen.PIP_OFF)
		s.outline(r, Color("4d5a4e") if i < hull else Color("bdb4a5"))
	var each: int = int(stock.get("repair", 8))
	var missing: int = maxi(0, full - hull)
	s.button("repair1", Rect2(62, 268, 58, 22), "FIX 1  %d" % each, false, "micro", missing > 0)
	s.button("repairall", Rect2(124, 268, 66, 22), "ALL  %d" % (each * missing), false, "micro", missing > 0)


# What you have now: the guns on your mounts (numbered), the hold and your augments.
func _paint_your_ship() -> void:
	var s := screen
	s.panel(Rect2(56, 304, 140, 78), "system", "Your ship")
	var guns: Array = world.ship_weapons
	var n: int = guns.size()
	var bw: float = minf(29.0, floorf((126.0 - (n - 1) * 3.0) / maxf(1.0, n)))
	for i in range(n):
		var b := Rect2(63 + i * (bw + 3.0), 332, bw, 24)
		if str(guns[i]) != "":
			s.frame(b, Color("f8f6ef"), Color("bdb4a5"))
			var tex: Texture2D = Cards.gun_texture(str(guns[i]))
			if tex != null:
				var g: float = minf(24.0, bw)
				s.texture(tex, Rect2(b.position + Vector2(floorf((bw - g) / 2.0), 0), Vector2(g, g)))
		else:
			Cards.empty_slot(s, b)
		s.text(b.position.x + 2, b.position.y + 1, str(i + 1), "micro", MUTED)
	var bay: Array = world.drone_slots()
	s.text_fit(64, 362, 126, "HOLD %d  BAY %d/%d  AUG %d/%d" % [world.weapon_stock.size() + world.drone_stock.size(), bay.size() - bay.count(""),
			bay.size(), world.augments.size(), ShipData.AUGMENT_SLOTS], "micro", MUTED)


func _paint_buy_weapons() -> void:
	var s := screen
	var ws: Array = _weapons_for_sale()
	s.panel(Rect2(202, 84, 336, 192), "blaster", "Weapons")
	s.text_right(530, 92, "%d FOR SALE" % ws.size() if not ws.is_empty() else "SOLD OUT", "micro", MUTED)
	for i in range(WEAPON_CARDS):
		var r := Rect2(208 + (i % 3) * 110, 108 + (i / 3) * 84, 106, 80)
		if i >= ws.size():
			Cards.empty_slot(s, r, "SOLD OUT" if i == ws.size() and ws.size() < WEAPON_CARDS else "")
			continue
		var wid: String = str(ws[i])
		var own: Array = _owned(wid)
		var label: String = "FITTED" if int(own[0]) > 0 else ("IN HOLD" if int(own[1]) > 0 else "")
		var key := "w/%d" % i
		if Cards.weapon_card(s, r, wid, _commas(_weapon_price(wid)), label, pick == key):
			hover_key = key
		s.hit("card/" + key, r)


func _paint_buy_augments() -> void:
	var s := screen
	var augs: Array = stock.get("augments", [])
	s.panel(Rect2(202, 282, 336, 100), "system", "Augments")
	s.text_right(530, 290, "YOU HAVE %d OF %d" % [world.augments.size(), ShipData.AUGMENT_SLOTS], "micro", MUTED)
	for i in range(AUG_CARDS):
		var r := Rect2(208 + i * 110, 306, 106, 70)
		if i >= augs.size():
			Cards.empty_slot(s, r, "NONE TODAY" if augs.is_empty() and i == 1 else "")
			continue
		var a: String = str(augs[i])
		var key := "a/%d" % i
		if Cards.card(s, r, pick == key):
			hover_key = key
		_aug_badge(Rect2(r.position.x + 39, r.position.y + 4, 28, 28), a)
		_augment_name(r, a, 36)
		if world.augments.has(a):
			s.text_center(r.get_center().x, r.position.y + 54, "ON YOUR SHIP", "micro", MUTED)
		else:
			Cards.price_tag(s, r.get_center().x + s.width(str(_aug_price(a)), "micro") / 2.0 + 6, r.position.y + 54, str(_aug_price(a)))
		s.hit("card/" + key, r)


# Match the weapon cards. Keep long names intact on both sides of the counter.
func _augment_name(r: Rect2, id: String, top: int) -> void:
	var label: String = str(ShipData.AUGMENTS[id]["name"])
	if screen.width(label, "label") <= r.size.x - 10:
		screen.text(r.position.x + 5, r.position.y + top, label, "label", INK)
	else:
		screen.text(r.position.x + 5, r.position.y + top + 2, label.to_upper(), "micro", INK)


# An augment's badge: a small dark plate with a mark (augments have no pictures yet).
func _aug_badge(r: Rect2, a: String) -> void:
	var s := screen
	s.frame(r, Color("3d4946"), Color("343b35"), Color("71806b"), Color("2c332f"))
	var marks := ["tool", "power", "bolt", "system", "armor", "craft"]
	var keys: Array = ShipData.AUGMENTS.keys()
	s.img("i_" + str(marks[maxi(0, keys.find(a)) % marks.size()]), Rect2(r.position + Vector2(6, 6), Vector2(16, 16)), ShipScreen.SCOPE_TEXT)


func _paint_buy_drones() -> void:
	var s := screen
	var ds: Array = _drones_for_sale()
	var bay: Array = world.drone_slots()
	s.panel(Rect2(202, 84, 336, 112), "tool", "Drones")
	s.text_right(530, 92, ("BAY %d OF %d FULL" % [bay.size() - bay.count(""), bay.size()]) if not bay.is_empty() else "NO DRONE BAY YET", "micro", MUTED)
	for i in range(DRONE_CARDS):
		var r := Rect2(208 + i * 110, 108, 106, 82)
		if i >= ds.size():
			Cards.empty_slot(s, r, "NONE TODAY" if ds.is_empty() and i == 1 else "")
			continue
		var did: String = str(ds[i])
		var key := "d/%d" % i
		var n: int = _drones_owned(did)
		if Cards.drone_card(s, r, did, _commas(_drone_price(did)), ("YOU HAVE %d" % n) if n > 0 else "", pick == key):
			hover_key = key
		s.hit("card/" + key, r)


func _paint_offers() -> void:
	var s := screen
	var offers: Array = _system_offers()
	s.panel(Rect2(202, 202, 336, 180), "system", "Systems")
	s.text_right(530, 210, "SCRIP ONLY, NO PARTS", "micro", MUTED)
	if offers.is_empty():
		s.wrap_text(212, 234, 316, "Every system on your ship is as good as it gets here, and there's no empty room to fit another.", "label", MUTED, 16.0)
	var icons: Texture2D = _icons
	for i in range(mini(OFFER_ROWS, offers.size())):
		var o: Array = offers[i]
		var r := Rect2(208 + (i % 2) * 165, 226 + (i / 2) * 30, 161, 28)
		var key := "s/%d" % i
		if Cards.card(s, r, pick == key):
			hover_key = key
		var fit_in: bool = str(o[3]) != ""
		Cards.system_icon(s, icons, str(o[0]), Rect2(r.position + Vector2(5, 5), Vector2(18, 18)), GREY if fit_in else Color("6e9a76"))
		s.text_fit(r.position.x + 28, r.position.y + 1, 90, str(ShipData.SYSTEM_LABELS[o[0]]), "label", INK)
		if fit_in:
			var room_w: float = r.size.x - 50.0 - s.width(str(int(o[2])), "micro")      # (up to the price)
			s.text_fit(r.position.x + 28, r.position.y + 16, room_w, "INTO " + world.room_words(str(o[3])).to_upper(), "micro", OCHRE)
		else:
			var mx: int = ShipData.system_max(str(o[0]), world._flag("shipyard"))
			s.pips(r.position.x + 28, r.position.y + 17, mini(mx, 8), int(o[1]), 5.0, 7.0, 2.0)
		Cards.price_tag(s, r.end.x - 6, r.position.y + 16, str(int(o[2])))
		s.hit("card/" + key, r)


func _paint_goods(box: Rect2) -> void:
	var s := screen
	var goods: Array = _goods()
	s.panel(box, "inventory", "Salvage they buy" if selling else "Trade goods")
	s.text_right(box.end.x - 8, box.position.y + 8, ("YOU HAVE %d KINDS" if selling else "THEY SELL %d") % goods.size(), "micro", MUTED)
	var tex: Texture2D = world.items_tex
	for i in range(GOOD_TILES):
		var r := Rect2(box.position.x + 6 + (i % 5) * 66, box.position.y + 24 + (i / 5) * 60, 62, 58)
		if i >= goods.size():
			Cards.empty_slot(s, r)
			continue
		var g: Array = goods[i]
		var key := "g/%d" % i
		if Cards.card(s, r, pick == key):
			hover_key = key
		Cards.item_icon(s, tex, str(g[0]), Rect2(r.position + Vector2(19, 3), Vector2(24, 24)))
		var nm: String = str(ItemData.ITEMS[g[0]]["name"]).to_upper() if ItemData.ITEMS.has(g[0]) else str(g[0]).to_upper()
		var lines: Array = s.wrap_lines(nm, 56, "micro")
		for k in range(mini(2, lines.size())):
			s.text(r.position.x + 4, r.position.y + 29 + k * 9, str(lines[k]), "micro", INK)
		Cards.price_tag(s, r.position.x + 14 + s.width(str(int(g[1])), "micro"), r.end.y - 11, str(int(g[1])))
		s.text_right(r.end.x - 4, r.end.y - 11, "x%d" % int(g[2]), "micro", MUTED)
		s.hit("card/" + key, r)


func _paint_sell_guns() -> void:
	var s := screen
	var guns: Array = world.ship_weapons
	var n: int = maxi(1, guns.size())
	s.panel(Rect2(202, 84, 336, 108), "blaster", "On your mounts")
	s.text_right(530, 92, "THE LAST GUN STAYS", "micro", MUTED)
	var cw: float = floorf((324.0 - (n - 1) * 4.0) / n)
	for i in range(guns.size()):
		var r := Rect2(208 + i * (cw + 4.0), 108, cw, 80)
		var wid: String = str(guns[i])
		if wid == "" or not ShipData.WEAPONS.has(wid):
			Cards.empty_slot(s, r, "MOUNT %d" % (i + 1), "EMPTY")
			continue
		var key := "m/%d" % i
		if Cards.weapon_card(s, r, wid, "+%d" % (int(ShipData.WEAPONS[wid].get("price", 0)) / 2), "MOUNT %d" % (i + 1), pick == key):
			hover_key = key
		s.hit("card/" + key, r)
	# the hold, three at a time
	var hold: Array = world.weapon_stock
	var pages: int = maxi(1, ceili(hold.size() / float(HOLD_CARDS)))
	hold_page = clampi(hold_page, 0, pages - 1)
	s.panel(Rect2(202, 198, 336, 108), "inventory", "In the hold")
	s.text_right(470 if pages > 1 else 530, 206, "%d GUN%s" % [hold.size(), "" if hold.size() == 1 else "S"], "micro", MUTED)
	if pages > 1:
		s.button("holdpage/-1", Rect2(476, 202, 18, 16), "<", false, "micro", hold_page > 0)
		s.text_center(504, 206, "%d/%d" % [hold_page + 1, pages], "micro", MUTED)
		s.button("holdpage/1", Rect2(514, 202, 18, 16), ">", false, "micro", hold_page < pages - 1)
	for k in range(HOLD_CARDS):
		var j: int = hold_page * HOLD_CARDS + k
		var r := Rect2(208 + k * 110, 222, 106, 80)
		if j >= hold.size() or not ShipData.WEAPONS.has(str(hold[j])):
			Cards.empty_slot(s, r, "EMPTY" if hold.is_empty() and k == 1 else "")
			continue
		var key := "h/%d" % j
		if Cards.weapon_card(s, r, str(hold[j]), "+%d" % (int(ShipData.WEAPONS[hold[j]].get("price", 0)) / 2), "", pick == key):
			hover_key = key
		s.hit("card/" + key, r)
	# your augments
	s.panel(Rect2(202, 312, 336, 70), "system", "Augments")
	s.text_right(530, 320, "SELL FOR HALF", "micro", MUTED)
	for i in range(ShipData.AUGMENT_SLOTS):
		var r := Rect2(208 + i * 110, 336, 106, 40)
		if i >= world.augments.size():
			Cards.empty_slot(s, r, "EMPTY SLOT")
			continue
		var a: String = str(world.augments[i])
		var key := "o/%d" % i
		if Cards.card(s, r, pick == key):
			hover_key = key
		_augment_name(r, a, 4)
		s.text_center(r.get_center().x, r.position.y + 24, "+%d" % (int(ShipData.AUGMENTS[a]["price"]) / 2), "micro", OCHRE)
		s.hit("card/" + key, r)


# Selling drones: the ones in your bay's slots, and the hold's, three at a time.
func _paint_sell_drones() -> void:
	var s := screen
	var bay: Array = world.drone_slots()
	s.panel(Rect2(202, 84, 336, 112), "tool", "In your drone bay")
	s.text_right(530, 92, "SELL FOR HALF" if not bay.is_empty() else "NO DRONE BAY", "micro", MUTED)
	for i in range(DRONE_CARDS):
		var r := Rect2(208 + i * 110, 108, 106, 82)
		if i >= bay.size() or str(bay[i]) == "" or not ShipData.DRONES.has(str(bay[i])):
			Cards.empty_slot(s, r, ("SLOT %d" % (i + 1)) if i < bay.size() else "", "EMPTY" if i < bay.size() else "")
			continue
		var key := "q/%d" % i
		if Cards.drone_card(s, r, str(bay[i]), "+%d" % _drone_sells_for(str(bay[i])), "SLOT %d" % (i + 1), pick == key):
			hover_key = key
		s.hit("card/" + key, r)
	var hold: Array = world.drone_stock
	var pages: int = maxi(1, ceili(hold.size() / float(HOLD_CARDS)))
	hold_page = clampi(hold_page, 0, pages - 1)
	s.panel(Rect2(202, 202, 336, 112), "inventory", "In the hold")
	s.text_right(470 if pages > 1 else 530, 210, "%d DRONE%s" % [hold.size(), "" if hold.size() == 1 else "S"], "micro", MUTED)
	if pages > 1:
		s.button("holdpage/-1", Rect2(476, 206, 18, 16), "<", false, "micro", hold_page > 0)
		s.text_center(504, 210, "%d/%d" % [hold_page + 1, pages], "micro", MUTED)
		s.button("holdpage/1", Rect2(514, 206, 18, 16), ">", false, "micro", hold_page < pages - 1)
	for k in range(HOLD_CARDS):
		var j: int = hold_page * HOLD_CARDS + k
		var r := Rect2(208 + k * 110, 226, 106, 82)
		if j >= hold.size() or not ShipData.DRONES.has(str(hold[j])):
			Cards.empty_slot(s, r, "EMPTY" if hold.is_empty() and k == 1 else "")
			continue
		var key := "k/%d" % j
		if Cards.drone_card(s, r, str(hold[j]), "+%d" % _drone_sells_for(str(hold[j])), "", pick == key):
			hover_key = key
		s.hit("card/" + key, r)
	s.panel(Rect2(202, 320, 336, 62), "power", "Drone parts")
	s.wrap_text(212, 344, 316, "You have %d. Each launch of a laser, ion or boarding drone uses one. Buy more under Supplies." % int(world.drone_parts), "label", MUTED, 16.0)


# ---------------------------------------------------------------- the description panel

func _paint_description() -> void:
	var s := screen
	var r := Rect2(544, 84, 171, 298)
	var key: String = hover_key if hover_key != "" else pick
	var kind: String = key.get_slice("/", 0) if key != "" else ""
	var i: int = int(key.get_slice("/", 1)) if key != "" else -1
	match kind:
		"w", "m", "h":
			var wid := ""
			if kind == "w" and i < _weapons_for_sale().size():
				wid = str(_weapons_for_sale()[i])
			elif kind == "m" and i < world.ship_weapons.size():
				wid = str(world.ship_weapons[i])
			elif kind == "h" and i < world.weapon_stock.size():
				wid = str(world.weapon_stock[i])
			if wid != "" and ShipData.WEAPONS.has(wid):
				_describe_weapon(r, kind, i, wid)
				return
		"a", "o":
			var a := ""
			if kind == "a" and i < (stock.get("augments", []) as Array).size():
				a = str(stock["augments"][i])
			elif kind == "o" and i < world.augments.size():
				a = str(world.augments[i])
			if a != "":
				_describe_augment(r, kind, a)
				return
		"s":
			var offers: Array = _system_offers()
			if i < offers.size():
				_describe_offer(r, offers[i])
				return
		"d", "q", "k":
			var did := ""
			if kind == "d" and i < _drones_for_sale().size():
				did = str(_drones_for_sale()[i])
			elif kind == "q" and i < world.drone_slots().size():
				did = str(world.drone_slots()[i])
			elif kind == "k" and i < world.drone_stock.size():
				did = str(world.drone_stock[i])
			if ShipData.DRONES.has(did):
				_describe_drone(r, kind, i, did)
				return
		"g":
			var goods: Array = _goods()
			if i < goods.size():
				_describe_good(r, goods[i])
				return
	# nothing picked: what this page is for
	var y: float = Cards.describe_panel(s, r, "inventory", str(stock.get("name", "Store")))
	var hint := "Point at anything to read about it. Click a card to pick it, then the button here; or click it twice."
	if selling and page == 0:
		hint = "Your guns, on their mounts and in the hold, and your augments. Everything sells for half what it cost new. Keep one gun fitted."
	elif selling and page == 1:
		hint = "Your drones, in the bay and in the hold. They sell for half what they cost new."
	elif selling:
		hint = "This store pays %s for salvage." % _pay_words()
	elif page == 1:
		hint = "Drones go in your drone bay, one a level; spares wait in the hold.\n\nOut here they'll fit a system level for Scrip alone, at a steep price, or a drone bay or boarding pods into an empty room. Freya does it cheaper with parts."
	elif page == 2:
		hint = "Trade goods are parts for ship repairs and machines."
	Cards.wrap_upto(s, 553, y + 2, 153, hint, r.end.y - 8)


func _describe_weapon(r: Rect2, kind: String, i: int, wid: String) -> void:
	var s := screen
	var wd: Dictionary = ShipData.WEAPONS[wid]
	var y: float = Cards.describe_panel(s, r, "blaster", str(wd["name"]))
	var sc: Rect2 = Cards.describe_scope(s, r, y)
	var tex: Texture2D = Cards.gun_texture(wid)
	if tex != null:
		s.texture(tex, Rect2(sc.get_center() - Vector2(24, 24), Vector2(48, 48)))
	y = Cards.weapon_stats(s, 553, sc.end.y + 6, wd) + 2.0
	Cards.rule(s, r, y)
	var own: Array = _owned(wid)
	var foot := ""
	var button := ""
	var enabled := true
	match kind:
		"w":
			var free: int = world.ship_weapons.find("")
			foot = "YOU HAVE %d   %s" % [int(own[0]) + int(own[1]), "A FREE MOUNT" if free >= 0 else "GOES IN THE HOLD"]
			button = "Buy for %d" % _weapon_price(wid)
			enabled = int(world.credits) >= _weapon_price(wid)
		"m":
			foot = "ON MOUNT %d" % (i + 1)
			button = "Sell for %d" % (int(wd.get("price", 0)) / 2)
			if _fitted_count() <= 1:
				button = "Your last gun stays"
				enabled = false
		"h":
			foot = "IN YOUR HOLD, NOT FITTED"
			button = "Sell for %d" % (int(wd.get("price", 0)) / 2)
	Cards.wrap_upto(s, 553, y + 6, 153, str(wd.get("about", "")), r.end.y - 56)
	s.text_fit(553, r.end.y - 50, 153, foot, "micro", MUTED)
	s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), button, enabled)


func _describe_augment(r: Rect2, kind: String, a: String) -> void:
	var s := screen
	var aug: Dictionary = ShipData.AUGMENTS[a]
	var y: float = Cards.describe_panel(s, r, "system", str(aug["name"]))
	var sc: Rect2 = Cards.describe_scope(s, r, y, 48)
	_aug_badge(Rect2(sc.get_center() - Vector2(14, 14), Vector2(28, 28)), a)
	y = sc.end.y + 8
	s.text(553, y, "AUGMENTS: %d OF %d" % [world.augments.size(), ShipData.AUGMENT_SLOTS], "micro", INK)
	y += 14
	s.text(553, y, "STAYS ON WHICHEVER SHIP FLIES", "micro", MUTED)
	y += 16
	Cards.rule(s, r, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(aug["desc"]), r.end.y - 56)
	if kind == "o":
		s.text_fit(553, r.end.y - 50, 153, "ON YOUR SHIP", "micro", MUTED)
		s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), "Sell for %d" % (int(aug["price"]) / 2))
		return
	var owned: bool = world.augments.has(a)
	var full: bool = world.augments.size() >= ShipData.AUGMENT_SLOTS
	s.text_fit(553, r.end.y - 50, 153, "ALREADY ON YOUR SHIP" if owned else ("NO FREE SLOT: SELL ONE FIRST" if full else ""), "micro", MUTED)
	s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), "Buy for %d" % _aug_price(a),
			not owned and not full and int(world.credits) >= _aug_price(a))


func _describe_offer(r: Rect2, o: Array) -> void:
	var s := screen
	var key: String = str(o[0])
	var lv: int = int(o[1])
	if str(o[3]) != "":
		_describe_install(r, o)
		return
	var y: float = Cards.describe_panel(s, r, "system", "%s: %d to %d" % [str(ShipData.SYSTEM_LABELS[key]), lv, lv + 1])
	var sc: Rect2 = Cards.describe_scope(s, r, y, 48)
	Cards.system_icon(s, _icons, key, Rect2(sc.get_center() - Vector2(16, 16), Vector2(32, 32)), Color("8fc39a"))
	y = sc.end.y + 8
	s.text(553, y, "NOW %d BAR%s, NEXT +1" % [lv, "" if lv == 1 else "S"], "micro", INK)
	y += 14
	y = Cards.wrap_upto(s, 553, y, 153, str(ShipData.SYSTEM_EFFECTS.get(key, "")).to_upper(), y + 26, "micro", OCHRE, 12.0) + 4
	Cards.rule(s, r, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(ShipData.SYSTEM_ABOUT.get(key, "")), r.end.y - 56)
	s.text_fit(553, r.end.y - 50, 153, "NO PARTS NEEDED HERE", "micro", MUTED)
	s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), "Fit for %d" % int(o[2]), int(world.credits) >= int(o[2]))


# A drone bay or boarding pods, to fit into an empty room.
func _describe_install(r: Rect2, o: Array) -> void:
	var s := screen
	var key: String = str(o[0])
	var words: String = world.room_words(str(o[3]))
	var y: float = Cards.describe_panel(s, r, "system", "Fit %s" % str(ShipData.SYSTEM_LABELS[key]).to_lower())
	var sc: Rect2 = Cards.describe_scope(s, r, y, 48)
	Cards.system_icon(s, _icons, key, Rect2(sc.get_center() - Vector2(16, 16), Vector2(32, 32)), Color("8fc39a"))
	y = sc.end.y + 8
	s.text_fit(553, y, 153, "INTO YOUR %s, AT LEVEL 1" % words.to_upper(), "micro", INK)
	y += 14
	Cards.rule(s, r, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(ShipData.INSTALL_ABOUT[key]) % words, r.end.y - 56)
	s.text_fit(553, r.end.y - 50, 153, "FREYA FITS IT CHEAPER WITH PARTS", "micro", MUTED)
	s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), "Fit for %d" % int(o[2]), int(world.credits) >= int(o[2]))


func _describe_drone(r: Rect2, kind: String, i: int, did: String) -> void:
	var s := screen
	var dd: Dictionary = ShipData.DRONES[did]
	var y: float = Cards.describe_panel(s, r, "tool", str(dd["name"]))
	var sc: Rect2 = Cards.describe_scope(s, r, y, 56)
	Cards.drone_icon(s, Rect2(sc.get_center() - Vector2(20, 20), Vector2(40, 40)), did)
	y = Cards.drone_stats(s, 553, sc.end.y + 6, did) + 2.0
	Cards.rule(s, r, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(dd["about"]), r.end.y - 56)
	var bay: Array = world.drone_slots()
	var foot := ""
	var button := ""
	var enabled := true
	match kind:
		"d":
			if bay.is_empty():
				foot = "NO BAY YET: INTO THE HOLD"
			else:
				foot = "YOU HAVE %d   %s" % [_drones_owned(did), "A FREE SLOT" if bay.has("") else "BAY FULL: INTO THE HOLD"]
			button = "Buy for %d" % _drone_price(did)
			enabled = int(world.credits) >= _drone_price(did)
		"q":
			foot = "IN YOUR DRONE BAY, SLOT %d" % (i + 1)
			button = "Sell for %d" % _drone_sells_for(did)
		"k":
			foot = "IN YOUR HOLD, NOT IN THE BAY"
			button = "Sell for %d" % _drone_sells_for(did)
	s.text_fit(553, r.end.y - 50, 153, foot, "micro", MUTED)
	s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), button, enabled)


func _describe_good(r: Rect2, g: Array) -> void:
	var s := screen
	var item: String = str(g[0])
	var it: Dictionary = ItemData.ITEMS.get(item, {})
	var y: float = Cards.describe_panel(s, r, "inventory", str(it.get("name", item)))
	var sc: Rect2 = Cards.describe_scope(s, r, y, 56)
	Cards.item_icon(s, world.items_tex, item, Rect2(sc.get_center() - Vector2(24, 24), Vector2(48, 48)))
	y = sc.end.y + 8
	s.text(553, y, ("SELLS FOR %d EACH" if selling else "COSTS %d EACH") % int(g[1]), "micro", OCHRE)
	y += 14
	s.text(553, y, "YOU HAVE %d" % int(g[2]), "micro", INK)
	y += 16
	Cards.rule(s, r, y)
	Cards.wrap_upto(s, 553, y + 6, 153, str(it.get("desc", "")), r.end.y - (64 if selling else 40))
	if selling:
		s.button("deal", Rect2(552, r.end.y - 62, 155, 22), "Sell 1 for %d" % int(g[1]))
		s.solid_button("dealall", Rect2(552, r.end.y - 34, 155, 26), "Sell all %d for %d" % [int(g[2]), int(g[1]) * int(g[2])])
	else:
		s.solid_button("deal", Rect2(552, r.end.y - 34, 155, 26), "Buy 1 for %d" % int(g[1]), int(world.credits) >= int(g[1]))


static func _commas(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	while t.length() > 3:
		out = "," + t.right(3) + out
		t = t.left(t.length() - 3)
	return ("-" if n < 0 else "") + t + out

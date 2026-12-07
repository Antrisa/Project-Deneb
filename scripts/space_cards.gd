extends RefCounted
# The cards and the description panel shared by the store (scripts/ship_store.gd) and Freya's bench
# (scripts/ship_upgrades.gd), FTL-style (7 Dec 2026; Zachary: "its hard to tell what weapons you have equiped,
# whats in the hold. the store page, and item/system descriptions. can we make it a bit more FTL", then "looks
# better" on the mock-ups docs/mockups/space_*_1080p.png). All drawn on a ShipScreen page, no circles.

const ShipData = preload("res://scripts/ship_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")
const ItemData = preload("res://scripts/item_data.gd")

const INK := Color("373b36")
const MUTED := Color("595e55")
const OCHRE := Color("a45736")
const ORANGE := Color("ac5c36")
const GREY := Color("a8a69e")
const BAD := Color("a43a2a")
const RULE := Color("cbc7ba")
const CARD := Color("f0ede4")
const CARD_PICKED := Color("f8f6ef")
const CARD_RIM := Color("bdb4a5")
const EMPTY := Color("ebe8df")
const DASH := Color("d0c9bb")
const TAG := Color("3d4946")


# A weapon's store picture (48 x 48; a variant uses its base's), or null.
static func gun_texture(wid: String) -> Texture2D:
	for id in [wid, ShipData.weapon_art(wid)]:
		var path := "res://art/ships/store/%s.png" % str(id)
		if ResourceLoader.exists(path):
			return load(path)
	return null


# A dashed rim (an empty slot or mount).
static func dashed(s: ShipScreen, r: Rect2, col: Color = DASH) -> void:
	var x: float = r.position.x
	while x < r.end.x:
		var w: float = minf(3.0, r.end.x - x)
		s.rect(Rect2(x, r.position.y, w, 1), col)
		s.rect(Rect2(x, r.end.y - 1, w, 1), col)
		x += 6.0
	var y: float = r.position.y
	while y < r.end.y:
		var h: float = minf(3.0, r.end.y - y)
		s.rect(Rect2(r.position.x, y, 1, h), col)
		s.rect(Rect2(r.end.x - 1, y, 1, h), col)
		y += 6.0


# An empty slot: pale, dashed, with up to two lines of small words.
static func empty_slot(s: ShipScreen, r: Rect2, words: String = "", sub: String = "", hover_rim := false) -> void:
	s.rect(r, EMPTY)
	dashed(s, r, ORANGE if hover_rim else DASH)
	var cx: float = r.get_center().x
	var cy: float = r.get_center().y
	if words != "":
		s.text_center(cx, cy - (10.0 if sub != "" else 5.0), words, "micro", GREY)
	if sub != "":
		s.text_center(cx, cy + 3.0, sub, "micro", GREY)


# A price, right-aligned at right, with the Scrip mark before it.
static func price_tag(s: ShipScreen, right: float, y: float, text: String, col: Color = OCHRE) -> void:
	var w: float = s.width(text, "micro")
	s.text(right - w, y, text, "micro", col)
	s.img("i_scrip", Rect2(right - w - 12, y - 1, 10, 10), col)


# A dark label in a card's top-left corner (MOUNT 1, IN HOLD...).
static func tag(s: ShipScreen, at: Vector2, text: String) -> void:
	s.rect(Rect2(at, Vector2(s.width(text, "micro") + 6, 12)), TAG)
	s.text(at.x + 3, at.y + 1, text, "micro", ShipScreen.SCOPE_TEXT)


# The card frame: picked (orange, thicker), hovered (orange) or plain. Returns whether the pointer is on it.
static func card(s: ShipScreen, r: Rect2, picked: bool) -> bool:
	var over: bool = s.hovering(r)
	s.frame(r, CARD_PICKED if picked else CARD, ORANGE if picked else CARD_RIM)
	if picked:
		s.outline(r, ORANGE, 2.0)
	elif over:
		s.outline(r, ORANGE)
	return over


# A weapon card: its picture, name, power bars, and a price (or a note) at the bottom right.
static func weapon_card(s: ShipScreen, r: Rect2, wid: String, price: String = "", label: String = "", picked := false, note: String = "") -> bool:
	var wd: Dictionary = ShipData.WEAPONS[wid]
	var over: bool = card(s, r, picked)
	var size: float = minf(48.0, r.size.y - 32.0)
	var tex: Texture2D = gun_texture(wid)
	if tex != null:
		s.texture(tex, Rect2(Vector2(r.position.x + floorf((r.size.x - size) / 2.0), r.position.y + 2.0), Vector2(size, size)))
	if label != "":
		tag(s, r.position + Vector2(3, 3), label)
	var nm: String = str(wd["name"])
	if s.width(nm, "label") <= int(r.size.x - 10.0):
		s.text(r.position.x + 5, r.end.y - 30, nm, "label", INK)
	else:
		s.text_fit(r.position.x + 5, r.end.y - 28, r.size.x - 10.0, nm.to_upper(), "micro", INK)
	var cost: int = int(wd["power"])
	s.img("i_bolt", Rect2(r.position.x + 5, r.end.y - 14, 9, 9), OCHRE)
	s.pips(r.position.x + 16, r.end.y - 14, cost, cost, 5.0, 9.0, 2.0)
	if price != "":
		price_tag(s, r.end.x - 6, r.end.y - 13, price)
	elif note != "":
		s.text_right(r.end.x - 6, r.end.y - 13, note, "micro", MUTED)
	return over


# ---- drones (7 Dec; ShipData.DRONES)

const DRONE_KIND_WORDS := {"repair": "WORKS INSIDE", "attack": "LAUNCHES", "board": "BOARDS"}


static var _drone_texes: Dictionary = {}


# A drone's sprite sheet, or null: art/ships/drones/<art>.png, 4 frames x 2 rows (row 1 idle, row 2 at work:
# firing, drilling, mending), the drone pointing right (tools/dev/ship_art/drones2x.py). Frames are 32 px (the
# repair drone's 20), two art pixels to a ship unit.
static func drone_texture(did: String) -> Texture2D:
	if not _drone_texes.has(did):
		var path := "res://art/ships/drones/%s.png" % str(ShipData.DRONES.get(did, {}).get("art", did))
		_drone_texes[did] = load(path) if ResourceLoader.exists(path) else null
	return _drone_texes[did]


# One frame of a drone's sheet (row 0 idle, 1 at work).
static func drone_frame(tex: Texture2D, row: int, frame: int) -> Rect2:
	var fw: float = tex.get_width() / 4.0
	var fh: float = tex.get_height() / 2.0
	return Rect2((frame % 4) * fw, clampi(row, 0, 1) * fh, fw, fh)


# A drone drawn turned about its middle (7 Dec; Zachary: "a ball with a gun/turrent keeping aimed at the ship"):
# at a page point, angle in radians (0: gun to the right), scale in page px per art pixel. False with no sprite.
static func drone_turned(s: ShipScreen, did: String, at: Vector2, angle: float, scale: float, row: int = 0, frame: int = 0) -> bool:
	var tex: Texture2D = drone_texture(did)
	if tex == null:
		return false
	var src: Rect2 = drone_frame(tex, row, frame)
	s.texture_xf(tex, Transform2D(angle, Vector2(scale, scale), 0.0, at) * Transform2D(0.0, -src.size / 2.0), src)
	return true


# A drone's picture in r, gun to the right: a frame of its sprite or, until it has one, a drawn stand-in: a grey
# body with fins, an eye in the drone's colour, and its mark (a cross to mend; a barrel; ion coils; a drill).
static func drone_icon(s: ShipScreen, r: Rect2, did: String, frame: int = 0) -> void:
	var dd: Dictionary = ShipData.DRONES.get(did, {})
	var tex: Texture2D = drone_texture(did)
	if tex != null:
		s.texture(tex, r, drone_frame(tex, 0, frame))
		return
	var col: Color = dd.get("color", Color("f2c94c"))
	var u: float = minf(r.size.x, r.size.y) / 16.0
	var c: Vector2 = r.get_center()
	var dark := Color("1d201c")
	s.rect(Rect2(c.x - 5.0 * u, c.y - 2.0 * u, 1.5 * u, 4.0 * u), Color("6b7472"))
	s.rect(Rect2(c.x + 3.5 * u, c.y - 2.0 * u, 1.5 * u, 4.0 * u), Color("6b7472"))
	var body := Rect2(c.x - 3.5 * u, c.y - 3.0 * u, 7.0 * u, 6.0 * u)
	s.rect(body, Color("4a5250"))
	s.outline(body, dark, maxf(1.0, u * 0.5))
	s.rect(Rect2(c.x - 1.0 * u, c.y - 1.0 * u, 2.0 * u, 2.0 * u), col)
	match str(dd.get("kind", "repair")):
		"repair":
			s.rect(Rect2(c.x - 1.5 * u, c.y - 5.5 * u, 3.0 * u, 1.0 * u), col)
			s.rect(Rect2(c.x - 0.5 * u, c.y - 6.5 * u, 1.0 * u, 3.0 * u), col)
		"attack":
			if str(dd.get("shot", "laser")) == "ion":
				for k in range(3):
					s.rect(Rect2(c.x + 5.0 * u, c.y - 2.0 * u + k * 1.5 * u, 2.0 * u, 1.0 * u), col)
			else:
				s.rect(Rect2(c.x + 5.0 * u, c.y - 0.5 * u, 2.5 * u, 1.0 * u), col)
				s.rect(Rect2(c.x + 7.0 * u, c.y - 1.0 * u, 0.8 * u, 2.0 * u), dark)
		"board":
			s.rect(Rect2(c.x + 5.0 * u, c.y - 1.5 * u, 1.0 * u, 3.0 * u), col)
			s.rect(Rect2(c.x + 6.0 * u, c.y - 1.0 * u, 1.0 * u, 2.0 * u), col)
			s.rect(Rect2(c.x + 7.0 * u, c.y - 0.5 * u, 1.0 * u, 1.0 * u), col)


# A drone card: its picture on the right, a tag (top left), the name, what it does, and a price.
static func drone_card(s: ShipScreen, r: Rect2, did: String, price: String = "", label: String = "", picked := false) -> bool:
	var dd: Dictionary = ShipData.DRONES[did]
	var over: bool = card(s, r, picked)
	var size: float = minf(32.0, r.size.y - 40.0)
	drone_icon(s, Rect2(Vector2(r.end.x - size - 6.0, r.position.y + 5.0), Vector2(size, size)), did)
	if label != "":
		tag(s, r.position + Vector2(3, 3), label)
	var nm: String = str(dd["name"])
	if s.width(nm, "label") <= int(r.size.x - 10.0):
		s.text(r.position.x + 5, r.end.y - 30, nm, "label", INK)
	else:
		s.text_fit(r.position.x + 5, r.end.y - 28, r.size.x - 10.0, nm.to_upper(), "micro", INK)
	s.text(r.position.x + 5, r.end.y - 13, str(DRONE_KIND_WORDS.get(str(dd["kind"]), "")), "micro", MUTED)
	if price != "":
		price_tag(s, r.end.x - 6, r.end.y - 13, price)
	return over


# A drone in a small hold slot (as hold_slot): picture on the left, the name in capitals, what it does under.
static func drone_hold_slot(s: ShipScreen, r: Rect2, did: String, picked := false) -> bool:
	var over: bool = card(s, r, picked)
	drone_icon(s, Rect2(r.position + Vector2(3, 4), Vector2(24, 24)), did)
	var lines: Array = s.wrap_lines(str(ShipData.DRONES[did]["name"]).to_upper(), r.size.x - 33.0, "micro")
	for i in range(mini(2, lines.size())):
		s.text(r.position.x + 30, r.position.y + 4 + i * 10, str(lines[i]), "micro", INK)
	s.text_fit(r.position.x + 4, r.end.y - 13, r.size.x - 8, str(DRONE_KIND_WORDS.get(str(ShipData.DRONES[did]["kind"]), "")), "micro", MUTED)
	return over


# A drone's numbers, a line each with its mark (as weapon_stats). Returns the y below.
static func drone_stats(s: ShipScreen, x: float, y: float, did: String) -> float:
	var dd: Dictionary = ShipData.DRONES[did]
	var lines: Array = []
	match str(dd["kind"]):
		"repair":
			lines = [["i_tool", "MENDS A BAR EVERY %d S" % roundi(ShipData.DRONE_REPAIR_TIME), INK],
				["i_power", "BOOSTS THE SYSTEM IT SITS IN", INK], ["i_bolt", "STAYS INSIDE, NO PARTS", MUTED]]
		"attack":
			if str(dd.get("shot", "laser")) == "ion":
				lines = [["i_blaster", "JAMS %d S, EVERY %d S" % [roundi(float(dd["ion"])), roundi(float(dd["every"]))], INK]]
			else:
				lines = [["i_blaster", "%d DAMAGE EVERY %d S" % [int(dd["damage"]), roundi(float(dd["every"]))], INK]]
			lines.append(["i_bolt", "LAUNCH: %d DRONE PART" % ShipData.DRONE_LAUNCH, OCHRE])
		"board":
			lines = [["i_blaster", "FIGHTS AND SABOTAGES", INK], ["i_bolt", "LAUNCH: %d DRONE PART" % ShipData.DRONE_LAUNCH, OCHRE],
				["i_power", "ONE WAY: IT STAYS THERE", MUTED]]
	for ln in lines:
		s.img(str(ln[0]), Rect2(x, y, 10, 10), OCHRE)
		s.text_fit(x + 15, y + 1, 138, str(ln[1]), "micro", ln[2])
		y += 14.0
	return y


# A small weapon slot (the hold): picture on the left, the name in capitals on up to two lines, power bars under.
static func hold_slot(s: ShipScreen, r: Rect2, wid: String, picked := false) -> bool:
	var over: bool = card(s, r, picked)
	var tex: Texture2D = gun_texture(wid)
	if tex != null:
		s.texture(tex, Rect2(r.position + Vector2(1, 2), Vector2(28, 28)))
	var lines: Array = s.wrap_lines(str(ShipData.WEAPONS[wid]["name"]).to_upper(), r.size.x - 33.0, "micro")
	for i in range(mini(2, lines.size())):
		s.text(r.position.x + 30, r.position.y + 4 + i * 10, str(lines[i]), "micro", INK)
	var cost: int = int(ShipData.WEAPONS[wid]["power"])
	s.img("i_bolt", Rect2(r.position.x + 4, r.end.y - 13, 8, 8), OCHRE)
	s.pips(r.position.x + 14, r.end.y - 13, cost, cost, 4.0, 8.0, 2.0)
	return over


# An item from the bag atlas (items_tex, square cells along one row).
static func item_icon(s: ShipScreen, tex: Texture2D, item: String, r: Rect2) -> void:
	if tex == null or not ItemData.ITEMS.has(item):
		return
	var cell: int = tex.get_height()
	s.texture(tex, r, Rect2(int(ItemData.ITEMS[item]["icon"]) * cell, 0, cell, cell))


# A system's icon from art/ui/ship/icons_systems.png (32-px cells, in ICON_ORDER), tinted.
const ICON_ORDER := ["shields", "engines", "weapons", "life", "pilot", "drones", "cannon", "medbay", "crew", "doors", "sensors", "pods"]

static func system_icon(s: ShipScreen, icons: Texture2D, key: String, r: Rect2, col: Color = Color("6e9a76")) -> void:
	var i: int = ICON_ORDER.find(key)
	if icons != null and i >= 0:
		s.texture(icons, r, Rect2(i * 32, 0, 32, 32), col)


# A weapon's numbers, a line each with its mark: power, damage and shots, charge, effects. Returns the y below.
static func weapon_stats(s: ShipScreen, x: float, y: float, wd: Dictionary) -> float:
	var power: int = int(wd["power"])
	s.img("i_bolt", Rect2(x, y, 10, 10), OCHRE)
	s.text(x + 15, y + 1, "POWER", "micro", MUTED)
	s.pips(x + 62, y + 1, power, power, 5.0, 9.0, 2.0)
	y += 14.0
	var dmg := "%d DAMAGE" % int(wd["damage"])
	if int(wd.get("shots", 1)) > 1:
		dmg += " x %d SHOTS" % int(wd["shots"])
	if str(wd.get("type", "")) == "beam":
		dmg = "%d DAMAGE A ROOM" % int(wd["damage"])
	if int(wd["damage"]) == 0:
		dmg = "NO HULL DAMAGE"
	s.img("i_blaster", Rect2(x - 1, y - 1, 12, 12), OCHRE)
	s.text_fit(x + 15, y + 1, 150, dmg, "micro", INK)
	y += 14.0
	s.rect(Rect2(x, y + 3, 11, 5), ShipScreen.PIP_OFF)           # a little charge bar for the charge time
	s.rect(Rect2(x, y + 3, 7, 5), ORANGE)
	s.outline(Rect2(x, y + 3, 11, 5), Color("8a7f70"))
	s.text(x + 15, y + 1, "CHARGES IN %d S" % roundi(float(wd["charge"])), "micro", INK)
	y += 14.0
	var extra: Array = []
	if int(wd.get("ammo", 0)) > 0:
		extra.append("%d MISSILE A SHOT" % int(wd["ammo"]))
	if float(wd.get("ion", 0.0)) > 0.0:
		extra.append("JAMS %d S" % roundi(float(wd["ion"])))
	var odds: String = ShipData.effect_words(wd)
	if odds != "":
		extra.append(odds)
	for e in extra:
		s.img("i_power", Rect2(x, y, 10, 10), OCHRE)
		s.text_fit(x + 15, y + 1, 150, str(e), "micro", OCHRE)
		y += 14.0
	return y


# The description panel's frame and heading; returns the y its contents start at.
static func describe_panel(s: ShipScreen, r: Rect2, icon: String, heading: String) -> float:
	s.panel(r, icon, "")
	s.text_fit(r.position.x + 24, r.position.y + 4, r.size.x - 32, heading, "strong", INK)
	return r.position.y + 30.0


# A picture in a small scope across the panel (a gun, an icon, an item...): returns the y below it.
static func describe_scope(s: ShipScreen, r: Rect2, y: float, h: float = 64.0) -> Rect2:
	var sc := Rect2(r.position.x + 8, y, r.size.x - 16, h)
	s.scope(sc, 3)
	return sc


# Wrapped text that stops before bottom (the last line that fits ends the text).
static func wrap_upto(s: ShipScreen, x: float, y: float, w: float, text: String, bottom: float, font: String = "label",
		col: Color = MUTED, gap: float = 15.0) -> float:
	for ln in s.wrap_lines(text, w, font):
		if y + gap > bottom:
			break
		s.text(x, y, str(ln), font, col)
		y += gap
	return y


# A rule across the panel.
static func rule(s: ShipScreen, r: Rect2, y: float) -> void:
	s.rect(Rect2(r.position.x + 8, y, r.size.x - 16, 1), RULE)

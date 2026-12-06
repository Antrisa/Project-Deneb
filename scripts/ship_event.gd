extends CanvasLayer
# Arriving at a stop, and the event window (21 Nov 2026). Like FTL: your ship jumps to the stop, the scene changes,
# and a window comes up with the event's text and choices (Zachary, 21 Nov). Pick a choice; the outcome and what
# you gained or lost show in the same window; Continue closes it. Drawn on the Terran field datapad
# (ui/ship_screen.gd): the stop in the scope at the top, the event in the panel under it. Mock-up:
# datapad_event_x2.png in the Drive folder.
#
# main.gd calls show_backdrop(stop) on arrival, then open_event(event, cb). Events are in scripts/space_events.gd;
# main.gd checks needs (space_need_met) and applies effects (apply_space_effects). cb.call(fight_id) when the
# player continues: fight_id is an enemy ship id if the outcome started a fight, otherwise "".
# Until backdrops and ships are drawn, what's at the stop is drawn here as plain shapes.

const ShipData = preload("res://scripts/ship_data.gd")
const SpaceEvents = preload("res://scripts/space_events.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")
const KitCacheArt = preload("res://scripts/kit_cache_art.gd")

const INK := Color("373b36")          # as ui/ship_screen.gd
const MUTED := Color("595e55")          # as ui/ship_screen.gd
const OCHRE := Color("a45736")          # as ui/ship_screen.gd
const ORANGE := Color("ac5c36")          # as ui/ship_screen.gd
const LINE := 16.0                 # body text line height
const ROW := 28.0                  # one choice

var world                          # main.gd
var open := false                  # the scene is up (and maybe the window)
var showing_window := false
var event: Dictionary = {}
var outcome: Dictionary = {}       # after a choice: {"text", "gains": [[text, colour]], "fight"}
var stop: Dictionary = {}
var on_done: Callable = Callable()
var screen: ShipScreen
var ship_tex: Texture2D
var cache_seconds := 0.0
var _mine_id := ""                 # the ship in the picture: the one you're flying (_my_ship)
var _mine: Dictionary = {}


func _ready() -> void:
	layer = 9
	visible = false
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true                  # the whole window, like the battle (Zachary, 22 Nov)
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	if ResourceLoader.exists(ShipData.STARTER["art"]):
		ship_tex = load(ShipData.STARTER["art"])


# The ship has arrived: show the stop behind whatever happens next.
func show_backdrop(new_stop: Dictionary) -> void:
	stop = new_stop
	cache_seconds = 0.0
	event = {}
	outcome = {}
	showing_window = false
	open = true
	visible = true
	screen.redraw()


func open_event(new_event: Dictionary, cb: Callable) -> void:
	event = new_event
	outcome = {}
	on_done = cb
	showing_window = true
	open = true
	visible = true
	screen.redraw()


# A window that only reports something (the salvage after a won fight): the text and gains, then Continue.
func show_result(title: String, text: String, gains: Array, cb: Callable) -> void:
	event = {"title": title, "text": text, "choices": []}
	outcome = {"text": text, "gains": gains, "fight": ""}
	on_done = cb
	showing_window = true
	open = true
	visible = true
	screen.redraw()


func close() -> void:
	open = false
	visible = false
	showing_window = false
	on_done = Callable()


func _process(delta: float) -> void:
	if open and visible:
		if str(stop.get("kind", "")) == "cache":
			cache_seconds = fmod(cache_seconds + delta, KitCacheArt.PERIOD_MS / 1000.0)
		screen.redraw()


# ---------------------------------------------------------------- input

func handle_input(ev: InputEvent) -> void:
	if not showing_window:
		return
	var key := ev as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_4:
		_choose(key.physical_keycode - KEY_1)
	elif ev.is_action_pressed("interact") or ev.is_action_pressed("use"):
		_continue()


func _click(id: String, _p: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	if world.dialogue.active:
		world.dialogue.advance()
		return
	if id.begins_with("choice/"):
		_choose(int(id.get_slice("/", 1)))
	elif id == "continue":
		_continue()
	elif id == "solo":
		world.ask_fly_solo()             # leave the co-op run (asked first)
	elif id == "upgrade" and _can_upgrade():
		world.ship_upgrades.open_at("field")     # over this window; leaving it brings you back here


# FTL's Ship button (Zachary, 30 Nov): upgrade the ship out here whenever nothing's about to attack. That's the
# window after a fight (the salvage) and any stop's outcome that doesn't end in one.
func _can_upgrade() -> bool:
	return world.ship_upgrades != null and showing_window and not outcome.is_empty() and str(outcome.get("fight", "")) == ""


func _choose(i: int) -> void:
	if not outcome.is_empty() or event.is_empty():
		return
	var choices: Array = event["choices"]
	if i < 0 or i >= choices.size():
		return
	var ch: Dictionary = choices[i]
	if not world.space_need_met(str(ch.get("needs", ""))):
		world.sfx("deny")
		return
	if world.link != null and world.link.voting():
		world.link.vote("choice/%d" % i)     # co-op: it happens once you both vote the same (scripts/net.gd)
		return
	choose_now(i)


# An event is up with its choice still to make (co-op: main.gd coop_vote_odd checks a partner's vote against it).
func awaiting_choice() -> bool:
	return open and showing_window and not event.is_empty() and outcome.is_empty()


func choose_now(i: int) -> void:
	if not outcome.is_empty() or event.is_empty():
		return
	var choices: Array = event["choices"]
	if i < 0 or i >= choices.size():
		return
	var ch: Dictionary = choices[i]
	var o: Dictionary = SpaceEvents.roll(ch)
	outcome = world.apply_space_effects(o.get("effects", []))
	outcome["text"] = str(o.get("text", ""))
	world.sfx("click")


func _continue() -> void:
	if outcome.is_empty():
		return
	var cb: Callable = on_done
	var fight: String = str(outcome.get("fight", ""))
	showing_window = false
	event = {}
	outcome = {}
	on_done = Callable()
	if cb.is_valid():
		cb.call(fight)


# ---------------------------------------------------------------- drawing

func _zone() -> Dictionary:
	if stop.is_empty() or int(stop.get("ring", 0)) <= 1:
		return {}
	return ShipData.ZONES[ShipData.stop_zone_index(stop)]       # the zone the stop sits in on the map


func _tag() -> String:
	var kind: String = str(stop.get("kind", ""))
	if ShipData.STOP_KINDS.has(kind):
		return str(ShipData.STOP_KINDS[kind]["label"])
	return "Arrived"


func _body() -> String:
	return str(outcome.get("text", "")) if not outcome.is_empty() else str(event.get("text", ""))


func _paint() -> void:
	var s := screen
	s.case_fill(_tag())
	var left: float = 12.0
	var wide: float = s.page.x - 24.0
	var bottom: float = s.page.y - 50.0
	if not showing_window:
		_paint_scene(Rect2(left, 46, wide, bottom - 46.0))
		_status("Arrived: %s." % str(stop.get("name", "a quiet patch of space")))
		return
	# The panel grows to fit the event; the scene takes what's left above it.
	var body: Array = s.wrap_lines(_body(), wide - 22.0, "label")
	var below: float
	if outcome.is_empty():
		below = mini(4, (event.get("choices", []) as Array).size()) * ROW
	else:
		below = _gain_rows() * LINE + 4.0
	var height: float = 30.0 + body.size() * LINE + 8.0 + below + 4.0
	var top: float = clampf(bottom - height, bottom - 262.0, bottom - 122.0)
	_paint_scene(Rect2(left, 46, wide, top - 50.0))
	var box := Rect2(left, top, wide, bottom - top)
	s.panel(box, "mark", str(event.get("title", "")))
	var y: float = top + 30.0
	for ln in body:
		s.text(left + 11.0, y, ln, "label", INK)
		y += LINE
	y += 8.0
	if outcome.is_empty():
		var choices: Array = event.get("choices", [])
		y = maxf(y, bottom - 4.0 - mini(4, choices.size()) * ROW)
		for i in range(mini(4, choices.size())):
			_paint_choice(i, choices[i], Rect2(left + 9.0, y + i * ROW, wide - 18.0, 24))
		if world.link != null and world.link.voting():
			_status("Vote with a click or keys 1 to %d: it happens once you both pick the same." % mini(4, choices.size()))
			world.link.draw_cursor(s)
			s.shift(s.bottom_right())
			s.button("solo", Rect2(625, 388, 82, 22), "Fly solo", false, "label", true)
			s.shift(Vector2.ZERO)
		else:
			_status("Choose with a click, or keys 1 to %d." % mini(4, choices.size()))
	else:
		# More than six lines (a big salvage) go in two columns.
		var gains: Array = outcome.get("gains", [])
		var rows: int = _gain_rows()
		for gi in gains.size():
			var g: Array = gains[gi]
			var gx: float = left + 11.0 + (wide * 0.5 if gi >= rows else 0.0)
			s.text_fit(gx, y + (gi % rows) * LINE, wide * 0.5 - 16.0 if gains.size() > 6 else wide - 22.0, str(g[0]), "label", Color(g[1]).darkened(0.35))
		_status("Click Continue.")
		s.shift(s.bottom_right())
		if _can_upgrade():
			s.button("upgrade", Rect2(513, 388, 106, 22), "Upgrade ship", false, "label", true)
		s.solid_button("continue", Rect2(625, 388, 82, 22), "Continue")
		s.shift(Vector2.ZERO)


func _gain_rows() -> int:
	var n: int = (outcome.get("gains", []) as Array).size()
	return n if n <= 6 else int(ceil(n / 2.0))


func _status(line: String) -> void:
	screen.shift(screen.bottom_left())
	screen.status(line)
	screen.shift(Vector2.ZERO)


# A choice row. A choice that needs something you have (a weapon, the drone) is blue, as in FTL; one that needs
# something you don't have is greyed out.
func _paint_choice(i: int, ch: Dictionary, r: Rect2) -> void:
	var s := screen
	var needs: String = str(ch.get("needs", ""))
	var ok: bool = world.space_need_met(needs)
	var words := "%d  %s" % [i + 1, str(ch["text"])]
	var tag: String = needs.to_upper()
	var tag_w: float = s.width(tag, "micro") + 12.0 if needs != "" else 0.0
	if not ok:
		s.frame(r, Color("e6e4de"), Color("d0c9bb"), Color("f2f0ea"), Color("dcd7cc"))
		s.text_fit(r.position.x + 8, r.position.y + 4, r.size.x - 16 - tag_w, words, "label", Color("a8a69e"))
		s.text_right(r.end.x - 8, r.position.y + 6, tag, "micro", Color("a8a69e"))
		return
	if needs != "":
		s.frame(r, Color("d6e6ee"), Color("6f9fb4"), Color("eef7fb"), Color("9cc2d2"))
		s.text_fit(r.position.x + 8, r.position.y + 4, r.size.x - 16 - tag_w, words, "label", Color("2a4a5a"))
		s.text_right(r.end.x - 8, r.position.y + 6, tag, "micro", Color("2a6a8a"))
	else:
		s.frame(r, Color("f0eee7"), Color("c3b8a5"), Color("fffdf6"), Color("d5cfc1"))
		s.text_fit(r.position.x + 8, r.position.y + 4, r.size.x - 16, words, "label", INK)
	if s.hovering(r):
		s.outline(r, ORANGE)
	var link = world.link
	if link != null and link.voting():
		if link.my_vote() == "choice/%d" % i:
			s.rect(Rect2(r.position.x, r.position.y, 3, r.size.y), ORANGE)          # your vote
		if link.partner_vote() == "choice/%d" % i:
			s.rect(Rect2(r.end.x - 3, r.position.y, 3, r.size.y), link.partner_colour)   # your partner's
	s.hit("choice/%d" % i, r)


# The stop, in the scope: your ship on the left, whatever is there on the right. Everything stays inside the
# scope (the page has no clipping).
func _paint_scene(r: Rect2) -> void:
	var s := screen
	var is_cache: bool = str(stop.get("kind", "")) == "cache"
	if is_cache:
		s.backdrop(r, KitCacheArt.FIELD, r)
	else:
		s.scope(r, 7)
	var zone: Dictionary = _zone()
	if not zone.is_empty():
		if not is_cache:
			s.rect(r.grow(-2.0), Color(zone["color"], 0.35))
		s.text(r.position.x + 11, r.position.y + 7, str(zone["name"]).to_upper(), "micro", zone["text"])
	else:
		s.text(r.position.x + 11, r.position.y + 7, "NEAR ECHO LANDING", "micro", ShipScreen.SCOPE_TEXT)
	if not stop.is_empty():
		s.text_right(r.end.x - 11, r.position.y + 7, str(stop.get("name", "")).to_upper(), "micro", ShipScreen.SCOPE_TEXT)
	# Your ship: the one you're flying (Zachary, 6 Dec: "these events dont show your ship just the starter ship").
	# In co-op each game shows its own player's ship.
	var me: Dictionary = _my_ship()
	var mine: Texture2D = _tex(str(me.get("art", "")), _hulls)
	if mine == null:
		me = ShipData.STARTER              # no picture for that hull: the first fighter, as before
		mine = ship_tex
	var area := Rect2(r.position + Vector2(16, 18), Vector2(240, r.size.y - 30))
	# fitted on the picture's own pixels (double-resolution art has "art_scale" 2), so it stays crisp
	var a: float = float(me.get("art_scale", 1))
	if mine != null:
		var frames: int = maxi(1, int(me.get("frames", 1)))
		var fw: float = mine.get_width() / float(frames)
		var size: Vector2 = me.get("size", Vector2(fw, mine.get_height()) / a)
		var xf: Transform2D = s.fit_into(size * a, area)
		s.texture(mine, Rect2(xf.origin, size * a * xf.get_scale().x), Rect2(fw * int(me.get("frame", 0)), 0, fw, mine.get_height()))
	_paint_prop(Rect2(r.position.x + 280, r.position.y + 18, r.size.x - 296, r.size.y - 30))


func _paint_prop(r: Rect2) -> void:
	var s := screen
	var what: String = str(stop.get("event", ""))
	var kind: String = str(stop.get("kind", ""))
	if kind == "cache":
		KitCacheArt.draw_pod(s, r, roundi(cache_seconds * 1000.0))
		return
	var c: Vector2 = r.get_center()
	var u: float = clampf(r.size.y / 100.0, 0.4, 2.0)
	if what == "ice_field":
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in range(14):
			var rad: float = rng.randf_range(5, 13) * u
			var at := Vector2(rng.randf_range(r.position.x + rad, r.end.x - rad), rng.randf_range(r.position.y + rad, r.end.y - rad))
			var pts := PackedVector2Array()
			for k in range(6):
				var a: float = k * TAU / 6.0 + rng.randf_range(-0.3, 0.3)
				pts.append(at + Vector2(cos(a), sin(a)) * rad * rng.randf_range(0.7, 1.0))
			s.polygon(pts, Color(0.7, 0.8, 0.9, 0.85))
	elif EVENT_ART.has(what):
		_paint_art(r, what)
	elif EVENT_SHIPS.has(what):
		var e: Array = EVENT_SHIPS[what]
		var room: Rect2 = Rect2(r.position, r.size - Vector2(80, 0)) if what == "captive_tow" else r
		_paint_ships(room, str(e[0]), int(e[1]), str(e[2]))
		if what == "captive_tow":
			_paint_tow(r)
	elif kind == "distress":
		_paint_ships(r, "collective_freighter", 1, "hurt")     # a distress event with no ship listed yet
	elif kind == "store":
		_paint_ships(r, "moogli_trader", 1, "")                # the stores are Moogli traders (the Ollo trader)


# The other ship at an event (30 Nov, Zachary: "no art for this distress event"; the boxes and circles there were
# stand-ins): the event's subject, drawn from the battle hulls (art/ships/<hull>/hull.png), turned to face you and
# bobbing. [hull, how many, mood]: "hurt" smokes and burns, "dark" is unlit with one blinking light. Events not
# listed (beacons, buoys, flares, the market) keep what they had: the ice field's drawn ice, or open space.
const EVENT_SHIPS := {
	"patient_wren": ["collective_freighter", 1, "hurt"], "ninth_bell": ["zaash_skiff", 1, "hurt"],
	"refugee_convoy": ["collective_freighter", 3, "hurt"], "moogli_spill": ["moogli_trader", 1, "hurt"],
	"burning_courier": ["ervani_courier", 1, "hurt"], "captive_tow": ["rabble_cutter", 1, ""],
	"customs_stop": ["terran_patrol", 1, ""], "stolen_fighter": ["terran_patrol", 1, ""],
	"escort_job": ["collective_freighter", 1, ""], "smugglers": ["collective_freighter", 1, ""],
	"duel_challenge": ["zaash_skiff", 1, ""], "toll_gate": ["rabble_cutter", 2, ""],
	"garden_ship": ["vuultam_garden", 1, ""], "derelict": ["scyldar_lantern", 1, "dark"],
}
# The events with no ship (30 Nov, Zachary: "space art"): pictures drawn by tools/dev/event_art.py, each with its
# own small motion. [file in art/ships/events, motion, lamp (in picture pixels) or Vector2.ZERO].
const EVENT_ART := {
	"tumbling_cache": ["cache", "tumble", Vector2(150, 18)],
	"looping_beacon": ["nav_beacon", "blink", Vector2(150, 26)],
	"prayer_buoy": ["prayer_buoy", "sway", Vector2.ZERO],
	"pirate_market": ["pirate_market", "bob", Vector2.ZERO],
	"solar_flare": ["solar_flare", "flare", Vector2.ZERO],
}
var _hulls: Dictionary = {}
var _lamps = null                            # art/ships/events/lamps.json: where each picture's lamp is, once imported
var _fx: Dictionary = {}


# The ship you're flying, as ship_data.gd describes it (looked up again only when you change ships).
func _my_ship() -> Dictionary:
	var id: String = str(world.active_ship) if world != null else "starter"
	if id != _mine_id or _mine.is_empty():
		_mine_id = id
		_mine = ShipData.ship_def(id)
	return _mine


func _tex(path: String, cache: Dictionary) -> Texture2D:
	if not cache.has(path):
		cache[path] = load(path) if ResourceLoader.exists(path) else null
	return cache[path]


func _paint_ships(r: Rect2, hull: String, count: int, mood: String) -> void:
	var tex: Texture2D = _tex("res://art/ships/%s/hull.png" % hull, _hulls)
	if tex == null:
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	for k in range(count):
		# one ship fills the area; several sit smaller, staggered, the nearest last
		var area := r
		if count > 1:
			var w: float = r.size.x * 0.62
			var h: float = r.size.y / count * 1.35
			var fx_: float = float(k) / float(count - 1)
			area = Rect2(r.position + Vector2((r.size.x - w) * (1.0 - fx_), (r.size.y - h) * fx_), Vector2(w, h))
		var xf: Transform2D = screen.fit_into(tex.get_size(), area, 4.0)
		var sc: float = xf.get_scale().x
		var size: Vector2 = tex.get_size() * sc
		var bob: float = round(sin(t * 1.3 + k * 1.7) * 2.0)
		var at := Vector2(xf.origin.x, xf.origin.y + bob)
		var tint := Color.WHITE
		if mood == "dark":
			tint = Color(0.42, 0.44, 0.5)
		elif mood == "hurt":
			tint = Color(0.88, 0.84, 0.8)
		# turned to face your ship on the left: the picture flipped left to right
		screen.texture_xf(tex, Transform2D(0.0, Vector2(-sc, sc), 0.0, at + Vector2(size.x, 0.0)), Rect2(), tint)
		if mood == "hurt":
			_paint_damage(Rect2(at, size), t + k * 0.37)
		elif mood == "dark" and fmod(t, 1.6) < 0.25:
			screen.rect(Rect2(at + size * Vector2(0.62, 0.45), Vector2(3, 3)), Color("ff5a4a"))


func _paint_art(r: Rect2, what: String) -> void:
	var e: Array = EVENT_ART[what]
	var tex: Texture2D = _tex("res://art/ships/events/%s.png" % str(e[0]), _hulls)
	if tex == null:
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	var motion: String = str(e[1])
	var fit: Transform2D = screen.fit_into(tex.get_size(), r.grow(-6.0), 4.0)
	var sc: float = fit.get_scale().x
	var half: Vector2 = tex.get_size() / 2.0
	var centre: Vector2 = fit.origin + half * sc
	var angle := 0.0
	match motion:
		"tumble":
			angle = t * 0.45                     # end over end, slowly
		"sway":
			angle = sin(t * 0.9) * 0.05
			centre.y += round(sin(t * 1.1) * 1.5)
		"bob", "blink":
			centre.y += round(sin(t * 1.2) * 2.0)
		"flare":
			centre.x = r.end.x - half.x * sc     # the star's limb comes in from the right edge
	var xf := Transform2D(angle, Vector2(sc, sc), 0.0, centre).translated_local(-half)
	var tint := Color.WHITE
	if motion == "flare":
		var pulse: float = 0.5 + 0.5 * sin(t * 3.0)
		tint = Color(1.0, 0.92 + 0.08 * pulse, 0.85 + 0.15 * pulse)
	screen.texture_xf(tex, xf, Rect2(), tint)
	var lamp: Vector2 = e[2]
	if _lamps == null:
		_lamps = {}
		if FileAccess.file_exists("res://art/ships/events/lamps.json"):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://art/ships/events/lamps.json"))
			if parsed is Dictionary:
				_lamps = parsed
	if _lamps.has(str(e[0])):                    # ChatGPT's picture (tools/dev/space_art/space_import.py)
		var at = _lamps[str(e[0])]
		lamp = Vector2(float(at[0]), float(at[1])) if at is Array and at.size() == 2 else Vector2.ZERO
	if lamp != Vector2.ZERO and fmod(t, 1.4) < 0.5:
		var at: Vector2 = xf * lamp
		var lit: Color = Color("ff5a4a") if motion == "tumble" else Color("ffd25a")
		screen.rect(Rect2(at - Vector2(2, 2) * sc, Vector2(4, 4) * sc), lit)
		if motion == "blink":                    # its signal going out, as a widening square
			var grow: float = fmod(t, 1.4) / 0.5 * 18.0 * sc
			screen.outline(Rect2(at - Vector2(grow, grow), Vector2(grow, grow) * 2.0), Color(1.0, 0.85, 0.35, 1.0 - grow / (18.0 * sc)), 1.0)
	if motion == "flare" and fmod(t, 4.0) < 0.15:  # the flare going off: the whole picture flashes
		screen.rect(r, Color(1.0, 0.9, 0.6, 0.35))


# Smoke and fire on a ship in trouble (art/ships/fx, four frames each), at fixed places on its hull.
func _paint_damage(on: Rect2, t: float) -> void:
	var smoke: Texture2D = _tex("res://art/ships/fx/smoke.png", _fx)
	var fire: Texture2D = _tex("res://art/ships/fx/fire.png", _fx)
	var cell: float = maxf(12.0, roundf(on.size.y * 0.22))
	var spots := [[Vector2(0.38, 0.34), fire], [Vector2(0.58, 0.58), smoke], [Vector2(0.3, 0.62), smoke], [Vector2(0.66, 0.3), fire]]
	for i in range(spots.size()):
		var tex: Texture2D = spots[i][1]
		if tex == null:
			continue
		var frame: int = int(t * 8.0 + i * 1.3) % 4
		var at: Vector2 = on.position + on.size * (spots[i][0] as Vector2) - Vector2(cell, cell) / 2.0
		screen.texture(tex, Rect2(at.round(), Vector2(cell, cell)), Rect2(frame * 24, 0, 24, 24))


# The Chernobog's tow: a sealed cargo pod on a line behind the cutter, knocking.
func _paint_tow(r: Rect2) -> void:
	var pod := Rect2(r.end.x - 46, r.get_center().y - 10, 34, 20)
	var nudge: float = 1.0 if fmod(Time.get_ticks_msec() / 1000.0, 1.2) < 0.12 else 0.0
	screen.polyline(PackedVector2Array([Vector2(r.end.x - 70, r.get_center().y), Vector2(pod.position.x, pod.get_center().y)]), Color("b8b2a2"), 1.0)
	screen.rect(Rect2(pod.position + Vector2(nudge, 0), pod.size), Color("5a5e58"))
	screen.rect(Rect2(pod.position + Vector2(nudge + 2, 2), pod.size - Vector2(4, 4)), Color("7a7e72"))
	screen.rect(Rect2(pod.position + Vector2(nudge + 15, 2), Vector2(4, 16)), Color("c8a050"))

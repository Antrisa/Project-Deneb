extends Node2D
# Fishing (30 Nov 2026). Owned by main.gd, drawn in the world (the rod, line, float and ripples) and on a screen layer
# (the reel bar).
#
#   1. Cast: with the rod in hand, use it facing water (or point at water up to five tiles off). The float flies out.
#   2. Wait: a few seconds; with bait in your pack, half as long (one worm a cast). Nibbles twitch the float, so watch:
#      use the rod now and you reel in empty.
#   3. Bite: the float goes under, "!" over your head. Use the rod within a second to hook it, or it's gone.
#   4. Reel (Zachary, 30 Nov: "a quicktime event with circles where a bar rotates around like a clock"): a dial with
#      a red ring, a yellow band and a small green zone. A hand sweeps round it; press use (or click) as it passes
#      the green. Each green is a hit, and the green moves somewhere else on the ring; yellow is close, and costs
#      nothing; red snaps a strand of the line. Land the fish's number of greens before three strands go.
#      Rarer fish (a higher "fish" fight) have a smaller green and yellow, a faster hand, and need more greens; the
#      wildest turn the hand back the other way after each hit. The numbers are in DIAL.
# Which fish depends on the water (WATERS, FISH), the hour (some only bite at night) and, at the underground lake,
# how deep the float lands. Each fish's fight is its "fish" value in item_data.gd (1 lazy .. 5 wild).
# Moro buys every fish; Bram and Moro sell rods and bait (shop_data.gd).

const TILE := 16
const WATER := "Y"                     # the floor letter for water (map_data.gd)
const WATERS := {"agri": "pond", "east": "pond", "lake": "lake", "tidelight": "stream", "timber": "stream",
	"upperlake": "upper"}
# [item, weight, when]: when is "" (any time), "night" (20:00-06:00), "deep" (the float out in open water), "warm"
# (spring and summer) or "cold" (autumn and winter). Zachary, 30 Nov: "different fish for each season, maybe just 2
# season varieties, spring summer, fall-winter": each water has one of each.
const FISH := {
	"pond": [["cave_trout", 40.0, ""], ["moon_carp", 30.0, ""], ["thermal_crayfish", 20.0, ""], ["ghost_koi", 7.0, "night"],
		["lily_sunfish", 30.0, "warm"], ["frostfin_dace", 30.0, "cold"]],
	"lake": [["cave_trout", 25.0, ""], ["blind_cavefish", 30.0, ""], ["thermal_crayfish", 20.0, ""],
		["lantern_eel", 12.0, "deep"], ["abyssal_king_crab", 5.0, "deep"], ["ancient_coelacanth", 1.2, "deep"],
		["glow_tetra", 22.0, "warm"], ["rime_sculpin", 16.0, "cold"]],
	"stream": [["dusk_trout", 50.0, ""], ["twilight_perch", 35.0, ""], ["thermal_crayfish", 10.0, ""],
		["amber_darter", 30.0, "warm"], ["dusk_salmon", 18.0, "cold"]],
	"upper": [["dusk_trout", 25.0, ""], ["twilight_perch", 25.0, ""], ["moonscale_char", 35.0, ""], ["duskfin", 4.0, "night"],
		["sunscale_pike", 16.0, "warm"], ["rimefin_cisco", 26.0, "cold"]],
}
const WARM := ["Spring", "Summer"]
const JUNK := {"pond": "scrap", "lake": "scrap", "stream": "hardwood", "upper": "hardwood"}
const JUNK_CHANCE := 0.07

const BridgeScript = preload("res://scripts/datapad_bridge.gd")
const ItemData = preload("res://scripts/item_data.gd")
const MapData = preload("res://scripts/map_data.gd")

enum { IDLE, CAST, WAIT, BITE, REEL }

var main                               # main.gd
var state := IDLE
var t := 0.0
var wait := 0.0
var next_nibble := 0.0
var nibble_t := 0.0
var water := ""
var deep := false
var cast_from := Vector2.ZERO
var float_at := Vector2.ZERO           # where the float lands
var fish := ""
var fight := 1
var ripples: Array = []                # [position, age]
# The dial, by the fish's fight (1 lazy .. 5 wild): [greens to land, green arc, yellow each side (degrees), hand
# speed (degrees a second)]. Each hit speeds the hand up a little; from fight 4 the hand turns back after a hit.
const DIAL := {1: [2, 46.0, 34.0, 150.0], 2: [3, 38.0, 30.0, 185.0], 3: [4, 30.0, 26.0, 225.0],
	4: [5, 24.0, 22.0, 265.0], 5: [6, 18.0, 18.0, 310.0]}
const STRANDS := 3                     # reds you can afford: the line has three strands
const PRESS_GAP := 0.22                # seconds after a press before the next one counts (no mashing)
var hand := 0.0                        # degrees clockwise from twelve o'clock
var hand_dir := 1.0
var hand_speed := 150.0
var green_at := 0.0                    # the middle of the green zone, degrees
var green_w := 40.0
var yellow_w := 30.0
var greens_needed := 2
var greens := 0
var strands := STRANDS
var press_cool := 0.0
var flash := 0.0                       # the ring lights up after a press
var flash_col := Color.WHITE

var ui_layer: CanvasLayer
var ui: Node2D


func setup(owner_main) -> void:
	main = owner_main
	z_index = 45
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 6
	add_child(ui_layer)
	ui = Node2D.new()
	ui_layer.add_child(ui)
	ui.draw.connect(_draw_ui)
	ui.visible = false


func active() -> bool:
	return state != IDLE


func stop() -> void:
	state = IDLE
	ui.visible = false
	ripples.clear()
	queue_redraw()


# ---------------------------------------------------------------- casting

func cast() -> void:
	if state != IDLE:
		return
	if not WATERS.has(main.current_area):
		main._toast("There's no fishing here.")
		return
	var spot = _find_water()
	if spot == null:
		main._toast("Face open water to cast.")
		return
	if main.energy <= 0:
		main._toast("You're too tired to cast.")
		return
	main.energy = maxi(0, main.energy - 2)
	var baited := false
	if main._count("bait") > 0:
		main._give("bait", -1)
		baited = true
	water = WATERS[main.current_area]
	var tile: Vector2i = spot
	deep = _water_around(tile) >= 22
	float_at = Vector2(tile.x * TILE + TILE / 2.0, tile.y * TILE + TILE / 2.0)
	cast_from = _rod_tip()
	main.player.face(float_at)
	state = CAST
	t = 0.0
	wait = randf_range(4.0, 13.0) * (0.5 if baited else 1.0)
	next_nibble = randf_range(1.2, maxf(1.3, wait - 0.8))
	main.sfx("fish_cast", randf_range(0.95, 1.05))


func _is_water(tile: Vector2i) -> bool:
	var rows: Array = MapData.AREAS[main.current_area]["floor"]
	if tile.y < 0 or tile.y >= rows.size():
		return false
	var row: String = rows[tile.y]
	return tile.x >= 0 and tile.x < row.length() and row[tile.x] == WATER


func _water_around(tile: Vector2i) -> int:
	var n := 0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if _is_water(tile + Vector2i(dx, dy)):
				n += 1
	return n


# The water to cast at: the tile under the pointer if it's water within five tiles, else the farthest water tile
# (up to four out) straight ahead.
func _find_water():
	var here: Vector2i = main._player_tile()
	var m: Vector2 = main.player.get_global_mouse_position()
	var under := Vector2i(floori(m.x / TILE), floori(m.y / TILE))
	if _is_water(under) and absi(under.x - here.x) <= 5 and absi(under.y - here.y) <= 5:
		return under
	var f: Vector2 = main.player.facing()
	var step := Vector2i(roundi(f.x), roundi(f.y))
	if step == Vector2i.ZERO:
		return null
	var found = null
	for i in range(1, 5):
		var tile := here + step * i
		if _is_water(tile):
			found = tile
		elif found != null:
			break
	return found


# ---------------------------------------------------------------- each frame

func update(delta: float, paused: bool) -> void:
	for r in ripples:
		r[1] += delta
	ripples = ripples.filter(func(r): return r[1] < 1.2)
	if state == IDLE:
		if not ripples.is_empty():
			queue_redraw()
		return
	if paused:
		return
	t += delta
	if state == CAST:
		if t >= 0.45:
			state = WAIT
			t = 0.0
			main.sfx("fish_plop", randf_range(0.95, 1.1))
			ripples.append([float_at, 0.0])
	elif state == WAIT:
		nibble_t = maxf(0.0, nibble_t - delta)
		if t >= next_nibble and t < wait - 0.6:
			nibble_t = 0.25
			main.sfx("fish_nibble", randf_range(0.9, 1.15), -4.0)
			ripples.append([float_at, 0.4])
			next_nibble = t + randf_range(1.2, 3.5)
		if t >= wait:
			_bite()
	elif state == BITE:
		if t >= 0.9:
			main.sfx("fish_escape")
			main._toast("It got away.")
			stop()
			return
	elif state == REEL:
		_reel(delta)
	queue_redraw()


func _bite() -> void:
	state = BITE
	t = 0.0
	fish = _pick_fish()
	var info: Dictionary = ItemData.ITEMS.get(fish, {})
	fight = int(info.get("fish", 1))
	main.sfx("fish_bite")
	main.player.show_emote(&"surprise")
	ripples.append([float_at, 0.0])


func _pick_fish() -> String:
	if randf() < JUNK_CHANCE:
		return JUNK[water]
	var hour: int = int(main.minutes) / 60 % 24
	var night: bool = hour >= 20 or hour < 6
	var warm: bool = warm_now(main.day)
	var pool: Array = []
	var total := 0.0
	for f in FISH[water]:
		var when: String = f[2]
		if when == "night" and not night:
			continue
		if when == "deep" and not deep:
			continue
		if (when == "warm" and not warm) or (when == "cold" and warm):
			continue
		if not ItemData.ITEMS.has(f[0]):
			continue
		pool.append(f)
		total += float(f[1])
	var r := randf() * total
	for f in pool:
		r -= float(f[1])
		if r <= 0.0:
			return f[0]
	return pool[0][0] if not pool.is_empty() else JUNK[water]


# Spring and summer are the warm half of the year; autumn and winter the cold half.
static func warm_now(d: int) -> bool:
	return str(BridgeScript.season_date(d)[0]) in WARM


# Use pressed while fishing (or any key: nothing else happens while the line is out). True when it was ours.
func handle_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	if key == null and click == null:
		return false
	if not event.is_pressed() or event.is_echo():
		return false
	var hit: bool = event.is_action_pressed("use") or event.is_action_pressed("interact") or \
		(click != null and (click.button_index == MOUSE_BUTTON_LEFT or click.button_index == MOUSE_BUTTON_RIGHT))
	if event.is_action_pressed("cancel"):
		main.sfx("fish_reel", 1.2, -6.0)
		stop()
		return true
	if state == CAST or state == WAIT:
		if hit:
			main.sfx("fish_reel", 1.2, -6.0)      # reeled in early: nothing on it
			stop()
	elif state == BITE:
		if hit:
			_start_reel()
	elif state == REEL:
		if hit and press_cool <= 0.0:
			_press()
	return true


func _start_reel() -> void:
	state = REEL
	t = 0.0
	var d: Array = DIAL[clampi(fight, 1, 5)]
	greens_needed = int(d[0])
	green_w = float(d[1])
	yellow_w = float(d[2])
	hand_speed = float(d[3])
	hand = 0.0
	hand_dir = 1.0
	greens = 0
	strands = STRANDS
	press_cool = 0.3
	flash = 0.0
	_move_green()
	ui.visible = true


# The green goes somewhere new: at least a third of a turn ahead of the hand, so there's time to see it coming.
func _move_green() -> void:
	green_at = fposmod(hand + hand_dir * randf_range(120.0, 300.0), 360.0)


# How far the hand is from the middle of the green, in degrees (0 .. 180).
func _off_green() -> float:
	var d := absf(fposmod(hand - green_at + 180.0, 360.0) - 180.0)
	return d


func _reel(delta: float) -> void:
	hand = fposmod(hand + hand_dir * hand_speed * delta, 360.0)
	press_cool = maxf(0.0, press_cool - delta)
	flash = maxf(0.0, flash - delta)
	ui.queue_redraw()


func _press() -> void:
	press_cool = PRESS_GAP
	flash = 0.25
	var off := _off_green()
	if off <= green_w * 0.5:
		greens += 1
		flash_col = Color(0.55, 1.0, 0.5)
		main.sfx("fish_reel", 1.0 + greens * 0.05, -2.0)
		if greens >= greens_needed:
			_caught()
			return
		hand_speed *= 1.06
		if fight >= 4:
			hand_dir = -hand_dir
		_move_green()
	elif off <= green_w * 0.5 + yellow_w:
		flash_col = Color(1.0, 0.85, 0.35)
		main.sfx("fish_reel", 0.8, -8.0)            # close: the fish holds, nothing gained
	else:
		strands -= 1
		flash_col = Color(1.0, 0.35, 0.3)
		main.sfx("fish_strain", randf_range(0.95, 1.05), -2.0)
		if strands <= 0:
			main.sfx("fish_escape")
			main._toast("The line snapped. It got away.")
			stop()


func _caught() -> void:
	var first: bool = int(main.fish_caught.get(fish, 0)) == 0 and ItemData.ITEMS[fish].has("fish")
	main.fish_caught[fish] = int(main.fish_caught.get(fish, 0)) + 1
	main._give(fish, 1)
	main.sfx("fish_catch")
	main.sfx("fish_splash", 1.0, -4.0)
	main._pop_item(fish, main.player.position + Vector2(0, -30))
	var nm: String = main._item_name(fish)
	if first:
		main._toast("A new fish! %s." % nm)
	elif ItemData.ITEMS[fish].has("fish"):
		main._toast("You caught a %s." % nm.to_lower())
	else:
		main._toast("Just some %s." % nm.to_lower())
	stop()


# ---------------------------------------------------------------- drawing

func _rod_tip() -> Vector2:
	var p: Vector2 = main.player.position
	var f: Vector2 = main.player.facing()
	if absf(f.x) > 0.5:
		return p + Vector2(signf(f.x) * 13.0, -26.0)
	return p + Vector2(6.0, -30.0 if f.y < 0 else -24.0)


func _float_pos() -> Vector2:
	if state == CAST:
		var k := clampf(t / 0.45, 0.0, 1.0)
		var p := cast_from.lerp(float_at, k)
		p.y -= sin(k * PI) * 18.0
		return p
	if state == WAIT:
		var dip := 2.0 if nibble_t > 0.0 else 0.0
		return float_at + Vector2(0, sin(t * 3.0) * 0.6 + dip)
	return float_at + Vector2(0, 3)


func _draw() -> void:
	var line := Color(0.86, 0.88, 0.92, 0.85)
	var dark := Color(0.12, 0.07, 0.09)
	for r in ripples:                          # square ripples, widening and fading (straight edges, no circles)
		var a: float = 1.0 - float(r[1]) / 1.2
		var s: float = 3.0 + float(r[1]) * 10.0
		var c: Vector2 = r[0]
		draw_rect(Rect2(c.x - s, c.y - s * 0.5 + 2, s * 2, s), Color(0.85, 0.92, 1.0, 0.5 * a), false, 1.0)
	if state == IDLE:
		return
	var hand: Vector2 = main.player.position + Vector2(signf(main.player.facing().x) * 4.0, -16.0)
	var tip := _rod_tip()
	draw_line(hand, tip, Color(0.42, 0.27, 0.16), 2.0)       # the rod
	draw_line(hand, hand.lerp(tip, 0.3), Color(0.72, 0.56, 0.38), 2.0)   # its cork grip
	var fp := _float_pos()
	var mid := tip.lerp(fp, 0.5) + Vector2(0, 4.0 if state != REEL else 0.0)   # slack line sags; a tight one doesn't
	draw_polyline(PackedVector2Array([tip, tip.lerp(mid, 0.5) + Vector2(0, 1), mid, mid.lerp(fp, 0.5) + Vector2(0, 1), fp]), line, 1.0)
	if state in [BITE, REEL]:
		draw_rect(Rect2(fp.x - 2, fp.y - 1, 4, 1), Color(0.95, 0.3, 0.25))   # just the tip showing, pulled under
		return
	draw_rect(Rect2(fp.x - 2.5, fp.y - 3.5, 5, 6), dark)                     # the float: outline, red, white cap
	draw_rect(Rect2(fp.x - 1.5, fp.y - 2.5, 3, 4), Color(0.86, 0.22, 0.2))
	draw_rect(Rect2(fp.x - 1.5, fp.y - 2.5, 3, 1), Color(0.98, 0.96, 0.92))


# The dial pops up in its own window beside you (Zachary, 30 Nov: "kinda like stardew where a window pops up for
# the minigame"): a duskwood frame with chamfered corners, the line's strands along the top, the dial in the middle
# and the greens to go along the bottom. It grows in over a fifth of a second. Circles by Zachary's request: the
# dial is the one place the game draws them.
const PANEL := Vector2(104, 124)


func _octagon(c: Vector2, half: Vector2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-half.x + cut, -half.y), c + Vector2(half.x - cut, -half.y),
		c + Vector2(half.x, -half.y + cut), c + Vector2(half.x, half.y - cut), c + Vector2(half.x - cut, half.y),
		c + Vector2(-half.x + cut, half.y), c + Vector2(-half.x, half.y - cut), c + Vector2(-half.x, -half.y + cut)])


# Where the window goes (Zachary, 30 Nov: "i want to see the person fishing"): beside you on screen, on the side
# away from the water, so you, the rod, the line and the float all stay in sight; clear of your sprite and rod at
# the camera's zoom. Facing up or down, it takes the side with more room. If that side runs off the screen, the
# other one.
func _panel_centre() -> Vector2:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var ct: Transform2D = get_viewport().get_canvas_transform()
	var z: float = ct.get_scale().x
	var you: Vector2 = ct * main.player.global_position          # your feet, on screen
	var bob: Vector2 = ct * float_at
	var side := 1.0 if you.x < vs.x * 0.5 else -1.0
	if bob.x > you.x + 4.0 * z:
		side = -1.0
	elif bob.x < you.x - 4.0 * z:
		side = 1.0
	var gap := 18.0 * z + 6.0 + PANEL.x * 0.5                    # half your sprite and the rod, then a margin
	var x := you.x + side * gap
	if x - PANEL.x * 0.5 < 4.0 or x + PANEL.x * 0.5 > vs.x - 4.0:
		x = you.x - side * gap
	var y := clampf(you.y - 16.0 * z, PANEL.y * 0.5 + 6.0, vs.y - PANEL.y * 0.5 - 6.0)
	return Vector2(x, y).round()


func _draw_ui() -> void:
	var grow := clampf(t / 0.2, 0.0, 1.0)
	var k := 0.6 + 0.4 * (1.0 - pow(1.0 - grow, 3.0))     # eases in from 60% size
	ui.draw_set_transform(_panel_centre(), 0.0, Vector2(k, k))
	var dark := Color(0.12, 0.07, 0.09)
	var half := PANEL * 0.5
	# the frame: outline, duskwood, a lit top edge, then the dark water inside
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half + Vector2(2, 2), 10.0), dark)
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half, 9.0), Color(0.56, 0.36, 0.2))
	ui.draw_colored_polygon(_octagon(Vector2(0, -1), half - Vector2(2, 3), 8.0), Color(0.68, 0.46, 0.27))
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half - Vector2(6, 6), 6.0), dark)
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half - Vector2(7, 7), 5.0), Color(0.11, 0.2, 0.3))
	for cx in [-half.x + 5.0, half.x - 6.0]:                 # brass pins in the corners
		for cy in [-half.y + 5.0, half.y - 6.0]:
			ui.draw_rect(Rect2(cx - 1, cy - 1, 3, 3), dark)
			ui.draw_rect(Rect2(cx - 1, cy - 1, 2, 2), Color(0.92, 0.76, 0.4))
	var R := 31.0                              # the ring's middle radius
	var W := 10.0                              # its width
	var c := Vector2(0, 1)
	ui.draw_circle(c, R + W * 0.5 + 3.0, dark)
	ui.draw_arc(c, R, 0.0, TAU, 96, Color(0.78, 0.2, 0.2), W, true)
	_arc(c, R, W, green_at, green_w + yellow_w * 2.0, Color(0.95, 0.78, 0.25))
	_arc(c, R, W, green_at, green_w, Color(0.35, 0.82, 0.35))
	if flash > 0.0:                            # the ring lights up in the colour you hit
		ui.draw_arc(c, R + W * 0.5 + 1.5, 0.0, TAU, 96, Color(flash_col, flash / 0.25), 2.0, true)
	ui.draw_circle(c, R - W * 0.5 - 1.0, dark)
	ui.draw_circle(c, R - W * 0.5 - 2.0, Color(0.14, 0.28, 0.42))
	# the fish in the middle
	var icon: int = int(ItemData.ITEMS[fish]["icon"]) if ItemData.ITEMS.has(fish) else 0
	var ih: float = main.items_tex.get_height()
	ui.draw_texture_rect_region(main.items_tex, Rect2(c.x - 11.0, c.y - 11.0, 22, 22), Rect2(icon * ih, 0, ih, ih))
	# the hand: from the middle out past the ring, like a clock's
	var a := deg_to_rad(hand - 90.0)
	var dir := Vector2(cos(a), sin(a))
	ui.draw_line(c + dir * (R - W * 0.5 - 4.0), c + dir * (R + W * 0.5 + 3.0), dark, 5.0, true)
	ui.draw_line(c + dir * (R - W * 0.5 - 3.0), c + dir * (R + W * 0.5 + 2.0), Color(0.98, 0.96, 0.9), 3.0, true)
	# the line's strands along the top: one goes dark for each red
	var sx := -(STRANDS * 10.0 - 4.0) * 0.5
	var sy := -half.y + 10.0
	for i in STRANDS:
		ui.draw_rect(Rect2(sx + i * 10.0 - 1, sy - 1, 8, 6), dark)
		ui.draw_rect(Rect2(sx + i * 10.0, sy, 6, 4), Color(0.9, 0.92, 0.96) if i < strands else Color(0.45, 0.2, 0.2))
	# greens to go along the bottom: a pip each, filled as you land them
	var pw := 7.0
	var px := -(greens_needed * (pw + 3.0) - 3.0) * 0.5
	var py := half.y - 17.0
	for i in greens_needed:
		ui.draw_rect(Rect2(px + i * (pw + 3.0) - 1, py - 1, pw + 2, pw + 2), dark)
		ui.draw_rect(Rect2(px + i * (pw + 3.0), py, pw, pw), Color(0.4, 0.85, 0.35) if i < greens else Color(0.22, 0.28, 0.24))
	ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# One coloured stretch of the ring, centred on at (degrees clockwise from twelve), span degrees wide.
func _arc(c: Vector2, r: float, w: float, at: float, span: float, col: Color) -> void:
	var a0 := deg_to_rad(at - span * 0.5 - 90.0)
	var a1 := deg_to_rad(at + span * 0.5 - 90.0)
	ui.draw_arc(c, r, a0, a1, maxi(4, int(span / 4.0)), col, w, true)

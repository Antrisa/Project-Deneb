extends Node2D
# Fishing (30 Nov 2026). Owned by main.gd, drawn in the world (the rod, line, float and ripples) and on a screen layer
# (the reel bar).
#
#   1. Cast: with the rod in hand, use it facing water (or point at water up to five tiles off). The float flies out.
#   2. Wait: a few seconds; with bait in your pack, half as long (one worm a cast). Nibbles twitch the float, so watch:
#      use the rod now and you reel in empty.
#   3. Bite: the float goes under, "!" over your head. Use the rod within a second to hook it, or it's gone.
#   4. Reel: hold use (or the left button) to lift the green bar, let go to let it sink. Keep the fish inside it and
#      the meter fills; let it slip out and the meter drains. Full: caught. Empty: it got away.
# Which fish depends on the water (WATERS, FISH), the hour (some only bite at night) and, at the underground lake,
# how deep the float lands. Each fish's fight is its "fish" value in item_data.gd (1 lazy .. 5 wild).
# Moro buys every fish; Bram and Moro sell rods and bait (shop_data.gd).

const TILE := 16
const WATER := "Y"                     # the floor letter for water (map_data.gd)
const WATERS := {"agri": "pond", "east": "pond", "lake": "lake", "tidelight": "stream", "timber": "stream",
	"upperlake": "upper"}
# [item, weight, when]: when is "" (any time), "night" (20:00-06:00) or "deep" (the float out in open water)
const FISH := {
	"pond": [["cave_trout", 40.0, ""], ["moon_carp", 30.0, ""], ["thermal_crayfish", 20.0, ""], ["ghost_koi", 7.0, "night"]],
	"lake": [["cave_trout", 25.0, ""], ["blind_cavefish", 30.0, ""], ["thermal_crayfish", 20.0, ""],
		["lantern_eel", 12.0, "deep"], ["abyssal_king_crab", 5.0, "deep"], ["ancient_coelacanth", 1.2, "deep"]],
	"stream": [["dusk_trout", 50.0, ""], ["twilight_perch", 35.0, ""], ["thermal_crayfish", 10.0, ""]],
	"upper": [["dusk_trout", 25.0, ""], ["twilight_perch", 25.0, ""], ["moonscale_char", 35.0, ""], ["duskfin", 4.0, "night"]],
}
const JUNK := {"pond": "scrap", "lake": "scrap", "stream": "hardwood", "upper": "hardwood"}
const JUNK_CHANCE := 0.07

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
# the reel bar (fractions of the bar's height, 0 = bottom)
var zone := 0.0
var zone_v := 0.0
var zone_h := 0.3
var fish_y := 0.5
var fish_to := 0.5
var fish_timer := 0.0
var meter := 0.3
var reel_sound_t := 0.0
var strain_t := 0.0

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
	var pool: Array = []
	var total := 0.0
	for f in FISH[water]:
		var when: String = f[2]
		if when == "night" and not night:
			continue
		if when == "deep" and not deep:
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
	# REEL: the button is held, not pressed; _reel reads it
	return true


func _start_reel() -> void:
	state = REEL
	t = 0.0
	zone_h = clampf(0.36 - fight * 0.035, 0.18, 0.34)
	zone = 0.0
	zone_v = 0.0
	fish_y = 0.25
	fish_to = 0.5
	fish_timer = 0.0
	meter = 0.3
	reel_sound_t = 0.0
	strain_t = 0.0
	ui.visible = true


func _holding() -> bool:
	return Input.is_action_pressed("use") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _reel(delta: float) -> void:
	# the green bar: lifted while held, sinks when let go, bounces a little off the bottom
	zone_v += (2.4 if _holding() else -2.0) * delta
	zone_v = clampf(zone_v, -1.3, 1.3)
	zone += zone_v * delta
	if zone < 0.0:
		zone = 0.0
		zone_v = -zone_v * 0.3
	if zone > 1.0 - zone_h:
		zone = 1.0 - zone_h
		zone_v = 0.0
	# the fish: darts to a new depth every so often, faster and more often the harder it fights
	fish_timer -= delta
	if fish_timer <= 0.0:
		fish_to = randf_range(0.05, 0.95)
		fish_timer = randf_range(0.35, 1.7 - fight * 0.22)
	var speed := 0.22 + fight * 0.17
	if fight >= 4 and randf() < 0.01 * fight:
		fish_to = clampf(fish_y + randf_range(-0.4, 0.4), 0.05, 0.95)   # a sudden dash
	fish_y = move_toward(fish_y, fish_to, speed * delta)
	var inside := fish_y >= zone and fish_y <= zone + zone_h
	if inside:
		meter += 0.3 * delta
		reel_sound_t -= delta
		if reel_sound_t <= 0.0:
			main.sfx("fish_reel", randf_range(0.95, 1.05), -3.0)
			reel_sound_t = 0.95
	else:
		meter -= (0.15 + 0.035 * fight) * delta
		strain_t -= delta
		if strain_t <= 0.0:
			main.sfx("fish_strain", randf_range(0.95, 1.05), -4.0)
			strain_t = 1.3
	if meter >= 1.0:
		_caught()
	elif meter <= 0.0:
		main.sfx("fish_escape")
		main._toast("It got away.")
		stop()
	else:
		ui.queue_redraw()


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


func _draw_ui() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var W := 22.0
	var H := 120.0
	var x0 := vs.x * 0.5 + 40.0
	var y0 := vs.y * 0.5 - H * 0.5 - 10.0
	var dark := Color(0.12, 0.07, 0.09)
	# the frame: a wooden case, the water inside, the meter to its right
	ui.draw_rect(Rect2(x0 - 4, y0 - 4, W + 18, H + 8), dark)
	ui.draw_rect(Rect2(x0 - 3, y0 - 3, W + 16, H + 6), Color(0.48, 0.31, 0.18))
	ui.draw_rect(Rect2(x0 - 2, y0 - 2, W + 14, H + 4), Color(0.62, 0.42, 0.24))
	ui.draw_rect(Rect2(x0, y0, W, H), Color(0.13, 0.25, 0.38))
	for i in 6:                                # darker bands with depth
		ui.draw_rect(Rect2(x0, y0 + H * i / 6.0, W, 2), Color(0.17, 0.31, 0.45))
	var zy := y0 + H * (1.0 - zone - zone_h)
	var inside := fish_y >= zone and fish_y <= zone + zone_h
	ui.draw_rect(Rect2(x0 + 1, zy, W - 2, H * zone_h), Color(0.35, 0.8, 0.35, 0.85 if inside else 0.6))
	ui.draw_rect(Rect2(x0 + 1, zy, W - 2, 1), Color(0.75, 1.0, 0.7))
	ui.draw_rect(Rect2(x0 + 1, zy + H * zone_h - 1, W - 2, 1), Color(0.18, 0.5, 0.2))
	# the fish: its own icon
	var icon: int = int(ItemData.ITEMS[fish]["icon"]) if ItemData.ITEMS.has(fish) else 0
	var ih: float = main.items_tex.get_height()
	var fy := y0 + H * (1.0 - fish_y) - 8.0
	ui.draw_texture_rect_region(main.items_tex, Rect2(x0 + W * 0.5 - 8.0, fy, 16, 16), Rect2(icon * ih, 0, ih, ih))
	# the meter: fills green, turns amber when low
	var mx := x0 + W + 5.0
	ui.draw_rect(Rect2(mx, y0, 6, H), dark)
	var mh := H * clampf(meter, 0.0, 1.0)
	var mc := Color(0.4, 0.85, 0.35) if meter > 0.35 else Color(0.95, 0.65, 0.2)
	ui.draw_rect(Rect2(mx + 1, y0 + H - mh, 4, mh), mc)

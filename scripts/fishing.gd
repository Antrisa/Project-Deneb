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
# What's on the line stays hidden (a shadow, "???") until it's landed. Now and then it's junk, or a treasure chest
# that opens for a little loot (TREASURE, LOOT).
# Which fish depends on the water (WATERS, FISH), the hour (some only bite at night) and, at the underground lake,
# how deep the float lands. Each fish's fight is its "fish" value in item_data.gd (1 lazy .. 5 wild).
# Moro buys every fish; Bram and Moro sell rods and bait (shop_data.gd).

const TILE := 16
const WATER := "Y"                     # the floor letter for water (map_data.gd)
const WATERS := {"agri": "pond", "east": "pond", "lake": "lake", "tidelight": "stream", "timber": "stream",
	"upperlake": "upper", "springfarm": "stream"}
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
# Treasure (Zachary, 30 Nov: "it could also be trash, or treasure chest"): now and then a chest is on the line
# instead of a fish. It fights like a middling fish; land it and it opens for what's in LOOT, plus a little scrip.
const TREASURE := "treasure_chest"
const TREASURE_CHANCE := 0.05
const TREASURE_FIGHT := 3
const CODEX_TREASURE := 0.35
# [item, fewest, most, weight]: two different draws a chest
const LOOT := [["bait", 5, 10, 30.0], ["copper_ore", 3, 6, 20.0], ["iron_ore", 3, 6, 18.0], ["quartz", 1, 3, 15.0],
	["geode", 1, 2, 14.0], ["gold_ore", 2, 4, 8.0], ["moon_opal", 1, 1, 5.0], ["fire_opal", 1, 1, 3.0],
	["void_sapphire", 1, 1, 2.0], ["gloam_pearl", 1, 1, 1.5]]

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
const STRANDS := 3                     # reds you can afford: the line has three strands (four on the crystal rod)
# The rods (Zachary, 30 Nov: "morro sells better poles and bait"): [green zone x, hand speed x, strands]. Zaas
# gives you the plain one; Moro sells the others at his stream bar.
const RODS := {"fishing_rod": [1.0, 1.0, 3], "duskwood_rod": [1.25, 0.92, 3], "crystal_rod": [1.5, 0.85, 4]}
# The baits, best first: [item, wait x, rare fish weight x, junk chance x]. One is used a cast.
const BAITS := [["glow_bait", 0.5, 2.0, 0.5], ["bait", 0.5, 1.0, 1.0]]
# Zaas's 8, the Deep-Sea Sonar Lure (10 Dec): with the float out in deep water, bites come sooner and the deep
# water's own fish (the lantern-eel, the king crab, the coelacanth) come up two and a half times as often.
const SONAR_WAIT := 0.7
const SONAR_DEEP := 2.5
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
var max_strands := STRANDS
var rod := "fishing_rod"               # the rod you cast with
var bait_used: Array = []              # the BAITS row used on this cast, or []
var press_cool := 0.0
var flash := 0.0                       # the ring lights up after a press
var flash_col := Color.WHITE
var hop := 0.0                         # the fish jumps when you land a green
var shake := 0.0                       # the window jolts when you hit red
var end_t := 0.0                       # the window stays up a moment after: "CAUGHT!" or "IT GOT AWAY"
var end_text := ""

var ui_layer: CanvasLayer
var derby_ui: Node2D                   # the Fishing Derby's clock and score, top of the screen (30 Nov)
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
	derby_ui = Node2D.new()
	ui_layer.add_child(derby_ui)
	derby_ui.draw.connect(_draw_derby)
	derby_ui.visible = false


func active() -> bool:
	return state != IDLE


func stop() -> void:
	state = IDLE
	end_t = 0.0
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
	var held: String = main.slots[main.selected] if main.selected >= 0 and main.selected < main.slots.size() else ""
	rod = held if RODS.has(held) else "fishing_rod"
	bait_used = []
	for b in BAITS:
		if main._count(str(b[0])) > 0:
			main._give(str(b[0]), -1)
			bait_used = b
			break
	var baited: bool = not bait_used.is_empty()
	water = WATERS[main.current_area]
	var tile: Vector2i = spot
	deep = _water_around(tile) >= 22
	float_at = Vector2(tile.x * TILE + TILE / 2.0, tile.y * TILE + TILE / 2.0)
	cast_from = _rod_tip()
	main.player.face(float_at)
	state = CAST
	t = 0.0
	wait = randf_range(4.0, 13.0) * (float(bait_used[1]) if baited else 1.0)
	if deep and main._flag("perk_deep_sea_sonar_lure"):
		wait *= SONAR_WAIT              # Zaas's 8: the sonar lure calls the deep fish up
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
	derby_ui.visible = bool(main.derby_on)
	if derby_ui.visible:
		derby_ui.queue_redraw()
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
		if end_t > 0.0:
			end_t -= delta
			hop = maxf(0.0, hop - delta)
			ui.queue_redraw()
			if end_t <= 0.0:
				stop()
				return
		else:
			_reel(delta)
	queue_redraw()


func _bite() -> void:
	state = BITE
	t = 0.0
	fish = _pick_fish()
	var info: Dictionary = ItemData.ITEMS.get(fish, {})
	fight = TREASURE_FIGHT if fish == TREASURE else int(info.get("fish", 1))
	main.sfx("fish_bite")
	main.player.show_emote(&"surprise")
	ripples.append([float_at, 0.0])


func _pick_fish() -> String:
	if randf() < TREASURE_CHANCE * (3.0 if main.has_perk("treasure_hunter") else 1.0) * (1.0 + main.ring_bonus("treasure")):
		return TREASURE
	if randf() < JUNK_CHANCE * (float(bait_used[3]) if not bait_used.is_empty() else 1.0):
		return JUNK[water]
	var rare_x: float = float(bait_used[2]) if not bait_used.is_empty() else 1.0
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
		var wt: float = float(f[1]) * (rare_x if int(ItemData.ITEMS[f[0]].get("fish", 1)) >= 4 else 1.0)
		if when == "deep" and main._flag("perk_deep_sea_sonar_lure"):
			wt *= SONAR_DEEP
		pool.append([f[0], wt, f[2]])
		total += wt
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
		if hit and press_cool <= 0.0 and end_t <= 0.0:
			_press()
	return true


func _start_reel() -> void:
	state = REEL
	t = 0.0
	var d: Array = DIAL[clampi(fight, 1, 5)]
	var gear: Array = RODS.get(rod, RODS["fishing_rod"])
	var skill: float = 1.0 + main.skill_level("fishing") * 0.03     # the Fishing skill (skill_data.gd)
	skill += (0.10 if main.has_perk("steady_rod") else 0.0) + (0.10 if main.has_perk("patient") else 0.0) + main.ring_bonus("fish")
	greens_needed = int(d[0])
	green_w = float(d[1]) * float(gear[0]) * skill
	yellow_w = float(d[2]) * float(gear[0]) * skill
	hand_speed = float(d[3]) * float(gear[1])
	max_strands = int(gear[2])
	hand = 0.0
	hand_dir = 1.0
	greens = 0
	strands = max_strands
	press_cool = 0.3
	flash = 0.0
	hop = 0.0
	shake = 0.0
	end_t = 0.0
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
	hop = maxf(0.0, hop - delta)
	shake = maxf(0.0, shake - delta)
	ui.queue_redraw()


func _press() -> void:
	press_cool = PRESS_GAP
	flash = 0.25
	var off := _off_green()
	if off <= green_w * 0.5:
		greens += 1
		hop = 0.3
		flash_col = Color(0.55, 1.0, 0.5)
		main.sfx("fish_reel", 1.0 + greens * 0.05, -6.0)
		main.sfx("dial_hit", 1.0 + (greens - 1) * 0.06)       # a green: a ding, a step higher each time (30 Nov)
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
		shake = 0.2
		flash_col = Color(1.0, 0.35, 0.3)
		main.sfx("fish_strain", randf_range(0.95, 1.05), -5.0)
		main.sfx("line_snap", randf_range(0.95, 1.05))        # a strand goes (30 Nov)
		if strands <= 0:
			main.sfx("fish_escape")
			main._toast("The line snapped. It got away.")
			end_t = 0.9
			end_text = "IT GOT AWAY"


func _caught() -> void:
	hop = 0.45
	end_t = 0.9
	if fish == TREASURE:
		main.add_skill_xp("fishing", 20)
		_open_treasure()
		return
	main.add_skill_xp("fishing", 6 + fight * 6 if ItemData.ITEMS[fish].has("fish") else 3)
	if ItemData.ITEMS[fish].has("fish"):
		main.derby_catch(fight)                  # the Fishing Derby, if it's on
	var first: bool = int(main.fish_caught.get(fish, 0)) == 0 and ItemData.ITEMS[fish].has("fish")
	main.fish_caught[fish] = int(main.fish_caught.get(fish, 0)) + 1
	var got: String = fish
	if ItemData.ITEMS[fish].has("fish"):    # silver and gold fish: fishing skill raises the odds
		got = ItemData.with_quality(fish, main.roll_quality(main.skill_level("fishing")))
	main._give(got, 1)
	if main.has_perk("netter") and ItemData.ITEMS[fish].has("fish") and randf() < 0.25:
		main._give(got, 1)                  # the Fishing perk Netter: two on the line
		main.fish_caught[fish] = int(main.fish_caught[fish]) + 1
	main.sfx("fish_catch" if ItemData.ITEMS[fish].has("fish") else "fish_junk")     # junk gets its own shrug (30 Nov)
	main.sfx("fish_splash", 1.0, -4.0)
	main._pop_item(got, main.player.position + Vector2(0, -30))
	var nm: String = main._item_name(got)
	if first:
		main._toast("A new fish! %s." % nm)
	elif ItemData.ITEMS[fish].has("fish"):
		main._toast("You caught a %s." % nm.to_lower())
	else:
		main._toast("Just some %s." % nm.to_lower())
	end_text = "CAUGHT!" if ItemData.ITEMS[fish].has("fish") else "JUST JUNK"


# A chest on the line: two different things from LOOT and a little scrip, popped over your head.
func _open_treasure() -> void:
	main.sfx("fish_treasure")
	var pool: Array = LOOT.duplicate()
	var got: Array = []
	for n in 2:
		var total := 0.0
		for e in pool:
			total += float(e[3])
		var r := randf() * total
		for e in pool:
			r -= float(e[3])
			if r <= 0.0:
				if ItemData.ITEMS.has(str(e[0])):
					var count := randi_range(int(e[1]), int(e[2]))
					main._give(str(e[0]), count)
					got.append("%d %s" % [count, main._item_name(str(e[0])).to_lower()])
				pool.erase(e)
				break
	var scrip := randi_range(4, 16) * 10
	main._money(scrip, "Fishing")
	main._pop_item(TREASURE, main.player.position + Vector2(0, -30))
	main._toast("Treasure! %s and %d scrip." % [" and ".join(got), scrip])
	main._codex_chance("fishing", CODEX_TREASURE, main.player.position)     # a lore codex, sometimes (10 Dec)
	end_text = "TREASURE!"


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
# the minigame"), styled like the rest of the Terran datapad ("make it fit the UI of the rest of game"): an ivory
# plate in a copper frame with 45-degree corners, the fish's name (or ??? until you've caught one) and the line's
# three strands along the top, and a dark scope screen with corner brackets holding the dial. The greens to go sit
# along the bottom. To make it cute: the fish bobs and breathes bubbles, hops and sparkles when you land a green,
# the window jolts on a red, and it stays up a moment to say CAUGHT! or IT GOT AWAY. It grows in over a fifth of a
# second. Circles by Zachary's request: the dial is the one place the game draws them.
const PANEL := Vector2(112, 134)
const COPPER_DARK := Color("#7a3f24")
const COPPER := Color("#c66d3c")
const COPPER_LIT := Color("#eaa673")
const PLATE := Color("#f2efe7")
const PLATE_RULE := Color("#cbc7ba")
const INK := Color("#373b36")
const OCHRE := Color("#a45736")
const TEAL := Color("#69877d")
const MUTED := Color("#595e55")
const SCREEN := Color("#4b574d")
const SCREEN_DOT := Color("#5d6a5f")
const RING_RED := Color("#c3554a")
const RING_YELLOW := Color("#d8aa3f")
const RING_GREEN := Color("#7cb663")
const NEEDLE := Color("#ac5c36")
const Pad = preload("res://datapad/art.gd")


func _octagon(c: Vector2, half: Vector2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-half.x + cut, -half.y), c + Vector2(half.x - cut, -half.y),
		c + Vector2(half.x, -half.y + cut), c + Vector2(half.x, half.y - cut), c + Vector2(half.x - cut, half.y),
		c + Vector2(-half.x + cut, half.y), c + Vector2(-half.x, half.y - cut), c + Vector2(-half.x, -half.y + cut)])


# The datapad's own small pixel font (datapad/art/f_micro.png), upper case. Returns the text's width.
func _micro(at: Vector2, text: String, col: Color, measure_only := false) -> float:
	var f: Dictionary = Pad.FONTS["micro"]
	var atlas: Texture2D = Pad.TEXTURES["f_micro"]
	var x := at.x
	for i in text.length():
		var idx := clampi(text.unicode_at(i) - 32, 0, 94)
		if idx != 0 and not measure_only:
			var area := Rect2((idx % 16) * int(f.cw), floori(idx / 16.0) * int(f.ch), int(f.cw), int(f.ch))
			ui.draw_texture_rect_region(atlas, Rect2(x, at.y, int(f.cw), int(f.ch)), area, col)
		x += int(f.advance[idx])
	return x - at.x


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
	var jolt := Vector2(roundf(sin(shake * 90.0) * 2.0), 0) if shake > 0.0 else Vector2.ZERO
	ui.draw_set_transform(_panel_centre() + jolt, 0.0, Vector2(k, k))
	var half := PANEL * 0.5
	# the plate: copper frame (dark edge, copper, a lit inner line), ivory inside, a thin rule, a tab on top
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half + Vector2(1, 1), 8.0), COPPER_DARK)
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half, 7.0), COPPER)
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half - Vector2(2, 2), 6.0), COPPER_LIT)
	ui.draw_colored_polygon(_octagon(Vector2.ZERO, half - Vector2(3, 3), 5.0), PLATE)
	ui.draw_rect(Rect2(-14, -half.y - 1, 28, 2), COPPER_LIT)
	ui.draw_rect(Rect2(half.x - 30, half.y - 6, 16, 1), PLATE_RULE)
	# header: ??? until it's landed, then its name, and the line's three strands
	# what's on the line stays a mystery until it's landed (Zachary, 30 Nov: "dont tell what fish it is before you
	# catch it"): a shadow in the middle and ??? on top, then the real thing and its name
	var landed: bool = end_t > 0.0 and end_text != "IT GOT AWAY"
	var name_text: String = main._item_name(fish).to_upper() if landed else "???"
	while name_text.length() > 4 and _micro(Vector2.ZERO, name_text, INK, true) > PANEL.x - 40.0:
		name_text = name_text.substr(0, name_text.length() - 2) + "."     # long names lose their tail
	_micro(Vector2(-half.x + 8, -half.y + 4), name_text, OCHRE)
	for i in max_strands:
		var sx := half.x - 9.0 - (max_strands - i) * 7.0
		var ok := i < strands
		ui.draw_rect(Rect2(sx, -half.y + 9, 5, 2), TEAL if ok else PLATE_RULE)
		if ok:
			ui.draw_rect(Rect2(sx, -half.y + 8, 5, 1), Color("#9fbcae"))
	# the scope screen: dark, a dot grid, ivory corner brackets
	var scr := Rect2(-half.x + 7, -half.y + 20, PANEL.x - 14, PANEL.y - 42)
	ui.draw_rect(scr.grow(1), PLATE_RULE)
	ui.draw_rect(scr, SCREEN)
	var gx := scr.position.x + 3.0
	while gx < scr.end.x:
		var gy := scr.position.y + 3.0
		while gy < scr.end.y:
			ui.draw_rect(Rect2(gx, gy, 1, 1), SCREEN_DOT)
			gy += 5.0
		gx += 5.0
	var l := scr.position.x + 2.0
	var r := scr.end.x - 3.0
	var tp := scr.position.y + 2.0
	var bt := scr.end.y - 3.0
	for hz in [Rect2(l, tp, 4, 1), Rect2(r - 3, tp, 4, 1), Rect2(l, bt, 4, 1), Rect2(r - 3, bt, 4, 1),
			Rect2(l, tp, 1, 4), Rect2(r, tp, 1, 4), Rect2(l, bt - 3, 1, 4), Rect2(r, bt - 3, 1, 4)]:
		ui.draw_rect(hz, PLATE)
	# the dial
	var c := scr.get_center()
	var R := 31.0                              # the ring's middle radius
	var W := 9.0                               # its width
	ui.draw_circle(c, R + W * 0.5 + 2.0, Color("#2e3530"))
	ui.draw_arc(c, R, 0.0, TAU, 96, RING_RED, W, true)
	_arc(c, R, W, green_at, green_w + yellow_w * 2.0, RING_YELLOW)
	_arc(c, R, W, green_at, green_w, RING_GREEN)
	_arc(c, R + W * 0.5 - 1.0, 2.0, green_at, green_w - 2.0, Color("#b9e39a"))   # a lit edge on the green
	if flash > 0.0:                            # the ring lights up in the colour you hit
		ui.draw_arc(c, R + W * 0.5 + 1.0, 0.0, TAU, 96, Color(flash_col, flash / 0.25), 2.0, true)
	ui.draw_circle(c, R - W * 0.5, Color("#2e3530"))
	ui.draw_circle(c, R - W * 0.5 - 1.0, Color("#3f5a5e"))
	# the fish: bobbing, hopping when you land a green, a few bubbles rising off it
	var bob_y := roundf(sin(t * 4.0) * 1.0) - roundf(sin(clampf(hop / 0.3, 0.0, 1.0) * PI) * 5.0)
	var shown: String = fish if landed else "moon_carp"
	var icon: int = int(ItemData.ITEMS[shown]["icon"]) if ItemData.ITEMS.has(shown) else 0
	var ih: float = main.items_tex.get_height()
	var tint := Color.WHITE if landed else Color(0.13, 0.2, 0.22, 0.9)     # unlanded: just a dark shape under the water
	ui.draw_texture_rect_region(main.items_tex, Rect2(c.x - 11.0, c.y - 12.0 + bob_y, 22, 22), Rect2(icon * ih, 0, ih, ih), tint)
	for b in 3:
		var life := fmod(t * 0.9 + b * 0.33, 1.0)
		var bx := c.x + 6.0 + b * 3.0 - roundf(sin(life * 6.0 + b) * 1.5)
		var by := c.y - 8.0 - life * 16.0
		ui.draw_rect(Rect2(roundf(bx), roundf(by), 2 if b != 1 else 1, 2 if b != 1 else 1), Color(0.85, 0.95, 1.0, 1.0 - life))
	if hop > 0.0:                              # a sparkle when you land a green
		var sp := 9.0 + (0.3 - minf(hop, 0.3)) * 20.0
		for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at: Vector2 = c + Vector2(0, -2) + d * sp
			ui.draw_rect(Rect2(at.x - 1, at.y, 3, 1), PLATE)
			ui.draw_rect(Rect2(at.x, at.y - 1, 1, 3), PLATE)
	# the needle: from the hub out past the ring, copper with an ivory tip, on a little round hub
	if end_t <= 0.0:
		var a := deg_to_rad(hand - 90.0)
		var dir := Vector2(cos(a), sin(a))
		ui.draw_line(c + dir * (R - W * 0.5 - 3.0), c + dir * (R + W * 0.5 + 2.0), Color("#2e3530"), 5.0, true)
		ui.draw_line(c + dir * (R - W * 0.5 - 2.0), c + dir * (R + W * 0.5 + 1.0), NEEDLE, 3.0, true)
		ui.draw_line(c + dir * (R + W * 0.5 - 2.0), c + dir * (R + W * 0.5 + 1.0), PLATE, 3.0, true)
	# greens to go, along the bottom: chamfered pips, teal once landed
	var pw := 7.0
	var px := -(greens_needed * (pw + 3.0) - 3.0) * 0.5
	var py := half.y - 17.0
	for i in greens_needed:
		var at := Vector2(px + i * (pw + 3.0) + pw * 0.5, py + pw * 0.5)
		var got := i < greens
		ui.draw_colored_polygon(_octagon(at, Vector2(pw * 0.5 + 1, pw * 0.5 + 1), 2.0), COPPER_DARK if got else PLATE_RULE)
		ui.draw_colored_polygon(_octagon(at, Vector2(pw * 0.5, pw * 0.5), 2.0), TEAL if got else Color("#e4e1d6"))
		if got:
			ui.draw_rect(Rect2(at.x - 2, at.y - 2, 2, 1), Color("#b7d1c5"))
	# the end: a banner across the screen
	if end_t > 0.0 and end_text != "":
		var w := _micro(Vector2.ZERO, end_text, INK, true)
		var caught := end_text in ["CAUGHT!", "TREASURE!"]
		var band := Rect2(scr.position.x, c.y + 18.0, scr.size.x, 13)
		ui.draw_rect(band, COPPER_DARK)
		ui.draw_rect(band.grow(-1), COPPER if caught else Color("#7d756a"))
		_micro(Vector2(roundf(c.x - w * 0.5), band.position.y + 1), end_text, PLATE)
	ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# The Fishing Derby's plate, top middle of the screen: time left, fish landed, points. Co-op (2 Dec): a line
# under yours for each partner's points, and "RODS UP" once your time is done and you're waiting on theirs.
# The derby's board (9 Dec): the clock, then everyone fishing it, best first, their points climbing as they land
# fish. Your row is teal, your partner's ink, the rivals' grey; a row lights ochre for a moment when it goes up.
func _draw_derby() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var rows: Array = main.derby_board_rows()
	var half := Vector2(74, (17 + 11 * rows.size()) / 2.0)
	var c := Vector2(roundf(vs.x * 0.5), 11.0 + half.y)
	derby_ui.draw_colored_polygon(_octagon(c, half + Vector2(1, 1), 6.0), COPPER_DARK)
	derby_ui.draw_colored_polygon(_octagon(c, half, 5.0), COPPER)
	derby_ui.draw_colored_polygon(_octagon(c, half - Vector2(2, 2), 4.0), PLATE)
	var left: int = ceili(float(main.derby_left))
	var clock := "%d:%02d" % [left / 60, left % 60]
	var x0: float = c.x - half.x + 7
	var x1: float = c.x + half.x - 7
	var y0: float = c.y - half.y
	_micro_on(derby_ui, Vector2(x0, y0 + 1), "RODS UP" if bool(main.derby_done) else "FISHING DERBY", OCHRE)
	_micro_on(derby_ui, Vector2(x1 - 5 * clock.length(), y0 + 1), clock, RING_RED if left <= 15 else INK)
	derby_ui.draw_rect(Rect2(x0, y0 + 13, x1 - x0, 1), PLATE_RULE)
	for i in rows.size():
		var r: Array = rows[i]
		var y: float = y0 + 15 + 11 * i
		var col: Color = OCHRE if bool(r[4]) else (TEAL if str(r[3]) == "you" else (INK if str(r[3]) == "partner" else MUTED))
		if bool(r[4]):
			derby_ui.draw_rect(Rect2(x0 - 3, y + 1, x1 - x0 + 6, 10), Color(OCHRE, 0.14))
		var pts := str(int(r[1]))
		var fish := "%d FISH" % int(r[2])
		_micro_on(derby_ui, Vector2(x0, y), "%d" % (i + 1), col)
		_micro_on(derby_ui, Vector2(x0 + 9, y), str(r[0]).to_upper().left(10), col)
		_micro_on(derby_ui, Vector2(x1 - 30 - 5 * fish.length(), y), fish, col)
		_micro_on(derby_ui, Vector2(x1 - 5 * pts.length(), y), pts, col)


func _micro_on(node: CanvasItem, at: Vector2, text: String, col: Color) -> void:
	var f: Dictionary = Pad.FONTS["micro"]
	var atlas: Texture2D = Pad.TEXTURES["f_micro"]
	var x := at.x
	for i in text.length():
		var idx := clampi(text.unicode_at(i) - 32, 0, 94)
		if idx != 0:
			var area := Rect2((idx % 16) * int(f.cw), floori(idx / 16.0) * int(f.ch), int(f.cw), int(f.ch))
			node.draw_texture_rect_region(atlas, Rect2(x, at.y, int(f.cw), int(f.ch)), area, col)
		x += int(f.advance[idx])


# One coloured stretch of the ring, centred on at (degrees clockwise from twelve), span degrees wide.
func _arc(c: Vector2, r: float, w: float, at: float, span: float, col: Color) -> void:
	var a0 := deg_to_rad(at - span * 0.5 - 90.0)
	var a1 := deg_to_rad(at + span * 0.5 - 90.0)
	ui.draw_arc(c, r, a0, a1, maxi(4, int(span / 4.0)), col, w, true)

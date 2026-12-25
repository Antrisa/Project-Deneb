extends SceneTree
# Check what a player can repeatedly buy, cook, refine and resell. Costs
# include whole batches (including any extra inputs) and the cheaper of
# all vendors. Limited, daily rewards and grown crops require real play.

const I := preload("res://scripts/item_data.gd")
const S := preload("res://scripts/shop_data.gd")
const RECIPES := [I.FURNACE, I.FERMENTER, I.PRESERVER, I.DEHYDRATOR, I.SYNTHESIZER]
const UP := Vector2i.UP


class Farm:
	extends "res://scripts/main.gd"
	var target := Vector2i(44, 19)

	func _start_fullscreen() -> void:
		pass

	func farm_target() -> Vector2i:
		return target


var game
var market := {}
var cost := {}
var best := {}
var checks := 0
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(detail)


func catalog(rows: Array) -> void:
	for row in rows:
		var item := str(row[0])
		if item.contains(":") or str(row[2]) == "later":
			continue
		check(I.ITEMS.has(item), "Shop item " + item)
		market[item] = mini(int(row[1]), market.get(item, 100000000))


func quote(id: String, needs: Dictionary, n := 1) -> bool:
	var bill := 0.0
	for key in needs:
		var least := INF
		for grade in S.pool_ids(key):
			least = minf(least, cost.get(grade, INF))
		bill += least * int(needs[key])
	if bill / n >= float(cost.get(id, INF)) - 0.0001:
		return false
	cost[id] = bill / n
	return true


func check_market() -> void:
	for rows in S.STOCK.values():
		catalog(rows)
	for tabs in S.EXTRA_TABS.values():
		for tab in tabs:
			catalog(tab[1])
	catalog(S.KIOSK_CRATE)
	catalog(S.KIOSK_TRAVEL)
	cost = market.duplicate()
	# Buy ore, smelt a bar, use it to make another item, and so on.
	var changed := true
	var runs := 0
	while changed and runs < I.ITEMS.size():
		changed = false
		for r in I.RECIPES + S.COOKING:
			if quote(r.makes, r.needs, int(r.get("n", 1))):
				changed = true
		for table in RECIPES:
			for item in table:
				var spec: Dictionary = table[item]
				var needs := {item: spec.n}
				for extra in spec.get("also", {}):
					needs[extra] = int(needs.get(extra, 0)) + int(spec.also[extra])
				if quote(spec.makes, needs):
					changed = true
		runs += 1
	check(not changed, "Costs settle")
	check(
		cost.has("grilled_fish") and cost.has("croissant") and cost.has("steel_bar"),
		"Shop, kitchen and mill included"
	)
	# Try each side of the shipping perk choices. Use the actual crate
	# rather than maintaining another copy of the bonus and rounding rules.
	game.story_flags["perk_green_thumb"] = true
	game.shops.wearing = {"ring1": "armalcolite_ring", "ring2": "armalcolite_ring"}
	for crops in ["artisan", "merchant"]:
		for mining in [["prospector", "smith"], ["geologist", "gemologist"]]:
			for woods in [["gatherer", "botanist"], ["forester", "woodworker"]]:
				game.skill_perks = {
					"farming": ["grower", crops],
					"mining": mining,
					"foraging": woods,
					"fishing": ["fisher", "angler"]
				}
				for item in cost:
					best[item] = maxi(best.get(item, 0), game.ship_each(item))
	for item in cost:
		check(
			best[item] < cost[item],
			"Retail loop for %s, buy for %.2f and ship for %d" % [item, cost[item], best[item]]
		)
	game.story_flags.erase("perk_green_thumb")
	game.shops.wearing = {}
	game.skill_perks = {}
	for item in ["iron_ore", "copper_ore"]:
		var spec: Dictionary = I.FURNACE[item]
		check(market[item] * spec.n < market[spec.makes], "Smelting saves money on " + item)
	var notes: Dictionary = game.board.Data.QUESTS
	for id in notes:
		var worth := 0
		for item in notes[id].get("needs", {}):
			worth += S.value(item) * int(notes[id].needs[item])
		check(game.board.pay(id) > worth, "Board bonus " + id)
	print(
		"Checked ",
		market.size(),
		" retail lines, ",
		cost.size(),
		" supplies and products, eight shipping builds"
	)


func check_field() -> void:
	for seed_item in market:
		var seed_info: Dictionary = I.ITEMS[seed_item]
		if seed_info.get("use", "") != "plant":
			continue
		var crop: Dictionary = game.CROPS[seed_info.crop]
		var harvests := 1 + (27 - int(crop.days)) / int(crop.regrow) if crop.regrow else 1
		check(
			S.value(crop.item) * harvests > int(market[seed_item]),
			"Can earn back seed within a season " + seed_item
		)
	for table in RECIPES:
		for raw in table:
			var output: Dictionary = table[raw]
			var input := S.value(raw) * int(output.n)
			for other in output.get("also", {}):
				input += S.value(other) * int(output.also[other])
			check(S.value(output.makes) > input, "Plain raw materials lose value in " + output.makes)
	var p: Vector2i = game.target
	game._go_to("agri", p - UP, false)
	game.player.position = game._feet(p - UP)
	game.can_water = 1
	game.energy = 9
	game.farm[p] = {"crop": "", "watered": game.day}
	game.farm[p + UP] = {"crop": "", "watered": -1, "sprinkler": true}
	game.farm[p + 2 * UP] = {"crop": "", "watered": -1}
	game._farm_use("water", "titanium_can")
	check(
		game.farm[p + 2 * UP].watered == game.day and game.can_water == 0 and game.energy == 8,
		"One last pour reaches the dry end of the row"
	)
	check(game.farm[p + UP].watered == -1, "Never water a sprinkler")
	game.can_water = 7
	game.swing_cd = 0.0
	game._farm_use("water", "titanium_can")
	check(game.can_water == 7 and game.energy == 8, "No charge for a second pass")
	game.swing_cd = 0.0
	game._farm_use("hoe", "titanium_hoe")
	check(game.energy == 8, "No charge for working an already dug row")
	game.farm[p + Vector2i.LEFT] = {"crop": "", "watered": -1, "bed": true}
	game.farm[p + Vector2i.RIGHT] = {"crop": "", "watered": -1}
	game.swing_cd = 0.0
	game._farm_use("water", "precursor_can")
	check(game.can_water == 6 and game.energy == 7, "One dry tile in a square")
	check(
		game.farm[p + Vector2i.LEFT].watered == -1 and game.farm[p + Vector2i.RIGHT].watered == game.day,
		"Keep hydro beds automatic"
	)
	for recipe in I.RECIPES:
		if recipe.makes == "flour":
			game._give("moon_wheat", 1)
			game._give("moon_wheat_gold", 1)
			check(game.craft(I.RECIPES.find(recipe)), "Mill wheat")
	check(
		game._own("flour") == 1 and game._own("moon_wheat_gold") == 1 and game._own("moon_wheat") == 0,
		"Mill spends plain wheat first"
	)


func run() -> void:
	game = Farm.new()
	game.save_path = "user://economy_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	check_market()
	check_field()
	game.queue_free()
	for i in 8:
		await process_frame
	print("Economy, ", checks, " checks, ", errors, " failures")
	quit(0 if errors == 0 else 1)

extends SceneTree
# Two seasons from the actual welcome gifts. Let the game price every
# trade, consume the materials, pay the crate, grow the crops and save.
# Fast-forward travel, shop hours, tool cooldowns and smelting waits.
# Choose adjacent targets instead of reading the operating system cursor.
# No currency, resources, skills, unlock flags or recipes granted here.


class Farmer:
	extends "res://scripts/main.gd"
	var aim := Vector2i(52, 19)

	func farm_target() -> Vector2i:
		return aim

	func _start_fullscreen() -> void:
		pass


const I := preload("res://scripts/item_data.gd")
const S := preload("res://scripts/shop_data.gd")
var g
var sprinkler_at := Vector2i(46, 19)
var submitted := false
var placed_irrigation := false
var workshop := ""
var jars := ""
var jarred := 0
var ground := 0
var planted_orchard := false
var fruit := 0
var furnaces: Array = []
var field: Array = []
var errors := 0
var checks := 0
var first_hat_day := -1
var harvest_count := 0
var path := "user://journey_%d.cfg" % Time.get_ticks_usec()


func _initialize() -> void:
	route.call_deferred()


func check(ok: bool, desc: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		if errors < 12:
			push_error("Day " + str(g.day) + " " + desc)
	return ok


func visit(id: String, tile: Vector2i) -> void:
	g._go_to(id, tile, false)


func begin() -> void:
	g = Farmer.new()
	g.night_events.enabled = false     # no surprises in a count of days
	g.name = "Main"
	g.save_path = path
	root.add_child(g)
	await process_frame
	for m in [g.title, g.creator]:
		m.open = false
		m.visible = false
	g.creator.first_time = false
	g.me.sleeping = false
	g.welcomed = false
	seed(912)
	visit("agri", Vector2i(59, 57))
	for f in 60:
		if g.cutscene.running:
			break
		await process_frame
	check(g.cutscene.running, "Bram and Jasper")
	var until := Time.get_ticks_msec() + 40000
	while g.cutscene.running and Time.get_ticks_msec() < until:
		if g.dialogue.active:
			g.dialogue.advance()
			g.dialogue.advance()
		await process_frame
	check(
		g.welcomed and g._own("crater_potato_seeds") == 15 and g._own("moon_wheat_seeds") == 10,
		"Starter seeds"
	)
	await story()
	g.set_process(false)
	g.player.set_process(false)
	seed(9233)
	print(
		"Welcome ",
		g.day,
		" ",
		g.minutes,
		" ",
		g.energy,
		" ",
		g.credits,
		" ",
		g.items,
		" field ",
		g.farm_field()
	)


func finish() -> void:
	g.queue_free()
	for i in 10:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Two seasons, ", checks, " checks, ", errors, " failures")
	quit(1 if errors else 0)


func crystal() -> void:
	show_area("sanctum", Vector2i(24, 10))
	check(g._custodian_here() == "sovereign", "At Sovereign")
	g._custodian_crystal("sovereign")
	close_talk()
	g.datapad.open_page("HUD")


func story() -> void:
	for scene in [
		["station_history", "main", Vector2i(115, 102)], ["custodians_wake", "museum", Vector2i(59, 21)]
	]:
		visit(scene[1], scene[2])
		for f in 90:
			if g.cutscene.running:
				break
			await process_frame
		if not check(g.cutscene.running, "Found scene " + scene[0]):
			return
		var elapsed := Time.get_ticks_msec()
		while g.cutscene.running and Time.get_ticks_msec() - elapsed < 40000:
			if g.dialogue.active:
				g.dialogue.advance()
				g.dialogue.advance()
			await process_frame
		check(g.events_seen.has(scene[0]), "Completed " + scene[0])
	check(g.custodians_found.has("sovereign"), "Told about Sovereign")
	visit("agri", Vector2i(42, 20))


func install(id: String, tile: Vector2i) -> String:
	show_area("agri", tile + Vector2i.UP)
	g.player.position = g._feet(tile + Vector2i.UP)
	g.aim = tile
	if not hold(id):
		return ""
	var why: String = g.place_blocked(id, tile)
	if not check(why == "", "Place " + id + " " + str(tile) + " " + why):
		return ""
	g._build(id)
	var key := "agri:%d:%d" % [tile.x, tile.y]
	if not check(g.placed_nodes.has(key), "Installed " + id):
		return ""
	return key


func equip_farm() -> void:
	if (
		not submitted
		and g.day >= 15
		and g.credits >= 550
		and g._count("copper_bar") >= 11
		and g._count("iron_bar") >= 6
	):
		check(buy("Tikka", "silica_sand", 15) and buy("Rusk", "ice", 10), "Buy supplies for the Sovereign")
		crystal()
		check(g.bundles_due.has("sovereign/soil") and not g._flag("sprinklers"), "Nightly unlock pending")
		submitted = true
		mark("Mineral soil donation")
	elif submitted and not placed_irrigation:
		check(g._flag("sprinklers"), "Sprinkler recipe learned overnight")
		if make("coil_wire") and make("sprinkler"):
			show_area("agri", sprinkler_at + Vector2i.DOWN)
			use(sprinkler_at, "sprinkler")
			check(g.farm.get(sprinkler_at, {}).get("sprinkler", false), "Sprinkler placed")
			mark("Installed irrigation")
			placed_irrigation = true
		else:
			check(false, "Unlocked copper sprinkler")
	elif placed_irrigation:
		check(g.farm[sprinkler_at + Vector2i.LEFT].watered == g.day, "Watered by sprinkler")
	if placed_irrigation and workshop == "" and g.credits >= 230:
		smelt("stone", 2)
		check(make("manufacturing_hub"), "Home workshop")
		workshop = install("manufacturing_hub", Vector2i(24, 62))
		if workshop != "":
			mark("Placed a manufacturing hub")
	if workshop != "" and jars == "" and g.credits >= 200:
		buy("Tikka", "silica_sand", 9)
		smelt("silica_sand", 3)
		visit("agri", Vector2i(23, 63))
		arrive(g.placed_nodes[workshop].thing)
		check(g.nearby_stations().has("Manufacturing Hub"), "Reach workshop")
		for i in I.RECIPES.size():
			if I.RECIPES[i].makes == "preserve_jars":
				check(g.craft(i), "Manufacture preserving equipment")
		jars = install("preserve_jars", Vector2i(28, 62))
		if jars != "":
			mark("Added preserve jars")


func pantry() -> void:
	if g.day >= 19 and g._own("moon_wheat") >= 2 and ground < 4:
		check(make("flour", 2), "Fresh flour")
		ground += 2
		g.ship_slot(g.slots.find("flour"))
	if jars != "":
		show_area("agri", Vector2i(27, 63))
		var t: Dictionary = g.placed_nodes[jars].thing
		arrive(t)
		if g.machines.has(jars) and g.clock_now() >= g.machines[jars].ready:
			var done: String = g.machines[jars].makes
			g._interact(t)
			check(g._own(done) > 0, "Collected " + done)
			g.ship_slot(g.slots.find(done))
			jarred += 1
		if not g.machines.has(jars):
			for id in ["crater_potato", "ion_pepper", "star_tomato"]:
				if g._own(id) <= 0:
					continue
				hold(id)
				g._interact(t)
				check(g.machines.has(jars), "Started " + id)
				break
	if submitted and not planted_orchard:
		if g.bundles_done.has("sovereign/harvest"):
			var p := Vector2i(47, 16)
			show_area("agri", p + Vector2i.DOWN)
			for name in ["moon_peach_sapling", "star_apple_sapling", "sun_fig_sapling"]:
				check(g._own(name) == 2, "Two saplings " + name)
				use(p, "steel_hoe")
				use(p, name)
				field.append(p)
				p.y += 2
			planted_orchard = true
			mark("Planted orchard")
		elif g._count("star_tomato") > 0 or g._count("moon_wheat") > 0 or g._count("crater_potato") > 0:
			var fill := false
			for id in ["star_tomato", "moon_wheat", "crater_potato"]:
				if (
					g._count(id) > 0
					and g.relic_given.get("sovereign/harvest/" + id, 0) < (10 if id == "moon_wheat" else 5)
				):
					fill = true
			if fill:
				crystal()
				if g.bundles_due.has("sovereign/harvest"):
					mark("First harvest offering")
	if planted_orchard:
		for id in ["moon_peach", "star_apple", "sun_fig"]:
			if g._count(id) > 0:
				fruit += g._count(id)


func hold(item: String) -> bool:
	var i: int = g.slots.find(item)
	if not check(i >= 0 and g._own(item) > 0, "Have " + item):
		return false
	if i > 7:
		g.swap_slots(6, i)
		i = 6
	g.selected = i
	return true


func mark(note: String) -> void:
	print("Day ", g.day, " ", note, ". Wallet ", g.credits)


func show_area(dest: String, tile: Vector2i) -> void:
	if g.current_area != dest:
		visit(dest, tile)
	else:
		g.player.position = g._feet(tile)


func arrive(t: Dictionary) -> bool:
	var centre: Vector2i = Vector2i(Vector2(t.pos) / 16.0)
	if g.current_area != t.area:
		visit(t.area, centre + Vector2i.DOWN)
	for r in [1, 2, 3]:
		for j in range(r, -r - 1, -1):
			for i in range(-r, r + 1):
				if maxi(abs(i), abs(j)) != r:
					continue
				var at := centre + Vector2i(i, j)
				if g.solid_at(g._feet(at) - Vector2(0, 4)):
					continue
				g.player.position = g._feet(at)
				if g._in_reach(t):
					g.player.face(t.pos)
					return true
	return check(false, "Approach " + str(t.name) + " " + str(centre))


func close_talk() -> void:
	for i in 40:
		if not g.dialogue.active:
			break
		g.dialogue.advance()
	check(not g.dialogue.active, "Dialogue finished")


func shop(who: String, act: String) -> void:
	g.shops.open(who)
	g.datapad.pad._activate("shop/" + act)
	g.datapad.open_page("HUD")


func buy(who: String, id: String, n: int, quiet := false) -> bool:
	if n <= 0:
		return true
	var cost := -1
	for row in S.STOCK[who]:
		if row[0] == id:
			cost = int(row[1]) * n
	if cost < 0 or g.credits < cost:
		return false
	var before: int = g._own(id)
	var cash: int = g.credits
	shop(who, "buyn/" + id + "/" + str(n))
	if not check(g._own(id) == before + n and g.credits == cash - cost, "Bought " + id + " x" + str(n)):
		return false
	if not quiet:
		mark("Bought " + str(n) + " " + id)
	return true


func select_plot(tile: Vector2i) -> void:
	g.aim = tile
	g.player.position = g._feet(tile + Vector2i.DOWN)
	g.player.face(g._feet(tile))
	g.swing_cd = 0.0


func use(tile: Vector2i, item: String) -> void:
	if not hold(item):
		return
	select_plot(tile)
	g._farm_use(I.ITEMS[item].use, item)
	g.minutes += 0.55


func plot_layout() -> void:
	for y in range(17, 22):
		for x in range(41, 46):
			var tile := Vector2i(x, y)
			field.append(tile)
			check(g.farmable(tile), "Field tile " + str(tile))
			use(tile, "hydro_bed" if field.size() <= 2 else "hoe")
			check(g.farm.has(tile), "Bed at " + str(tile))


func plant() -> void:
	show_area("agri", field[0] + Vector2i.DOWN)
	var want := {}
	for i in field.size():
		var p: Dictionary = g.farm[field[i]]
		if p.crop != "" or p.get("sprinkler", false):
			continue
		var summer: bool = g.season_name() == "Summer"
		var id := "moon_wheat_seeds" if i >= 15 else "crater_potato_seeds"
		if summer:                       # nothing from spring grows now: the fruiting vines, bought as money allows
			id = "star_tomato_seeds" if i < 5 else "ion_pepper_seeds" if i < 10 else "sky_bean_seeds"
		elif i < 2 and g.day >= 9 and g.credits >= 500:
			id = "star_tomato_seeds"     # in the two starter beds, which grow anything
		if not want.has(id):
			want[id] = []
		want[id].append(field[i])
	for id in want:
		var missing: int = want[id].size() - g._own(id)
		if g.season_name() == "Summer":
			for row in S.STOCK.Bram:
				if row[0] == id:
					missing = mini(missing, maxi(0, g.credits - 60) / int(row[1]))
		if missing > 0:
			buy("Bram", id, missing, true)
		for t in want[id]:
			if g._own(id) > 0:
				use(t, id)
				check(g.farm[t].crop == I.ITEMS[id].crop, "Planted " + id)
	for t in field:
		var d: Dictionary = g.farm[t]
		if d.crop == "" or d.watered == g.day or d.get("bed", false):
			continue
		if g.can_water <= 0:
			var tap: Dictionary = {}
			for target in g.things:
				if target.area == "agri" and target.kind == "garden":
					tap = target
					break
			if not check(not tap.is_empty(), "Working water tap"):
				return
			if not arrive(tap):
				return
			check(not g.find_path("agri", field[0], [g._player_tile()]).is_empty(), "Field to spigot")
			await g._refill_can(tap)
			check(g.can_water == g._can_capacity(), "Tap")
		use(t, g._held_can())
		check(g.farm[t].watered == g.day, "Watered " + str(t))


func gather() -> void:
	show_area("agri", field[0] + Vector2i.DOWN)
	for t in field:
		var p: Dictionary = g.farm[t]
		if p.get("dead", false):
			check(g.day == 29, "Spring's crops wither on the first of summer")
			select_plot(t)
			check(g._try_harvest() and p.crop == "", "Cleared a withered crop")
			continue
		if p.crop == "" or p.age < g.CROPS[p.crop].days:
			continue
		select_plot(t)
		var output: String = g.CROPS[p.crop].item
		var before: int = g._count(output)
		if check(g._try_harvest(), "Gather " + output):
			for frame in 180:
				if g.harvest_drops.pieces.is_empty():
					break
				g.harvest_drops.tick(g, 1.0 / 30.0, true)
			var diff: int = g._count(output) - before
			harvest_count += diff
			check(diff in [1, 2], "Received " + output + " at its grade")
			g.minutes += 0.5


func ship_crops() -> void:
	for id in g.items.keys():
		if g._own(id) > 0 and g._harvested_crop(id):
			g.ship_slot(g.slots.find(id))


func mining() -> void:
	visit("mine", Vector2i(35, 48))
	if g.job_quest == 0:
		g._job_quest_talk()
		close_talk()
		check(g.job_quest == 1 and g._own("laser") == 1, "Job lends tool")
	for item in ["iron_ore", "copper_ore", "stone"]:
		var needed := 12 if item != "stone" else 5
		if g.day > 3 and item == "copper_ore":
			needed = 8 if g.day <= 10 else 0
		if g.day > 2 and item == "stone":
			needed = 0
		for t in g.things.duplicate():
			if needed <= 0:
				break
			if t.kind != "ore" or t.area != "mine":
				continue
			var info: Dictionary = g.ore_nodes[t.node]
			if info.item != item or info.hits == 0:
				continue
			if not arrive(t):
				continue
			if not hold("laser"):
				break
			while needed > 0 and info.hits > 0:
				if not check(g._can_cut(t), "Mine " + item):
					return
				var was: int = g._own(item)
				g._start_cut(t)
				Input.action_press("use")
				var seconds: float = g._cut_seconds(item) + 0.001
				g._update_cut(seconds, false)
				Input.action_release("use")
				g._update_cut(0.0, true)
				g.minutes += seconds / g.SECONDS_PER_GAME_MINUTE
				if not check(g._own(item) > was, "Gained " + item):
					return
				needed -= 1
		check(needed <= 0, "Enough accessible " + item)
	if g.job_quest == 1:
		g._job_quest_talk()
		close_talk()
		check(g.job_quest == 2 and g.credits >= 40, "First ore job paid")
		mark("Job paid 40 scrip")


func make(item: String, qty: int = 1) -> bool:
	var got := 0
	for i in I.RECIPES.size():
		var r: Dictionary = I.RECIPES[i]
		if r.makes != item or r.get("station", "") != "":
			continue
		while got < qty and g._has_all(r.needs):
			if not check(g.craft(i), "Craft " + item):
				return false
			got += int(r.n)
		break
	return got >= qty


func smelt(material: String, limit: int) -> void:
	if limit <= 0:
		return
	visit("eng", Vector2i(30, 13))
	if furnaces.is_empty():
		for t in g.things:
			if t.kind == "furnace" and t.area == "eng":
				furnaces.append(t)
		check(furnaces.size() >= 2, "Public smelters")
	var recipe: Dictionary = I.FURNACE[material]
	var batches: int = mini(g._own(material) / int(recipe.n), limit)
	for ally in recipe.get("also", {}):
		batches = mini(batches, g._count(ally) / int(recipe.also[ally]))
	while batches > 0:
		var used := []
		for t in furnaces:
			if batches <= 0:
				break
			if not arrive(t) or not hold(material):
				return
			var key := "eng:f%d:%d" % [int(t.pos.x), int(t.pos.y)]
			g._interact(t)
			if not check(g.machines.has(key), "Load " + key + " " + material):
				return
			used.append(t)
			batches -= 1
		g.minutes += float(recipe.mins) + 1
		if not check(g.minutes < 1400, "Within day"):
			return
		for t in used:
			arrive(t)
			var before: int = g._own(recipe.makes)
			g._interact(t)
			check(g._own(recipe.makes) == before + 1, "Collect " + str(recipe.makes))


func rest() -> void:
	var earned: int = g._shipping_value()
	var money: int = g.credits + earned
	g._end_day()
	g.datapad.close_recap()
	close_talk()
	check(g.credits == money and g.energy == g.max_energy, "Wallet and sleep")
	check(g.credits >= 0, "No overdraft")
	if g._own("straw_hat") > 0 and first_hat_day < 0:
		first_hat_day = g.day - 1
		check(g.crops_shipped() >= g.STRAW_HAT_TARGET, "Only shipped crops")
		print("Straw hat at settlement on day ", first_hat_day)
	if g.day == 7:
		check(g.repair_stage == 3 and g.credits >= 40, "Repair the ship and leave enough to sow ten wheat")
	if g.day == 29:
		check(g._flag("sprinklers") and jars != "", "First season workshop and irrigation")
	if (g.day - 1) % 7 == 0:
		print("Week ", (g.day - 1) / 7, ", wallet ", g.credits, ", raw crops ", g.crops_shipped())
	await process_frame


func repairs() -> void:
	while g.repair_stage < g.REPAIRS.size():
		var r: Dictionary = g.REPAIRS[g.repair_stage]
		if g.credits < r.cost or not g._has_all(r.needs):
			break
		var prev: int = g.repair_stage
		g._tikka_repair()
		close_talk()
		if not check(g.repair_stage == prev + 1, "Repair paid"):
			break
		mark("Repaired " + r.name)


func trade() -> void:
	if g.repair_stage < 3 or g.credits < 130:
		return
	for item in ["watering_can", "hoe"]:
		if g._own(item) == 0:
			continue
		for plan in S.UPGRADES:
			if plan[0] != item:
				continue
			var bars: int = plan[3].steel_bar
			var carbon: int = bars - g._own("steel_bar") - g._own("carbon")
			if carbon > 0 and g.credits > carbon * 15 + 90 and g._own("iron_bar") >= carbon * 2:
				buy("Tikka", "carbon", carbon, true)
				smelt("iron_bar", carbon)
			if g._has_all(plan[3]) and g.credits >= int(plan[2]) + 65:
				shop("Tikka", "upgrade/" + item)
				check(g._own(plan[1]) == 1, "Tikka upgrades " + item)
				mark("Upgraded " + item)
			break
		if g._own(item) > 0:
			return


func route() -> void:
	Engine.time_scale = 7.0
	await begin()
	plot_layout()
	# Spring has 28 days, summer 31. Finish when autumn begins.
	for day in range(1, 60):
		if errors > 0:
			break
		check(g.day == day, "Next day")
		seed(5400 + day)
		gather()
		await plant()
		if day <= 11:
			mining()
			smelt("iron_ore", 3)
			smelt("copper_ore", 3)
			if day <= 3:
				make("hull_plate")
			if day <= 4 and g._own("coil_wire") < 5:
				make("coil_wire", 5 - g._own("coil_wire"))
			if day == 4 and g._own("coil_wire") >= 5:
				check(g.job_quest == 3, "First pour quest")
		repairs()
		trade()
		equip_farm()
		pantry()
		ship_crops()
		await rest()
	check(
		fruit > 0 and jarred > 0 and placed_irrigation and ground > 0,
		"Farm producing fruit and artisan goods"
	)
	check(
		g.repair_stage == 3 and g._own("steel_can") == 1 and g._own("steel_hoe") == 1,
		"Three repairs and both steel tools"
	)
	check(g.day == 60 and fruit > 0, "The star-apples fruit before summer ends")
	check(first_hat_day > 0 and g._own("straw_hat") == 1, "Shipping milestone")
	print(
		"End of summer, ",
		g.credits,
		" scrip. Produced ",
		ground,
		" flour, ",
		jarred,
		" jars, ",
		fruit,
		" fruit. Shipped ",
		g.crops_shipped(),
		" raw crops out of ",
		harvest_count,
		" harvested"
	)
	await finish()

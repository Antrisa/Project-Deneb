extends RefCounted

## Contents of player-placed chests and machines. A destroyed machine
## refunds the batch that went in OR yields the product, never both.
const Items = preload("res://scripts/item_data.gd")
const Shop = preload("res://scripts/shop_data.gd")
const KINDS := {
	"arc_smelter": "furnace",
	"protein_synthesizer": "synth",
	"dehydrator": "dry",
	"fermenting_barrel": "keg",
	"preserve_jars": "jar",
	"plankton_vat": "vat",
	"bee_hive": "hive"
}


static func table(kind: String) -> Dictionary:
	match kind:
		"furnace":
			return Items.FURNACE
		"synth":
			return Items.SYNTHESIZER
	return Items.artisan_table(kind)


static func recipe_inputs(first: String, recipe: Dictionary) -> Dictionary:
	var needs: Dictionary = recipe.get("also", {}).duplicate()
	needs[first] = int(needs.get(first, 0)) + int(recipe.n)
	return needs


static func take(game, needs: Dictionary) -> Dictionary:
	var paid := {}
	for item in needs:
		Shop.pool_take(game.items, item, int(needs[item]), paid)
	game._sync_slots()
	return paid


static func contents(job: Dictionary, now: float) -> Dictionary:
	if job.is_empty():
		return {}
	if now >= float(job.ready):
		return {str(job.makes): maxi(1, int(job.get("n", 1)))}
	if job.has("paid"):
		return job.paid.duplicate()
	# Older saves only recorded the output. Recover all base ingredients,
	# including secondary inputs such as the carbon in a steel bar.
	var recipes := table(str(job.get("kind", "furnace")))
	for item in recipes:
		if recipes[item].makes == job.makes:
			return recipe_inputs(item, recipes[item])
	return {}  # a hive or vat grows its own batch


static func pack(game, key: String, item: String) -> Dictionary:
	var result := {item: 1}
	for stack in [game.chest_items(key), contents(game.machines.get(key, {}), game.clock_now())]:
		for id in stack:
			result[id] = int(result.get(id, 0)) + int(stack[id])
	return result


static func load_batch(
	game,
	key: String,
	area: String,
	at: Vector2,
	kind: String,
	first: String,
	paid: Dictionary,
	faster: bool
) -> float:
	var recipe: Dictionary = table(kind).get(first, {})
	if recipe.is_empty() or game.machines.has(key):
		return 0
	var minutes: float = float(recipe.mins) * (.5 if faster and kind == "furnace" else 1.)
	game.machines[key] = {
		"makes": str(recipe.makes),
		"ready": game.clock_now() + minutes,
		"area": area,
		"pos": at,
		"kind": kind,
		"paid": paid
	}
	game._furnace_look(key)
	return minutes


# Serialize only the placed storage and workbench actions. The pantry,
# farm shed and built-in stations retain their own rules.
static func transact(game, key: String, stamp: int, op: String, data: Dictionary) -> Dictionary:
	var e: Dictionary = game._decor_entry(key)
	if e.is_empty() or int(e.get("stamp", 0)) != stamp:
		return {}
	if op in ["put", "take"]:
		if e.item != "storage_chest" or not Items.ITEMS.has(data.get("item", "")):
			return {}
		var id: String = data.item
		var stacks: Dictionary = game.chest_items(key).duplicate()
		var amount: int = int(data.get("n", 0))
		if amount <= 0:
			return {}
		if op == "put":
			stacks[id] = int(stacks.get(id, 0)) + amount
		else:
			amount = mini(amount, int(stacks.get(id, 0)))
			if amount <= 0:
				return {}
			stacks[id] -= amount
			if stacks[id] == 0:
				stacks.erase(id)
		game.chests[key] = stacks
		refresh(game, key)
		return {"n": amount}
	var kind: String = KINDS.get(e.item, "")
	if kind == "":
		return {}
	var size: Vector2i = game.piece_size(e.item)
	var at: Vector2 = (Vector2(e.x, e.y) + Vector2(size) * .5) * game.TILE
	if op == "load":
		var first: String = data.first
		var recipe: Dictionary = table(kind).get(first, {})
		if recipe.is_empty():
			return {}
		var tally: Dictionary = {}
		for id in data.paid:
			var base := Items.base_of(id)
			tally[base] = int(tally.get(base, 0)) + int(data.paid[id])
		if tally != recipe_inputs(first, recipe):
			return {}
		var minutes := load_batch(game, key, e.area, at, kind, first, data.paid, data.faster)
		return (
			{"minutes": minutes, "kind": kind, "at": at, "area": e.area, "made": recipe.makes}
			if minutes > 0
			else {}
		)
	if op != "finish" or not game.machines.has(key):
		return {}
	var job: Dictionary = game.machines[key]
	if game.clock_now() < float(job.ready) or job.ready != data.ready:
		return {}
	game.machines.erase(key)
	if kind == "vat":
		game._vat_start(key, e.area, at)
	elif kind == "hive":
		game._hive_start(key, e.area, at)
	game._furnace_look(key)
	return {
		"kind": kind,
		"at": at,
		"area": e.area,
		"made": job.makes,
		"n": maxi(1, int(job.get("n", 1)))
	}


static func refresh(game, key: String) -> void:
	if game.open_chest != key or game.datapad == null or game.datapad.pad.page != "Storage":
		return
	var ui = game.datapad
	ui.pad.set_storage(ui._chest_list(), ui._bag_list())


static func receipt(game, key: String, op: String, data: Dictionary, result: Dictionary) -> void:
	if result.is_empty():
		if op == "put":
			game._give(data.item, data.n)
		elif op == "load":
			for item in data.paid:
				game._give(item, int(data.paid[item]))
		game._toast("That changed before you could use it.")
	elif op == "take":
		game._give(data.item, result.n)
	elif op == "finish":
		game._receive_product(result.made, result.n, result.kind, result.area, result.at)
	elif op == "load" and game.current_area == result.area:
		game._batch_started(result.kind, result.at, result.made, result.minutes)
	refresh(game, key)

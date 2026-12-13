extends SceneTree


## Check the route a player can take to each shop, including occupied
## counters where the nearest object can be a seat behind the player.
class Customer:
	extends "res://scripts/main.gd"

	func _start_fullscreen() -> void:
		pass


const BUY := {
	"Bram": "moon_wheat_seeds",
	"Rusk": "ice",
	"Sesska": "station_coat",
	"Ix'ali": "padded_vest",
	"Tobbin": "guest_bed",
	"Okko": "axe",
	"Corvin": "duskwood_sapling",
	"Moro": "bait",
	"Tikka": "copper_ore",
	"Jasper": "milk_powder"
}
var game: Customer
var errors := 0
var served := {}
var walked := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


# NPCs can walk behind some wall faces. Search with the player's
# footprint, then check the spaces between adjacent tile centres too.
func path(start: Vector2i, goals: Array) -> Array:
	var queue := [start]
	var parent := {start: start}
	var i := 0
	while i < queue.size():
		var tile: Vector2i = queue[i]
		i += 1
		if tile in goals:
			var result := []
			while tile != start:
				result.push_front(tile)
				tile = parent[tile]
			return result
		for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = tile + offset
			if parent.has(next) or game.warps[game.current_area].has(next):
				continue
			if not game.player._blocked(game._feet(next)):
				parent[next] = tile
				queue.append(next)
	return []


func approach(person, start: Vector2i) -> bool:
	var player = game.player
	var goals := []
	for y in range(-3, 4):
		for x in range(-3, 4):
			var tile: Vector2i = person.tile + Vector2i(x, y)
			if tile == person.tile or game.warps[game.current_area].has(tile):
				continue
			var at: Vector2 = game._feet(tile)
			if player._blocked(at) or at.distance_to(person.position) > person.thing.radius + 6:
				continue
			player.position = at
			player.face(person.position)
			if game._nearest_thing() == person.thing:
				goals.append(tile)
	if goals.is_empty():
		return false
	var trace := path(start, goals)
	if trace.is_empty() and start not in goals:
		return false
	player.position = game._feet(start)
	for tile in trace:
		var origin: Vector2 = player.position
		for part in range(1, 9):
			var at := origin.lerp(game._feet(tile), part / 8.0)
			if player._blocked(at, not player._blocked(player.position)):
				return false
			player.position = at
	walked += trace.size()
	player.face(person.position)
	return true


func visit(who: String, person) -> void:
	var starts := []
	for prev in game.warps:
		for v in game.warps[prev].values():
			if v[0] == person.area and (person.area != "main" or prev == "west"):
				var tile := Vector2i(int(v[1]), int(v[2]))
				if not starts.has(tile):
					starts.append(tile)
	check(not starts.is_empty(), "No entrance for " + who)
	for start in starts:
		game._go_to(person.area, start, false)
		if not game._in_shop(who) or not approach(person, start):
			continue
		var clickable := false
		for h in [5, 13, 21]:
			if game._thing_at(person.position - Vector2(0, h)) == person.thing:
				clickable = true
		check(clickable, who + " pointer target")
		if who == "Rusk":
			game.player.scene_face(0)
			var back = game._nearest_thing()
			check(back != null and back.kind == "seat", "Turn to the stools to sit")
			game.player.scene_face(1)
		check(game._nearest_thing() == person.thing, who + " keyboard target")
		game._interact_nearest()
		for frame in 200:
			if game.dialogue.active:
				if game.dialogue._choosing():
					game.dialogue._option_at = 0
				game.dialogue.advance()
			elif game.shops.shop == who:
				break
			await process_frame
		check(game.shops.shop == who and game.datapad.pad.page == "Shop", who + " opens after first meeting")
		if BUY.has(who):
			var id: String = BUY[who]
			var price: int = game.shops._price(id)
			var balance: int = game.credits
			var count: int = game._own(id)
			game.shops.on_action("buy1/" + id)
			check(
				price > 0 and game._own(id) == count + 1 and game.credits == balance - price,
				who + " purchase"
			)
		served[who] = true
		game.datapad.open_page("HUD")
		game.shops.tick(0.1)
		return


func run() -> void:
	game = Customer.new()
	game.name = "Main"
	game.save_path = "user://counter_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	for panel in [game.title, game.creator]:
		panel.open = false
		panel.visible = false
	game.me.sleeping = false
	game.welcomed = true
	game.creator.first_time = false
	game.events_seen.append_array(["prologue", "station_history", "custodians_wake", "tidelight_arrival"])
	game.credits = 10000
	for flag in ["gates", "storm_ends", "ward_lamps"]:
		game.story_flags[flag] = true
	seed(6291)
	for day in range(1, 8):
		game.day = day
		game.minutes = 615
		game._snap_residents()
		for who in game.SHOP_AT:
			if served.has(who):
				continue
			var person = game._resident_named(who)
			if (
				person != null
				and not person.away
				and game._at_workplace(who)
				and game.SHOP_AT[who].has(person.area)
			):
				await visit(who, person)
	for who in game.SHOP_AT:
		check(served.has(who), "No counter reached for " + who)
	print("Market access, ", served.size(), " keepers, ", walked, " steps, ", errors, " failures")
	game.queue_free()
	for i in 12:
		await process_frame
	quit(1 if errors else 0)

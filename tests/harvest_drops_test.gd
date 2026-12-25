extends SceneTree
# Ground pickups can straddle a menu, an area change or an autosave.
# Use a known yield and grade to check that the same items arrive once.

class Farmer extends "res://scripts/main.gd":
	var double := true
	var target := Vector2i(52, 19)

	func farm_target() -> Vector2i:
		return target

	func _skill_extra(skill: String) -> bool:
		return double and skill == "farming"

	func roll_quality(_level: int, _bonus: float = 0.0) -> int:
		return 2

	func _start_fullscreen() -> void:
		pass


var game: Farmer
var errors := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		errors += 1


func _initialize() -> void:
	run.call_deferred()


func harvest(crop: String) -> void:
	game.farm[game.target] = {"crop": crop, "age": 30, "watered": game.day}
	check(game._try_harvest(), "Ripe " + crop)
	check(not game._try_harvest() or int(game.farm[game.target].age) < int(game.CROPS[crop].days), "Harvest once " + crop)


func run() -> void:
	game = Farmer.new()
	game.night_events.enabled = false     # no surprises in a count of days
	var file := "user://crop_pickup_%d.cfg" % Time.get_ticks_usec()
	game.save_path = file
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.welcomed = true
	game.creator.first_time = false
	game.creator.open = false
	game.title.open = false
	game.me.sleeping = false
	game._go_to("agri", Vector2i(51, 19), false)
	var drops := game.harvest_drops
	var root_at := game._feet(game.target)
	var feet: Vector2 = game.player.position
	var id := "star_tomato_gold"
	harvest("star_tomato")
	check(game._last_quality_got == id and game._own(id) == 0, "Nothing credited before collection")
	check(drops.pieces.size() == 2 and game.player._gather_only, "Two physical tomatoes")
	check(drops.pieces[0].landing != drops.pieces[1].landing, "Distinct landing spots")
	game.player.position = feet - Vector2(100, 0)
	for i in 90:
		drops.tick(game, 1.0 / 30.0, true)
	for p in drops.pieces:
		check(p.visible and p.position == p.landing and not game.solid_at(p.position), "Uncollected fruit stays on the ground")
	check(game._own(id) == 0 and drops.pieces.size() == 2, "No distant grab")
	game._save_game()
	var cfg := ConfigFile.new()
	check(cfg.load(file) == OK and not cfg.get_value("game", "items", {}).has(id), "Autosave keeps the bag separate")
	var floor_loot := drops.snapshot()
	check(cfg.get_value("game", "harvest_drops", []) == floor_loot, "Autosave remembers both landing points")
	var block: Dictionary = game.link._my_block()
	check(not block.items.has(id) and block.own.harvest_drops == floor_loot, "Guest snapshot without double credit")
	game.queue_free()
	await process_frame
	game = Farmer.new()
	game.night_events.enabled = false     # no surprises in a count of days
	game.save_path = file
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.welcomed = true
	game.creator.first_time = false
	game.creator.open = false
	game.title.open = false
	game.me.sleeping = false
	drops = game.harvest_drops
	check(drops.snapshot() == floor_loot and game._own(id) == 0, "Reload keeps today's crops on the ground")
	game._go_to("agri", Vector2i(51, 19), false)
	game.player.position = feet
	drops.tick(game, 0.7, false)
	check(drops.pieces.size() == 2 and game._own(id) == 0, "No collection through a menu")
	for i in 90:
		drops.tick(game, 1.0 / 60.0, true)
	check(game._own(id) == 2 and drops.pieces.is_empty(), "Collected both pieces at the right grade")
	check(drops.snapshot().is_empty(), "Collected fruit leaves no save records")
	harvest("moon_wheat")
	check(drops.pieces.size() == 2 and game.player._held_kind == "scythe", "Scythe scatters wheat too")
	game._go_to("main", Vector2i(115, 100), false)
	game.player.position = feet
	drops.tick(game, 4.0, true)
	check(drops.pieces.size() == 2 and game._own("moon_wheat_gold") == 0, "Changing area during launch")
	for p in drops.pieces:
		check(not p.visible and not p.pulling, "No pickup at the same coordinates elsewhere")
	game._go_to("agri", Vector2i(51, 19), false)
	for p in drops.pieces:
		check(p.visible and p.position == p.landing, "Return to the settled wheat")
	for i in 40:
		drops.tick(game, 1.0 / 20.0, true)
	check(drops.pieces.is_empty() and game._own("moon_wheat_gold") == 2, "Collect on return")

	game.double = false
	harvest("crater_potato")
	check(game._own("crater_potato_gold") == 1 and drops.pieces.is_empty(), "Normal pickup for one crop")
	var other = game.add_player(91)
	other.area = game.current_area
	game._make_avatar(other)
	other.avatar.position = feet
	game.partner_did(other, "scatter", ["agri", root_at, Vector2.ZERO, {id: 2}, game.day], 3)
	check(drops.pieces.size() == 2 and drops.snapshot().is_empty(), "Co-op copies are visual only")
	for i in 40:
		drops.tick(game, 1.0 / 20.0, true)
	check(game._own(id) == 2 and drops.pieces.is_empty(), "A partner's harvest cannot be collected here")
	game.remove_player(91)
	game.double = true
	harvest("star_tomato")
	game._go_to("main", Vector2i(115, 100), false)
	drops.scatter(game, game.player.position, Vector2.UP, {"hardwood": 3})
	var lumber := game._own("hardwood")
	check(drops.snapshot().size() == 5, "Two maps have unclaimed items")
	game.coop_saved["away"] = block.duplicate(true)
	var old_day := game.day
	game._try_sleep()
	check(game.day == old_day + 1 and drops.pieces.is_empty(), "Overnight clears all maps")
	check(game._own(id) == 2 and game._own("hardwood") == lumber, "Only collected items remain")
	check(cfg.load(file) == OK and cfg.get_value("game", "harvest_drops", []).is_empty(), "Morning save is clear")
	check(not game.coop_saved.away.own.has("harvest_drops"), "An absent guest's loose items expire too")
	drops.restore(game, block.own.harvest_drops)
	check(drops.pieces.is_empty(), "Rejoining cannot resurrect yesterday's loot")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Harvest checks for yields, quality, movement, saves, menus, travel and co-op. Failures ", errors)
	quit(0 if errors == 0 else 1)

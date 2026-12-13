extends SceneTree
## Cross every public threshold with the resident pathfinder. Check the
## busiest routes as well as the long cross-dome walks to the lifts.

class Visitor extends "res://scripts/main.gd":
	func _start_fullscreen() -> void:
		pass

const Map = preload("res://scripts/map_data.gd")
const STEP := {"E":Vector2i.RIGHT,"W":Vector2i.LEFT,"S":Vector2i.DOWN,"N":Vector2i.UP}
const FORMER := "main:128:122"
const CURRENT := "main:149:116"
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, what: String) -> void:
	if not condition:
		push_error(what)
		failures += 1


func locks(game: Visitor, old: Dictionary, locked: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("access", "doors", old)
	check(cfg.save(game.save_path) == OK, "Writing a door fixture")
	game._load_game()
	check(not game.door_locks.has(FORMER), "An obsolete lock survived loading")
	check(game.door_locks.get(CURRENT) == locked and game.portals[CURRENT].locked == locked,
		"Armoury lock did not reach the actual shutter")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))


func run() -> void:
	var game := Visitor.new()
	game.save_path = "user://station_routes_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	var doors := {
		"west":Vector2i(50,95),"east":Vector2i(184,95),"top":Vector2i(115,21),"eng":Vector2i(115,169),
	}
	var goal := {
		"west":Vector2i(49,95),"east":Vector2i(185,95),"top":Vector2i(115,20),"eng":Vector2i(115,170),
	}
	for e in Map.ENTRANCES:
		if e[0] != "main" or e[3] in doors:
			continue
		check(e[6] == {"bar":"E", "bram":"W"}.get(e[3],"S"), "Unexpected side door " + str(e[3]))
		goal[e[3]] = Vector2i(e[1],e[2])
		doors[e[3]] = goal[e[3]] + STEP[e[6]] * 2
	check(doors.size() == 20, "The service and transit directory changed")
	var turns := 0
	var short_runs := 0
	var total := 0
	for origin in doors:
		for dest in doors:
			if origin == dest:
				continue
			var loc: Vector2i = doors[origin]
			var name := "%s to %s" % [origin,dest]
			var seed_id := maxi(1,absi(hash(name))%100000)
			var path: Array = game.find_path("main",loc,[goal[dest]],seed_id)
			var direction := Vector2i.ZERO
			var length := 0
			var bends := 0
			for step in path:
				var delta: Vector2i = step-loc
				check(delta.length_squared() == 1 and game._npc_walkable("main",step,{goal[dest]:true}),
					"Non-cardinal step or obstruction on " + name)
				check(delta != -direction, "Reversal on " + name)
				if delta != direction and direction != Vector2i.ZERO:
					if length == 1 and bends > 0:
						short_runs += 1
					bends += 1
					length = 0
				length += 1
				direction = delta
				loc = step
			check(loc == goal[dest] and not path.is_empty(), "Unreachable " + name)
			if origin == "library" and dest == "weaver":
				check(bends <= 2, "The library crossing should stay open")
			if origin == "weaver" and dest == "aptA":
				check(bends <= 3, "The north side of the loom should stay open")
			turns += bends
			total += 1
	check(total == 380, "Missing routes")
	check(turns < total * 4, "Too much turning around the dome")
	check(short_runs < 20, "Repeated single-step turns have returned")
	print(total, " station journeys, ", turns, " turns and ", short_runs, " single-tile runs between turns")
	# A decoration placed after the navigation grid was made must
	# force a real detour. A later pickup reopens the direct route.
	var start := Vector2i(76,96)
	var end := Vector2i(76,115)
	var block := Vector2i(76,104)
	var placed: Dictionary = game.placed_solid.get("main",{})
	game.placed_solid["main"] = placed
	placed[block] = true
	var around := game.find_path("main", start, [end], 12)
	check(around.size() > 19 and block not in around and around.back() == end, "Walk around a new obstruction")
	placed.erase(block)
	check(game.find_path("main", start, [end], 12).size() == 19, "Reopen an aisle after pickup")
	locks(game, {FORMER:true}, true)
	locks(game, {FORMER:false}, false)
	locks(game, {FORMER:false, CURRENT:true}, true)
	locks(game, {FORMER:true, CURRENT:false}, false)
	game.queue_free()
	for n in 6:
		await process_frame
	print("Station route failures ", failures)
	quit(1 if failures else 0)

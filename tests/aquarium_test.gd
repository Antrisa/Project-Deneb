extends SceneTree
# The museum's aquarium wall (10 Dec): both tanks are on the map, a fish given goes into the right tank and swims
# there, one of each kind, and Tar'Besh's thanks come at 5 kinds. Run: godot --headless --script res://tests/aquarium_test.gd
const Map = preload("res://scripts/map_data.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if scene.creator != null: scene.creator.open=false; scene.creator.visible=false
	assert(scene.aquarium_tanks.has("west") and scene.aquarium_tanks.has("east"))
	assert(scene.aquarium_kinds().size() == 20)
	assert(scene.aquarium_tank_of("ghost_koi") == "west" and scene.aquarium_tank_of("duskfin") == "east")
	scene._go_to("museum", Vector2i(20, 6), false)
	var looks: Array = scene.things.filter(func(t): return t.area == "museum" and str(t.name) in ["Aquarium panel", "Aquarium wall"])
	assert(looks.size() == 8)
	for t in looks:
		assert(scene.solid_at(t.pos))                     # each look spot is on the glass or the panel, not the floor
	scene.aquarium_fish = []
	scene.aquarium_thanked = []
	var start_money: int = scene.credits
	for id in ["cave_trout", "ghost_koi", "thermal_crayfish", "lantern_eel", "dusk_trout"]:
		scene._give(id, 2)
		scene.aquarium_give(id)
	scene.aquarium_give("cave_trout")                      # a second of the same kind is turned away
	assert(scene.aquarium_fish.size() == 5)
	assert(scene._count("cave_trout") == 1)
	assert(scene.aquarium_thanked.has("5") and scene.credits >= start_money + 250)
	var west = scene.aquarium_tanks["west"].get_node("Fish")
	var east = scene.aquarium_tanks["east"].get_node("Fish")
	assert(west.swimmers.size() == 4 and east.swimmers.size() == 1)
	for i in 120:
		await process_frame                           # let them swim: nobody leaves the water
	for s in west.swimmers + east.swimmers:
		assert(west.WATER.grow(1).has_point(s["pos"]))
	print("aquarium_test: ok")
	quit()

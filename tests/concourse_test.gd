extends SceneTree
const Map = preload("res://scripts/map_data.gd")
func _initialize() -> void:
	call_deferred("run")

func _check_porch_paving() -> void:
	# The spoke's edge used to wipe every porch to a single brown colour.
	var floor_image: Image = load("res://art/lunar/floor_main.png").get_image()
	var steps := {"N": Vector2i.UP, "S": Vector2i.DOWN, "W": Vector2i.LEFT, "E": Vector2i.RIGHT}
	var checked := 0
	for e in Map.ENTRANCES:
		if e[0] != "main" or Map.AREAS.main.floor[e[2]][e[1]] != "p":
			continue
		var tile: Vector2i = Vector2i(e[1], e[2]) + steps[e[6]] * 2
		var colours := {}
		for y in 24:
			for x in 24:
				colours[floor_image.get_pixelv(tile * 24 + Vector2i(x, y))] = true
		assert(colours.size() > 1, "Missing porch paving outside " + str(e[7]))
		checked += 1
	assert(checked > 0)
	print("Checked tiled porches at ", checked, " concourse doors.")

func run() -> void:
	_check_porch_paving()
	assert(Map.CONCOURSE_FRONTS.size()==18)
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.player.set_physics_process(false)
	if scene.creator != null: scene.creator.open=false; scene.creator.visible=false
	scene.appearance=scene.maker.defaults()
	scene.player.set_sheet(scene.maker.sheet(scene.appearance))
	for p in Map.CONCOURSE_PROPS:
		assert(p[0] != "board") # Attached to fountain, never a second freestanding object.
	var seats: Array = scene.things.filter(func(t): return t.kind=="seat" and t.area=="main")
	var mapped_seats: Array = Map.THINGS.filter(func(t): return t[0]=="seat" and t[3]=="main")
	assert(not seats.is_empty() and seats.size()==mapped_seats.size())
	for t in seats:
		scene._go_to("main",Vector2i(115,108),false)
		var start: Vector2 = scene.player.position
		scene._interact(t)
		assert(scene.seated and scene.player.sitting)
		assert(scene.player._dir == (1 if "[N]" in t.name else 3 if "[E]" in t.name or "left" in t.name else 2 if "[W]" in t.name or "right" in t.name else 0))
		scene._stand_from_seat()
		assert(scene.player.position==start and not scene.player.sitting)
	var visits:=0
	for t in scene.things:
		if t.kind!="portal" or t.area!="main":continue
		var e: Array = t.entry
		scene._go_to("main",Vector2i(e[1],e[2]+2),false)
		var key: String=t.key
		scene.set_door_locked("main",Vector2i(e[1],e[2]),true)
		await scene._enter_portal(t)
		assert(scene.current_area=="main" and not scene.travelling)
		assert(scene.portals[key].opening==0)
		scene.set_door_locked("main",Vector2i(e[1],e[2]),false)
		assert(scene.solid_at(t.pos))
		await scene._enter_portal(t)
		assert(scene.current_area==e[3] and not scene.travelling)
		assert(scene.portals[key].opening==0)
		visits+=1
	assert(visits==18)
	var return_lifts := 0
	for t in scene.things:
		if t.kind == "portal" and t.area in ["top","eng"]:
			scene._go_to(t.area,Vector2i(t.entry[1],t.entry[2]+2),false)
			await scene._enter_portal(t)
			assert(scene.current_area==t.entry[3] and not scene.travelling)
			if scene.portals[t.key].kind=="lift":
				assert(scene.current_area=="main")
				return_lifts+=1
	assert(return_lifts==2)
	print("PASS: 18 animated portals, locks reject entry, two lift rides, ", seats.size(), " seats and return poses.")
	for n in scene.find_children("*","AudioStreamPlayer",true,false):n.stop();n.stream=null
	await create_timer(1.0).timeout
	scene.queue_free()
	await process_frame
	quit()

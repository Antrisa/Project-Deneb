extends RefCounted
## The orchard gate is shared. The bed a farmer chose for the night is personal.

const GATE := Rect2i(8, 4, 2, 1)
const MATERIALS := {"hardwood": 3, "resin": 1}
const OPEN := "spring_farm_open"
const REST := "slept_at_wellspring"
const HOUSE := "el_farmhouse"
const BED := "Farm bed"
const CHEST := "el_farmshed:2:5"

var latch: Sprite2D
var awaiting_repair := false


func setup(world) -> void:
	latch = Sprite2D.new()
	latch.texture = preload("res://art/lunar/spring_latch.png")
	latch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	latch.centered = false
	latch.position = Vector2(120, 52)
	latch.scale = Vector2.ONE * world.ART
	world.area_nodes["tidelight"].add_child(latch)
	sync_gate(world)


func sync_gate(world) -> void:
	if is_instance_valid(latch):
		latch.visible = not world._flag(OPEN)


func ask(world) -> void:
	if world._flag(OPEN) or awaiting_repair:
		return
	var line := "The gate's split at the hinge. You can find wood and resin in Timber Reach."
	var supplies := "Duskwood %d/3     Dusk resin %d/1" % [world._count("hardwood"), world._count("resin")]
	if not can_repair(world.items):
		world._say("Wellspring Farm", [line + "\n" + supplies])
		return
	world._say("Wellspring Farm", ["Mend the hinge with 3 Duskwood and 1 Dusk resin?\n" + supplies],
		repair.bind(world), "Repair")


func can_repair(items: Dictionary) -> bool:
	for item in MATERIALS:
		if int(items.get(item, 0)) < MATERIALS[item]:
			return false
	return true


func repair(world) -> void:
	# Another player can have fixed it while this prompt was still up.
	if world.current_area != "tidelight" or awaiting_repair or world._flag(OPEN):
		return
	if world.player.position.distance_to(Vector2(144, 72)) > 40.0 or not can_repair(world.items):
		return
	if world.link != null and world.link.is_guest():
		if not world.link.together():
			return
		awaiting_repair = true
		world.link.request_spring_repair()
	for item in MATERIALS:
		world._give(item, -MATERIALS[item])
	if not awaiting_repair:
		open_gate(world)


func open_gate(world) -> void:
	world.story_flags[OPEN] = true
	sync_gate(world)
	if world.current_area == "tidelight":
		world.sfx("repair_done")
		world._toast("The path to Wellspring Farm is open.")


func answer(world, accepted: bool) -> void:
	if not awaiting_repair:
		return
	awaiting_repair = false
	if accepted:
		open_gate(world)
	else:
		# Two simultaneous confirmations cost one set of supplies.
		for item in MATERIALS:
			world._give(item, MATERIALS[item])
		world._toast("Your materials went back in your bag.")

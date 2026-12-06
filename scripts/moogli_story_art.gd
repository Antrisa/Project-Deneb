extends RefCounted

const SHIP := preload("res://art/lunar/moogli_story/wooden_starship.png")
const DRUM := preload("res://art/lunar/moogli_story/tomato_drum.png")
const TUB := preload("res://art/lunar/moogli_story/bluebark_tub.png")
const SAPLING := preload("res://art/lunar/moogli_story/bluebark_sapling.png")
const GARDEN_TREE := preload("res://art/lunar/moogli_story/bluebark_planted.png")
const DRUM_TILE := Vector2i(105, 68)
const GARDEN_TILE := Vector2i(121, 42)

var bench_ship: Sprite2D
var chest_ship: Sprite2D
var drum: Sprite2D
var tub_tree: Sprite2D
var dome_tree: Sprite2D
var phase := ""
var drum_planted := false
var in_garden := false


func on_surface(parent: Sprite2D, art: Texture2D, at: Vector2) -> Sprite2D:
	var prop := Sprite2D.new()
	prop.texture = art
	prop.centered = false
	prop.position = parent.offset + at
	prop.hide()
	parent.add_child(prop)
	return prop


func in_east(world, art: Texture2D, origin: Vector2, offset: Vector2) -> Sprite2D:
	var prop := Sprite2D.new()
	prop.texture = art
	prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prop.centered = false
	prop.offset = offset
	prop.position = origin
	prop.scale = Vector2.ONE * world.ART
	prop.hide()
	world.actors.add_child(prop)
	world.area_sprites.append([prop, "east"])
	return prop


func bind_fixture(world, p: Array, area: String, fixture: Sprite2D) -> void:
	var tile := Vector2i(p[1], p[2])
	if area == "aptMoog":
		if p[0] == "workbench" and tile == Vector2i(28, 21):
			bench_ship = on_surface(fixture, SHIP, Vector2(33, 14))
		elif p[0] == "footlocker" and tile == Vector2i(15, 8):
			chest_ship = on_surface(fixture, SHIP, Vector2(6, -1))
		elif p[0] == "tree_tub" and tile == Vector2i(20, 21):
			fixture.texture = TUB
			tub_tree = on_surface(fixture, SAPLING, Vector2(8, 21))
	elif area == "east" and p[0] == "air_scrubber" and tile == Vector2i(103, 68):
		# The first pixel of the wire touches the cabinet. The drum sorts on its own base.
		var foot := Vector2(0, DRUM.get_height())
		drum = in_east(world, DRUM, fixture.position + (fixture.offset + Vector2(41, 1) + foot) * world.ART, -foot)


func add_garden(world) -> void:
	var foot: Vector2 = Vector2(GARDEN_TILE) * world.TILE + Vector2(8, 13)
	dome_tree = in_east(world, GARDEN_TREE, foot, Vector2(-12, -GARDEN_TREE.get_height()))


func stage(world, beat: String) -> void:
	phase = beat
	refresh(world)


func refresh(world) -> void:
	var tree: bool = phase == "planted" or world._flag("moogli_first_tree")
	var dome: bool = world._flag("east_dome")
	drum_planted = phase == "tomatoes" or world._flag("merrow_tomatoes")
	in_garden = tree and dome
	if bench_ship != null:
		bench_ship.visible = phase == "carving"
	if chest_ship != null:
		chest_ship.visible = phase == "on_chest" or world._flag("tobbin_starship")
	if drum != null:
		drum.visible = world.current_area == "east" and drum_planted
	if tub_tree != null:
		tub_tree.visible = tree and not dome
	if dome_tree != null:
		dome_tree.visible = world.current_area == "east" and in_garden


func blocks(area: String, tile: Vector2i) -> bool:
	return area == "east" and ((tile == DRUM_TILE and drum_planted) or (tile == GARDEN_TILE and in_garden))

extends RefCounted

const SHIP := preload("res://art/lunar/west_family/model.png")
const PHOTO := preload("res://art/lunar/west_family/crash_photo.png")
const CHART := preload("res://art/lunar/west_family/chart.png")
const LOGGED := preload("res://art/lunar/west_family/chart_logged.png")
const TABLE := "res://art/lunar/west_family/potluck.png"
const CHAIR := "res://art/lunar/chair_s.png"
const SEAT := Vector2i(112, 101)
const TABLE_TILES := Rect2i(112, 102, 3, 1)

var on_table: Sprite2D
var on_shelf: Sprite2D
var chart: Sprite2D
var building_model := false
var potluck := false
var chair: Sprite2D


func attach(fixture: Sprite2D, tex: Texture2D, corner: Vector2) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture = tex
	piece.centered = false
	piece.position = fixture.offset + corner
	fixture.add_child(piece)
	return piece


func bind_fixture(world, p: Array, area: String, fixture: Sprite2D) -> void:
	if area != "aptSec":
		return
	var tile := Vector2i(p[1], p[2])
	if p[0] == "table" and tile == Vector2i(6, 18):
		on_table = attach(fixture, SHIP, Vector2(19, 4))
	elif p[0] == "books" and tile == Vector2i(30, 12):
		attach(fixture, PHOTO, Vector2(3, -9))
		on_shelf = attach(fixture, SHIP, Vector2(18, -10))
		world.things.append({"kind": "look", "name": "Family bookshelf", "hint": "Look",
				"area": area, "pos": Vector2((p[1] + 1) * world.TILE, (p[2] + p[4]) * world.TILE - 8), "radius": 26})
	elif p[0] == "star_chart" and tile == Vector2i(22, 3):
		chart = attach(fixture, CHART, Vector2(4, 5))
	refresh(world)


func refresh(world) -> void:
	if on_table != null:
		on_table.visible = building_model
	if on_shelf != null:
		on_shelf.visible = not building_model and world._flag("guard_model_ship")
	if chart != null:
		chart.texture = LOGGED if world._flag("kit_chart_logged") else CHART


func furniture(world, id: String, art: String, foot: Vector2, lift: float = 0.0) -> Sprite2D:
	var tiles: Vector2 = (foot - Vector2(0, lift)) / world.TILE
	world.cutscene._world_sprite(id, art, tiles.x, tiles.y, {"z": -40})
	var sprite: Sprite2D = world.cutscene._world_sprites[id]
	sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + lift / world.ART)
	return sprite


func begin(world, event: String) -> void:
	if event == "guard_4":
		building_model = true
		refresh(world)
	elif event == "saffi_8":
		potluck = true
		chair = furniture(world, "potluck_chair", CHAIR, Vector2(SEAT.x + 0.5, SEAT.y + 1.0) * world.TILE, world.SEAT_SORT)
		furniture(world, "potluck_tables", TABLE, Vector2(113.25, 102.69) * world.TILE)


func clear(world) -> void:
	# Cutscene owns and frees both temporary sprites under the scene change fade.
	building_model = false
	potluck = false
	chair = null
	refresh(world)


func blocks(area: String, tile: Vector2i) -> bool:
	return potluck and area == "main" and TABLE_TILES.has_point(tile)


func potluck_seat() -> Dictionary:
	var hip: Vector2 = chair.to_global(chair.offset + Vector2(11, 17))
	return {"kind": "chair_s", "hip": hip, "dir": 0, "behind": false, "sort_y": chair.position.y}


func drawn_at(title: String, point: Vector2) -> bool:
	var prop: Sprite2D = null
	if title == "Family bookshelf": prop = on_shelf
	elif title == "Kit's sky chart": prop = chart
	if prop == null: return false
	var fixture := prop.get_parent() as Sprite2D
	var region := fixture.get_rect().merge(prop.transform * prop.get_rect())
	return region.has_point(fixture.to_local(point))


func inspect(world, title: String) -> bool:
	if title == "Kit's sky chart":
		var logged: bool = world._flag("kit_chart_logged")
		var line := "19:40. THREE LONG TWO SHORT. NOT A STAR." if logged else "Kit has joined the stars he can see from his telescope in blue crayon."
		world._say(title, [line], Callable(), "", Callable(), "Not now", "Logbook" if logged else "Skychart")
	elif title == "Family bookshelf":
		if world._flag("guard_model_ship"):
			world._say(title, ["Two wings, one engine, and Kit's crayon fire. The model sits next to the family photo."], Callable(), "", Callable(), "Not now", "Model")
		else:
			world._say(title, ["In the photo from the crash, Garrick, Saffi and Kit are all covered in dust."])
	else:
		return false
	return true

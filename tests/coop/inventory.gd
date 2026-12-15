extends "res://tests/coop/session.gd"

const Data = preload("res://scripts/item_data.gd")
const Bridge = preload("res://scripts/datapad_bridge.gd")
const CELL := 24


func same_art(a: Image, b: Image) -> bool:
	if a == null or b == null or a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var l := a.get_pixel(x, y)
			var r := b.get_pixel(x, y)
			# Texture import can fill RGB under fully transparent pixels.
			if (l.a > 0 or r.a > 0) and l != r:
				return false
	return true


func check_catalog():
	var sheet: Image = world.items_tex.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	var pad: Dictionary = world.datapad.pad.extra_textures
	var owners := {Bridge.CODEX_ICON: "codex"}
	var stars := {}
	for id in Data.ITEMS:
		var it: Dictionary = Data.ITEMS[id]
		var slot: int = it.icon
		if not it.has("quality"):
			check(not owners.has(slot), "%s has its own picture" % id)
			owners[slot] = id
		else:
			var star: Texture2D = pad[id]
			var img := star.get_image()
			var mark := img.get_pixel(3, CELL - 5)
			var clean := Rect2i(0, 0, CELL, CELL - 8)
			var source := Rect2i(slot * CELL, 0, CELL, CELL - 8)
			check(
				slot == Data.ITEMS[it.base].icon and img.get_size() == Vector2i(CELL, CELL)
				and same_art(img.get_region(clean), sheet.get_region(source))
				and (mark.b > 0.9 if it.quality == 1 else mark.b < 0.3),
				"%s retains its base image and quality star" % id
			)
			stars[id] = true
	check(sheet.get_size() == Vector2i(owners.size() * CELL, CELL), "one atlas cell per base item and codex")
	check(stars.size() >= 70, "quality variants loaded")
	for i in owners:
		var id: String = owners[i]
		var region := Rect2i(i * CELL, 0, CELL, CELL)
		var art := sheet.get_region(region)
		var tex: AtlasTexture = pad[id]
		check(
			tex.atlas == world.items_tex and tex.region == Rect2(region)
			and art.get_used_rect().has_area(),
			"%s on datapad" % id
		)
		var path := "res://art/items/%s.png" % id
		check(
			FileAccess.file_exists(path) and same_art(art, Image.load_from_file(path)),
			"%s source matches atlas" % id
		)


func run():
	await connect_both()
	world._go_to("aptPlayer", Vector2i(7 if host else 9, 7), false)
	var friend = world.players[other_id]
	await until(func(): return friend.area == world.current_area, "meet in quarters")
	check_catalog()
	await barrier("inventory")
	for pair in [
		["star_tomato_juice", "dust_carrot_juice"],
		["pickled_ion_pepper", "pickled_moon_leek"],
		["cave_trout", "ghost_koi"],
	]:
		var mine: String = pair[0 if host else 1]
		var theirs: String = pair[1 if host else 0]
		world.player.set_overhead(mine, world._held_item_picture(mine))
		await until(func(): return friend.avatar.overhead_item == theirs, "received " + theirs)
		var picture: AtlasTexture = friend.avatar._overhead.texture
		check(
			picture.atlas == world.items_tex and picture.region == world._held_item_picture(theirs).region
			and int(picture.region.position.x / CELL) == int(Data.ITEMS[theirs].icon),
			"partner shows " + theirs
		)
		await barrier(pair[0])
	await finish()

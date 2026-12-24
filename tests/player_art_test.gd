extends SceneTree

const ProfileWalk = preload("res://tests/profile_walk.gd")

const Maker = preload("res://scripts/player_maker.gd")
const Walk = preload("res://scripts/walk_cycle.gd")
var failures: Array[String] = []


class QuietWorld:
	var link = null
	func sfx(_id: String, _pitch: float, _volume: float) -> void:
		pass


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func occupied(img: Image, xs: int, xe: int, y: int) -> bool:
	for x in range(xs, xe):
		if img.get_pixel(x, y).a > 0.5:
			return true
	return false


func check_body(maker, body: int) -> void:
	var look: Dictionary = maker.defaults()
	look.body = body
	var baseline: Image = maker.sheet(look).get_image()
	# Skin in the back view alternates between the two hips. The other
	# hand must pass in front of the jacket, out of view.
	var mask: Image = load("res://art/player/tops_mask.png").get_image()
	for top in [1, 2, 4, 5, 6, 8, 9]:
		for row in [1, 2]:
			var hands := [0, 0]
			for x in 24:
				for y in range(28, 36):
					if mask.get_pixel(24 + x, 48 * (top * 5 + row) + y).g > .9:
						hands[int(x >= 12)] += 1
			check(hands[row-1] >= 6 and hands[2-row] == 0, "One rear hand on top %d, beat %d" % [top, row])
	check(baseline.get_size() == Vector2i(96, 240), "Native frame size and five poses")
	var eyes: Image = load("res://art/player/faces_mask.png").get_image()
	for face in 10:
		for pose in 5:
			var y := (5 * face + pose) * 48 + 17 + int(pose in [1, 2])
			for d in [2, 3]:
				var lead := 6 if d == 2 else 17
				var back := 7 if d == 2 else 16
				var iris := eyes.get_pixel(d * 24 + lead, y)
				check(iris.a > .9 and iris.b > .9 and eyes.get_pixel(d * 24 + back, y).a < .1, "Iris looks forward")
	# Check the composited result too. A hair cel or a crossing sleeve
	# can cover the leading iris even when the skin mask is correct.
	for cut in maker.choice_count("hair"):
		var style: Dictionary = maker.defaults()
		style.hair = cut
		var face: Image = maker._tinted("faces", style)
		var idle: Image = maker.sheet(style).get_image()
		var carrying: Image = maker.action_sheet(style).get_image()
		for d in [2, 3]:
			for row in 5:
				var x: int = d * 24 + (6 if d == 2 else 17)
				var y := 48 * row + 17 + int(row in [1, 2])
				for eye in [x, x + (1 if d == 2 else -1)]:
					var actual := idle.get_pixel(eye, y)
					check(actual == face.get_pixel(eye, y), "Hairstyle %s covers profile eye" % cut)
					check(actual == carrying.get_pixel(eye, y), "Sleeve covers profile eye on style %s" % cut)
	for top in 10:
		look.tops = top
		# Use each possible shirt/trouser combination, with every face represented on each shirt.
		for bottom in 10:
			look.bottoms = bottom
			look.faces = bottom
			var img: Image = maker.sheet(look).get_image()
			for pose in 5:
				for dir in 4:
					var x := dir * 24
					var y := pose * 48
					var description := "body %d, top %d, bottom %d, dir %d, row %d" % [body, top, bottom, dir, pose]
					for wy in range(29, 34):
						check(occupied(img, x + 8, x + 16, y + wy), "Waist gap in " + description)
					for ny in range(18, 23):
						check(occupied(img, x + 7, x + 18, y + ny), "Neck gap in " + description)
					check(occupied(img, x, x + 24, y + 45), "No planted foot in " + description)
					check(not occupied(img, x, x + 24, y + 46) and not occupied(img, x, x + 24, y + 47), "Foot margin in " + description)
	for style in 10:
		for k in ["tops", "bottoms"]:
			look[k] = style
			var layer: Image = maker._tinted(k, look)
			if k == "bottoms":
				for facing in [2, 3]:
					check(ProfileWalk.atlas(layer, facing), "Bottom %d, profile %d changes its supporting foot" % [style, facing])
			var y := 23 if k == "tops" else 35
			for dir in 4:
				var drawings: Array = []
				for pose in Walk.POSES:
					var box := Rect2i(dir * 24, pose * 48 + y, 24, 11)
					var drawing := layer.get_region(box).get_data()
					if not drawings.has(drawing):
						drawings.append(drawing)
				# Facing the camera or away, both feet are down between the two contacts.
				var expected := 3 if k == "bottoms" and dir < 2 else 4
				check(drawings.size() >= expected, "%s %d, body %d, dir %d needs %d distinct limb drawings" % [k, style, body, dir, expected])
	for key in Maker.PALETTES:
		var custom: Dictionary = maker.defaults()
		custom.body = body
		custom[key] = "#ef29c7"
		check(maker.sheet(custom).get_image().get_data() != baseline.get_data(), "Colour control " + str(key))


func without_name(look: Dictionary) -> Dictionary:
	var out := look.duplicate()
	out.erase("name")
	return out


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var maker = Maker.new()
	if not maker.load_layers():
		push_error("Could not load player layers")
		quit(1)
		return
	check(maker.body_count() == 1, "One body for every player (24 Nov)")
	for body in maker.body_count():
		check_body(maker, body)
	var old: Dictionary = maker.defaults()
	old.erase("body")
	check(maker.tidy(old).body == 0, "Older saved look")
	check(maker.tidy({"hair": 100}).hair == 13, "Choice clamping")
	# The character screen (creator.gd): since 24 Nov its lines start with Name, and Gender sets the pronouns
	# only, but switching it still offers that gender's starter hair and clothes.
	var creator = preload("res://scripts/creator.gd").new()
	creator.maker = maker
	creator.world = QuietWorld.new()
	root.add_child(creator)
	var gender: int = creator.ROWS.find(["body", "Gender"])
	check(creator.ROWS[0] == ["name", "Name"] and gender >= 0, "The screen opens with Name, then Gender")
	creator.show_for(maker.defaults(), true)
	check(creator._typing, "A new crew member starts by typing their name")
	creator.look.name = "Vega"
	creator._change(gender, 1)
	check(without_name(creator.look) == maker.defaults(1) and creator.look.name == "Vega", "Second starter has the tunic and ponytail from the reference, and keeps the name")
	creator._change(gender, -1)
	check(without_name(creator.look) == maker.defaults(0), "First starter restores its jacket and crop")
	creator.look.hairColor = "#37988b"
	creator._change(gender, 1)
	check(creator.look.hairColor == "#37988b" and creator.look.tops == maker.defaults(1).tops, "Custom hair colour survives a gender switch")
	var saved: Dictionary = maker.defaults()
	saved.tops = 7
	saved.topColor = "#d0a030"
	creator.show_for(saved, false)
	check(not creator._typing and creator.look.tops == 7, "Locker opens on the saved wardrobe")
	creator._change(gender, 1)
	check(creator.look.tops == maker.defaults(1).tops and creator.look.topColor == "#d0a030", "Locker gender switch offers the starter clothes but keeps your colours")
	creator._use_starter()
	check(without_name(creator.look) == maker.defaults(1), "Locker can apply the matching starter look to an existing save")
	var legacy := {"body": 1, "topColor": "#578d99", "hair": 7, "tops": 8}
	check(maker.tidy(legacy).topColor == legacy.topColor and maker.tidy(legacy).tops == 8 and maker.tidy(legacy).hair == 7, "Explicit saved choices survive new presets")
	creator.show_for(maker.defaults(), false)
	creator.row = creator.ROWS.find(["hairColor", "Hair colour"])
	creator._set_color_axis(0, 0.65)
	creator._set_color_axis(1, 0.8)
	creator._set_color_axis(2, 0.9)
	var colour := Color.html(creator.look.hairColor)
	check(absf(colour.h - 0.65) < 0.01 and absf(colour.s - 0.8) < 0.01 and absf(colour.v - 0.9) < 0.01, "Creator HSV sliders")
	check(maker.tidy(creator.look).hairColor == creator.look.hairColor, "Saving a custom colour")
	var keep: Dictionary = creator.look.duplicate()
	creator._click("preview/stand", Vector2.ZERO, MOUSE_BUTTON_LEFT)
	check(not creator._walking and creator.look == keep, "Inspecting a look at rest")
	creator._click("preview/walk", Vector2.ZERO, MOUSE_BUTTON_LEFT)
	check(creator._walking and creator.look == keep, "Resuming the walk")
	for key in Maker.CLOTHES:
		var samples: ImageTexture = maker.samples(key, creator.look)
		check(creator.look == keep, "Browsing leaves existing choices alone")
		var seen := []
		var count := 14 if key == "hair" else 10
		check(maker.choice_count(key) == count and samples.get_width() == count * 24, "Sample strip width " + key)
		for i in count:
			var sample := samples.get_image().get_region(Rect2i(i * 24, 0, 24, 48))
			check(not sample.is_invisible() and not seen.has(sample.get_data()), "%s sample %d is distinct" % [key, i])
			seen.append(sample.get_data())
		for i in creator.ROWS.size():
			if creator.ROWS[i][0] == key:
				creator.row = i
		creator._click("style/%s/%d" % [key, count - 1], Vector2.ZERO, MOUSE_BUTTON_LEFT)
		check(creator.look[key] == count - 1, "Click last " + key + " sample")
		creator._change(creator.row, 1)
		check(creator.look[key] == 0, "Wrap right through " + key)
		creator._change(creator.row, -1)
		check(creator.look[key] == count - 1, "Wrap left through " + key)
		creator._click("style/%s/%d" % [key,keep[key]], Vector2.ZERO, MOUSE_BUTTON_LEFT)
		check(creator.look == keep, "Only the selected style changes")
	creator.free()
	var kinds := {}
	for message in failures:
		kinds[message.get_slice(" in ", 0)] = int(kinds.get(message.get_slice(" in ", 0), 0)) + 1
	if not kinds.is_empty():
		print(kinds)
	for message in failures.slice(0, 15):
		push_error(message)
	if failures.is_empty():
		print("PASS: 100 clothing combinations on the one body, four directions and five rows, limb articulation, colours and save compatibility.")
	else:
		print("Failures: ", failures.size())
	quit(0 if failures.is_empty() else 1)

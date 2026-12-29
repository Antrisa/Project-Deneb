extends SceneTree
## Sample all eight columns in dialogue, including wardrobe and visitor strips.
## With graphics enabled, compare the displayed face to the imported art.
const Pad = preload("res://datapad/datapad.gd")
const Box = preload("res://scripts/dialogue_box.gd")
const CEL := 128
const STRIPS := [
	preload("res://art/portrait_sara_solid.png"),
	preload("res://art/portrait_ana.png"),
	preload("res://art/portrait_bram.png"),
	preload("res://art/portrait_ana_chernog.png"),
	preload("res://art/portrait_maren_weekend.png"),
	preload("res://art/portrait_hale.png"),
	preload("res://art/winter/portrait_jasper.png"),
	preload("res://art/summer/portrait_wren.png"),
]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	assert(STRIPS.size() == Box.EMOTES.size())
	var view := SubViewport.new()
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var pad := Pad.new()
	view.add_child(pad)
	pad.hud_hidden = true
	pad.talk = {"speaker": "Ana", "text": "Hello.", "portrait": "talk_portrait",
			"frames": STRIPS.size(), "frame": 0, "shown": 6, "done": true}
	var samples := 0
	var screens := [Vector2i(640, 360), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
	for screen in screens:
		view.size = screen
		pad.size = Vector2(screen)
		pad.extra_textures.erase("talk_portrait")
		pad.refresh()
		var before := pad.talk_rect(false)
		for i in STRIPS.size():
			var strip: Texture2D = STRIPS[i]
			assert(strip.get_size() == Vector2(CEL * STRIPS.size(), CEL))
			pad.extra_textures["talk_portrait"] = strip
			pad.talk.frame = i
			pad.refresh()
			assert(before == pad.talk_rect(false), "Loading the face must leave the text in place")
			var part := Rect2()
			for cmd in pad.commands:
				if cmd[0] == "g" and cmd[1] == "talk_portrait":
					part = Rect2(cmd[2], cmd[3], cmd[4], cmd[5])
					assert(cmd[6] == CEL * i and cmd[7] == 0 and cmd[8] == CEL and cmd[9] == CEL)
			var area: Rect2 = pad._layout * part
			var scale := pad._talk_face_scale()
			assert(area.size.is_equal_approx(Vector2.ONE * CEL * scale), "Keep every pixel")
			assert(area.position.is_equal_approx(area.position.round()), "Align both axes to screen pixels")
			assert(Rect2(Vector2.ZERO, Vector2(screen)).encloses(area))
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var result := view.get_texture().get_image()
				var src := strip.get_image()
				var start := Vector2i(area.position.round())
				for y in CEL * scale:
					for x in CEL * scale:
						var pixel := src.get_pixel(i * CEL + x / scale, y / scale)
						if pixel.a == 1.0:
							assert(result.get_pixel(start.x + x, start.y + y).to_rgba32() == pixel.to_rgba32(),
									"Pixel changed in %s at %s on %s" % [strip.resource_path, Vector2i(x, y), screen])
							samples += 1
	print("PASS ", STRIPS.size(), " columns at ", screens.size(), " sizes")
	if DisplayServer.get_name() != "headless":
		assert(samples > 0)
		print("PASS ", samples, " final portrait pixels matched the source")
	view.queue_free()
	await process_frame
	quit()
extends SceneTree
## Keep every source pixel on the screen even when the viewport is smaller
## than the 768 x 432 design. With a renderer, sample the final viewport too.
const Pad = preload("res://datapad/datapad.gd")
const PORTRAIT = preload("res://art/portrait_ana.png")
const CEL := 128


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var view := SubViewport.new()
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var pad := Pad.new()
	view.add_child(pad)
	pad.hud_hidden = true
	pad.talk = {"speaker": "Ana", "text": "Hello.", "portrait": "talk_portrait",
			"frames": 7, "frame": 1, "shown": 6, "done": true}
	var samples := 0
	var screens := [Vector2i(640, 360), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
	for screen in screens:
		view.size = screen
		pad.size = Vector2(screen)
		pad.extra_textures.erase("talk_portrait")
		pad.refresh()
		var before := pad.talk_rect(false)
		pad.extra_textures["talk_portrait"] = PORTRAIT
		pad.refresh()
		assert(before == pad.talk_rect(false), "Loading the face must leave the text in place")
		var part := Rect2()
		for cmd in pad.commands:
			if cmd[0] == "g" and cmd[1] == "talk_portrait":
				part = Rect2(cmd[2], cmd[3], cmd[4], cmd[5])
				assert(cmd[6] == CEL and cmd[8] == CEL and cmd[9] == CEL)
		var area: Rect2 = pad._layout * part
		var scale := pad._talk_face_scale()
		assert(area.size.is_equal_approx(Vector2.ONE * CEL * scale), "No shrinking after composition")
		assert(area.position.is_equal_approx(area.position.round()), "Align both axes to screen pixels")
		assert(Rect2(Vector2.ZERO, Vector2(screen)).encloses(area))
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var result := view.get_texture().get_image()
			var src := PORTRAIT.get_image()
			var start := Vector2i(area.position.round())
			for y in CEL * scale:
				for x in CEL * scale:
					var pixel := src.get_pixel(CEL + x / scale, y / scale)
					if pixel.a == 1.0:
						assert(result.get_pixel(start.x + x, start.y + y).to_rgba32() == pixel.to_rgba32(),
								"Portrait pixel changed at %s in %s" % [Vector2i(x, y), screen])
						samples += 1
	print("PASS portrait placement at ", screens.size(), " sizes")
	if DisplayServer.get_name() != "headless":
		assert(samples > 0)
		print("PASS ", samples, " final portrait pixels matched the source")
	view.queue_free()
	await process_frame
	quit()

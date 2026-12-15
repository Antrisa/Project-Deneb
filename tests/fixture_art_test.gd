extends SceneTree
# _spawn_prop and HotelBuilder divide strip width by still width. Exercise the
# imported textures so a missing rest frame, stretched loop or stale still fails.
const LOOPS := {
	2: ["arc_smelter", "plankton_vat"],
	4: ["festival_pot", "glow_fungus", "steam_vent"],
	8: [
		"air_scrubber", "arcade", "banner_pole", "barricade", "beacon_mast",
		"brazier", "breaker_panel", "cargo_loader", "console", "coolant_tank",
		"crystal_pedestal", "crystal_pedestal_empty", "customs_desk", "departures_board",
		"drinking_fountain", "fireplace", "front_armoury_1", "front_armoury_2",
		"front_bar_1", "front_bar_2", "front_bram_2", "front_common_2", "front_fab_1",
		"front_fab_2", "front_furn_1", "front_furn_2", "front_library_1", "front_library_2",
		"front_medbay_1", "front_medbay_2", "front_mess_1", "front_mess_2", "front_weaver_1",
		"front_weaver_2", "front_weaver_3", "front_weaver_4", "furnace", "holo_dais", "hologame", "holy_banner", "hopper",
		"lab_door", "launch_console", "launch_door", "mag_clamp", "market_canopy",
		"medical", "memory_core", "museum_centerpiece", "ore_analyzer", "ore_crusher",
		"pipe_rack", "precursor_mural", "pump", "scoreboard", "sensor_panel", "slag_bin",
		"sorting_machine", "spectrometer", "suit_locker_broken", "tape_archive", "terminal",
		"terminal_n", "test_rig", "treadmill", "wall_screen", "washer",
	],
}


func _pixels(key: String) -> Image:
	var texture: Texture2D = load("res://art/lunar/%s.png" % key)
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	# Ignore import-time colour bleeding into fully transparent pixels.
	var clean := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	clean.blit_rect_mask(image, image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	return clean


func _initialize() -> void:
	var total := 0
	for frames in LOOPS:
		for key in LOOPS[frames]:
			var rest := _pixels(key)
			var strip := _pixels("anim/" + key)
			var size := rest.get_size()
			assert(strip.get_size() == size * Vector2i(frames, 1), key + " strip registration")
			var moving := false
			for i in frames:
				var frame := strip.get_region(Rect2i(i * size.x, 0, size.x, size.y))
				assert(not frame.is_invisible(), "%s missing frame %d" % [key, i])
				if frame.get_data() != rest.get_data():
					assert(i > 0, key + " first frame differs from still")
					moving = true
			assert(moving, key + " has no movement")
			if key == "test_rig":
				assert(rest.detect_alpha() == Image.ALPHA_BLEND, "Translucent test rig glass")
			total += 1
	print("PASS: %d fixtures with matching rest images and non-empty animated frames." % total)
	quit()

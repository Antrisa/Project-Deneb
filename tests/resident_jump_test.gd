extends SceneTree
# Jump sheets use columns 0..3. Columns 1 and 2 can move the head far enough
# to lose the very top, even when all poses and frame timings are valid.
const Resident = preload("res://scripts/resident.gd")
const APEX_RISE := {
	"artie": 6, "corvin": 7, "eshu": 5, "ixali": 6, "moro": 5, "okko": 4,
	"saffi": 4, "sesska": 4, "tarbesh": 4, "tikka": 4, "tikka/summer": 4,
	"tikka/winter": 4,
	# Controls include hair and hats which touch the edge but are complete.
	"ana": 0, "garrick": 0, "wren": 0, "zaas": 0,
}


func _initialize() -> void:
	var resident := Resident.new()
	var checked := 0
	var repaired := 0
	for folder in APEX_RISE:
		var sheet := load("res://art/%s/jump.png" % folder) as Texture2D
		var expected := [0, 3 if folder == "tarbesh" else 0, APEX_RISE[folder], 0]
		for face in 4:
			for column in range(1, 4):
				var cell := Vector2i(column, face)
				var rise := resident._jump_top(sheet, cell)
				assert(rise == expected[column], "%s %s restores the matching part of the head" % [folder, cell])
				if rise > 0:
					var strip := resident._image_of(sheet).get_region(Rect2i(0, face * 48, 36, rise))
					assert(strip.get_used_rect().size.y in [1, 2])
					repaired += 1
				checked += 1
	resident.free()
	assert(repaired == 52)
	print("PASS: %d jump cells checked, %d clipped heads restored." % [checked, repaired])
	quit()

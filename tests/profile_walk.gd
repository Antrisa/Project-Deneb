extends RefCounted
# Check the outlines in actual playback order. A different tint on the
# same two legs can't pass. Coordinates are relative to the leading edge.
static func two_legs(label: String) -> bool:
	return label not in ["Eshu", "Okko", "Sesska"] and not label.begins_with("Tikka")


static func alternates(row: Image, facing: int) -> bool:
	var shapes := []
	var support := []
	for beat in 4:
		var foot := row.get_region(Rect2i(24 * beat, 37, 24, 11))
		if facing == 2:
			foot.flip_x()
		var shape := PackedByteArray()
		var sole := []
		for y in 11:
			for x in 24:
				var filled := foot.get_pixel(x, y).a > 0.5
				shape.append(int(filled))
				if filled and y == 8:
					sole.append(x)
				if filled and y > 8:
					return false
		if sole.is_empty() or shape in shapes:
			return false
		shapes.append(shape)
		support.append(sole.front() + sole.back())
	# The closer supporting boot passes behind the centre, the other
	# ahead. At each heel strike the planted boot reaches farther forward.
	return support[0] > support[1] and support[2] > support[3] and support[1] < support[3]


# Compare the lower legs when moving north or south. Each boot takes
# the weight over two beats as the other moves through its swing.
static func lifts(row: Image) -> bool:
	var shapes := []
	for beat in 4:
		var foot := row.get_region(Rect2i(24 * beat, 37, 24, 11))
		var shape := PackedByteArray()
		var sole := []
		for y in 11:
			for x in 24:
				var filled := foot.get_pixel(x, y).a > 0.5
				shape.append(int(filled))
				if filled and y == 8:
					sole.append(x)
				if filled and y > 8:
					return false
		if sole.is_empty() or shape in shapes:
			return false
		if (beat < 2 and sole.front() < 12) or (beat >= 2 and sole.back() >= 12):
			return false
		shapes.append(shape)
	return true


static func atlas(img: Image, facing: int) -> bool:
	var strip := Image.create_empty(96, 48, false, Image.FORMAT_RGBA8)
	for beat in 4:
		var pose: int = [1, 3, 2, 4][beat]
		strip.blit_rect(img, Rect2i(facing * 24, 48 * pose, 24, 48), Vector2i(beat * 24, 0))
	return alternates(strip, facing)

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


# Each diagonal pair supports the body for two beats. Check the actual
# visible contacts and the outline of the raised feet on all four keys.
static func scuttles(row: Image, facing: int) -> bool:
	var shapes := []
	var contacts := []
	for beat in 4:
		var feet := row.get_region(Rect2i(beat * 24, 37, 24, 11))
		if facing == 2:
			feet.flip_x()
		var shape := PackedByteArray()
		var touching: Array[int] = []
		for y in 11:
			for x in 24:
				var solid := feet.get_pixel(x, y).a > 0.5
				shape.append(int(solid))
				if solid and y == 8:
					touching.append(x)
				if solid and y > 8:
					return false
		if shape in shapes or touching.size() != 2:
			return false
		if touching[0] >= 12 or touching[1] < 12:
			return false
		shapes.append(shape)
		contacts.append(Vector2i(touching[0], touching[1]))
	if facing < 2:
		for beat in 4:
			# One inner foot and the opposite outer foot.
			if (contacts[beat].x > 6) != (beat < 2) or (contacts[beat].y > 17) != (beat < 2):
				return false
		return true
	for i in [0, 2]:
		if contacts[i].x <= contacts[i + 1].x or contacts[i].y <= contacts[i + 1].y:
			return false
	return contacts[0] != contacts[2] and contacts[1] != contacts[3]


static func atlas(img: Image, facing: int, four_legs := false) -> bool:
	var strip := Image.create_empty(96, 48, false, Image.FORMAT_RGBA8)
	for beat in 4:
		var pose: int = [1, 3, 2, 4][beat]
		strip.blit_rect(img, Rect2i(facing * 24, 48 * pose, 24, 48), Vector2i(beat * 24, 0))
	if four_legs:
		return scuttles(strip, facing)
	return lifts(strip) if facing < 2 else alternates(strip, facing)


# The pilot's profile is contact, stand, contact, stand. Each contact reaches
# well ahead of and behind the stand, with the heel and the back toe both down
# and open floor between them. The two contacts swap the near and far leg.
static func strides(img: Image, facing: int) -> bool:
	var feet := []
	for pose in [1, 3, 2, 4]:
		var foot := img.get_region(Rect2i(facing * 24, 48 * pose + 37, 24, 11))
		if facing == 2:
			foot.flip_x()
		if not foot.get_region(Rect2i(0, 9, 24, 2)).is_invisible():
			return false
		feet.append(foot)
	if feet[1].get_data() != feet[3].get_data() or feet[0].get_data() == feet[2].get_data():
		return false
	var stand: Rect2i = feet[1].get_used_rect()
	for i in [0, 2]:
		var sole := []
		for x in 24:
			if feet[i].get_pixel(x, 8).a > 0.5:
				sole.append(x)
		var reach: Rect2i = feet[i].get_used_rect()
		if reach.end.x < stand.end.x + 3 or reach.position.x > stand.position.x - 3:
			return false
		if sole.is_empty() or sole.back() - sole.front() + 1 < sole.size() + 3:
			return false
	return true

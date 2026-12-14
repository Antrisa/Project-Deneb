extends Sprite2D
## Text-free enamel set into the deck, below travellers' feet. Keep the
## symbol upright on both sides of a corridor. The HUD supplies the name.
const ICONS := preload("res://art/lunar/course_inlays.png")
const ORDER := [
	"main", "bram", "bar", "museum", "bathhouse", "bay", "sanctum", "eng", "hotel", "top", "east", "west"
]
const MapData := preload("res://scripts/map_data.gd")
const APPROACH := {"N": Vector2.UP, "W": Vector2.LEFT, "E": Vector2.RIGHT}


static func serves(entry: Array) -> bool:
	return (
		(entry[0] == "main" or entry[0] in MapData.INSET_DECKS) and entry[6] in APPROACH and entry[3] in ORDER
	)


func setup(entry: Array) -> void:
	texture = ICONS
	hframes = ORDER.size()
	frame = ORDER.find(entry[3])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * (16.0 / 24.0)
	var gate := Vector2(entry[1], entry[2]) * 16 + Vector2(8, 8)
	position = gate + APPROACH[entry[6]] * 32.0

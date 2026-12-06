extends Sprite2D

# Keep this order stable: the shared axe protocol appends these targets after MapData.TREES.
# Rectangles use the top-left tile and the footprint in tiles.
const SITES := {
	"timber": [Rect2i(4, 26, 3, 1), Rect2i(22, 30, 3, 1)],
	"nightfall2": [Rect2i(11, 33, 4, 1), Rect2i(33, 19, 1, 3), Rect2i(56, 12, 1, 4)],
	"nightfall3": [Rect2i(15, 52, 4, 1), Rect2i(41, 38, 1, 4), Rect2i(13, 8, 4, 1)],
	"nightfall4": [Rect2i(18, 55, 4, 1), Rect2i(26, 44, 1, 4)]
}
const HITS := {1: 3, 2: 2}
const SPLIT_SECONDS := [0.045, 0.045, 0.055, 0.060, 0.075, 0.085, 0.100, 0.120, 0.160]
const EMPTY := 12
var time_left := 0.0


func setup(area: String, footprint: Rect2i, tile_size: float, art_scale: float) -> void:
	var timber := area == "timber"
	var tile := footprint.position
	var file := "fallen_log_split" if timber else "log_%s_%d_%d" % [area, tile.x, tile.y]
	texture = load("res://art/woodcutting/%s.png" % file)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 13
	centered = false
	scale = Vector2.ONE * art_scale
	position = Vector2(tile.x + footprint.size.x * 0.5, footprint.end.y) * tile_size
	if timber:
		offset = Vector2(-52, -43)
	else:
		var frame_width := texture.get_width() / hframes
		offset = Vector2(-floorf(frame_width * 0.5), -texture.get_height() + 15)
		if footprint.size.y > 1:
			offset.y += 2
	set_process(false)


func set_notch(hits: int, need: int) -> void:
	frame = 2 if hits >= need - 1 else 1


func restore(cleared: bool, reset_hits: bool) -> void:
	if reset_hits or (cleared and not is_processing()):
		set_process(false)
		frame = EMPTY if cleared else 0
	elif not cleared and frame >= 3:
		set_process(false)
		frame = 0


func split() -> void:
	frame = 3
	time_left = SPLIT_SECONDS[0]
	set_process(true)


func _process(delta: float) -> void:
	time_left -= delta
	while time_left <= 0.0 and frame < EMPTY:
		frame += 1
		if frame == EMPTY:
			set_process(false)
		else:
			time_left += SPLIT_SECONDS[frame - 3]

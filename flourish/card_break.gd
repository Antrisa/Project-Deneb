extends Sprite2D
## Spawn in an effects layer at the old card's center. Hide the original on the same tick.
const FINISHES := ["smoke", "glass", "gilt"]
const ROOT := "res://art/arcade/flourish/deck/"
var elapsed := 0.0

static func spawn(layer: Node, center: Vector2, season: int, rank_value: int, finish: String) -> Sprite2D:
    if finish not in FINISHES or season < 0 or season > 3 or rank_value < 1 or rank_value > 13:
        push_error("Expected smoke, glass or gilt, a season from 0 to 3 and a rank from 1 to 13.")
        return null
    var sheet := load(ROOT + "%s_%d_%d.png" % [finish, season, rank_value]) as Texture2D
    if not sheet: return null
    var effect := new()
    effect.texture = sheet
    effect.hframes = 8
    effect.vframes = 6
    effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    effect.position = center.round()
    layer.add_child(effect)
    return effect

func _process(delta: float) -> void:
    elapsed += delta
    frame = mini(47, floori(elapsed * 30))
    if elapsed >= 1.6: queue_free()

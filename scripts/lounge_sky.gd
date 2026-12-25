extends MeshInstance2D
## Curved glazing in the Survey Level lounge. World dimensions use the 16 px map grid.
## The view is drawn by scripts/lounge_sky.gdshader from the station clock (23 Nov): the stars and the
## gas giant stay put, the sun crosses with the time of day and sets behind the giant in the evening,
## and the day's sky event plays over it. The old 32-frame loops made the sun bob back and forth.
const HEIGHT := 64
const WIDTH := 912
const LEFT := 144
const EVENTS := {
	3: "eclipse", 7: "gas_cloud", 9: "storm", 11: "meteors",
	15: "transit", 20: "aurora", 23: "storm", 26: "comet",
}
const EVENT_IDS := {
	"clear": 0, "eclipse": 1, "gas_cloud": 2, "meteors": 3, "transit": 4, "aurora": 5, "comet": 6, "storm": 7,
}
const LABELS := {
	"eclipse": "Solar eclipse", "gas_cloud": "Violet gas cloud", "meteors": "Meteor shower",
	"transit": "Moon transit", "aurora": "Polar aurora", "comet": "Comet passage", "storm": "Space storm",
}
const OBSERVATIONS := {
	"clear": "A turquoise storm turns beneath the giant’s ivory cloud belts.",
	"eclipse": "Around midday the sun slips behind the giant, and a sliver of gold clings to its blue limb.",
	"gas_cloud": "Violet gas drifts across the star field in wisps. The brightest stars shine through.",
	"meteors": "Bright trails fall in little groups. A second shower follows the first.",
	"transit": "A small moon casts a dark silhouette against the bright cloud belts.",
	"aurora": "Green curtains of light ripple above the giant’s pole.",
	"comet": "A pale comet passes the giant, trailing two thin tails.",
	"storm": "An ion storm rolls past the glass. Lightning forks through the charged gas.",
}
# Each run follows the baked sill: world x, width, bottom y (exclusive), slope.
const SILL := [
	[144, 80, 254, 0],
	[224, 96, 174, 0],
	[320, 112, 126, 0],
	[432, 80, 78, 0],
	[512, 176, 62, 0],
	[688, 80, 78, 0],
	[768, 112, 126, 0],
	[880, 96, 174, 0],
	[976, 80, 254, 0],
]

var clock: Node
var elapsed := 0.0
var show_time := 0.0

static func sky_for(day: int) -> String:
	return EVENTS.get(posmod(maxi(day, 1) - 1, 28) + 1, "clear")

func setup(station: Node) -> void:
	clock = station
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://scripts/lounge_sky.gdshader")
	material = shader_material
	texture = load("res://art/lunar/lounge_sky/frame.png")
	var vertices := PackedVector2Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for run in SILL:
		for offset in int(run[1]):
			var x := int(run[0]) + offset
			var bottom := int(run[2]) + int(run[3]) * offset
			var top := bottom - HEIGHT
			var start := vertices.size()
			vertices.append_array([Vector2(x, top), Vector2(x+1, top), Vector2(x+1, bottom), Vector2(x, bottom)])
			var u := float(x - LEFT) / WIDTH
			var u_next := float(x + 1 - LEFT) / WIDTH
			coords.append_array([Vector2(u, 0), Vector2(u_next, 0), Vector2(u_next, 1), Vector2(u, 1)])
			indices.append_array([start, start+1, start+2, start, start+2, start+3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	var glass := ArrayMesh.new()
	glass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = glass
	visibility_changed.connect(_sync_visibility)

func _sync_visibility() -> void:
	set_process(is_visible_in_tree())
	if is_visible_in_tree():
		_process(0.0)

func _process(delta: float) -> void:
	# a long but finite loop for the twinkling and drifting, so the numbers stay small
	elapsed = fmod(elapsed + delta, 3600.0)
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("minute", float(clock.get("minutes")))
	# a heart-event scene can ask for its own sky (scripts/cutscene.gd "sky"); otherwise the day's
	var wanted: String = str(clock.get("sky_override")) if clock.get("sky_override") != null else ""
	if wanted == "" and clock.get("night_events") != null:
		wanted = clock.night_events.sky_today()      # last night's sky hasn't cleared yet
	var sky: String = wanted if EVENT_IDS.has(wanted) else sky_for(int(clock.get("day")))
	# A closing ceremony shows the evening sky even if you arrived at
	# opening time. The station clock itself stays paused until the end.
	var show: bool = str(clock.get("sky_override")) != "" and clock.get("fest_state") == "on"
	show_time = show_time + delta if show else 0.0
	shader.set_shader_parameter("show_time", show_time)
	shader.set_shader_parameter("event", int(EVENT_IDS.get(sky, 0)))
	shader.set_shader_parameter("clock_time", elapsed)

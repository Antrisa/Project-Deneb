extends AudioStreamPlayer
## Sparse, local details above the room tone. One voice, independent
## timing and no repeats. Changing area also retires its reverb tail.
signal heard(sound: String, at: Vector2)

const Bus = preload("res://scripts/sound_bus.gd")
const Map = preload("res://scripts/map_data.gd")
const TILE := 16.0
const GAINS := {
	"caller_1": -17., "caller_2": -15., "caller_3": -18., "caller_4": -15.,
	"branches": -12., "vent": -14., "drip": -10., "ripple": -10.,
	"service": -17., "tools": -16., "pages": -17., "stone": -13.,
	"transport": -15., "relay": -14.,
}
const UNLIT := ["spooky_creak", "spooky_whisper", "spooky_call", "spooky_knock"]
var rng := RandomNumberGenerator.new()
var _cache := {}
var _room := ""
var _wait := 0.0
var _level := 0.0
var _out := 0.0
var last := ""
var _last_take := {}


func _ready() -> void:
	rng.randomize()


static func bank(area: String, listener: Vector2, hot: bool, random: RandomNumberGenerator) -> Vector2:
	# A surface splash must have water under it, including at docks,
	# on mirrored maps and at the corners of the farm's stream.
	var symbol := "O" if hot or area == "cav_45" else "Y"
	var tiles: Array = Map.AREAS.get(area, {}).get("floor", [])
	var origin := Vector2i((listener / TILE).floor())
	var choices := PackedVector2Array()
	for y in range(maxi(1, origin.y - 5), mini(tiles.size() - 1, origin.y + 6)):
		var row: String = tiles[y]
		for x in range(maxi(1, origin.x - 8), mini(row.length() - 1, origin.x + 9)):
			if row[x] == symbol and row[x - 1] == symbol and row[x + 1] == symbol and tiles[y+1][x] == symbol:
				choices.append(Vector2(x + .5, y + .5) * TILE)
	return Vector2.INF if choices.is_empty() else choices[random.randi_range(0, choices.size() - 1)]


func options(world, area: String, near: Dictionary) -> Array:
	var p: Vector2 = world.player.position / TILE
	var day: bool = world.minutes >= 360 and world.minutes < 1200
	var choices := []
	if area.begins_with("nightfall") and not world.story_flags.get("ward_lamps", false):
		return UNLIT.duplicate()
	if area.begins_with("cav_") or area in ["mine", "lake", "tunnels"]:
		choices = ["drip", "stone"]
	elif area.begins_with("nightfall") or area == "warden":
		choices = ["branches", "caller_4"]
	else:
		match area:
			"tidelight", "timber", "upperlake", "sunward", "springfarm":
				# Everlight stays at dusk, regardless of station time.
				choices = ["caller_1", "caller_2", "caller_3", "caller_4", "branches"]
			"agri":
				if day and Rect2(36, 4, 39, 39).has_point(p):
					choices = ["caller_2", "branches", "caller_3"]
			"east":
				if p.x >= 112:
					choices = ["caller_2", "caller_1", "branches"] if day else ["caller_4", "branches"]
			"eng", "fab":
				choices = ["tools", "relay"] if day else ["relay"]
			"west", "bay":
				if area == "bay" or p.x > 20:  # no public address out on the lunar pad
					choices = ["transport", "relay"]
			"hotel":
				if Rect2(12, 10, 30, 40).has_point(p) and day:
					choices = ["service", "pages"]
				elif Rect2(45, 9, 64, 31).has_point(p):
					choices = ["pages", "relay"]
			"bar", "mess":
				choices = ["service", "relay"]
			"library", "museum":
				if day:
					choices = ["pages", "relay"]
			"main":
				choices = ["relay"]
				if day and p.x > 151:
					choices.append("transport")
				elif day and p.distance_to(Vector2(138, 88)) < 12:
					choices.append("service")
	if near.has("springs") or near.has("blowers"):
		choices.append("vent")
	if near.has("brook") or near.has("shallows"):
		choices.append("ripple")
	return choices


func _sound(world, key: String) -> AudioStream:
	if key in UNLIT:
		var takes: Array = world.sound_takes.get(key, [])
		if takes.is_empty():
			return null
		var n := rng.randi_range(0, takes.size() - 1)
		if takes.size() > 1 and _last_take.get(key, -1) == n:
			n = (n + 1) % takes.size()
		_last_take[key] = n
		return takes[n]
	if not _cache.has(key):
		var path := "res://audio/ambience/%s.ogg" % key
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]


func _cue(world, key: String, near: Dictionary) -> void:
	var listener: Vector2 = world.player.position
	var spot := listener + Vector2(rng.randf_range(48, 127) * (-1 if rng.randi() % 2 else 1), -25)
	if key == "ripple" or (key == "vent" and near.has("springs")):
		spot = bank(_room, listener, key == "vent", rng)
		if spot == Vector2.INF:
			return
	elif key == "transport" and _room == "west":
		spot = Vector2(30, 21) * TILE
	elif key == "transport" and _room == "main":
		spot = Vector2(168, 107) * TILE
	elif key == "vent" and near.has("blowers"):
		var src: Vector3 = near.blowers
		spot = listener + Vector2(src.y / src.z * 180, 0)
	stream = _sound(world, key)
	if stream == null:
		return
	last = key
	_level = float(GAINS.get(key, -6.5)) + rng.randf_range(-1.5, .4)
	_out = 1.0
	bus = Bus.at(&"Ambience", spot.x - listener.x)
	pitch_scale = rng.randf_range(.92, 1.08)
	volume_db = _level
	play()
	heard.emit("steam" if key == "vent" and near.has("springs") else key, spot)


func update(world, delta: float, area: String, near: Dictionary, trim: float) -> void:
	var scene: bool = world.cutscene != null and world.cutscene.running
	var fishing: bool = world.fishing != null and world.fishing.active()
	var ward: bool = world.story_flags.get("ward_lamps", false)
	var moved := area != _room
	if moved:
		_room = area
		_wait = rng.randf_range(5., 12.)
	if playing:
		if moved or scene or fishing or (last in UNLIT and ward) or _out < 1.:
			_out = maxf(0., _out - delta * 4.)
		if _out <= 0.:
			stop()
		else:
			volume_db = _level + trim + linear_to_db(_out)
	if area == "" or scene or fishing or (world.dialogue != null and world.dialogue.active):
		return
	_wait -= delta
	if _wait > 0. or playing:
		return
	var choices := options(world, area, near)
	if choices.is_empty():
		_wait = rng.randf_range(3., 7.)
		return
	var woods := area.begins_with("nightfall") and not ward
	var garden := area in ["tidelight", "springfarm", "timber", "upperlake", "sunward"]
	_wait = rng.randf_range(10., 24.) if woods else rng.randf_range(8., 17.) if garden else rng.randf_range(13., 32.)
	if choices.size() > 1:
		choices.erase(last)
	_cue(world, choices[rng.randi_range(0, choices.size() - 1)], near)

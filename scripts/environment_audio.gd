extends Node
## A listener belongs to one local player. All distances are in map tiles.
## No camera zoom, peer positions or gameplay random numbers enter this mix.
const Map = preload("res://scripts/map_data.gd")
const Bus = preload("res://scripts/sound_bus.gd")
const TILE := 16.0
const SCAN_INTERVAL := .05
const VOICE_LIMIT := 6   # two shores, a landmark and a furnace, plus room for fades
const ROOT := "res://audio/ambience/"

# [sound, centre in tiles, near distance, limit, full gain in dB]
const SITES := {
	"main": [["jets", Vector2(115.5, 95.5), 3.6, 14, -12.0]],
	"hotel": [["jets", Vector2(60, 21.5), 3.3, 12, -14.0]],
	"tidelight": [["cascade", Vector2(38, 14.5), 4, 23, -8.5],
			["hearth", Vector2(75.5, 29.5), 2.5, 9, -10.0]],
	"springfarm": [["cascade", Vector2(52, 16.5), 2, 14, -9.0]],
	"timber": [["cascade", Vector2(50, 24.5), 2, 16, -9.5]],
	"upperlake": [["cascade", Vector2(33, 61.5), 2, 15, -10.0]],
	"nightfall3": [["cascade", Vector2(46, 30.5), 2, 16, -10.0]],
	"top": [["scanner", Vector2(23.5, 19.5), 2.2, 10, -17.0]],
	"eng": [["core", Vector2(70.5, 38), 3.6, 19, -11.0],
			["blowers", Vector2(10, 18.5), 2, 10, -15.0],
			["blowers", Vector2(69.5, 60), 4, 13, -15.0]],
	"east": [["blowers", Vector2(89, 65), 4, 12, -15.0],
			["blowers", Vector2(102, 65), 4, 12, -15.0]],
}
# Painted fireboxes in the cottage backgrounds. The iron stoves are
# smaller and mostly enclosed. Furnaces have their own active-job check.
const LOG_FIRES := {
	"el_okko": Vector2(2, 3.5), "el_garo": Vector2(7, 3.5), "el_farmhouse": Vector2(2, 3.5),
}
const STOVES := {
	"el_farmhouse": Vector2(17.5, 3.25), "el_farmshed": Vector2(9.5, 3.25),
	"el_ilvessa": Vector2(1.5, 3.25), "el_bow": Vector2(8.5, 3.25), "el_wren": Vector2(9.5, 3.25),
}

# A letter alone is ambiguous. For example O means a dry chasm in the
# upper caverns, a hot pool on the steam floors, and the sea on floor 45.
const BANKS := {
	"springfarm": "brook", "tidelight": "brook", "nightfall3": "brook",
	"timber": "brook", "upperlake": "shallows", "lake": "shallows",
	"east": "shallows", "agri": "shallows", "bathhouse": "shallows",
	"cav_45": "shallows",
}


class Voice:
	var key := ""
	var player: AudioStreamPlayer
	var panner: AudioEffectPanner
	var level := 0.0
	var target := 0.0
	var pan := 0.0

	func advance(delta: float, trim: float) -> void:
		var speed := 6.5 if target > level else 4.8
		level = lerpf(level, target, 1.0 - exp(-delta * speed))
		if target <= 0.0 and level < .001:
			player.stop()
			player.stream = null
			key = ""
			level = 0.0
			return
		panner.pan = lerpf(panner.pan, pan, 1.0 - exp(-delta * 7.0))
		player.volume_db = linear_to_db(maxf(.00001, level)) + trim


var _random := RandomNumberGenerator.new()
var _streams := {}
var _voices: Array[Voice] = []
var _area := ""
var _scan := 0.0
var cues := preload("res://scripts/location_cues.gd").new()


func _init() -> void:
	_random.randomize()
	add_child(cues)


func _new_voice() -> Voice:
	var voice := Voice.new()
	var bus := StringName("Environment %d" % _voices.size())
	var index := Bus.ensure(bus, &"Ambience")
	if AudioServer.get_bus_effect_count(index) == 0:
		AudioServer.add_bus_effect(index, AudioEffectPanner.new())
	voice.panner = AudioServer.get_bus_effect(index, 0)
	voice.player = AudioStreamPlayer.new()
	voice.player.bus = bus
	add_child(voice.player)
	_voices.append(voice)
	return voice


func voice_for(key: String) -> Voice:
	for voice in _voices:
		if voice.key == key:
			return voice
	return null


func _start(key: String, pan: float) -> Voice:
	var voice := voice_for("")
	if voice == null:
		if _voices.size() == VOICE_LIMIT:
			# The quietest tails will give up their slots on the next scan.
			return null
		voice = _new_voice()
	if not _streams.has(key):
		var path := ROOT + key + ".ogg"
		if not ResourceLoader.exists(path):
			return null
		var source: AudioStreamOggVorbis = load(path).duplicate()
		source.loop = true
		_streams[key] = source
	voice.key = key
	voice.panner.pan = pan
	voice.player.volume_db = -80.0
	voice.player.stream = _streams[key]
	voice.player.play(_random.randf() * voice.player.stream.get_length())
	return voice


# One recording for a whole river or row of machines. The loudest spot
# determines its level. Nearby spots share the direction, so a walk across
# a bridge pans smoothly and a second furnace cannot double the volume.
var _sources := {}


func _spot(key: String, offset: Vector2, near: float, far: float, gain: float) -> void:
	if offset.length_squared() >= far * far:
		return
	var level := gain * (1.0 - smoothstep(near, far, offset.length()))
	if level < .001:
		return
	var v: Vector3 = _sources.get(key, Vector3.ZERO)
	var weight := level * level
	v.x = maxf(level, v.x)
	v.y += clampf(offset.x * .082, -.5, .5) * weight
	v.z += weight
	_sources[key] = v


func _banks(rows: Array, at: Vector2, symbol: String, key: String) -> void:
	const RADIUS := 8
	var tile := Vector2i(at.floor())
	var gain := db_to_linear(-12.8 if key == "brook" else -14.5)
	var x0 := maxi(0, tile.x - RADIUS)
	var x1 := tile.x + RADIUS
	for y in range(maxi(0, tile.y - RADIUS), mini(rows.size(), tile.y + RADIUS + 1)):
		var row: String = rows[y]
		var x := row.find(symbol, x0)
		while x >= 0 and x <= x1:
			_spot(key, Vector2(x + .5, y + .5) - at, 1.6, RADIUS, gain)
			x = row.find(symbol, x + 1)


# Read permanent fires when entering a room. The electric apartment
# fixtures glow but do not burn logs. Only one voice plays per listener.
var _sites: Array = []


func _enter(area: String) -> void:
	_area = area
	_sites = SITES.get(area, []).duplicate()
	if LOG_FIRES.has(area):
		_sites.append(["hearth", LOG_FIRES[area], 1.6, 8, -12.])
	if STOVES.has(area):
		_sites.append(["hearth", STOVES[area], 1., 5, -19.])
	for prop: Array in Map.AREA_PROPS.get(area, []):
		if prop[0] == "fireplace" and prop[5] != "Electric hearth":
			var centre := Vector2(prop[1] + prop[3] * .5, prop[2] + prop[4] * .5)
			_sites.append(["hearth", centre, 2., 10, -10.5])
		elif prop[0] == "brazier":
			_sites.append(["hearth", Vector2(prop[1] + .5, prop[2] + .75), 1., 6, -18.])


func _nearby(world, at: Vector2) -> void:
	for site: Array in _sites:
		_spot(site[0], site[1] - at, site[2], site[3], db_to_linear(site[4]))
	var rows: Array = Map.AREAS.get(_area, {}).get("floor", [])
	if BANKS.has(_area):
		_banks(rows, at, "O" if _area == "cav_45" else "Y", BANKS[_area])
	if _area in ["agri", "east", "bathhouse"] or (_area.begins_with("cav_") and _area.contains("_steam")):
		_banks(rows, at, "O", "springs")
	if world.machines.is_empty():
		return
	var now: float = world.clock_now()
	for key in world.machines:
		var m: Dictionary = world.machines[key]
		if m.get("area") != _area or m.get("kind", "furnace") != "furnace" or now >= float(m.ready):
			continue
		if str(key).contains(":d") and not world.placed_nodes.has(key):
			continue
		_spot("hearth", (m.pos as Vector2) / TILE - at, 1.25, 8, db_to_linear(-8.5))


func _mix() -> void:
	for voice in _voices:
		voice.target = 0.0
	for key in _sources:
		var v: Vector3 = _sources[key]
		var pan := v.y / v.z
		var voice := voice_for(key)
		if voice == null:
			voice = _start(key, pan)
		if voice != null:
			voice.pan = pan
			voice.target = v.x


func _location(world, place: String, bed: String) -> String:
	if place in ["", "space", "battle", "creator"] or bed == "amb_reliquary":
		return ""
	if world.community_game != null and world.community_game.open:
		return ""
	if world.cutscene != null and world.cutscene.running and world.cutscene.amb_mode != "":
		return ""
	return world.current_area


func update(world, delta: float, place: String, bed: String, trim: float) -> void:
	var here := _location(world, place, bed)
	var moved := _area != here
	if moved:
		_enter(here)
	_scan -= delta
	if moved or _scan <= 0.0:
		_scan = SCAN_INTERVAL
		_sources.clear()
		if here != "":
			_nearby(world, world.player.position / TILE)
		_mix()
	for voice in _voices:
		if voice.key != "":
			voice.advance(delta, trim)
	cues.update(world, delta, "" if place.begins_with("fest:") else here, _sources, trim)


func location() -> String:
	return _area

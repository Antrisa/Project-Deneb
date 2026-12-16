extends Node
## Two independent transports. A quick turn back through a door can bring
## a fading track back up, right where it is. A third destination borrows
## a spare channel so that neither of the first two has to cut off.
signal finished

class Channel:
	var player: AudioStreamPlayer
	var key := ""
	var db := 0.0
	var power := 0.0
	var start := 0.0
	var goal := 0.0
	var time := 0.0
	var duration := 0.0

	func fade(target: float, seconds: float) -> void:
		start = power
		goal = target
		time = 0.0
		duration = seconds

	func stop() -> void:
		player.stop()
		player.stream = null
		key = ""
		power = 0.0
		goal = 0.0
		duration = 0.0

	func advance(delta: float, trim: float) -> void:
		if key.is_empty():
			return
		if time < duration:
			time = minf(duration, time + delta)
			# Interpolate power. From zero to full this is a sine fade,
			# with a complementary cosine on the outgoing channel.
			var k := sin(time / duration * PI * .5)
			power = lerpf(start, goal, k * k)
		if time >= duration:
			if goal == 0.0:
				stop()
				return
			power = goal
		player.volume_db = db + trim + linear_to_db(maxf(.0001, sqrt(power)))

var channels: Array[Channel] = []
var lead: Channel
var _bus: StringName
var _trim := 0.0


func setup(first: AudioStreamPlayer) -> void:
	_bus = first.bus
	_register(first)
	_extra()


func _register(player: AudioStreamPlayer) -> Channel:
	var channel := Channel.new()
	channel.player = player
	player.finished.connect(_finished.bind(channel))
	channels.append(channel)
	return channel


func _extra() -> Channel:
	var p := AudioStreamPlayer.new()
	p.bus = _bus
	add_child(p)
	return _register(p)


func _finished(channel: Channel) -> void:
	var was_lead := channel == lead
	channel.stop()
	if was_lead:
		lead = null
		finished.emit()


func _channel_for(key: String, restart: bool) -> Channel:
	var quietest := channels[0]
	for c in channels:
		if not restart and c.key == key and c.player.playing:
			return c
		if c.power < quietest.power or (c.key == "" and quietest.key != ""):
			quietest = c
	if quietest.power > 0.0 and channels.size() < 3:
		return _extra()
	quietest.stop()
	return quietest


func cue(key: String, stream: AudioStream, db: float, seconds: float, at := 0.0, restart := false) -> AudioStreamPlayer:
	var next := _channel_for(key, restart)
	# A second doorway can arrive before the previous destination was
	# even audible. Preserve the strongest outgoing voice, and shorten
	# the tail only for a third voice that was already quiet.
	var strongest: Channel
	for c in channels:
		if c != next and c.key != "" and (strongest == null or c.power > strongest.power):
			strongest = c
	for c in channels:
		if c != next and c.key != "":
			var tail := seconds if c == strongest else minf(seconds, .18 + seconds * c.power * 1.6)
			c.fade(0.0, tail)
	lead = next
	lead.db = db
	lead.fade(1.0, seconds)
	if lead.key == "":
		lead.key = key
		lead.player.stream = stream
		lead.advance(0.0, _trim)
		lead.player.play(at)
	return lead.player


func silence(seconds: float) -> void:
	lead = null
	for c in channels:
		if c.key != "":
			c.fade(0.0, seconds)


func stop() -> void:
	lead = null
	for c in channels:
		c.stop()


func pause(on: bool) -> void:
	for c in channels:
		if c.key != "":
			c.player.stream_paused = on


func advance(delta: float, trim_db := 0.0) -> void:
	_trim = trim_db
	for c in channels:
		c.advance(delta, trim_db)

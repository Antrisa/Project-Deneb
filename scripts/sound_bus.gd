extends RefCounted
## Game buses survive a trip back to the title screen. A send must always be
## to the left of its source, so create parents first and reuse them on reload.

static func ensure(bus: StringName, parent: StringName = &"Master") -> int:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, parent)
	return index


# Short sounds hold their pan until their tail ends. Two fixed sends per
# side keep overlapping steps independent of camera zoom and window size.
static func at(parent: StringName, dx: float) -> StringName:
	if absf(dx) < 14.0:
		return parent
	var pan := signf(dx) * (0.18 if absf(dx) < 60.0 else 0.4)
	var bus := StringName("%s %d" % [parent, roundi(pan * 100.0)])
	if AudioServer.get_bus_index(bus) < 0:
		var index := ensure(bus, parent)
		var effect := AudioEffectPanner.new()
		effect.pan = pan
		AudioServer.add_bus_effect(index, effect)
	return bus

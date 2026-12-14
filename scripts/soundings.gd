extends RefCounted
## An optional supply route. Recorders use the quiet Navy floors, so even
## an old game that emptied their chests can still follow the signal.
const DRUM := preload("res://art/lunar/tide_recorder.png")
const RECEIVER := preload("res://art/lunar/sounding_receiver.png")
const FIRST := "sounding_first"
const CHART := "sounding_chart"
const REPLY := "sounding_reply"
const SHALLOW := [10, 20, 30]
const STRIPS := {
	10:
	"The lift rattles four times. Under the rattle is the thin tick of a hammer on the far side of a door.",
	20:
	"Roots have grown through the case. Each time the line dips, a drop falls from the tip of the longest one.",
	30:
	"A rush of water, then the same little knock. At this depth the sound passes up through the soles of your boots.",
	40:
	"Two pen tips touch down. The first scratches a long, wavering line. After it stops, the second draws a tiny copy."
}
const NOTES := [0.75, 0.842, 0.945, 1.124, 1.263, 1.5, 1.684]

var receiver: Sprite2D
var water_mark: Sprite2D
var chart: Sprite2D
var desk: Dictionary
var stair: Dictionary
var kitchen: Dictionary


static func _fixture(
	world, target: Dictionary, sheet: Texture2D, frames: int, dy: int, rise: int
) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = sheet
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.hframes = frames
	sprite.scale = Vector2.ONE * world.ART
	sprite.position = target.pos + Vector2(0, dy)
	sprite.offset = Vector2(0, -rise)
	world.actors.add_child(sprite)
	world.area_sprites.append([sprite, target.area])
	sprite.visible = world.current_area == target.area
	return sprite


func setup(world) -> void:
	for t in world.things:
		if t.area == "mine" and t.name == "Survey console":
			desk = t
			receiver = _fixture(world, t, RECEIVER, 2, 8, 60)
		elif t.area == "mine" and t.name == "Flooded stair":
			stair = t
			water_mark = _fixture(world, t, preload("res://art/lunar/tide_mark.png"), 2, -16, 48)
		elif t.area == "eng" and t.name == "Kitchenette":
			kitchen = t
			chart = _fixture(world, t, preload("res://art/lunar/pen_copy.png"), 1, 9, 67)
	if world.datapad != null and world.datapad.pad != null:
		world.datapad.pad.sounding_note.connect(play_note.bind(world))
		world.datapad.pad.sounding_recorded.connect(record.bind(world))
	refresh(world)


static func recorded(world, n: int) -> bool:
	return world._flag("field_sounding_" + str(n))


static func missing(world) -> PackedStringArray:
	var left := PackedStringArray()
	for n in SHALLOW:
		if not recorded(world, n):
			left.append(str(n))
	return left


static func ready(world, n: int) -> bool:
	if n == 40:
		return world.events_seen.has(CHART) and world.custodians_found.has("shepherd")
	return world.events_seen.has(FIRST)


static func chapter(world) -> String:
	if not world.custodians_found.has("harbinger"):
		return ""
	if not world.events_seen.has(FIRST):
		return FIRST
	if not world.events_seen.has(CHART):
		return CHART if missing(world).is_empty() else "survey"
	if world.events_seen.has(REPLY):
		return "complete"
	if not world.custodians_found.has("shepherd"):
		return "quiet"
	return REPLY if recorded(world, 40) else "deep"


func refresh(world) -> void:
	if not is_instance_valid(receiver):
		return
	refresh_marks(world)
	var state := chapter(world)
	desk.hint = "Read the trace" if state in [FIRST, CHART, REPLY] else "Look"
	receiver.frame = 1 if state in [FIRST, CHART, REPLY, "complete"] else 0
	receiver.visible = world.current_area == "mine"
	for t in world.things:
		if t.kind == "recorder":
			_set_drum(world, t)


# Fixture visibility follows the room. The details on them are per-player
# and need refreshing when a co-op farmer joins with a different notebook.
func refresh_marks(world) -> void:
	if is_instance_valid(water_mark):
		water_mark.frame = int(world._flag("field_bell"))
		water_mark.self_modulate.a = 1.0 if world.events_seen.has(CHART) else 0.0
	if is_instance_valid(chart):
		chart.self_modulate.a = 1.0 if world._flag("field_night_copy") else 0.0


func at_point(world, point: Vector2) -> Dictionary:
	if world.current_area == "mine":
		if world._on_picture(receiver, point):
			return desk
		if world._on_picture(water_mark, point):
			return stair
	if world.current_area == "eng" and world._on_picture(chart, point):
		return kitchen
	return {}


func read_stair(world) -> void:
	var lines: Array = []
	if world.events_seen.has(CHART):
		if world._flag("field_bell"):
			world.sfx("relic_place", 1.3, -8.0)
			(
				lines
				. append(
					"You lift the little float. The bell gives a sweet, sharp note. Someone down the gallery whistles it back."
				)
			)
		else:
			(
				lines
				. append(
					"Two strokes of Job's blue paint shine on the posts. His thumbprint is still there, just under the higher one."
				)
			)
	if world._sea_open():
		lines.append(
			"The old chain lies in a coil on the landing. Cool air comes up from the underground lake."
		)
	else:
		lines.append_array(world.NpcData.LOOKS["Flooded stair"])
	world._say("Flooded stair", lines)


func read_copy(world) -> void:
	world.sfx("page_turn")
	(
		world
		. _say(
			"The night copy",
			[
				world._inspection("Kitchenette"),
				"The two waves are pinned above the mugs. There are six attempts at drawing a third, each on the back of a sugar packet.",
				"Under the smallest one, in block capitals, someone has written 'YOUR TURN'."
			]
		)
	)


func at_desk(world) -> void:
	var state := chapter(world)
	match state:
		FIRST, CHART, REPLY:
			if world.fest_state == "on" or world._festival_setting_up():
				world._say("Survey console", ["A note from Job. 'Away for the festival. I've left your traces here. Come back when the crew is home.'"])
				return
			world.cutscene.play(state)
		"survey":
			(
				world
				. _say(
					"Survey console",
					[
						(
							"Job needs three traces. Use the lift to reach the quiet floors. Still to record – %s."
							% ", ".join(missing(world))
						)
					]
				)
			)
		"deep":
			world._say(
				"Survey console",
				["A fourth line is creeping across the glass. Try the recorder on floor 40."]
			)
		"quiet":
			(
				world
				. _say(
					"Survey console",
					[
						"Three bright lines and one empty slot. Something far outside the mine is making the needle tremble."
					]
				)
			)
		"complete":
			var note: String = (
				"You pressed a copy of the last little wave into your field book."
				if world._flag("field_pocket_copy")
				else "Someone has pinned a copy of the little reply above the breakroom mugs."
			)
			world._say("Survey console", ["All four dials are steady. " + note])
		_:
			world._say(
				"Survey console",
				["Dusty paper reels and a chart of the lift stops. One pen is still moving, very slightly."]
			)


func journal(world) -> Array:
	var state := chapter(world)
	var location := "Mine"
	var lines := []
	var title := "Taking soundings"
	match state:
		FIRST:
			lines = [
				"A pen in the mine is recording the sound beneath your feet. Job could use a second pair of ears.",
				"Check the survey console in the blue room at the southwest end of the mine."
			]
		"survey":
			lines = [
				"Match the plates on the brass recorders by the Navy caches. Ride the cavern lift to each quiet floor.",
				"Floors left – " + ", ".join(missing(world)) + ".",
				"Return to the mine console for three fire opals."
			]
		CHART:
			lines = [
				"You have all three traces. Job can read them together.",
				"Take them to the survey console in the southwest corner of the mine."
			]
		"quiet":
			lines = ["Job made a tide chart from the first three traces. An empty slot waits on the console."]
		"deep":
			title = "The fourth pen"
			lines = [
				"The trace on the console has changed since you met the Shepherd. Try the brass recorder on cavern floor 40.",
				"Bring the trace back to the survey console in the southwest of the mine for two void sapphires."
			]
		REPLY:
			title = "The fourth pen"
			lines = [
				"The drum drew something twice. Take the fourth trace back to Job's survey console in the southwest corner of the mine."
			]
		"complete":
			title = "The fourth pen"
			lines = [
				"Job has his tide chart. Something small copied the shape of the wave.",
				(
					"Your copy is safe in your field book."
					if world._flag("field_pocket_copy")
					else "The night crew pinned their copy above the mugs in the Engineering break room."
				)
			]
		_:
			return []
	return [title, lines, state in ["quiet", "complete"], {"giver": "Job", "place": location}]


# Reserve only a well-connected tile with space on all sides. The case
# must never cover the lift, survey chest or the way down. This is
# deterministic so both players get the same footprint on a shared floor.
static func spot(world, key: String, info: Dictionary, chest: Vector2i, shaft: Vector2i) -> Vector2i:
	var up := Vector2i(info.up[0], info.up[1])
	var walk: Dictionary = world._cavern_passages(key)
	walk.erase(chest)
	var best := Vector2i(-1, -1)
	var score := INF
	for p in world._open_spots(key, info):
		var at := Vector2i(p[0], p[1])
		var d := at.distance_to(up)
		if d < 3.0 or at.distance_to(chest) < 3.0 or at.distance_to(shaft) < 3.0:
			continue
		var measure := absf(d - 4.5) + absf(at.distance_to(chest) - 5.0) * 0.25
		if measure >= score or not walk.has(at):
			continue
		if not walk.has(at + Vector2i.DOWN) or not walk.has(at + Vector2i.UP):
			continue
		if not walk.has(at + Vector2i.LEFT) or not walk.has(at + Vector2i.RIGHT):
			continue
		if not world._can_place_boulder(walk, [at]):
			continue
		score = measure
		best = at
	return best


static func _set_drum(world, t: Dictionary) -> void:
	var finished := recorded(world, t.floor)
	t.picture.frame = 2 if finished else (1 if ready(world, t.floor) else 0)
	t.hint = "Read trace" if finished else ("Tune" if ready(world, t.floor) else "Look")


func place(world, key: String, info: Dictionary, n: int, chest: Vector2i, shaft: Vector2i) -> void:
	if not STRIPS.has(n):
		return
	var tile := spot(world, key, info, chest, shaft)
	if tile.x < 0:
		push_warning("No free tile for survey recorder on " + key)
		return
	var sp := Sprite2D.new()
	sp.texture = DRUM
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = 3
	sp.scale = Vector2.ONE * world.ART
	sp.position = Vector2(tile * 16 + Vector2i(8, 16))
	sp.offset = Vector2(0, -21)
	sp.visible = key == world.current_area
	world.actors.add_child(sp)
	world.area_sprites.append([sp, key])
	world.cav_sprites.append(sp)
	world.blocked[key][tile] = true
	var t := {
		"kind": "recorder",
		"name": "Tide recorder",
		"hint": "Look",
		"area": key,
		"pos": sp.position - Vector2(0, 8),
		"radius": 22.0,
		"who": "",
		"cav": true,
		"floor": n,
		"picture": sp
	}
	_set_drum(world, t)
	world.things.append(t)


func examine(world, n: int) -> void:
	if recorded(world, n):
		world._say("Tide recorder", [STRIPS[n]])
	elif ready(world, n):
		world.datapad.pad.sounder.open(world.datapad.pad, n)
	elif n == 40 and world.events_seen.has(CHART):
		(
			world
			. _say(
				"Tide recorder",
				[
					"A double pen. The wire leads out through the roof of the cavern and up to the surface. The channel is quiet."
				]
			)
		)
	else:
		(
			world
			. _say(
				"Tide recorder",
				[
					"A brass drum wired into the bedrock. A plate on the back reads 'Forward traces to survey console, southwest mine.'"
				]
			)
		)


func play_note(notch: int, world) -> void:
	if notch > 0 and notch <= NOTES.size():
		world.sfx("relic_place", NOTES[notch - 1], -7.0)


func record(n: int, world) -> void:
	if n != world.cav_floor or not STRIPS.has(n) or not ready(world, n) or recorded(world, n):
		return
	world.story_flags["field_sounding_" + str(n)] = true
	refresh(world)
	world._save_game()
	var lines := [STRIPS[n]]
	if n == 40 or missing(world).is_empty():
		lines.append("Take the trace to the survey console in the southwest corner of the mine.")
	else:
		lines.append("Trace saved. Quiet floors still to visit – %s." % ", ".join(missing(world)))
	world._say("Tide recorder", lines)

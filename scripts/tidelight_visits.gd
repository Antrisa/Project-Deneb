extends RefCounted
# Station residents' days out at Everlight Falls (11 Dec, Z: "Ginger Island-style" days off).
#
# Once the Warden has gone home (story flag "warden_home", as for Artie's Fridays and Zaas's Sundays), a few of the
# residents who have the day off take the shuttle to Everlight. Who goes changes from day to day (a coin toss each,
# seeded by the day, so co-op players and reloads agree), up to MAX_A_DAY. Nobody goes on a festival day. They wait at
# Gate 2, are on the apron at Everlight, spend the morning and afternoon at their favourite spots there, have lunch at
# Moro's stream bar and supper round the fire (or on the green, when the fire's spare seats are taken), and are
# back on the station in time for the rest of their evening and bed.
#
# Built to survive the Everlight map redo: this file never names a tile on Everlight. Spots are names ("stream_bar",
# "green"), and their tiles live in MapData.TIDELIGHT["visits"], written by tools/everlight.py VISIT_SPOTS, which
# snaps each to an open tile when the maps are built. Here, a spot whose tile has turned solid moves to the nearest
# open tile, and a spot that has gone is skipped; with no "apron" spot, nobody goes. tests/tidelight_visits_test.gd
# checks every spot. docs/TIDELIGHT_VISITS.md lists the names the redo has to keep.

const MapData = preload("res://scripts/map_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")

const FLAG := "warden_home"
const MAX_A_DAY := 3
const CHANCE := 0.5                 # each resident with the day off, on any one day

# Times (minutes after midnight).
const LEAVE := 450                  # set off at 07:30 for the 09:00 shuttle
const LAND := 540                   # 09:00 on Everlight's apron
const MORNING := 555
const LUNCH := 750                  # 12:30, Moro's stream bar
const AFTERNOON := 840
const LATE := 1020                  # 17:00
const SUPPER := 1110                # 18:30, the fire
const BACK := 1230                  # 20:30, on the apron
const GATE_BACK := 1260             # 21:00, Gate 2
const HOME := 1265                  # start walking home five minutes after landing

# Station side: where they wait at Gate 2 in the Spaceport District (the station's map is not being redone).
# The villagers' shuttle days use 23-26, 29-31 at the same gate.
const GATE := [[22, 30], [22, 31], [27, 31], [27, 32]]

# Where each likes to spend the morning, the afternoon and the late afternoon (docs: echo-landing-everlight-cast and
# the residents' own docs). A spot that's gone or full falls through to the next, then to FALLBACK.
const FAVOURITES := {
	"Freya": ["beacon", "stream_bank", "green"],        # the old Collective mast: a shipwright's idea of a day off
	"Jasper": ["stream_bar", "allotments", "green"],    # Moro's smoked fish, and herbs that grow under a real sky
	"Evarra": ["allotments", "meadow", "green"],
	"Job": ["saw_shed", "stream_bank", "stream_bar"],
	"Quill": ["meadow", "cedar_rise", "green"],
	"Maren": ["meadow", "green", "stream_bank"],
	"Ix'ali": ["saw_shed", "cedar_rise", "stream_bar"],
	"Garrick": ["beacon", "cedar_rise", "stream_bar"],
	"Stu": ["stall", "stream_bar", "green"],
	"Ana": ["beacon", "lake_shore", "cedar_rise"],
	"Tar'Besh": ["beacon", "stall", "flower_hill"],
	"Zaas": ["lake_shore", "stream_bank", "green"],     # he has his own Sundays at the lake (tools/build.py)
	"Rusk": ["stream_bar", "stream_bank", "green"],     # a barman on his day off goes to someone else's bar
	"Bram": ["stall", "beacon", "stream_bar"],
	"Tikka": ["beacon", "saw_shed", "green"],
	"Sesska": ["flower_hill", "stall", "meadow"],
	"Owen": ["green", "meadow", "stream_bar"],
	"Tobbin": ["saw_shed", "stall", "green"],           # Okko's timber, at the source
}
const FALLBACK := ["green", "meadow", "stream_bank", "cedar_rise"]

# What they do at each spot: the first of these their action sheet has, facing the spot's way (else they stand).
const DOING := {
	"stream_bar": ["drink", "eat", "rest"], "stream_bank": ["fish", "rest", "watch"], "green": ["rest", "eat"],
	"fire": ["eat", "rest"], "stall": ["browse", "watch", "rest"], "saw_shed": ["watch", "rest"],
	"allotments": ["garden", "tend", "watch", "rest"], "cedar_rise": ["observe", "watch", "sketch", "rest"],
	"beacon": ["observe", "watch", "rest"], "meadow": ["read", "rest", "garden"],
	"lake_shore": ["fish", "observe", "rest"], "flower_hill": ["sketch", "read", "rest"],
}

# What they say at Everlight on a day out (main.gd _next_repeat adds these while they're there).
const TALK := {
	"Freya": ["That mast's older than anything on the station. Ilvessa says I can look, not touch. I'm mostly looking.",
		"[happy] No hull to patch, no engine to strip. I don't know what to do with my hands."],
	"Jasper": ["[happy] Moro smokes his fish over duskwood. I must know everything. He will tell me nothing. It is perfect.",
		"Herbs that grow under a real sky! They taste like they've been outside. Because they have!"],
	"Evarra": ["The allotments here get no lamps, only that low sun. Everything grows a little sideways, and sweeter for it.",
		"[happy] I've filled two pockets with seeds already. Don't tell Ilvessa. Actually, I asked her. She said yes."],
	"Job": ["Okko cuts timber like I cut rock. Slow, and listening to it.",
		"[happy] Fresh air. Doesn't taste of anything. Takes some getting used to."],
	"Quill": ["I brought a book and I haven't opened it. There's too much to look at.",
		"Nobody's ill out here. I keep checking. Habit."],
	"Maren": ["Grass under my feet. I'd forgotten how much I missed walking somewhere that isn't a corridor.",
		"[happy] Doctor's orders, {name}: one day a week where nobody needs you. I'm taking my own advice."],
	"Ix'ali": ["Okko keeps his axes sharp and oiled. I approve. I told him so. He was polite about it.",
		"From up on the rise you can see who's coming a long way off. Old habit, to look."],
	"Garrick": ["Off duty. I'm only checking the sight lines from habit.",
		"Quiet place. Kit would love it. Next time I'll bring them both."],
	"Stu": ["[happy] Corvin let me hold a glow lamp! I didn't drop it! I'm a guest. Guests don't carry things. I loved it.",
		"Moro asked how I take my tea. Nobody ever asks the lobby boy. I didn't know what to say. Two sugars, it turns out."],
	"Ana": ["Ivan would have mapped every ridge here by now. I'm just sitting with it.",
		"The beacon kept calling through the storm, all those years. I know a little about waiting for someone."],
	"Tar'Besh": ["Ilvessa let me copy the colony's founding names off the mast. They will have a case of their own.",
		"Corvin's stall is a museum where you may touch everything. I find it very stressful."],
	"Zaas": ["The lake reads clean. I tested it twice. I'm not working. I just like knowing.",
		"Running water that nobody pumps. Remarkable."],
	"Rusk": ["[happy] Someone else pouring, for once. Moro's a good barman. Don't tell him I said so.",
		"I came for the quiet. Then Moro started talking about fish. That's fine too."],
	"Bram": ["Corvin won't sell to me wholesale. Says it's all made here and it stays honest. I respect that. I hate it, but I respect it.",
		"The beacon's an old Collective rig. I could get a good price for the housing. I won't. It's still working."],
	"Tikka": ["That beacon ran for years on a cracked cell and stubbornness. I like these people.",
		"[happy] No alarms, no tickets, no one asking me where the spanner went. Sesska says I'm allowed to enjoy it."],
	"Sesska": ["The flowers on the hill close up when you breathe on them. I am taking the colours home for a weave.",
		"Corvin's pressed flowers are lovely. I may have bought all of them."],
	"Owen": ["Ilvessa keeps the village's records by hand. Every name, every season. I could weep.",
		"[happy] A whole day and nobody's asked me to find a book. I've read three."],
	"Tobbin": ["Okko showed me the grain on a duskwood log. You don't get that out of a crate, {name}.",
		"I'm here for wood, and the wood is very good. Also the tea."],
}


# The residents going today, in order (the first gets the first places at each spot). can_go(who) says whether
# someone could go at all: arrived, not married, not already off somewhere today.
static func visitors(day: int, can_go: Callable) -> Array:
	if not has_spots():
		return []
	var weekday: int = (day - 1) % 7
	var off: Array = []
	for who in NpcData.DAYS_OFF.keys():
		var days: Array = NpcData.DAYS_OFF[who]
		if (days.has(weekday) or days.has(float(weekday))) and can_go.call(who):
			off.append(who)
	off.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tidelight_visits:%d" % day)
	var out: Array = []
	for i in range(off.size() - 1, 0, -1):          # shuffle, the same way every time for this day
		var j: int = rng.randi_range(0, i)
		var t = off[i]
		off[i] = off[j]
		off[j] = t
	for who in off:
		if out.size() < MAX_A_DAY and rng.randf() < CHANCE:
			out.append(who)
	return out


# True when the map has what a day out needs: the apron, and at least one spot to spend the day.
static func has_spots() -> bool:
	var spots: Dictionary = MapData.TIDELIGHT.get("visits", {})
	return not _place("apron", 0).is_empty() and spots.size() > 1


# Their day out: base is the day they'd have had (its morning before LEAVE, its evening from HOME on), group is
# today's visitors(), who among them. [] if they're not going.
static func plan(who: String, base: Array, group: Array) -> Array:
	var me: int = group.find(who)
	if me < 0:
		return []
	var stops: Array = []
	# A launch from the far end of the station takes up to 360 tiles of
	# walking (80 game minutes). Have breakfast earlier on a shuttle day.
	if not base.is_empty() and int(base[0][0]) < 510:
		var morning: Array = base[0].duplicate()
		morning[0] = mini(int(morning[0]), LEAVE - 50)
		stops.append(morning)
	var gate: Array = GATE[me % GATE.size()]
	var wait: Array = _place("apron", me)
	stops.append([LEAVE, "west", int(gate[0]), int(gate[1]), 26, "r", "idle", -1])
	stops.append([LAND, wait[0], wait[1], wait[2], 26, wait[3], "idle", -1])
	var favs: Array = FAVOURITES.get(who, FALLBACK)
	var parts := [[MORNING, 0], [LUNCH, -1], [AFTERNOON, 1], [LATE, 2], [SUPPER, -2]]
	for part in parts:
		var at: Array = []
		var eat := false
		if int(part[1]) == -1:
			at = _pick(["stream_bar", "green"], who, group, LUNCH)
			eat = true
		elif int(part[1]) == -2:
			at = _pick(["fire", "green"], who, group, SUPPER)
			eat = true
		else:
			var order: Array = [favs[int(part[1]) % favs.size()]] + favs + FALLBACK
			at = _pick(order, who, group, int(part[0]))
		if at.is_empty():
			continue
		stops.append([int(part[0]), at[0], at[1], at[2], 26, at[3], "eat" if eat else "idle", _row(who, str(at[4]), str(at[3]), eat)])
	var back: Array = _place("apron", me)
	stops.append([BACK, back[0], back[1], back[2], 26, "d", "idle", -1])
	stops.append([GATE_BACK, "west", int(gate[0]), int(gate[1]), 26, "l", "idle", -1])
	# Keep one home stop. Repeating it at its usual start time can reset a
	# traveller halfway through their route. Some days off have no evening
	# stop at home, so use that resident's usual chair on those days.
	var bed: Array = []
	for s in base:
		if str(s[6]) == "sleep":
			bed = s.duplicate()
	if not bed.is_empty():
		var chair: Array = []
		for route in [MapData.SCHEDULES.get(who, []), base]:
			for s in route:
				if str(s[1]) == str(bed[1]) and str(s[6]) == "idle":
					chair = s.duplicate()
		if not chair.is_empty():
			chair[0] = HOME
			stops.append(chair)
			bed[0] = maxi(int(bed[0]), HOME + 85)
		stops.append(bed)
	return stops


# The first of these spots with a place free at that time, for who: [area, x, y, face, spot name], or [].
# Places are handed out in group order, so two visitors never share one.
static func _pick(order: Array, who: String, group: Array, at: int) -> Array:
	for name in order:
		var n := 0                                   # how many before me took this spot at this time
		for other in group:
			if other == who:
				break
			if _choice(other, group, at) == name:
				n += 1
		var p: Array = _place(str(name), n)
		if not p.is_empty():
			return p + [name]
	return []


# Which spot someone earlier in the group took at that time (the same rules as _pick, for them).
static func _choice(who: String, group: Array, at: int) -> String:
	var order: Array
	if at == LUNCH:
		order = ["stream_bar", "green"]
	elif at == SUPPER:
		order = ["fire", "green"]
	else:
		var favs: Array = FAVOURITES.get(who, FALLBACK)
		var k: int = {MORNING: 0, AFTERNOON: 1, LATE: 2}.get(at, 0)
		order = [favs[k % favs.size()]] + favs + FALLBACK
	var p: Array = _pick(order, who, group, at)
	return "" if p.is_empty() else str(p[4])


# The n-th place at a spot: [area, x, y, face], or [] if the spot or that place isn't there. A place whose tile
# is no longer open moves to the nearest open tile within 4.
static func _place(name: String, n: int) -> Array:
	var spot = MapData.TIDELIGHT.get("visits", {}).get(name, null)
	if spot == null:
		return []
	var area := str(spot[0])
	var slots: Array = spot[1]
	if name == "apron":
		n = n % max(slots.size(), 1)
	if n >= slots.size() or not MapData.AREAS.has(area):
		return []
	var t := Vector2i(int(slots[n][0]), int(slots[n][1]))
	var found := nearest_open(area, t, 4)
	if found.x < 0:
		return []
	return [area, found.x, found.y, str(spot[2])]


# The nearest open tile to t within r (t itself if it's open), or (-1, -1).
static func nearest_open(area: String, t: Vector2i, r: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1 << 30
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := t + Vector2i(dx, dy)
			var d := dx * dx + dy * dy
			if d < best_d and open(area, c):
				best = c
				best_d = d
	return best


# The map itself, as main.gd _solid_in reads it (without what's been set down or cleared since).
static func open(area: String, t: Vector2i) -> bool:
	var data: Dictionary = MapData.AREAS.get(area, {})
	if data.is_empty():
		return false
	var rows: Array = data["floor"]
	if t.y < 0 or t.y >= rows.size() or t.x < 0 or t.x >= str(rows[t.y]).length():
		return false
	if MapData.SOLID_FLOOR.contains(str(rows[t.y])[t.x]):
		return false
	var och: String = str(data["obj"][t.y])[t.x]
	return och == " " or MapData.OPEN_OBJ.contains(och)


# Their action-sheet row for what they do at a spot, facing that way, or -1 to just stand.
static func _row(who: String, spot: String, face: String, eat: bool) -> int:
	var rows: Array = MapData.ACTION_ROWS.get(who, [])
	var keys: Array = (["eat"] if eat else []) + DOING.get(spot, ["rest"])
	for k in keys:
		var i: int = rows.find("%s %s" % [k, face])
		if i >= 0:
			return i
	return -1

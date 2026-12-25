extends RefCounted
# One player's own things, for co-op (claude/echo-landing-coop.md, step 1, 29 Nov).
#
# main.gd keeps one of these per player in `players` (peer id -> PlayerState). `me` is the player on this
# screen. `actor` is the player whose action main.gd is running right now: it is `me`, except while the host
# runs something a second player did (see main.gd `as_player`). main.gd's old variables for these things
# (items, slots, selected, weapon, hp, energy, appearance, partner, events_seen, persons) are now properties
# that read and write the actor's copy, so all the single-player code keeps working unchanged.
#
# Shared by everyone and still plain variables in main.gd: credits, the day and clock, the farm, chests,
# machines, story flags, recipes, mail. Per-player mail and perks come with relationships (step 4). The hangar
# is each player's own (29 Nov): the host's is main.gd's plain variables, a guest's is kept here in `ship`.

var id := 1                    # the player's peer id (1 is the host, and the only player in single-player)
var items := {}                # item id -> how many they carry
var slots: Array = []          # which item sits in each bag slot ("" = empty); the first 8 are the hotbar
var selected := 0              # the selected hotbar slot
var weapon := ""               # "", "spear" or "sword"
var hp := 100
var energy := 270
var remote_gear := {}          # visual overlays from the peer, independent of their saved look
var appearance := {}           # the look chosen on the character screen (empty until chosen)
var partner := ""              # who they're dating ("" for no one)
var events_seen: Array = []    # heart events this player has seen
# Each resident as this player knows them: name -> the resident's dictionary. The shared parts (id, lines,
# pitch, portrait) are the same values for every player; met, talked_today, talks_today, friendship, next and
# intro_due are this player's own.
var persons := {}
# Where they are and what they're doing (co-op step 2). `area` and `pos` are the screen's own for `me`
# (main.gd current_area and player.position); for another player they come from their game.
var area := ""
var pos := Vector2.ZERO
var busy := false              # in a menu, a talk, a cutscene or between places: the clock stops only when everyone is
var avatar                     # their figure on this screen (scripts/player.gd with remote = true); null for `me`
var cav_floor := 0             # the cavern floor they are on (0 when not in the caverns); see main.gd cav_floors
var last_cav_key := ""         # the map their last floor used, so the next one looks different
var uuid := ""                 # a guest's own id, the same every time they join (net.gd); "" for the host
var sleeping := false          # in bed, waiting for the other player
var dir := 0                   # which way their figure faces (player.gd _dir), sent with where they are
var moving := false            # walking now, by their game (keeps the walk cycle going on your screen)
var wearing := {}              # a guest's gear (scripts/shops.gd wearing), kept with their own things
var worn_apart := true         # false for a guest block from before 6 Dec, when worn gear stayed in the bag too
var ship := {}                 # a guest's own hangar: ships, upgrades, hull, fuel, guns, crew (scripts/net.gd SHIP_OWN)
var own := {}                  # a guest's own progress: skills, gift tastes learned, the fish log, who they married
                               # (scripts/net.gd SELF_OWN; the host's are main.gd's plain variables)
var remote_cav := 0            # the cavern floor the other player says they're on
var in_scene := false          # a scene is playing on their game: they aren't shown on yours until it's over

# What each resident remembers of your talks (scripts/resident_talk.gd), and how it starts: the lines you've heard and
# when, the day you last spoke, and the last gift they liked.
const TALK_KEYS := {"heard": {}, "last_talk": 0, "gap": 0, "timely_day": -1, "weekday_day": -1, "liked_gift": "", "liked_day": -99}

const OWN_KEYS := ["met", "talked_today", "friendship", "next", "talks_today", "intro_due"]


# What's kept of a guest in the host's save, and what's sent between the two games.
func to_dict() -> Dictionary:
	var bonds := {}
	for who in persons:
		var st: Dictionary = persons[who]
		# (gifts: the day and week of their last gift from this player and how many this week; sulk_until: the
		# day they'll take gifts again after a break-up. 30 Nov: these were lost each morning for a guest.)
		bonds[who] = {"met": st.get("met", false), "friendship": st.get("friendship", 0), "next": st.get("next", 0),
			"intro_due": st.get("intro_due", false), "talked_today": st.get("talked_today", false),
			"talks_today": st.get("talks_today", 0), "farewell_said": st.get("farewell_said", false),
			"gift_day": st.get("gift_day", -1), "gift_week": st.get("gift_week", -1),
			"gifts_this_week": st.get("gifts_this_week", 0), "sulk_until": st.get("sulk_until", 0)}
		for key in TALK_KEYS:
			var kept = st.get(key, TALK_KEYS[key])
			bonds[who][key] = kept.duplicate() if kept is Dictionary else kept
	return {"items": items.duplicate(true), "slots": slots.duplicate(), "selected": selected, "weapon": weapon,
		"hp": hp, "hp_points": true, "energy": energy, "appearance": appearance.duplicate(true), "partner": partner,
		"events_seen": events_seen.duplicate(), "bonds": bonds, "wearing": wearing.duplicate(), "worn_apart": worn_apart,
		"ship": ship.duplicate(true), "own": own.duplicate(true)}


# The locker saves a base look. The appearance message also carries the
# current gear. A periodic bag snapshot must leave those overlays intact.
func set_remote_look(look: Dictionary) -> void:
	appearance = look.duplicate(true)
	remote_gear.clear()
	for key in look:
		if str(key).begins_with("worn_"):
			remote_gear[key] = appearance[key]
			appearance.erase(key)


func avatar_look() -> Dictionary:
	var visible_look := appearance.duplicate()
	visible_look.merge(remote_gear, true)
	return visible_look


func from_dict(d: Dictionary) -> void:
	if d.is_empty():
		return
	items = (d.get("items", {}) as Dictionary).duplicate(true)
	var saved_slots: Array = d.get("slots", [])
	if not saved_slots.is_empty():
		slots = saved_slots.duplicate()
	selected = int(d.get("selected", 0))
	weapon = str(d.get("weapon", ""))
	hp = int(d.get("hp", hp))
	if d.has("hp") and not d.has("hp_points"):
		hp *= 10              # kept before 11 Dec, in hearts: health is 100 points now
	energy = int(d.get("energy", energy))
	appearance = (d.get("appearance", {}) as Dictionary).duplicate(true)
	partner = str(d.get("partner", ""))
	events_seen = (d.get("events_seen", []) as Array).duplicate()
	wearing = (d.get("wearing", {}) as Dictionary).duplicate()
	worn_apart = bool(d.get("worn_apart", d.is_empty()))
	ship = (d.get("ship", {}) as Dictionary).duplicate(true)
	own = (d.get("own", {}) as Dictionary).duplicate(true)
	var bonds: Dictionary = d.get("bonds", {})
	for who in bonds:
		if persons.has(who):
			var st: Dictionary = persons[who]
			var b: Dictionary = bonds[who]
			for k in b:
				st[k] = b[k]


static func make(player_id: int, max_hp: int, max_energy: int) -> RefCounted:
	var ps = load("res://scripts/player_state.gd").new()
	ps.id = player_id
	ps.hp = max_hp
	ps.energy = max_energy
	return ps


# A new player joining a world that already has residents: the same people, all strangers to them.
func meet_everyone_from(template: Dictionary) -> void:
	persons = {}
	for who in template:
		var st: Dictionary = (template[who] as Dictionary).duplicate()
		st["met"] = false
		st["talked_today"] = false
		st["friendship"] = 0
		st["next"] = 0
		st["talks_today"] = 0
		st["intro_due"] = false
		st["farewell_said"] = false
		st["gift_day"] = -1
		st["gift_week"] = -1
		st["gifts_this_week"] = 0
		st["sulk_until"] = 0
		for key in TALK_KEYS:
			var start = TALK_KEYS[key]
			st[key] = start.duplicate() if start is Dictionary else start
		persons[who] = st

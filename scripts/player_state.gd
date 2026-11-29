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
# machines, story flags, the hangar, recipes, mail. Per-player mail and perks come with relationships (step 4).

var id := 1                    # the player's peer id (1 is the host, and the only player in single-player)
var items := {}                # item id -> how many they carry
var slots: Array = []          # which item sits in each bag slot ("" = empty); the first 8 are the hotbar
var selected := 0              # the selected hotbar slot
var weapon := ""               # "", "spear" or "sword"
var hp := 10
var energy := 270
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

const OWN_KEYS := ["met", "talked_today", "friendship", "next", "talks_today", "intro_due"]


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
		persons[who] = st

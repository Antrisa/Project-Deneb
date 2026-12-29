extends CanvasLayer
# The FTL-style space battle (21 Nov 2026). Real time; Space pauses. Power goes from the reactor to shields,
# engines, weapons and life support. Pick a weapon, then an enemy room, and it fires when charged. The pilot can
# walk the entire starter deck. Send the repair drone through the machinery bays to repair damage or boost
# a working system (ShipData.DRONE_BOOST).
#
# The screen (Zachary, 21 Nov): the Terran field datapad (ui/ship_screen.gd), with each ship in a window of its
# own, yours on the left and theirs on the right, so a ship of any size is fitted to its window: at a whole number
# of screen pixels per art pixel where it fits, shrunk only when it doesn't. Shots leave one window and come in
# from the edge of the other, as in FTL. Mock-up: battle_two_windows_x2.png in the Drive folder.
#
# main.gd owns the story around a fight: it calls start() with a fight, shows any dialogue (which pauses the
# battle), and gets on_end.call(result, hull_left) with result "won", "lost" or "fled". Ships, weapons and
# numbers are in scripts/ship_data.gd. Until the new ship art exists, enemy ships are drawn as simple shapes.

const ShipData = preload("res://scripts/ship_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")
const Cards = preload("res://scripts/space_cards.gd")       # (the drones' pictures, 7 Dec)
const ShipRuns = preload("res://scripts/ship_runs.gd")     # (what a stop's hazard does, for its tag, 8 Dec)
const SpaceLife = preload("res://scripts/space_life.gd")   # (the backdrops' light animation, 8 Dec)

# Page layout (768 x 432 page; see ui/ship_screen.gd).
# The page fills the window (ShipScreen.fill; Zachary, 22 Nov: "we need all the space we can get for co op later"),
# so the two ship windows and the panels are laid out from its size each frame (_layout_page). The panels and the
# readings row are drawn as designed on the old 768 x 432 page and moved into place with screen.shift().
var MY_WIN := Rect2(53, 75, 388, 218)        # your ship's window
var FOE_WIN := Rect2(447, 75, 268, 218)      # theirs
var PARTNER_WIN := Rect2()                   # co-op: your partner's ship, under yours
var SCENE_WIN := Rect2(53, 75, 662, 218)     # all the windows together: the one view of space behind them
const FOE_HEAD := 26.0                       # the top of their window: name, hull, shields (44 until 8 Dec)
const TAB_H := 10.0                          # the TARGET tab over their panel (8 Dec)
const EDGE := 12.0                           # the page's margin inside the case
var shift_left := Vector2.ZERO               # the reactor and weapons panels, and the status line
var shift_right := Vector2.ZERO              # the crew panel
var wide := 0.0                              # how much wider the weapons panel is than designed
const SHIELD_ROOM := 12.0                    # space kept round a ship for its shield bubble
const MOST_SCALE := 2.0                      # small ships are enlarged to fit, but no more than this
# Co-op (Zachary, 8 Dec: "anyway to make the ship parts of the screen bigger to be easier to read details in two
# ships on same screen"). Both ships share the left column's height, which is what limits them, so in co-op the
# two windows are the same height, each ship's name, readings and launch cards go in a column at the window's left
# (the windows have width to spare) instead of a band across its top and foot, the ship is fitted with less room
# round it, and its scale goes up in quarter screen pixels instead of whole ones: at 1080p your fighter is drawn
# at 1.5x instead of 1x, and the covered fighter at 1.25x instead of 0.86x as your partner's. The same day: "and
# what about bigger ships like the hymm ... and now how about 2 enemy ships". With two enemy ships each gets the
# column treatment too (at its window's right, the outer edge) instead of the 44-px band over it, and how wide the
# left column is (_left_width) is worked out so the smallest ship on the page is as big as it can be. The big
# ships can't get past about 0.8x at 1080p in a window half the height, so Zoom (Z; it was holding Shift) draws the
# ship under the pointer over the whole battle area for a closer look (_paint_look): the Hymn at 1.5x.
const SIDE_COL := 112.0                      # the column at the side of each ship's window
const REACTOR_GROW := 84.0                   # how much wider the Reactor is than designed (8 Dec); Weapons give it up
const POD_TABS := 38.0                       # the room the pods' two tabs and their timer take beside their bars
# 8 Dec, later: "can you move crew to the left of the ship like in FTL and where it looks like you have drone
# control now, so swap the two". Your crew (and you) are listed down the column at your window's left, solo too,
# FTL-style, and the drone controls (the repair drone, the launch cards and the pod tabs) take the crew panel's
# place at the bottom right. Your partner's column lists their crew the same way (nothing in it can be clicked).
# Then, shown FTL's screen: "i just meant the crew tab, but i like the expanded space art, but i want to keep some
# of that terran datapad style, if we can somhow mech both styles together". So the datapad stays (its paper case,
# readings strip and panels) round one open view of space: the windows' boxes are gone and the ships float in it,
# each crew member is a paper card down the left (FTL's crew list in the datapad's paper), and each enemy sits in a
# TARGET panel (a hostile tint, the datapad's rim and an ochre tab). docs/mockups/battle_datapad_space.png.
# And then: "seperate the player and co op parter by a line ... that out and back ... is it breaching pods, if so i
# want those controls by its reactor bars. also the screen can be bigger if we remove the bottom tool tips 1-3
# weapons pause etc, move the pause next to jump ... make the reactor window longer". So a line between your side
# and your partner's; the pods' launch and recall tabs beside their bars in the Reactor; no key-hint line (what to
# do next, when there is something, shows on a tag at the foot of the space view); Pause beside Jump; the panels
# 30 px lower and the space that much taller; and the Reactor 84 px wider, its columns spread to fit (the Weapons
# narrower).
const COOP_ROOM := 3.0                       # space kept round a ship (its shield bubble hugs it closer)
const COOP_STEP := 0.25                      # screen pixels per art pixel go up in these steps
# 8 Dec, later still: "does shift to look closer make the ship views different sizes if so maybe you can put that on
# the screen maybe where fly solo is ... Jump can go in the top middle of screen so it can be bigger. Out and back
# just look dumb ... for emps and breachign pods, how do we handle the cool down, in FTL they has a little timer ...
# the combat screen can be made a little bigger even if you move up the boder on top". So the closer look is Z, or
# the Zoom button at the foot of the left column (beside Fly solo in co-op), and it stays until Z, Esc, right-click
# or Back, with tabs along its top to switch ships. Jump is big in the middle of the title row, filling as the fold
# drive charges, with Pause beside it. Your readings (hull, shields, evasion, air) are on a card at the top of your
# column, FTL's corner, so the strip under the title row is gone and the space view starts right under it. The
# pods' tabs keep their arrow art, with a striped timer beside them as FTL has. An ionised system shows a blue bar
# draining (on its column in the Reactor and under its room's icon) for as long as it's off.
const TOP_ROW := 31.0                        # the space view's top, right under the title row
const LOOK_TABS := 22.0                      # zoomed in: the band along the view's top for its tabs
# The panels' headings (8 Dec, last: "is good" to docs/mockups/battle_cleanup_and_slim_panels.png): a small ochre
# tab inside each panel's top-left corner, under its top line, like the TARGET tab, with what sat by the heading
# (free power, parts, missiles, Autofire) on the same row. The panels were 83 px with a 22-px heading row; they're
# 74 now (their tops come down 9, the contents stay put), and the space view is 9 px taller.
const PANEL_TOP := 306.0                     # the panels' top line, in the designed page's pixels (297 before)
const PANEL_H := 74.0
const REACTOR_SYS := ["shields", "engines", "weapons", "life"]
const SYS_LABEL := {"shields": "SHD", "engines": "ENG", "weapons": "WPN", "life": "O2"}
const SYS_NAME := {"shields": "Shields", "engines": "Engines", "weapons": "Weapons", "life": "Oxygen"}
const REPAIR_ORDER := ["shields", "weapons", "cannon", "pilot", "engines", "life", "drones"]
const INK := Color("373b36")          # as ui/ship_screen.gd
const MUTED := Color("595e55")          # as ui/ship_screen.gd
const OCHRE := Color("a45736")          # as ui/ship_screen.gd
const ORANGE := Color("ac5c36")          # as ui/ship_screen.gd
const DIM := Color("969cb0")
const GOLD := Color("fadc5a")
const GOOD := Color("5adc6e")
const BAD := Color("e6463c")
const SHIELD_BLUE := Color("5ab4ff")
# The shield bubble, FTL-style (Zachary, 21 Nov: "instead of a blue line an actual bubble"): see-through blue with a
# faint hex pattern that thickens toward the edge and a bright rim, over the ship; a ripple where a shot is blocked.
var shield_texes := {}          # bubble pictures by size, made once
var mount_cover_texes := {}
# Weapons (Zachary, 21 Nov: lasers, missiles and beams): each gun drawn on its mount from art/ships/weapons/<id>.png,
# six frames (idle, charging 1 and 2, ready, firing 1 and 2; tools/dev/ship_art/weapons2x.py), missiles from
# art/ships/shots/missile.png, and beams cutting a line across rooms.
var weapon_texes := {}
var missile_tex: Texture2D
var repair_drone_tex: Texture2D
var beams: Array = []            # {"at_player", "from", "a", "b" (target picture px), "t", "dmg", "color", "hit", "rooms"}
const BEAM_TIME := 0.9
# Crew sprites, FTL-style (Zachary, 21 Nov: "mini people sprites like ftl and player in a space suit"):
# art/ships/crew/<kind>.png, 48 x 48 frames (tools/dev/ship_art/crew2x.py), rows: walk down, up, right (left is right
# mirrored), idle, typing at a console facing up, right, down, repairing, knocked out, fighting, putting out a fire.
# Who crews which ship:
var crew_texes := {}
const CREW_KIND := {"terran_patrol": "terran_marine", "zaash_skiff": "zaash", "vuultam_garden": "vuultam",
	"moogli_trader": "moogli", "ervani_courier": "ervani", "scyldar_lantern": "scyldar", "arachnay_weaver": "arachnay",
	"collective_freighter": ["vuultam", "moogli", "ervani", "scyldar", "arachnay"],
	"glass_warden": "glass_mote"}       # the Custodian guardian's motes (2 Dec): no sprite yet, so they're drawn as tokens
const CREW_ROW := {"walk_down": 0, "walk_up": 1, "walk_right": 2, "idle": 3, "work_up": 4, "work_right": 5, "work_down": 6,
	"repair": 7, "down": 8, "fight": 9, "extinguish": 10, "shoot": 11}
# Hazards from the rare weapons: rooms on fire and rooms full of gas, by room id: {"t": seconds left, "acc"}.
var my_fires := {}
var foe_fires := {}
# Hull breaches (2 Dec): room id -> {"t": seconds of work left to patch it}. Air rushes out of a breached room
# (AIR_BREACH a second) until crew working in it (or your drone) patch the hole; their crew see to theirs.
var my_breaches := {}
var foe_breaches := {}
const BREACH_WORK := 5.0        # seconds of one person's work to patch a breach
const AIR_BREACH := 0.16        # air a second out of a breached room
static var breach_hint_said := false
var foe_gas := {}
var shield_jam := 0.0            # ion on your shields: they don't come back while this runs
var e_shield_jam := 0.0
const FIRE_TIME := 12.0          # a fire left alone burns this long
const FIRE_HURT := 3.0           # seconds of burning for each bar of damage to the room's system
const FIRE_CREW := 6.0           # crew health lost a second in a burning room
const GAS_CREW := 12.0           # ... and in a gassed one
const SHIELD_JAM := 4.0
# Air, room by room (Zachary, 22 Nov: "every ship need 1 or 2 airlocks to vent air for fires"), 0..1 by room id.
# Life support fills every room; open doors even it out; an open airlock (a striped hatch to space) empties its room.
# Fire eats air and dies fast without it; crew choke in thin air. You have your suit: when the cockpit runs out, it
# holds SUIT_AIR seconds.
var my_air := {}
var foe_air := {}
var suit_air := 25.0
const SUIT_AIR := 25.0
const AIR_REFILL := 0.04         # a second, for each bar of life support
const AIR_LEAK := 0.012          # a second, in every room, with life support down
const AIR_VENT := 0.35           # a second, out through an open airlock
const AIR_MIX := 1.5             # how fast two rooms with an open door between them even out
const AIR_BURN := 0.03           # a fire eats this much a second
const AIR_THIN := 0.15           # below this, crew choke ...
const AIR_CHOKE := 5.0           # ... losing this much health a second
const FIRE_SPREAD := 8.0         # a fire with air to burn reaches the next room this often (open doors; shut ones 1 in 3)
# Effects (tools/dev/ship_art/fx2x.py): fire and smoke loop over burning rooms, 48 x 48 a cell, 4 frames; a hit is a
# 6-frame blast where a shot lands.
var fx_fire: Texture2D
var fx_smoke: Texture2D
var fx_hit: Texture2D
var impact_sheets := {}
var custodian_packets := {}
var prism_contact: Texture2D
var blasts: Array = []           # {"pos" (page), "t", "k"}
const BLAST_FRAME := 0.07
const FIRE_SPOTS := [Vector2(0.08, 0.46), Vector2(0.42, 0.29), Vector2(0.29, 0.5)]   # top-left of each small fire, in cells
const GUN_FRAME := {"small": Vector2(64, 24), "big": Vector2(96, 32)}
const GUN_MOUNT := {"small": Vector2(6, 12), "big": Vector2(8, 16)}
const GUN_FLASH_X := {"small": 54.0, "big": 81.0}   # point inside the muzzle flash on the firing cel, in art pixels
var shield_hits: Array = []      # {"mine", "pos" (page), "t"}
const YOU := Color("ffc878")
const DRONE := Color("f2c94c")
const DOOR := Color("fb7412")

var world                        # main.gd
var open := false
var paused := false
var on_end: Callable = Callable()
var fight: Dictionary = {}
var result := ""                 # "" while fighting, then "won", "lost" or "fled"
var result_text := ""
var end_timer := 0.0
# After a win (30 Nov, Zachary: "after fights ... lets just sit there and repair and then you press jump like ftl"):
# once the wreck has broken up, the fight stays on screen. Your crew and drone go on mending and putting out fires,
# and the Jump button takes you on (main.gd's on_end). Not after a story fight or in co-op, which carry on at once.
var calm := false
const CALM_RESULTS := ["won", "escaped", "spared"]

var screen: ShipScreen
var me_ship: Dictionary = {}         # your ship, built for battle (ShipData.build): rooms, doors
var ship_tex: Texture2D
var interior_tex: Texture2D          # your ship's cut-away
var enemy_tex: Texture2D
var enemy_inside: Texture2D      # their cut-away, when the art has one
# Just the dark frame round each cut-away's rooms (frame*.png beside interior*.png, kit2x.save_interior), drawn over
# the guns so their back ends tuck under it (Zachary, 22 Nov).
var my_frame_tex: Texture2D
var enemy_frame_tex: Texture2D
const GUN_TUCK := 0.0            # art pixels a gun sits back from its mount
# Breaking up, FTL-style (Zachary, 21 Nov): an enemy blown apart splits into pieces with its insides showing
# (art/ships/<id>/gib_N.png, tools/dev/ship_art/gibs2x.py) that drift apart and spin; when you're beaten, bits break
# off your fighter (chip_N.png, interior_broken.png) and it makes an emergency jump home. The fold jump streaks too.
var foe_gibs: Array = []         # {"tex", "c": its middle in art px, "dir", "spin"}
var my_chips: Array = []
var broken_tex: Texture2D
var break_t := -1.0              # seconds since the enemy broke up (-1: it hasn't)
var lose_t := -1.0               # seconds since your ship was beaten
var jump_t := -1.0               # seconds since your ship started its jump (emergency or fold)
const BREAK_FLASH := 0.45        # the ship flashes with blasts this long before it splits
const JUMP_AT := 2.1             # when beaten: bits break off, the drive charges, then this many seconds in it jumps
var my_xf := Transform2D.IDENTITY    # your ship picture -> page
var foe_xf := Transform2D.IDENTITY   # theirs

# your ship
var hull := 0
var hull_max := 0
var reactor := 0
var sys := {}                    # name -> {"max", "power", "damage"}
var layers := 0
var shield_timer := 0.0
var uplink := false              # S.A.R.A.'s link near the Landing: one extra shield layer
var oxygen := 100.0
var weapons: Array = []          # [{"id", "charge", "target", "on"}]
var selected := -1               # weapon picked and waiting for a target
# A beam is aimed like FTL's (Zachary, 2 Dec: "beams dont act like FTL where its a line that can target multiple
# rooms"): click where the cut starts on their ship, then which way it goes; it cuts the weapon's "length" from
# there, through every room on the way. beam_start is the first click, in their ship's pixels, until the second.
var beam_start := Vector2(-1, -1)
var hover_weapon := -1          # the weapon card under the pointer (its effects go in the status line)
var autofire := false
var fold := 0.0                  # fold drive charge, 0..100
var drone_pos := Vector2.ZERO    # in ship-picture pixels
var drone_path: Array = []       # points still to walk
var drone_tile := Vector2i(-1, -1)
var drone_room := "drones"
var drone_goal := ""
var drone_work := 0.0
var drone_selected := false      # clicked, waiting for a bay to go to
var drone_last := "drones"       # the room the drone is in, or last walked into
# ---- the drone bay's drones (7 Dec; ShipData.DRONES). Zachary: "lets star with 4 drones. repair drone, laser
# drone, ion drone, boarding drone" (simple for now). The repair drone is the one above (drone_pos...); the laser and
# ion drones launch from the bay for a drone part and circle their ship, firing on their own; the boarding drone
# flies into the room you click and fights there as one of your boarders (in my_crew, "drone": true). A new hit on
# the bay knocks out the drone launched last; an ionised bay holds their fire; a lost drone rebuilds in DRONE_REARM.
var bay_drones: Array = []        # the bay's drones this fight, slot by slot ("" empty)
var repair_drone := false         # one of them is the repair drone
var drones_out: Array = []        # laser and ion drones out: {"id", "slot", "foe", "a" (round their ship), "t" (out), "cool",
                                  #  "room"/"aim" (the room it goes for next, and its middle), "turn" (the way the
                                  #  drone faces on the page), "shot_t" (seconds since it fired)}
var drone_aim := -1               # the boarding drone's slot, waiting for a room on their ship
var drone_wait: Dictionary = {}   # slot -> seconds before a lost drone can launch again
var bay_hits := 0                 # the bay's damage as last seen
const DRONE_ORBIT := 0.45         # radians a second round their ship
const DRONE_FLY := 1.2            # seconds to fly out to it

# the enemy
var foe: Dictionary = {}
var foe_id := ""
var e_hull := 0
var e_hull_max := 0
# 23 Nov: captures, surrender, fleeing, hazards and augments (all set from the fight's settings by main.gd)
var captured := false              # won by downing their crew with the ship still whole
var surrender_asked := false
var offer_open := false            # the surrender window is up over the fight (datapad style)
var offer_vote := ""               # co-op: your answer to the offer ("yes" lets them go, "no" fights on), "" not yet
var offer_partner := ""            # ... and your partner's
var e_flee := -1.0                 # their fold drive charging to escape, 0..100 (-1: not trying)
var hazard := ""                   # "asteroids", "flare", "nebula", "ion_storm" or ""
var backdrop_tex: Texture2D = null  # the scene behind both ship windows (art/ships/backdrops, fight["backdrop"])
var hazard_t := 0.0
var hazard_rect := Rect2()          # where the title row names it (_paint_hazard_tag), for its hover words
const HAZARD_NAME := {"asteroids": "ASTEROIDS", "flare": "SOLAR FLARES", "nebula": "NEBULA", "ion_storm": "ION STORM"}
var augments: Array = []
var e_sys := {}
var e_layers := 0
var e_shield_timer := 0.0
var e_weapons: Array = []
var e_crew := 0                  # how many of their crew are still standing
# Their crew (Zachary, 21 Nov): each starts at a station (pilot, weapons, shields, engines; any extra in a spare
# room) and walks off to repair a damaged room, then goes back. Manning a station helps that system a little;
# with nobody in the cockpit they can't dodge. A hit on a room hurts whoever is in it.
# Each: {"home", "room" (where they are; "" while walking), "target", "pos" (ship picture), "hp", "task"}.
var e_crew_list: Array = []
var e_room_repair := {}          # room id -> seconds of repair work done on it
const CREW_SPEED := 22.0         # picture pixels a second
const CREW_HP := 100.0
const CREW_HIT := 15.0           # health lost per point of damage when a shot hits their room
const STATIONS := ["pilot", "weapons", "shields", "engines", "cannon"]
# Your crew and boarding (Zachary, 22 Nov; claude/echo-landing-boarding.md). Only when the fight gives you a ship with
# a crew ("player_ship" and "crew" in the fight); the starter flies with just you and the drone.
var crew_mode := false
var boardable := false           # a crewed ship other than the starter: their pods may come for it (30 Nov)
var my_crew: Array = []          # {"name", "kind", "named", "you", "hp", "ship" ("me", "foe" or "pod"), "room", "last",
                                 #  "target", "pos", "path", "path_to", "walking", "face", "brawl", "foe_x", "work", "gone",
                                 #  "foe" (which enemy ship they're aboard, two ships; 7 Dec)}
var crew_sel := -1               # the crew member picked, waiting for a room to go to
var bar_sys: Array = REACTOR_SYS # the system bar's columns
var pod_charge := 0.0            # the boarding pod room recharging
var pod_aim := false             # LAUNCH clicked: waiting for a room on their ship
var tether := false              # the emergency tether upgrade
var e_pods := false              # they have boarding pods too
var e_pod_charge := 0.0
var pods_flying: Array = []      # {"mine", "t", "from" (ship px on the launching ship), "room", "crew"}
                                 # (co-op, theirs: "side" is the ship it's going to, "me" or "partner"; yours: "foe",
                                 # which enemy ship, and "drone" for the boarding drone)
var _foe_pods: Array = []        # co-op guest: their pods in flight as the host's game has them: [t, from, room, side]
# Co-op: shots your partner's game flies and lands, drawn here so you see them cross (they do nothing on this game):
# the enemy's at your partner's ship, and your partner's at the enemy. {"from_side", "to_side" ("foe" or
# "partner"), "from", "to" (ship pixels), "t", "kind", "color", "heavy"; a beam also has "dir" and "len"}.
var ghosts: Array = []
var partner_hits: Array = []     # shield ripples on your partner's ship (as shield_hits, placed in their window)
var lost_words: Array = []       # who you lost, for the end of the fight
var pod_tex: Texture2D
var pod_rabble_tex: Texture2D
var tabs_tex: Texture2D
const POD_TIME := 16.0           # the pod room recharges this long (a second bar makes it half as fast again)
const E_POD_TIME := 24.0         # how often their pod comes, while none of their boarders are aboard
const POD_FLIGHT := 1.3
const FIGHT_DPS := 9.0           # health a second, one on one
const SELF_DEFENCE_X := 1.5
const WINGMATE_X := 1.2             # Ana's 8: evasion and fold drive charging, a fifth more      # Garrick's 8: your crew against boarders on your own ship
const SABOTAGE_TIME := 4.0       # boarders knock a bar off the room's system this often while nobody stops them
const REPAIR_TIME := 4.0         # your crew repair a bar this often
const HEAL_RATE := 6.0           # health a second in a working medbay, per bar
const TETHER_HP := 12.0          # the tether brings them home on this much health
# System icons, FTL-style (Zachary, 21 Nov): art/ui/ship/icons_systems.png, 32 x 32 each in this order
# (tools/dev/ship_art/icons2x.py). They mark each system's room (16 x 16 cell pixels, in the middle) and sit under
# its power bars on the system bar: green powered, grey off, red damaged.
const ROOM_ICONS := ["shields", "engines", "weapons", "life", "pilot", "drones", "cannon", "medbay", "crew", "doors", "sensors", "pods"]
const ICON_POWERED := Color("78d46a")
const ICON_ION := Color("5ac8ff")
const ICON_OK := Color("8a8590")
const ICON_HIT := Color("e0503c")
var room_icons: Texture2D
const CREW_SPOTS := [Vector2(0, 0), Vector2(-7, -5), Vector2(7, 5), Vector2(-7, 5), Vector2(7, -5), Vector2(0, 6)]
var overcharged := false

var shots: Array = []            # shots in flight, in ship-picture pixels: {"from", "to", "t", "at_player", ...}
var pops: Array = []             # floating words, in page pixels: {"pos", "text", "t", "color"}
var shake := 0.0
var tutorial_said := {}

# Co-op (29 Nov; the section at the foot of this file). One enemy, two ships: each game flies its own ship as
# ever, the host's game runs the enemy, and a guest's game shows the enemy as the host has it and sends its shots
# across. Your partner's ship is drawn in its own window from what their game sends.
var coop := false                # this fight is shared with your partner
var look := ""                   # zoomed in (Z): "me", "partner" or "foe0"/"foe1", the window drawn over all of them
var coop_host := false           # your game runs the enemy
var partner_in := false          # your partner's ship is still in the fight
var partner := {}                # their ship as their game last sent it (_coop_my_state); {} until it has
var partner_ship := {}           # their ship built for drawing (ShipData.build of the definition they sent)
var partner_tex := {}            # its pictures: "ship", "interior", "frame", "broken"
var partner_hold := false        # their menu, a talk or a surrender offer is open: the fight waits for them
var win_label := "OWN SHIP"      # the label _paint_my_window writes (it also paints your partner's window)
var _painting_partner := false
var _hover_room := ""
var _coop_t := 0.0               # seconds until this game's state next goes out
var _coop_result := ""           # the result your partner has been told of
var _coop_paused := false        # the pause your partner has been told of
var _coop_hold := false          # ... and the hold
# A problem (Zachary, 29 Nov: "if there is a problem then we fight on our own and resync at the next beacon"):
# nothing from your partner's game for this long and the fight splits. Each ship fights its own enemy from there.
const COOP_QUIET := 6.0          # seconds, once their game has joined the fight
const COOP_QUIET_START := 15.0   # ... before it has (it may still be loading, or reading what led to the fight)
var _coop_quiet := 0.0           # seconds since your partner's game last said anything
var _coop_heard := false         # it has said something in this fight
static var fire_hint_said := false   # Sara explains fire and airlocks the first time your ship burns (once a session)


func _ready() -> void:
	layer = 9                    # under the dialogue box (10), so story lines show over the battle
	visible = false
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	if ResourceLoader.exists(ShipData.STARTER["art"]):
		ship_tex = load(ShipData.STARTER["art"])
	var inside: String = str(ShipData.STARTER.get("interior", ""))
	if inside != "" and ResourceLoader.exists(inside):
		interior_tex = load(inside)
	me_ship = ShipData.build(ShipData.STARTER)
	room_icons = _load_tex("res://art/ui/ship/icons_systems.png")
	missile_tex = _load_tex("res://art/ships/shots/missile.png")
	fx_fire = _load_tex("res://art/ships/fx/fire.png")
	custodian_packets["choir_ion"] = _load_tex("res://art/ships/shots/choir_packet.png")
	custodian_packets["seed_shard"] = _load_tex("res://art/ships/shots/seed_shard.png")
	prism_contact = _load_tex("res://art/ships/fx/prism_contact.png")
	fx_smoke = _load_tex("res://art/ships/fx/smoke.png")
	fx_hit = _load_tex("res://art/ships/fx/hit.png")
	for effect in ["shield_block", "ion_arc", "hull_strike"]:
		var sheet := _load_tex("res://art/ships/fx/%s.png" % effect)
		if sheet != null:
			impact_sheets[effect] = sheet
	pod_tex = _load_tex("res://art/ships/shots/pod.png")
	repair_drone_tex = _load_tex("res://art/ships/drones/repair.png")
	pod_rabble_tex = _load_tex("res://art/ships/shots/pod_rabble.png")
	tabs_tex = _load_tex("res://art/ui/ship/pod_tabs.png")
	for kind in ["player", "human", "freya", "ana", "rabble_pirate", "terran_marine", "zaash", "arachnay", "moogli", "ervani", "vuultam", "scyldar", "glass_mote", "boarding_drone"]:
		var ct: Texture2D = _load_tex("res://art/ships/crew/%s.png" % kind)
		if ct != null:
			crew_texes[kind] = ct
	for wid in ShipData.WEAPONS:
		var tex: Texture2D = _load_tex("res://art/ships/weapons/%s.png" % wid)
		if tex == null:
			tex = _load_tex("res://art/ships/weapons/%s.png" % ShipData.weapon_art(wid))   # a variant: its base's gun
		if tex != null:
			weapon_texes[wid] = tex
	broken_tex = _load_tex(str(ShipData.STARTER.get("interior", "")).replace("interior.png", "interior_broken.png"))
	my_chips = _pieces(str(ShipData.STARTER["art"]).replace("hull.png", "chip_%d.png"), ShipData.STARTER)


# ---------------------------------------------------------------- starting and ending

const COOP_BOSS_HULL := 1.25     # a boss's hull in a co-op fight (Zachary, 3 Dec)


# fight: {"enemy": id, "story": bool, "uplink": bool, "tutorial": bool}. hull_now: your hull coming in.
func start(new_fight: Dictionary, cb: Callable, hull_now: int) -> void:
	fight = new_fight
	on_end = cb
	result = ""
	result_text = ""
	calm = false
	paused = false
	shots.clear()
	beams.clear()
	my_fires.clear()
	foe_fires.clear()
	my_breaches.clear()
	foe_breaches.clear()
	foe_gas.clear()
	shield_jam = 0.0
	e_shield_jam = 0.0
	shield_hits.clear()
	pops.clear()
	selected = -1
	fold = 0.0
	oxygen = 100.0
	suit_air = SUIT_AIR
	blasts.clear()
	tutorial_said = {}
	captured = false
	surrender_asked = false
	offer_open = false
	offer_vote = ""
	offer_partner = ""
	e_flee = -1.0
	hazard = str(fight.get("hazard", ""))
	hazard_t = randf_range(6.0, 10.0)
	# the pushed-back copy (tools/dev/backdrop_depth.py: less colour and contrast, darker), so the ships stand in front
	var bd := "res://art/ships/backdrops/far/%s.png" % str(fight.get("backdrop", "empty"))
	backdrop_tex = load(bd) if ResourceLoader.exists(bd) else null
	augments = fight.get("augments", [])
	# your ship: the starter, or another from the fight (boarding test, F6; later Freya's quest and Eshu's captures)
	var on_starter: bool = str(fight.get("player_ship", "starter")) in ["", "starter"]
	# the starter is crewed too since 30 Nov (Zachary: "you should be able to move around and repair"): you, the pilot,
	# walk its bays like crew in FTL, and the drone still goes where you send it
	crew_mode = (fight.has("crew") and fight.has("player_ship")) or on_starter
	boardable = fight.has("crew") and fight.has("player_ship")
	# main.gd passes the ship with its upgrades applied ("player_def"; 23 Nov)
	var my_def: Dictionary = fight.get("player_def", ShipData.ship_def(str(fight.get("player_ship", "starter"))))
	me_ship = ShipData.build(my_def)
	ship_tex = _load_tex(str(my_def.get("art", "")))
	interior_tex = _load_tex(str(my_def.get("interior", "")))
	my_frame_tex = _load_tex(str(my_def.get("interior", "")).replace("interior", "frame"))
	if on_starter:
		broken_tex = _load_tex(str(my_def.get("interior", "")).replace("interior.png", "interior_broken.png"))
		my_chips = _pieces(str(my_def["art"]).replace("hull.png", "chip_%d.png"), my_def)
	else:
		broken_tex = null
		my_chips = []
	_fill_air(me_ship, my_air)
	var me: Dictionary = me_ship
	hull_max = int(me["hull"])
	hull = clampi(hull_now, 1, hull_max)
	reactor = int(me["reactor"])
	if str(fight.get("hazard", "")) == "ion_storm" and not bool(fight.get("stabilizer", false)):
		reactor = int(ceil(reactor / 2.0))      # an ion storm halves your reactor (not with Freya's 6, Jorvik's stabilizer)
	uplink = bool(fight.get("uplink", false))
	sys = _make_systems(me["systems"])
	bar_sys = []
	for key in REACTOR_SYS + ["pods", "medbay"]:
		if sys.has(key):
			bar_sys.append(key)
	layers = _max_layers()
	weapons.clear()
	var fitted: Array = world.ship_weapons if world.ship_weapons.size() == me["weapons"].size() else me["weapons"]
	for wid in fitted:
		weapons.append({"id": str(wid), "charge": 0.0, "target": "", "on": str(wid) != ""})
	_restore_power()                 # the bars and guns as you last set them on this ship (6 Dec)
	layers = _max_layers()
	# the bay's drones (7 Dec): main.gd names them slot by slot; a fight that doesn't (the story's) keeps the first
	# fighter's repair drone
	bay_drones = (fight.get("drones", ["repair_drone"]) as Array).duplicate() if sys.has("drones") else []
	repair_drone = bay_drones.has("repair_drone")
	drones_out = []
	drone_aim = -1
	drone_wait = {}
	bay_hits = 0
	drone_room = _bay_room()
	drone_last = drone_room
	drone_pos = me.get("hub", Vector2.ZERO)
	drone_tile = Vector2i(-1, -1)
	drone_path = []
	drone_goal = ""
	drone_work = 0.0
	drone_selected = false

	foes = []
	foe_out = []
	foe_at = 0
	last_foe = 0
	beam_foe = 0
	beam_start = Vector2(-1, -1)
	_foe_setup(str(fight["enemy"]))
	_make_my_crew()
	if repair_drone:
		drone_tile = _pick_cell("me", me, drone_room, {}, false, true)
		if drone_tile.x >= 0:
			drone_pos = _floor_spot(me, drone_tile)
	crew_sel = -1
	pod_charge = POD_TIME            # fights start with the pod room charged (Zachary, 22 Nov)
	pod_aim = false
	tether = bool(fight.get("tether", false))
	e_pods = boardable and (bool(fight.get("foe_pods", false)) or bool(foe.get("pods", false)))
	pods_flying.clear()
	lost_words.clear()
	lose_t = -1.0
	jump_t = -1.0
	# co-op: main.gd marks a fight on a co-op run (fight["coop"]); your partner's game starts the same one
	coop = bool(fight.get("coop", false)) and world.link != null and world.link.together()
	coop_host = coop and world.link.is_host()
	partner_in = coop
	partner = {}
	partner_ship = {}
	partner_tex = {}
	partner_hold = false
	_coop_t = 0.0
	_coop_result = ""
	_coop_paused = false
	_coop_hold = false
	_coop_quiet = 0.0
	_coop_heard = false
	_foe_pods = []
	ghosts = []
	partner_hits = []
	if coop:
		# boarding in co-op (30 Nov): their pods go for whichever of the two ships carries a crew (_board_sides)
		e_pods = bool(fight.get("boards", false)) or bool(fight.get("foe_pods", false)) or bool(foe.get("pods", false))
		world.link.battle_send("hello", [my_def, true, str(fight.get("enemy", "")), int(fight.get("seed", 0))])
	# a second enemy ship (co-op, 3 Dec; see "two enemy ships" below): it waits in foes[1], the first in the globals.
	# Their crew don't board you with two ships about; yours can board either (7 Dec, _foe_of).
	if str(fight.get("enemy2", "")) != "":
		e_pods = false
		foes = [_foe_state(), {}]
		foe_out = ["", ""]
		_foe_setup(str(fight["enemy2"]))
		foe_at = 1
		_use_foe(0)
		_layout_page()
		var both: Rect2 = (_foe_val(0, "FOE_WIN") as Rect2).merge(_foe_val(1, "FOE_WIN") as Rect2)
		pops.append({"pos": both.get_center(), "text": "Two ships!", "t": 0.0, "color": GOLD, "told": true})
	_fit_ships()
	open = true
	visible = true
	screen.redraw()


func close() -> void:
	open = false
	visible = false
	on_end = Callable()
	coop = false
	partner_in = false
	_use_foe(0)
	foes = []
	foe_out = []


# Each ship fitted to its own window (the enemy's below the band with its name and hull).
# Ships drawn at double resolution ("art_scale" 2) are fitted on their art pixels, so each art pixel is a whole
# number of screen pixels; rooms, crew and doors stay in 24-px cell units through the same transform. Enemies with
# art are mirrored to face you (art faces right), so the transform's x scale is negative for them.
func _fit_ships() -> void:
	my_xf = _fit(me_ship, _my_area(), false, coop)
	for k in range(_foe_count()):
		var ship: Dictionary = _foe_val(k, "foe")
		if not ship.is_empty():
			_set_foe_val(k, "foe_xf", _fit(ship, _foe_area_of(k), ship.has("art"), _foe_column()))


func _display_size(ship: Dictionary) -> Vector2:
	return ship["size"] + Vector2(float(ship.get("bow_overhang", 0)), 0)


# close: a co-op ship's window with its column at the side (COOP_ROOM round the ship). In co-op every ship's scale
# goes up in COOP_STEP steps.
func _fit(ship: Dictionary, area: Rect2, mirror: bool, close: bool = false) -> Transform2D:
	var a: float = float(ship.get("art_scale", 1))
	var size := _display_size(ship)
	var xf: Transform2D = screen.fit_into(size * a, area, COOP_ROOM if close else SHIELD_ROOM, MOST_SCALE / a,
			COOP_STEP if coop else 1.0)
	var k: float = xf.get_scale().y * a
	if mirror:
		return Transform2D(Vector2(-k, 0), Vector2(0, k), xf.origin + Vector2(size.x * k, 0))
	return Transform2D(Vector2(k, 0), Vector2(0, k), xf.origin)


func _load_tex(path: String) -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path)
	return null


# Where a ship's picture goes on the page; its width is negative when the ship is mirrored, which flips it.
func _ship_rect(xf: Transform2D, size: Vector2) -> Rect2:
	return Rect2(xf.origin, Vector2(size.x * xf.x.x, size.y * xf.y.y))


func _my_area() -> Rect2:
	return _side_area(MY_WIN)


# Your partner's ship on your page: fitted to its window as yours is.
func _partner_xf() -> Transform2D:
	return _fit(partner_ship, _side_area(PARTNER_WIN), false, true)


# Your ship's window (or your partner's) less the column at its left: its name, readings and crew.
func _side_area(win: Rect2) -> Rect2:
	return Rect2(win.position + Vector2(SIDE_COL, 0), win.size - Vector2(SIDE_COL, 0))


func _foe_area() -> Rect2:
	return _foe_area_of(foe_at)


func _foe_area_of(k: int) -> Rect2:
	var win: Rect2 = _foe_val(k, "FOE_WIN")
	if _foe_column():                     # the column at the right
		return Rect2(win.position + Vector2(0, TAB_H), win.size - Vector2(SIDE_COL, TAB_H))
	return Rect2(win.position + Vector2(0, TAB_H + FOE_HEAD), win.size - Vector2(0, TAB_H + FOE_HEAD))


# Co-op with two enemy ships: each window is half the height, so its name and readings go down a column at its
# right instead of a band over the ship.
func _foe_column() -> bool:
	return coop and foes.size() > 1


# Screen pixels per art pixel a ship would get in an area this size (close: as _fit's).
func _fit_px(ship: Dictionary, area: Vector2, close: bool) -> float:
	var a: float = float(ship.get("art_scale", 1))
	var m: float = COOP_ROOM if close else SHIELD_ROOM
	return screen.fit_scale(_display_size(ship) * a, area - Vector2(m, m) * 2.0, MOST_SCALE / a,
			COOP_STEP if coop else 1.0) * screen.px()


# How wide the left side (your ship, over your partner's in co-op) is. Tried every 2 px from 36% to 76% of the
# page: the smallest ship on the page as big as it can be, then yours (and your partner's), then the enemy, then
# nearest the usual 59%. Kept until the page or the ships change.
var _width_key := ""
var _width_was := 0.0

func _left_width(total: float, high: float) -> float:
	var usual: float = roundf((total - 6.0) * 0.59)
	var names: Array = [coop, screen.page, screen.px(), str(me_ship.get("name", "")), str(partner_ship.get("name", ""))]
	for k in range(_foe_count()):
		names.append(str((_foe_val(k, "foe") as Dictionary).get("name", "")))
	var key: String = str(names)
	if key == _width_key:
		return _width_was
	var half: float = roundf((high - 6.0) / 2.0) if coop else high
	var best: Array = []
	var w: float = roundf(total * 0.36)
	while w <= roundf(total * 0.76):
		var r: float = total - w - 6.0
		var ours: Array = [_fit_px(me_ship, Vector2(w - SIDE_COL, half), coop)]
		if coop and not partner_ship.is_empty():
			ours.append(_fit_px(partner_ship, Vector2(w - SIDE_COL, high - half - 6.0), true))
		var theirs: Array = []
		for k in range(_foe_count()):
			var ship: Dictionary = _foe_val(k, "foe")
			if ship.is_empty():
				continue
			if foes.size() > 1:
				theirs.append(_fit_px(ship, Vector2(r - SIDE_COL, (half if k == 0 else high - half - 6.0) - TAB_H), true))
			else:
				theirs.append(_fit_px(ship, Vector2(r, high - FOE_HEAD - TAB_H), false))
		var all: Array = ours + theirs
		var score: Array = [snappedf(all.min(), 0.001), snappedf(ours.reduce(func(a, b): return a + b, 0.0), 0.001),
			snappedf(theirs.reduce(func(a, b): return a + b, 0.0), 0.001), -absf(w - usual)]
		if best.is_empty() or _better(score, best[0]):
			best = [score, w]
		w += 2.0
	_width_key = key
	_width_was = usual if best.is_empty() else float(best[1])
	return _width_was


# a before b, comparing their numbers in order
func _better(a: Array, b: Array) -> bool:
	for i in range(mini(a.size(), b.size())):
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


# A point on a ship picture, on the page.
func _on_page(at_player: bool, p: Vector2) -> Vector2:
	return (my_xf if at_player else foe_xf) * p


func _ship_scale(at_player: bool) -> float:
	return absf((my_xf if at_player else foe_xf).y.y)

func _make_systems(table: Dictionary) -> Dictionary:
	var out := {}
	for key in table:
		var pair: Array = table[key]
		out[key] = {"max": int(pair[0]), "power": int(pair[1]), "damage": 0, "ion": 0.0}
	return out


func _finish() -> void:
	var cb: Callable = on_end
	var what: String = result
	result = "done"
	if cb.is_valid():
		cb.call(what, maxi(0, hull))


# final: a co-op guest's game told by the host's that the fight is won (on this ship, the last one out).
func _win(final: bool = false) -> void:
	if result != "": return
	if not final and _foe_falls("destroyed" if e_hull <= 0 else "crew"):
		return                       # (two ships: the other one fights on)
	last_foe = foe_at
	result = "won"
	captured = e_hull > 0
	_end_boarding(not captured)          # boarders on a captured ship just walk home
	result_text = ("%s captured" if captured else "%s destroyed") % str(foe["name"]) + _lost_line()
	end_timer = 2.2
	shake = 0.6
	if e_hull <= 0 and not foe_gibs.is_empty():
		break_t = 0.0                # it breaks apart (a ship won by downing its crew stays whole)
		end_timer = 3.0
	world.sfx("sh_explode" if e_hull <= 0 else "quest")
	world.sfx("win_sting", 1.0, -4.0)


func _lose(why: String) -> void:
	if result != "": return
	result = "lost"
	_end_boarding(true)
	result_text = why + _lost_line()
	end_timer = JUMP_AT + 1.2
	lose_t = 0.0
	shake = 1.4
	world.sfx("sh_explode", 0.8)
	world.sfx("lose_sting", 1.0, -4.0)


# The quiet after a win: only your own ship goes on (fires, air, doors, crew and drone at their repairs).
func _calm_tick(delta: float) -> void:
	for f in foe_fires.keys():
		foe_fires.erase(f)               # the wreck's fires are no concern of yours
	foe_breaches.clear()
	_tick_hazards(delta)
	_move_drone(delta)
	_my_crew_tick(delta)
	_tick_doors(me_ship, delta)
	_tick_air(true, delta)
	_breathe(delta)
	var top := _max_layers()
	if layers < top:
		shield_timer += delta
		if shield_timer >= ShipData.SHIELD_RECHARGE:
			shield_timer = 0.0
			layers += 1


func _jump() -> void:
	if calm:
		calm = false
		world.sfx("sh_fold")
		_finish()                        # on to the reward and the jump map
		return
	if result != "" or fold < 100.0 or bool(fight.get("story", false)): return
	result = "fled"
	result_text = "Fold jump: heading home"
	end_timer = 1.2
	jump_t = 0.0
	world.sfx("sh_fold")


# ---------------------------------------------------------------- the clock

func _process(delta: float) -> void:
	if not open:
		return
	_use_foe(0)                      # (two enemy ships: the first is in the globals between frames; this is a safety net)
	# zoomed in (Z): back out when something needs the screen, or the ship has gone
	if look != "" and (world.dialogue.active or offer_open or not _look_tabs().has(look)):
		look = ""
	screen.redraw()
	shake = maxf(0.0, shake - delta)
	for p in pops:
		p["t"] = float(p["t"]) + delta
	pops = pops.filter(func(p): return float(p["t"]) < 1.2)
	for h in shield_hits:
		h["t"] = float(h["t"]) + delta
	shield_hits = shield_hits.filter(func(h): return float(h["t"]) < 0.5)
	for h in partner_hits:
		h["t"] = float(h["t"]) + delta
	partner_hits = partner_hits.filter(func(h): return float(h["t"]) < 0.5)
	for b in blasts:
		b["t"] = float(b["t"]) + delta
	blasts = blasts.filter(func(b): return float(b["t"]) < BLAST_FRAME * 6.0)
	if coop:
		_coop_frame(delta)
	if world.dialogue.active:
		return
	if world.datapad != null and world.datapad.blocking():
		return                       # the station menu is open over the fight
	if result == "done":
		return
	if result != "":
		end_timer -= delta
		_advance_breaks(delta)
		if lose_t >= 0.0:
			lose_t += delta
			if lose_t >= JUMP_AT and jump_t < 0.0:
				jump_t = 0.0
				world.sfx("sh_fold")
		if jump_t >= 0.0:
			jump_t += delta
		_move_shots(delta, false)
		_move_ghosts(delta)
		if end_timer <= 0.0:
			if CALM_RESULTS.has(result) and not coop and not bool(fight.get("story", false)):
				if not calm:
					calm = true
					world.sfx("sh_ready", 1.0, -6.0)
				if not paused:
					_calm_tick(delta)
			else:
				_finish()
		return
	if paused:
		return
	if coop and partner_in and (partner_hold or offer_open):
		return                       # your partner has a menu or a talk open (or they're offering to surrender)
	_tick(delta)


func _tick(delta: float) -> void:
	_tick_alarm(delta)
	# shields come back one layer at a time
	var top := _max_layers()
	if layers > top: layers = top
	var mirror: bool = _mirror()     # co-op guest: the enemy is the host's to run (see the foot of this file)
	shield_jam = maxf(0.0, shield_jam - delta)
	for key in sys:
		sys[key]["ion"] = maxf(0.0, float(sys[key].get("ion", 0.0)) - delta)
	_tick_hazards(delta, [true])
	_tick_space(delta)
	if layers < top and shield_jam <= 0.0:
		shield_timer += delta
		if shield_timer >= ShipData.SHIELD_RECHARGE * (0.75 if _boosting("shields") else 1.0) * (0.8 if augments.has("shield_cap") else 1.0):
			shield_timer = 0.0
			layers += 1
	else:
		shield_timer = 0.0

	_charge_weapons(weapons, sys, delta, true)
	for w in weapons:
		w["fired"] = maxf(0.0, float(w.get("fired", 0.0)) - delta)
	_move_shots(delta, true)
	_move_beams(delta)
	_move_ghosts(delta)
	_move_drone(delta)
	_move_pods(delta)
	_drones_tick(delta)
	_tick_fights(delta)
	if coop_host and partner_in:
		_coop_crew_tick(delta)       # your partner's boarders over there, and their boarders on your partner's ship
	# the enemy: its shields, guns, crew, doors, fires and air (each ship on its own clock when there are two)
	for k in _foes_in():
		_use_foe(k)
		if mirror:
			for w in e_weapons:
				w["fired"] = maxf(0.0, float(w.get("fired", 0.0)) - delta)
		else:
			_tick_foe(delta)
		_use_foe(0)
	_advance_breaks(delta)           # (a ship already out of a fight with two breaking up)
	_my_crew_tick(delta)
	_boarders_tick(delta)
	_tick_doors(me_ship, delta)

	_tick_air(true, delta)
	_breathe(delta)
	if result != "":
		return

	if not bool(fight.get("story", false)) and _eff(sys, "pilot") > 0:
		var was_ready: bool = fold >= 100.0
		fold = minf(100.0, fold + delta * 0.6 * (1 + _eff(sys, "engines")) * (WINGMATE_X if bool(fight.get("wingmate", false)) else 1.0))
		if fold >= 100.0 and not was_ready and not bool(fight.get("story", false)):
			world.sfx("sh_ready", 1.0, -6.0)

	# Ivan's second phase
	if foe.has("overcharge_at") and not overcharged and e_hull <= int(ceil(e_hull_max * float(foe["overcharge_at"]))):
		overcharged = true
		e_weapons.append({"id": "ivan_cannon", "charge": 0.0, "target": "", "on": true})
		world._say("Ivan", [
			"[angry] Enough. Every coil to the cannon!",
		])
		world._say_then(Callable(self, "_after_overcharge"))
	# A story break (Ana's fight): the battle stops at this much hull and main.gd carries the story on.
	if foe.has("break_at") and e_hull <= int(ceil(e_hull_max * float(foe["break_at"]))):
		result = "break"
		result_text = "Their guns go quiet..."
		end_timer = 1.0
		return
	_tutorial_hints()


func _after_overcharge() -> void:
	_pop(_on_page(false, Vector2((foe["size"] as Vector2).x / 2.0, 0)), "Hit his cannon room to drain the cannon" if e_sys.has("cannon") else "Hit his weapons to drain the cannon", GOLD)


func _charge_weapons(list: Array, systems: Dictionary, delta: float, mine: bool) -> void:
	var budget: int = _eff(systems, "weapons")
	for slot in list.size():
		var w: Dictionary = list[slot]
		if str(w["id"]) == "":
			continue
		var data: Dictionary = ShipData.WEAPONS[w["id"]]
		var cost: int = int(data["power"])
		var powered: bool = bool(w["on"]) and cost <= budget
		var full: float = _full_charge(w, data)
		if powered:
			budget -= cost
			var speed: float = 1.1 if mine and augments.has("coil_tune") else 1.0
			if mine and _boosting("weapons"):
				speed *= 1.15
			elif not mine and _manned("weapons"):
				speed = 1.1
			# Ivan's cannon runs off its own room: crewed it charges faster, damaged it can't charge at all
			if not mine and e_sys.has("cannon") and str(w["id"]) == "ivan_cannon":
				speed = 0.0 if _eff(e_sys, "cannon") <= 0 else (1.1 if _manned("cannon") else 1.0)
			w["charge"] = minf(full, float(w["charge"]) + delta * speed)
		else:
			w["charge"] = maxf(0.0, float(w["charge"]) - delta * 2.0)
			w["chain_n"] = 0
		var loaded: int = _loaded(w, data)
		if not powered or loaded <= 0:
			continue
		var stages: int = int(data.get("stages", 1))
		if mine:
			if str(w["target"]) == "":
				continue
			# a twin missile aimed before anything was loaded waits for both
			if loaded < mini(int(w.get("want", stages)), stages):
				continue
			if int(data.get("ammo", 0)) > 0 and int(world.missiles) < int(data["ammo"]):
				continue                 # charged, but no missiles left to fire
			var at_foe: int = int(w.get("foe", 0))      # (which of two enemy ships it's aimed at)
			if _foe_gone(at_foe):
				w["target"] = ""
				w.erase("aim_a")
				continue
			var was: int = foe_at
			_use_foe(at_foe)
			_fire(w, false, slot)
			_use_foe(was)
			if not autofire:
				w["target"] = ""
				w.erase("aim_a")
		else:
			if loaded < stages:
				continue
			w["target"] = _enemy_pick_room()
			if coop and partner_in:
				# co-op: every volley is fired at both ships at the same time (Zachary, 30 Nov: "to not make
				# it too easy"). Your partner's game flies its own copy of the volley and lands it; the room
				# of their ship it goes for is picked here, so the shots drawn here fly to the same room.
				var theirs: String = _enemy_pick_room(partner_ship) if not partner_ship.is_empty() else ""
				world.link.battle_send("volley", [slot, float(w["charge"]), theirs, str(w["target"]), foe_at])
				_ghost_volley(w, theirs, slot)
			_fire(w, true, slot)
		w["charge"] = 0.0
		w["want"] = stages
		if data.has("chain"):
			w["chain_n"] = mini(2, int(w.get("chain_n", 0)) + 1)


# How much charge a weapon fires at: a twin missile holds two loads; a chain laser needs less after each volley.
func _full_charge(w: Dictionary, data: Dictionary) -> float:
	var c: float = float(data["charge"])
	if data.has("stages"):
		return c * int(data["stages"])
	if data.has("chain"):
		c *= 1.0 - float(data["chain"]) * int(w.get("chain_n", 0))
	return c


# How many shots' worth are loaded: up to "stages" for a twin missile, otherwise 1 when charged.
func _loaded(w: Dictionary, data: Dictionary) -> int:
	if data.has("stages"):
		return mini(int(data["stages"]), floori(float(w["charge"]) / float(data["charge"]) + 0.0001))
	return 1 if float(w["charge"]) >= _full_charge(w, data) - 0.0001 else 0


func _enemy_pick_room(ship: Dictionary = {}) -> String:
	if ship.is_empty():
		ship = me_ship                   # (co-op: the host's game also picks for your partner's ship)
	var bag: Array = []
	for room in ship["rooms"]:
		var weight: int = {"shields": 3, "weapons": 3, "engines": 2, "life": 1, "pilot": 1, "drones": 1}.get(room["sys"], 1)
		for i in range(weight):
			bag.append(room["id"])
	return str(bag.pick_random())


# ---------------------------------------------------------------- systems and power

func _eff(systems: Dictionary, key: String) -> int:
	if not systems.has(key):
		return 0
	var s: Dictionary = systems[key]
	if float(s.get("ion", 0.0)) > 0.0:
		return 0                     # shut off by ion
	return mini(int(s["power"]), int(s["max"]) - int(s["damage"]))


func _layers_of(systems: Dictionary) -> int:
	return floori(_eff(systems, "shields") / 2.0)


func _max_layers() -> int:
	return _layers_of(sys) + (1 if uplink else 0)


func _evasion(systems: Dictionary) -> int:
	var eng: int = _eff(systems, "engines")
	if eng <= 0 or _eff(systems, "pilot") <= 0:
		return 0
	return 5 * eng + 5


# Your evasion: the engines, the cockpit, and the drone if it is boosting the engines.
func _my_evasion() -> int:
	if crew_mode and not _boosting("pilot"):
		return 0                     # nobody in the cockpit
	var base: int = _evasion(sys)
	if crew_mode and base > 0:
		# a pilot (Ana) at the cockpit's console adds her bonus
		for c in my_crew:
			if not _standing(c) or int(c.get("pilot_bonus", 0)) <= 0 or c.ship != "me":
				continue
			var post := _room(me_ship.rooms, c.room)
			if post.get("sys") == "pilot" and _at_console(c, post):
				base += int(c["pilot_bonus"])
				break
	if base > 0:
		base += (5 if augments.has("stealth") else 0) + (10 if hazard == "nebula" else 0)
	var ev: int = base + 5 if base > 0 and _boosting("engines") else base
	if ev > 0 and bool(fight.get("wingmate", false)):
		ev = int(round(ev * WINGMATE_X))       # Ana's 8, Wingmate
	return ev


# Only the operator at the desk or a docked repair drone can boost a working system.
func _boosting(sname: String) -> bool:
	if crew_mode:
		# someone of yours at that system's station, and the system not damaged
		if not sys.has(sname) or int(sys[sname]["damage"]) > 0:
			return false
		for c in my_crew:
			if _standing(c) and str(c["ship"]) == "me" and not bool(c["walking"]) and str(c["room"]) != "":
				var post := _room(me_ship.rooms, c.room)
				if post.get("sys") == sname and _at_console(c, post):
					return true
		if not repair_drone:
			return false
	if drone_path.size() > 0 or drone_room == "":
		return false
	var room: Dictionary = _room(me_ship["rooms"], drone_room)
	return str(room.get("sys", "")) == sname and sys.has(sname) and int(sys[sname]["damage"]) == 0


func spare_power() -> int:
	var used := 0
	for key in bar_sys:
		if sys.has(key):
			used += int(sys[key]["power"])
	return reactor - used


func _add_power(key: String) -> void:
	var s: Dictionary = sys[key]
	if spare_power() <= 0 or int(s["power"]) >= int(s["max"]) - int(s["damage"]):
		world.sfx("deny")
		return
	s["power"] = int(s["power"]) + 1
	world.sfx("power_bar", 1.0 + int(s["power"]) * 0.06, -3.0)     # each bar a little higher (30 Nov)
	_keep_power()


func _remove_power(key: String) -> void:
	var s: Dictionary = sys[key]
	if int(s["power"]) <= 0:
		return
	s["power"] = int(s["power"]) - 1
	world.sfx("power_bar", 0.8, -5.0)
	_keep_power()


# ---- the power bars, kept from fight to fight (6 Dec)
# Zachary: "the power bar doesnt save between fights like i had 4 to weapons one to engine and every jump it reset
# back to defult". Every fight started each system at the ship's own figure. Now each ship keeps how you last set
# its bars and which guns you'd switched off (main.gd ship_power, by ship, saved with the hangar and each
# player's own in co-op). It's kept whenever you change a bar or a gun by hand. A bar that's down only because
# its system is damaged or ionised keeps what you'd given it. The fight that teaches the bars starts as written.
func _keep_power() -> void:
	if world == null or bool(fight.get("tutorial", false)):
		return
	var id: String = str(world.active_ship)
	var bars: Dictionary = ((world.ship_power.get(id, {}) as Dictionary).get("sys", {}) as Dictionary).duplicate()
	for key in bar_sys:
		var s: Dictionary = sys[key]
		var now: int = int(s["power"])
		if int(s["damage"]) > 0 or float(s.get("ion", 0.0)) > 0.0:
			now = maxi(now, int(bars.get(key, now)))       # knocked down, not turned down
		bars[key] = now
	var guns: Array = []
	for w in weapons:
		guns.append([str(w["id"]), bool(w["on"])])
	world.ship_power[id] = {"sys": bars, "guns": guns}


# At the start of a fight: each system takes the bars you'd given it, up to its level now, in the bar's order
# for as far as the reactor reaches (an ion storm halves it); a gun still in the slot you left it off in stays off.
func _restore_power() -> void:
	if world == null or bool(fight.get("tutorial", false)):
		return
	var kept: Dictionary = world.ship_power.get(str(world.active_ship), {})
	if kept.is_empty():
		return
	var bars: Dictionary = kept.get("sys", {})
	var left: int = reactor
	for key in bar_sys:
		var s: Dictionary = sys[key]
		var give: int = clampi(int(bars.get(key, int(s["power"]))), 0, mini(int(s["max"]), maxi(0, left)))
		s["power"] = give
		left -= give
	var guns: Array = kept.get("guns", [])
	for i in mini(guns.size(), weapons.size()):
		if str(weapons[i]["id"]) != "" and str(guns[i][0]) == str(weapons[i]["id"]):
			weapons[i]["on"] = bool(guns[i][1])


func _clip_power(systems: Dictionary) -> void:
	for key in systems:
		var s: Dictionary = systems[key]
		s["power"] = mini(int(s["power"]), int(s["max"]) - int(s["damage"]))


# ---------------------------------------------------------------- shots

func _room(rooms: Array, id: String) -> Dictionary:
	for room in rooms:
		if str(room["id"]) == id:
			return room
	return {}


# The middle of a room, in ship-picture pixels. at_player: a room on your ship.
func _room_center(at_player: bool, id: String) -> Vector2:
	if at_player:
		var r: Rect2 = _room(me_ship["rooms"], id).get("rect", Rect2(78, 43, 0, 0))
		return r.get_center()
	var e: Rect2 = _room(foe["rooms"], id).get("rect", Rect2(40, 46, 0, 0))
	return e.get_center()


func _shot_origin(ship: Dictionary, slot: int, wid: String, fallback: Vector2) -> Vector2:
	var mounts: Array = ship.get("mounts", [])
	if slot < 0 or slot >= mounts.size():
		return fallback
	var origin: Vector2 = mounts[slot]
	if ship.get("mounts_under_hull", false) and weapon_texes.has(wid):
		var size_key: String = "big" if int(ShipData.WEAPONS[wid]["damage"]) >= 3 else "small"
		var socket: Vector2 = GUN_MOUNT[size_key]
		origin.x += (float(GUN_FLASH_X[size_key]) - socket.x - GUN_TUCK) / float(ship.get("art_scale", 1))
	return origin


func _fire(w: Dictionary, at_player: bool, slot: int) -> void:
	var data: Dictionary = ShipData.WEAPONS[w["id"]]
	var target: String = str(w["target"])
	var from := _shot_origin(foe if at_player else me_ship, slot, str(w["id"]), _room_center(not at_player, "weapons"))
	var to: Vector2 = _room_center(at_player, target)
	var dodge: int = _my_evasion() if at_player else _enemy_evasion()
	var kind: String = str(data.get("type", "laser"))
	w["fired"] = 0.3
	var volleys: int = maxi(1, _loaded(w, data)) if data.has("stages") else 1
	if not at_player and int(data.get("ammo", 0)) > 0:
		volleys = mini(volleys, int(world.missiles) / int(data["ammo"]))
		world.missiles = maxi(0, int(world.missiles) - int(data["ammo"]) * volleys)
	if not at_player and coop and partner_in:
		# your partner sees these fly from your ship in their window (they're landed by the host's game)
		var seen: int = 1 if kind == "beam" else int(data["shots"]) * volleys
		if seen > 0:
			_coop_send("shot", [str(w["id"]), slot, target, seen, foe_at])
	if kind == "beam":
		# the cut: where you aimed it, or (theirs) the line from the target room that crosses the most rooms
		var a: Vector2
		var b: Vector2
		if not at_player and w.has("aim_a"):
			a = w["aim_a"]; b = w["aim_b"]
		else:
			var cut: Array = _ai_beam(at_player, target, float(data.get("length", 60.0)))
			a = cut[0]; b = cut[1]
		beams.append({"weapon_id": str(w["id"]), "at_player": at_player, "foe": foe_at, "from": from, "a": a, "b": b, "t": -0.15,
			"dmg": int(data["damage"]), "color": data["color"], "hit": randf() * 100.0 >= dodge, "rooms": {}, "said": false,
			"fire_chance": ShipData.fire_chance(data), "breach_chance": ShipData.breach_chance(data), "pierce": int(data.get("pierce", 0))})
		world.sfx("sh_beam", 1.0 if not at_player else 0.85, 0.0 if not at_player else -3.0)
		return
	# from and to are ship-picture pixels: from on the firing ship, to on the target.
	var rooms: Array = (me_ship if at_player else foe)["rooms"]
	for i in range(int(data["shots"]) * volleys):
		var room_id: String = target
		var aim: Vector2 = to
		if kind == "flak":
			# each shard lands on a room near the target
			var near: Array = []
			for room in rooms:
				if (room["rect"] as Rect2).get_center().distance_to(to) <= 40.0:
					near.append(room)
			if not near.is_empty():
				var pick: Dictionary = near[randi() % near.size()]
				room_id = str(pick["id"])
				aim = (pick["rect"] as Rect2).get_center()
		shots.append({"weapon_id": str(w["id"]), "from": from, "to": aim + Vector2(randf_range(-3, 3), randf_range(-3, 3)),
			"t": -0.3 * i, "dmg": int(data["damage"]), "at_player": at_player, "foe": foe_at, "room": room_id, "kind": kind,
			"ion": float(data.get("ion", 0.0)), "gas": float(data.get("gas", 0.0)),
			"hit": randf() * 100.0 >= dodge, "color": data["color"], "heavy": int(data["damage"]) >= 3,
			"fire_chance": ShipData.fire_chance(data), "breach_chance": ShipData.breach_chance(data)})
	var fire_sound: String = {"missile": "sh_missile", "ion": "sh_ion", "flak": "sh_flak", "poison": "sh_dart"}.get(kind, "sh_laser")
	world.sfx(fire_sound, randf_range(0.95, 1.05) * (1.0 if not at_player else 0.85), 0.0 if not at_player else -3.0)


func _move_shots(delta: float, resolve: bool) -> void:
	var left: Array = []
	for s in shots:
		s["t"] = float(s["t"]) + delta * float(s.get("speed", 1.0)) / ShipData.SHOT_TIME
		if float(s["t"]) < 1.0:
			left.append(s)
		elif resolve:
			_land(s)
	shots = left


# A shot arriving: at you, or at the enemy ship it was fired at (two ships: it's swapped in for the landing; a shot
# at one already out of the fight flies on through the wreck).
func _land(s: Dictionary) -> void:
	var k: int = int(s.get("foe", 0))
	if not bool(s["at_player"]) and _foe_gone(k):
		return
	var was: int = foe_at
	_use_foe(k)
	_land_on(s)
	_use_foe(was)


func _land_on(s: Dictionary) -> void:
	if result != "":
		return
	var at_player: bool = s["at_player"]
	if not at_player and _mirror():
		world.link.battle_send("land", [s])      # co-op guest: the host's game says what it does to them
		return
	var where: Vector2 = _on_page(at_player, s["to"])
	if not bool(s["hit"]):
		_pop(where, "Miss", DIM)
		world.sfx("sh_miss", randf_range(0.9, 1.1), -6.0)
		return
	var missile: bool = str(s.get("kind", "")) == "missile"
	var kind: String = str(s.get("kind", ""))
	if kind == "ion":
		_ion_hit(at_player, str(s["room"]), float(s["ion"]), where)
		return
	if at_player and layers > 0 and not missile:
		layers -= 1
		shield_timer = 0.0
		_pop(where + Vector2(-10, 0), "Blocked", SHIELD_BLUE)
		shield_hits.append({"mine": true, "pos": _shield_edge(true, where), "t": 0.0})
		world.sfx("sh_shield")
		return
	if not at_player and e_layers > 0 and not missile:
		e_layers -= 1
		e_shield_timer = 0.0
		_pop(where + Vector2(10, 0), "Blocked", SHIELD_BLUE)
		shield_hits.append({"mine": false, "foe": foe_at, "pos": _shield_edge(false, where), "t": 0.0})
		world.sfx("sh_shield", 1.15, -4.0)
		return
	if kind == "poison":
		if at_player:
			_pop(where, "Gas! Your suit holds", Color("b6ff8a"))
		else:
			foe_gas[str(s["room"])] = {"t": float(s["gas"])}
			_pop(where, "Gas!", Color("b6ff8a"))
		return
	_damage(at_player, str(s["room"]), int(s["dmg"]), where)
	_roll_effects(at_player, str(s["room"]), int(s.get("fire_chance", 0)), int(s.get("breach_chance", 0)), where)


# A hit that got through: its odds of starting a fire and of holing the room.
func _roll_effects(at_player: bool, room_id: String, fire_pc: int, breach_pc: int, where: Vector2) -> void:
	if result != "" or room_id == "":
		return
	if fire_pc > 0 and randi() % 100 < fire_pc:
		_set_fire(at_player, room_id, where)
	if breach_pc > 0 and randi() % 100 < breach_pc:
		_set_breach(at_player, room_id, where)


func _set_breach(at_player: bool, room_id: String, where: Vector2) -> void:
	var holes: Dictionary = my_breaches if at_player else foe_breaches
	if not holes.has(room_id):
		_pop(where + Vector2(0, -18), "Hull breach!", Color("dfe8ff"))
		world.sfx("sh_hull", 0.7 if at_player else 0.8, 0.0 if at_player else -4.0)
	holes[room_id] = {"t": BREACH_WORK}


# A hit on a room: hull, the room's system, its crew. at_player: the hit is on you.
func _damage(at_player: bool, room_id: String, dmg: int, where: Vector2) -> void:
	if result != "" or dmg <= 0 or (not at_player and _foe_gone(foe_at)):
		return
	blasts.append({"impact": "hull_strike", "pos": where, "t": 0.0, "k": _ship_scale(at_player)})
	var label_at := _impact_label_at(at_player, where, "hull_strike")
	if at_player:
		hull -= dmg
		var room: Dictionary = _room(me_ship["rooms"], room_id)
		var sname: String = str(room.get("sys", ""))
		if sys.has(sname):
			sys[sname]["damage"] = mini(int(sys[sname]["max"]), int(sys[sname]["damage"]) + dmg)
			_clip_power(sys)
		_hurt_aboard(room_id, dmg, where)
		_pop(label_at, "-%d" % dmg, BAD)
		shake = 0.25
		world.sfx("sh_hull", randf_range(0.9, 1.05))
		if hull <= 0:
			hull = 0
			_lose("Hull breached")
	else:
		e_hull -= dmg
		var room2: Dictionary = _room(foe["rooms"], room_id)
		var sname2: String = str(room2.get("sys", ""))
		if e_sys.has(sname2):
			e_sys[sname2]["damage"] = mini(int(e_sys[sname2]["max"]), int(e_sys[sname2]["damage"]) + dmg)
			_clip_power(e_sys)
		_hurt_crew(room_id, dmg, where)
		if sname2 == ("cannon" if e_sys.has("cannon") else "weapons") and overcharged:
			for w in e_weapons:
				if str(w["id"]) == "ivan_cannon" and float(w["charge"]) > 0.0:
					w["charge"] = 0.0
					_pop(where + Vector2(0, -8), "Cannon drained!", GOLD)
		_pop(label_at, "-%d" % dmg, GOLD)
		world.sfx("sh_hit", randf_range(0.95, 1.1), -2.0)
		if e_hull <= 0:
			e_hull = 0
			_win()


# Your beam's two clicks: the start (inside one of their rooms), then the way it cuts.
func _aim_beam(p: Vector2) -> void:
	var w: Dictionary = weapons[selected]
	var wd: Dictionary = ShipData.WEAPONS[w["id"]]
	if beam_start.x < 0.0:
		for k in _foes_in():         # (two enemy ships: the start goes in whichever one's room was clicked)
			_use_foe(k)
			var at: Vector2 = foe_xf.affine_inverse() * p
			for room in foe["rooms"]:
				if (room["rect"] as Rect2).has_point(at):
					beam_start = at
					beam_foe = k
					world.sfx("click", 1.3)
					_use_foe(0)
					return
		_use_foe(0)
		return
	if _foe_gone(beam_foe):
		beam_start = Vector2(-1, -1)
		return
	_use_foe(beam_foe)
	var local: Vector2 = foe_xf.affine_inverse() * p
	var dir: Vector2 = (local - beam_start).normalized() if local.distance_to(beam_start) > 2.0 else Vector2.DOWN
	w["aim_a"] = beam_start
	w["aim_b"] = beam_start + dir * float(wd.get("length", 60.0))
	w["target"] = _room_at(foe, beam_start)
	w["foe"] = beam_foe
	_use_foe(0)
	w["want"] = 1
	selected = -1
	beam_start = Vector2(-1, -1)
	world.sfx("click", 1.2)


func _room_at(ship: Dictionary, local: Vector2) -> String:
	for room in ship["rooms"]:
		if (room["rect"] as Rect2).has_point(local):
			return str(room["id"])
	return ""


# A cut picked for a ship firing on its own: from a spot in the target room, the direction (of a dozen tried) whose
# line crosses the most rooms. at_player: the cut is on your ship.
func _ai_beam(at_player: bool, target: String, length: float) -> Array:
	var ship: Dictionary = me_ship if at_player else foe
	var r: Rect2 = _room(ship["rooms"], target).get("rect", Rect2(_room_center(at_player, target), Vector2.ONE))
	var start := Vector2(randf_range(r.position.x + 3.0, r.end.x - 3.0), randf_range(r.position.y + 3.0, r.end.y - 3.0))
	var best_a := start
	var best_b := start + Vector2.DOWN * length
	var best := -1
	for i in range(12):
		var dir := Vector2.RIGHT.rotated(randf() * TAU)
		var crossed := {}
		for k in range(13):
			var rid: String = _room_at(ship, start + dir * length * k / 12.0)
			if rid != "":
				crossed[rid] = true
		if crossed.size() > best:
			best = crossed.size(); best_a = start; best_b = start + dir * length
	return [best_a, best_b]


# Beams sweep their line; each room the line crosses takes the damage once, less one per shield layer (shields
# aren't knocked down). A dodged beam misses altogether.
func _move_beams(delta: float) -> void:
	var left: Array = []
	for bm in beams:
		bm["t"] = float(bm["t"]) + delta / BEAM_TIME
		var t: float = float(bm["t"])
		var k: int = int(bm.get("foe", 0))        # (the enemy ship it's from or at, when there are two)
		if t >= 0.0 and t <= 1.0 and result == "" and (bool(bm["at_player"]) or not _foe_gone(k)):
			_use_foe(k)
			_beam_step(bm, t)
			_use_foe(0)
		if t < 1.25:
			left.append(bm)
	beams = left


# Where a beam has got to along its cut, t (0..1): each room it reaches takes the damage once.
func _beam_step(bm: Dictionary, t: float) -> void:
	var at_player: bool = bm["at_player"]
	var p: Vector2 = (bm["a"] as Vector2).lerp(bm["b"], t)
	var where: Vector2 = _on_page(at_player, p)
	if not bool(bm["hit"]):
		if not bool(bm["said"]):
			_pop(where, "Miss", DIM)
			bm["said"] = true
		return
	for room in (me_ship if at_player else foe)["rooms"]:
		var rid: String = str(room["id"])
		if (room["rect"] as Rect2).has_point(p) and not (bm["rooms"] as Dictionary).has(rid):
			bm["rooms"][rid] = true
			if not at_player and _mirror():
				world.link.battle_send("beam", [rid, int(bm["dmg"]), int(bm.get("fire_chance", 0)), p, int(bm.get("breach_chance", 0)), int(bm.get("pierce", 0)), foe_at])
				continue
			var shield: int = maxi(0, (layers if at_player else e_layers) - int(bm.get("pierce", 0)))
			var dmg: int = int(bm["dmg"]) - shield
			if shield >= maxi(1, int(bm["dmg"])):
				if not bool(bm["said"]):
					_pop(where, "Blocked", SHIELD_BLUE)
					shield_hits.append({"mine": at_player, "foe": foe_at, "pos": _shield_edge(at_player, where), "t": 0.0})
					bm["said"] = true
			else:
				_damage(at_player, rid, dmg, where)
				_roll_effects(at_player, rid, int(bm.get("fire_chance", 0)), int(bm.get("breach_chance", 0)), where)


# Ion: on shields, knocks off a layer and jams them for a moment; with shields down, shuts the room's system off.
func _ion_hit(at_player: bool, room_id: String, secs: float, where: Vector2) -> void:
	var ion_col := Color("8adcff")
	if at_player and layers > 0:
		layers -= 1
		shield_timer = 0.0
		shield_jam = SHIELD_JAM
		shield_hits.append({"mine": true, "pos": _shield_edge(true, where), "t": 0.0})
		_pop(where, "Shields jammed", ion_col)
		return
	if not at_player and e_layers > 0:
		e_layers -= 1
		e_shield_timer = 0.0
		e_shield_jam = SHIELD_JAM
		shield_hits.append({"mine": false, "foe": foe_at, "pos": _shield_edge(false, where), "t": 0.0})
		_pop(where, "Shields jammed", ion_col)
		return
	var systems: Dictionary = sys if at_player else e_sys
	var sname: String = str(_room((me_ship if at_player else foe)["rooms"], room_id).get("sys", ""))
	if systems.has(sname):
		systems[sname]["ion"] = secs
		systems[sname]["ion_full"] = secs           # (for the blue bar that shows it draining)
		blasts.append({"impact": "ion_arc", "pos": where, "t": 0.0, "k": _ship_scale(at_player)})
		_pop(_impact_label_at(at_player, where, "ion_arc"), "Ion! %s off" % sname.capitalize(), ion_col)
	else:
		_pop(where, "Ion: nothing to jam", DIM)


func _set_fire(at_player: bool, room_id: String, where: Vector2) -> void:
	var fires: Dictionary = my_fires if at_player else foe_fires
	if not fires.has(room_id):
		_pop(where + Vector2(0, -10), "Fire!", Color("ffb04a"))
		world.sfx("sh_fire", 1.0 if at_player else 1.15, 0.0 if at_player else -4.0)
	fires[room_id] = {"t": FIRE_TIME, "acc": 0.0}


# Fires burn: they damage the room's system a bar at a time and hurt the crew there, until they burn out or are put
# out (their crew working in the room, or your drone in the bay, puts it out faster). Gas hurts the crew in its room.
# sides: [true] your ship, [false] the enemy in the globals; both (as a co-op guest, yours) when not given.
func _tick_hazards(delta: float, sides: Array = []) -> void:
	if sides.is_empty():
		sides = [true] if _mirror() else [true, false]
	for at_player in sides:
		var fires: Dictionary = my_fires if at_player else foe_fires
		var systems: Dictionary = sys if at_player else e_sys
		var ship: Dictionary = me_ship if at_player else foe
		for rid in fires.keys():
			var f: Dictionary = fires[rid]
			var workers := 0
			if at_player:
				workers = 1 if drone_room == rid and drone_path.is_empty() else 0
				for c in my_crew:
					if _standing(c) and str(c["ship"]) == "me" and str(c["room"]) == rid:
						workers += 1
						c["hp"] = maxf(0.0, float(c["hp"]) - FIRE_CREW * delta)
			else:
				for c in e_crew_list:
					if float(c["hp"]) > 0.0 and str(c["room"]) == rid and str(c.get("ship", "foe")) == "foe":
						workers += 1
						c["hp"] = maxf(0.0, float(c["hp"]) - FIRE_CREW * delta)
			var air: Dictionary = my_air if at_player else foe_air
			var breath: float = float(air.get(rid, 1.0))
			# with almost no air left a fire chokes out five times as fast (venting the room)
			f["t"] = float(f["t"]) - delta * (1.0 + 3.0 * workers) * (5.0 if breath < 0.12 else 1.0)
			f["acc"] = float(f["acc"]) + delta
			f["spread"] = float(f.get("spread", 0.0)) + delta
			if float(f["spread"]) >= FIRE_SPREAD:
				f["spread"] = 0.0
				if breath > 0.4:
					_spread_fire(at_player, ship, rid)
			var sname: String = str(_room(ship["rooms"], rid).get("sys", ""))
			if float(f["acc"]) >= FIRE_HURT:
				f["acc"] = 0.0
				if systems.has(sname) and int(systems[sname]["damage"]) < int(systems[sname]["max"]):
					systems[sname]["damage"] = int(systems[sname]["damage"]) + 1
					_clip_power(systems)
			if float(f["t"]) <= 0.0:
				fires.erase(rid)
				_pop(_on_page(at_player, _room_center(at_player, rid)), "Fire out", DIM)
	# Breaches: the people working in the room patch them (yours put out a fire there first). Their crew only work
	# while a breach is theirs to run (not a co-op guest's).
	for at_player in sides:
		var holes: Dictionary = my_breaches if at_player else foe_breaches
		var burning: Dictionary = my_fires if at_player else foe_fires
		for rid in holes.keys():
			if burning.has(rid):
				continue
			var hands := 0
			if at_player:
				hands = 1 if drone_room == rid and drone_path.is_empty() else 0
				for c in my_crew:
					if _standing(c) and str(c["ship"]) == "me" and str(c["room"]) == rid and not bool(c.get("walking", false)):
						hands += 1
			else:
				for c in e_crew_list:
					if float(c["hp"]) > 0.0 and str(c["room"]) == rid and str(c.get("ship", "foe")) == "foe" and not bool(c.get("walking", false)):
						hands += 1
			if hands <= 0:
				continue
			holes[rid]["t"] = float(holes[rid]["t"]) - delta * hands
			if float(holes[rid]["t"]) <= 0.0:
				holes.erase(rid)
				_pop(_on_page(at_player, _room_center(at_player, rid)), "Breach patched", GOOD)
				if at_player:
					world.sfx("click", 1.4, -4.0)
	if _mirror() or not sides.has(false):
		return                       # their gas, their air and their crew are the host's game's to run
	for rid in foe_gas.keys():
		var gas: Dictionary = foe_gas[rid]
		gas["t"] = float(gas["t"]) - delta
		for c in e_crew_list:
			if float(c["hp"]) > 0.0 and str(c["room"]) == rid and str(c.get("ship", "foe")) == "foe":
				c["hp"] = maxf(0.0, float(c["hp"]) - GAS_CREW * delta)
		if float(gas["t"]) <= 0.0:
			foe_gas.erase(rid)
	var choking := false
	for c in e_crew_list:
		var here: String = str(c["room"]) if str(c["room"]) != "" else str(c["last"])
		if str(c.get("ship", "foe")) != "foe":
			continue
		if float(c["hp"]) > 0.0 and float(foe_air.get(here, 1.0)) < AIR_THIN:
			c["hp"] = maxf(0.0, float(c["hp"]) - AIR_CHOKE * delta)
			choking = true
	if choking or not foe_fires.is_empty() or not foe_gas.is_empty():
		_count_crew(_on_page(false, (foe["size"] as Vector2) / 2.0))


# A fire reaches into a room next door: through an open door, or a shut one now and then. Not through airlocks.
func _spread_fire(at_player: bool, ship: Dictionary, rid: String) -> void:
	var fires: Dictionary = my_fires if at_player else foe_fires
	var air: Dictionary = my_air if at_player else foe_air
	var ways: Array = []
	for d in ship.get("door_list", []):
		if bool(d.get("airlock", false)):
			continue
		var other: String = str(d["b"]) if str(d["a"]) == rid else (str(d["a"]) if str(d["b"]) == rid else "")
		if other == "" or fires.has(other) or float(air.get(other, 1.0)) < 0.3:
			continue
		if bool(d["open"]) or float(d["pass"]) > 0.0 or randf() < 0.33:
			ways.append(other)
	if ways.is_empty():
		return
	var to: String = ways[randi() % ways.size()]
	_set_fire(at_player, to, _on_page(at_player, _room_center(at_player, to)))


func _fill_air(ship: Dictionary, air: Dictionary) -> void:
	air.clear()
	for room in ship.get("rooms", []):
		air[str(room["id"])] = 1.0


# The ship's airlock out of that room, or {} if it has none.
func _airlock_of(ship: Dictionary, rid: String) -> Dictionary:
	for d in ship.get("door_list", []):
		if bool(d.get("airlock", false)) and str(d["a"]) == rid:
			return d
	return {}


# Life support fills the rooms (a ship with no oxygen system has scrubbers worth one bar); without it every room
# leaks. Fires eat air. Open doors even two rooms out; an open airlock empties its room into space.
func _tick_air(at_player: bool, delta: float) -> void:
	var ship: Dictionary = me_ship if at_player else foe
	var air: Dictionary = my_air if at_player else foe_air
	var systems: Dictionary = sys if at_player else e_sys
	var life: int = _eff(systems, "life") if systems.has("life") else 1
	for rid in air:
		if life > 0:
			air[rid] = minf(1.0, float(air[rid]) + AIR_REFILL * life * delta)
		else:
			air[rid] = maxf(0.0, float(air[rid]) - AIR_LEAK * delta)
	for rid in (my_fires if at_player else foe_fires):
		if air.has(rid):
			air[rid] = maxf(0.0, float(air[rid]) - AIR_BURN * delta)
	for rid in (my_breaches if at_player else foe_breaches):
		if air.has(rid):
			air[rid] = maxf(0.0, float(air[rid]) - AIR_BREACH * delta)
	var mix: float = minf(0.5, AIR_MIX * delta)
	for d in ship.get("door_list", []):
		if not bool(d["open"]) and float(d["pass"]) <= 0.0:
			continue
		var a: String = str(d["a"])
		if not air.has(a):
			continue
		if bool(d.get("airlock", false)):
			air[a] = maxf(0.0, float(air[a]) - AIR_VENT * delta)
		elif air.has(str(d["b"])):
			var b: String = str(d["b"])
			var flow: float = (float(air[a]) - float(air[b])) * mix
			air[a] = float(air[a]) - flow
			air[b] = float(air[b]) + flow


# You, in the cockpit: when its air runs thin you're on your suit's tank, which fills again once the air is back.
# The readout along the top is the whole ship's air.
func _breathe(delta: float) -> void:
	var total := 0.0
	for rid in my_air:
		total += float(my_air[rid])
	oxygen = 100.0 * total / maxf(1.0, float(my_air.size()))
	if _your_air() < AIR_THIN:
		suit_air -= delta
		if suit_air <= 0.0:
			suit_air = 0.0
			_lose("Your suit runs out of air")
	else:
		suit_air = minf(SUIT_AIR, suit_air + 2.0 * delta)


# Air, fires, smoke and gas, drawn over a ship's rooms: thin air turns a room red (FTL's warning), fires burn in
# every cell of the room with smoke rising (art/ships/fx), a system knocked right out smokes too, gas is a green haze.
func _paint_hazards(at_player: bool, xf: Transform2D, k: float) -> void:
	var ship: Dictionary = me_ship if at_player else foe
	var ms: float = Time.get_ticks_msec() / 1000.0
	var systems: Dictionary = sys if at_player else e_sys
	var air: Dictionary = my_air if at_player else foe_air
	var fires: Dictionary = my_fires if at_player else foe_fires
	var cell: float = float(ShipData.CELL)
	for room in ship["rooms"]:
		var rr: Rect2 = xf * (room["rect"] as Rect2)
		var rid: String = str(room["id"])
		var sname: String = str(room["sys"])
		var breath: float = float(air.get(rid, 1.0))
		if breath < 0.75:
			var thin: float = (0.75 - breath) / 0.75
			screen.rect(rr.grow(-2.0 * k), Color(0.95, 0.2, 0.32, 0.12 + 0.3 * thin + (0.08 * sin(ms * 6.0) if breath < AIR_THIN else 0.0)))
		if systems.has(sname) and float(systems[sname].get("ion", 0.0)) > 0.0:
			screen.rect(rr.grow(-2.0 * k), Color(0.35, 0.75, 1.0, 0.28 + 0.1 * sin(ms * 12.0)))
		if (foe_gas if not at_player else {}).has(rid):
			screen.rect(rr.grow(-2.0 * k), Color(0.55, 0.95, 0.3, 0.3))
			for i in range(4):
				var bx: float = rr.position.x + rr.size.x * fmod(0.2 + i * 0.23 + ms * 0.05, 1.0)
				var by: float = rr.end.y - fmod(ms * 8.0 + i * 7.0, rr.size.y)
				screen.circle(Vector2(bx, by), 1.5 * k, Color(0.75, 1.0, 0.55, 0.7))
		var r_logical: Rect2 = room["rect"]
		var cols: int = maxi(1, int(round(r_logical.size.x / cell)))
		var rows: int = maxi(1, int(round(r_logical.size.y / cell)))
		var burning: bool = fires.has(rid)
		if burning:
			screen.rect(rr.grow(-2.0 * k), Color(1.0, 0.45, 0.15, 0.18))
			for cy in range(rows):
				for cx in range(cols):
					var cr: Rect2 = xf * Rect2(r_logical.position + Vector2(cx, cy) * cell, Vector2(cell, cell))
					if fx_fire != null:
						# three small fires in each cell (Zachary, 22 Nov: smaller), each half a cell, out of step
						var corner: Vector2 = r_logical.position + Vector2(cx, cy) * cell
						for j in range(FIRE_SPOTS.size()):
							var fi: int = (int(ms * 9.0) + cx * 3 + cy * 2 + j) % 4
							var fr: Rect2 = xf * Rect2(corner + FIRE_SPOTS[j] * cell, Vector2(cell, cell) * 0.5)
							screen.texture(fx_fire, fr, Rect2(fi * 24, 0, 24, 24))
					else:
						for i in range(3):
							var fx: float = cr.position.x + cr.size.x * (0.25 + 0.25 * i)
							var h: float = 7.0 * k * (0.6 + 0.4 * sin(ms * 14.0 + i * 1.7 + cx))
							var fy: float = cr.end.y - 3.0 * k
							screen.polygon(PackedVector2Array([Vector2(fx - 2.5 * k, fy), Vector2(fx, fy - h), Vector2(fx + 2.5 * k, fy)]), Color(1.0, 0.55, 0.15, 0.9))
		var knocked_out: bool = systems.has(sname) and int(systems[sname]["max"]) > 0 and int(systems[sname]["damage"]) >= int(systems[sname]["max"])
		if (burning or knocked_out) and fx_smoke != null:
			var puff: Rect2 = xf * Rect2(r_logical.position + Vector2(((cols - 1) * 0.5 + 0.2) * cell, -0.05 * cell), Vector2(cell, cell) * 0.6)
			var si: int = int(ms * 5.0 + rid.length()) % 4
			screen.texture(fx_smoke, puff, Rect2(si * 24, 0, 24, 24), Color(1, 1, 1, 0.9 if burning else 0.55))
		var holes: Dictionary = my_breaches if at_player else foe_breaches
		if holes.has(rid):
			_paint_breach(rr, k, ms, float(holes[rid]["t"]))


# A hull breach: a jagged dark hole in the room's floor with frost-white air streaking into it, and a bar for the
# patching still to do.
func _paint_breach(rr: Rect2, k: float, ms: float, left: float) -> void:
	var c: Vector2 = rr.get_center() + Vector2(rr.size.x * 0.18, rr.size.y * 0.12)
	var r: float = 4.5 * k
	var pts := PackedVector2Array()
	for i in range(10):
		var ang: float = TAU * i / 10.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * r * (1.0 if i % 2 == 0 else 0.55))
	screen.polygon(pts, Color(0.03, 0.04, 0.07, 0.95))
	for i in range(pts.size()):
		screen.line(pts[i], pts[(i + 1) % pts.size()], Color(0.75, 0.82, 0.9, 0.8), maxf(1.0, k * 0.5))
	for i in range(5):
		var ang2: float = TAU * (i / 5.0) + 0.4
		var f: float = fmod(ms * 1.6 + i * 0.37, 1.0)
		var from: Vector2 = c + Vector2(cos(ang2), sin(ang2)) * r * (3.2 - 2.2 * f)
		screen.line(from, from.lerp(c, 0.25), Color(0.86, 0.93, 1.0, 0.75 * (1.0 - f)), maxf(1.0, k * 0.5))
	var bar := Rect2(c + Vector2(-6.0, r + 3.0) * Vector2(k, 1.0), Vector2(12.0 * k, maxf(1.0, k)))
	screen.rect(bar, Color(0.1, 0.1, 0.12, 0.7))
	screen.rect(Rect2(bar.position, Vector2(bar.size.x * (1.0 - clampf(left / BREACH_WORK, 0.0, 1.0)), bar.size.y)), GOOD)


# A ship with only its frame so far (ShipData.FRAME_SHIPS, 2 Dec): a plain hull hugging its rooms, under them,
# until its art comes.
func _paint_frame_hull(ship: Dictionary, xf: Transform2D, k: float) -> void:
	for room in ship["rooms"]:
		screen.rect((xf * (room["rect"] as Rect2)).grow(8.0 * k), Color("1e2230"))
	for room in ship["rooms"]:
		screen.rect((xf * (room["rect"] as Rect2)).grow(6.5 * k), Color("4a5266"))


# Impacts over the room where the combat result was resolved.
func _paint_blasts() -> void:
	for b in blasts:
		var at: Vector2 = b["pos"]
		var impact: String = b.get("impact", "blast")
		var tex: Texture2D = impact_sheets.get(impact)
		if tex != null:
			var win := MY_WIN
			var ship := me_ship
			if coop and PARTNER_WIN.has_point(at):
				win = PARTNER_WIN
				ship = partner_ship
			elif not MY_WIN.has_point(at):
				var slot := _foe_slot_at(at, 0.0)
				if slot < 0:
					continue
				win = _foe_val(slot, "FOE_WIN")
				ship = _foe_val(slot, "foe")
			var art_scale := float(b["k"]) / float(ship.get("art_scale", 1))
			var frame := clampi(floori(float(b["t"]) * 4.0 / (6.0 * BLAST_FRAME)), 0, 3)
			_paint_effect_cell(tex, at, frame, 0, 32, win, art_scale)
		elif impact != "ion_arc" and fx_hit != null:
			var f: int = mini(5, int(float(b["t"]) / BLAST_FRAME))
			var size: float = 22.0 * float(b["k"])
			screen.texture(fx_hit, Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), Rect2(f * 48, 0, 48, 48))


func _impact_label_at(at_player: bool, at: Vector2, effect: String) -> Vector2:
	if not impact_sheets.has(effect):
		return at
	var win := MY_WIN if at_player else FOE_WIN
	return Vector2(at.x, maxf(win.position.y + 12.0, at.y - 8.0 * _ship_scale(at_player)))


func _pop(pos: Vector2, text: String, color: Color) -> void:
	pops.append({"pos": pos, "text": text, "t": 0.0, "color": color})


# ---------------------------------------------------------------- the repair drone and enemy repairs

func _damaged_rooms() -> Array:
	var out: Array = []
	for sname in REPAIR_ORDER:
		if sys.has(sname) and int(sys[sname]["damage"]) > 0:
			for room in me_ship["rooms"]:
				if str(room["sys"]) == sname:
					out.append(str(room["id"]))
	return out


func send_drone(room_id: String) -> void:
	if room_id == drone_goal and drone_path.size() > 0:
		return
	if room_id == drone_room and drone_path.is_empty():
		return
	var me: Dictionary = me_ship
	var target: Dictionary = _room(me["rooms"], room_id)
	if target.is_empty():
		return
	# Finish a passage already entered before taking a new order.
	var prefix: Array = []
	var from_room := drone_last
	if not drone_path.is_empty() and drone_path[0].has("door"):
		prefix.append(drone_path[0])
		from_room = str(drone_path[0]["room"])
	var steps: Array = ShipData.route(me, from_room, room_id)
	if steps.is_empty() and from_room != room_id and not (me.get("door_list", []) as Array).is_empty():
		return
	drone_goal = room_id
	drone_work = 0.0
	drone_path = prefix
	for st in steps:
		var door: Dictionary = st["door"]
		var next_room: String = str(st["room"])
		var center: Vector2 = (_room(me["rooms"], next_room)["rect"] as Rect2).get_center()
		var offset := _door_offset(door, center)
		drone_path.append({"pos": door["at"] - offset, "room": from_room})
		drone_path.append({"pos": door["at"] + offset, "room": next_room, "door": door})
		from_room = next_room
	drone_tile = _pick_cell("me", me, room_id, {}, false, true)
	var berth: Vector2 = _floor_spot(me, drone_tile) if drone_tile.x >= 0 else (target["rect"] as Rect2).get_center()
	drone_path.append({"pos": berth, "room": room_id})
	drone_room = ""


# Crew and the drone open a door as they go through; it shuts again behind them.
func _door_pass(door: Dictionary) -> void:
	door["pass"] = 0.5


func _tick_doors(ship: Dictionary, delta: float) -> void:
	for d in ship.get("door_list", []):
		if float(d["pass"]) > 0.0:
			d["pass"] = maxf(0.0, float(d["pass"]) - delta)


func _move_drone(delta: float) -> void:
	if not repair_drone:
		return
	var slow: float = 0.5 if int(sys["drones"]["damage"]) > 0 else 1.0
	if drone_path.size() > 0:
		var next: Dictionary = drone_path[0]
		var to: Vector2 = next["pos"]
		var step: float = ShipData.DRONE_SPEED * slow * delta
		if next.has("door"):
			_door_pass(next["door"])
		if drone_pos.distance_to(to) <= step:
			drone_pos = to
			drone_last = str(next["room"])
			drone_path.pop_front()
			if drone_path.is_empty():
				drone_room = drone_goal
		else:
			drone_pos += (to - drone_pos).normalized() * step
		return
	var here: Dictionary = _room(me_ship["rooms"], drone_room)
	var sname: String = str(here.get("sys", ""))
	if sname != "" and sys.has(sname) and int(sys[sname]["damage"]) > 0 and not my_breaches.has(drone_room) and not my_fires.has(drone_room):
		drone_work += delta * slow
		if drone_work >= ShipData.DRONE_REPAIR_TIME:
			drone_work = 0.0
			sys[sname]["damage"] = int(sys[sname]["damage"]) - 1
			_pop(_on_page(true, drone_pos) + Vector2(0, -10), "Fixed", GOOD)
			world.sfx("click", 1.6, -4.0)
			if int(sys[sname]["damage"]) == 0 and ShipData.DRONE_BOOST.has(sname):
				_pop(_on_page(true, drone_pos) + Vector2(0, -22), "Boosting", GOLD)


# ---------------------------------------------------------------- the drones that launch (7 Dec)

# Your drone bay's room ("" with none): "drones" on the first fighter, or the room one was fitted into.
func _bay_room() -> String:
	for room in me_ship.get("rooms", []):
		if str(room["sys"]) == "drones":
			return str(room["id"])
	return ""


# The bay's drones that launch (all but the repair drone): [slot, id].
func _launchers() -> Array:
	var out: Array = []
	for i in range(bay_drones.size()):
		var did: String = str(bay_drones[i])
		if ShipData.DRONES.has(did) and str(ShipData.DRONES[did]["kind"]) != "repair":
			out.append([i, did])
	return out


# Out of the bay: a laser or ion drone circling, or the boarding drone in flight or aboard.
func _drone_is_out(slot: int) -> bool:
	for d in drones_out:
		if int(d["slot"]) == slot:
			return true
	for c in my_crew:
		if bool(c.get("drone", false)) and int(c.get("drone_slot", -1)) == slot and not bool(c["gone"]):
			return true
	return false


# What a launch card says, and whether it can launch now: [words, can].
func _launch_state(slot: int, did: String) -> Array:
	if _drone_is_out(slot):
		return ["ABOARD" if str(ShipData.DRONES[did]["kind"]) == "board" else "OUT", false]
	if drone_wait.has(slot):
		return ["REBUILDING %dS" % ceili(float(drone_wait[slot])), false]
	if result != "":
		return ["", false]
	if not sys.has("drones") or float(sys["drones"].get("ion", 0.0)) > 0.0:
		return ["BAY JAMMED", false]
	if slot >= int(sys["drones"]["max"]) - int(sys["drones"]["damage"]):
		return ["BAY DAMAGED", false]
	if int(world.drone_parts) < ShipData.DRONE_LAUNCH:
		return ["NO DRONE PARTS", false]
	if drone_aim == slot:
		return ["CLICK THEIR ROOM", true]
	return ["LAUNCH: %d PART" % ShipData.DRONE_LAUNCH, true]


# A launch card clicked: a laser or ion drone goes; the boarding drone waits for a room on their ship.
func _launch_drone(slot: int) -> void:
	if slot < 0 or slot >= bay_drones.size():
		return
	var did: String = str(bay_drones[slot])
	if not ShipData.DRONES.has(did) or not bool(_launch_state(slot, did)[1]):
		world.sfx("deny")
		return
	if str(ShipData.DRONES[did]["kind"]) == "board":
		drone_aim = -1 if drone_aim == slot else slot
		selected = -1
		crew_sel = -1
		pod_aim = false
		drone_selected = false
		world.sfx("click")
		return
	var live: Array = _foes_in()
	if live.is_empty():
		return
	world.drone_parts = int(world.drone_parts) - ShipData.DRONE_LAUNCH
	drones_out.append({"id": did, "slot": slot, "foe": int(live[0]), "a": randf() * TAU, "t": 0.0,
		"cool": float(ShipData.DRONES[did]["every"]) * 0.5, "turn": 0.0, "shot_t": 9.0})
	_drone_next_room(drones_out[-1])
	_pop(_on_page(true, _room_center(true, _bay_room())) + Vector2(0, -12), "Drone out", GOOD)
	world.sfx("sh_pod", 1.4, -4.0)


# The boarding drone, sent at a room on their ship: one of your boarders from here on ("drone": true; it doesn't
# breathe, can't be recalled, and is gone when it falls or the fight ends). It flies over as the drone; aboard it
# stands up as a robot boarder (art/ships/crew/boarding_drone.png), first in the crew panel, picked and sent from
# room to room on their ship like any of your crew.
func _launch_boarder(slot: int, room_id: String) -> void:
	drone_aim = -1
	if slot < 0 or slot >= bay_drones.size() or not bool(_launch_state(slot, str(bay_drones[slot]))[1]):
		world.sfx("deny")
		return
	world.drone_parts = int(world.drone_parts) - ShipData.DRONE_LAUNCH
	var c := {"name": "Boarder", "kind": "boarding_drone", "named": false, "you": false, "hp": CREW_HP, "ship": "pod",
		"fight_x": 1.2, "repair_x": 1.0, "heal_x": 1.0, "pilot_bonus": 0, "id": "", "drone": true, "drone_slot": slot,
		"room": "", "last": "", "target": "", "path": [], "path_to": "", "walking": false, "face": Vector2.DOWN,
		"brawl": false, "foe_x": 0.0, "work": 0.0, "gone": false, "pos": Vector2.ZERO, "cell": Vector2i(-1, -1), "cells": []}
	my_crew.append(c)
	pods_flying.append({"mine": true, "t": 0.0, "from": _room_center(true, _bay_room()), "room": room_id, "crew": [c],
		"drone": str(bay_drones[slot]), "foe": foe_at})
	world.sfx("sh_pod", 1.2)


# A laser or ion drone lost (the bay hit): it rebuilds before it can launch again.
func _drone_lost(i: int, words: String) -> void:
	if i < 0 or i >= drones_out.size():
		return
	var d: Dictionary = drones_out[i]
	_pop(_drone_page(d) + Vector2(0, -10), words, BAD)
	drone_wait[int(d["slot"])] = ShipData.DRONE_REARM
	drones_out.remove_at(i)
	world.sfx("hit", 1.5, -6.0)


func _drones_tick(delta: float) -> void:
	for slot in drone_wait.keys():
		drone_wait[slot] = float(drone_wait[slot]) - delta
		if float(drone_wait[slot]) <= 0.0:
			drone_wait.erase(slot)
	if not sys.has("drones"):
		return
	var hits: int = int(sys["drones"]["damage"])
	if hits > bay_hits:
		for _n in range(mini(hits - bay_hits, drones_out.size())):
			_drone_lost(drones_out.size() - 1, "Drone knocked out")
	bay_hits = hits
	var held: bool = float(sys["drones"].get("ion", 0.0)) > 0.0
	var live: Array = _foes_in()
	if live.is_empty():
		return
	for d in drones_out:
		if _foe_gone(int(d["foe"])):
			d["foe"] = int(live[0])               # (two ships: on to the one still fighting)
			_drone_next_room(d)
		d["t"] = minf(1.0, float(d["t"]) + delta / DRONE_FLY)
		d["a"] = fmod(float(d["a"]) + delta * DRONE_ORBIT, TAU)
		d["shot_t"] = float(d.get("shot_t", 9.0)) + delta
		# the whole drone turns, so its gun stays on the room it goes for next as it circles (7 Dec: "a ball with a
		# gun/turrent keeping aimed at the ship")
		var aim_at: Vector2 = (_foe_val(int(d["foe"]), "foe_xf") as Transform2D) * (d["aim"] as Vector2)
		var want: float = (aim_at - _drone_page(d)).angle()
		d["turn"] = lerp_angle(float(d.get("turn", want)), want, clampf(delta * 6.0, 0.0, 1.0))
		if float(d["t"]) < 1.0 or held:
			continue
		d["cool"] = float(d["cool"]) - delta
		if float(d["cool"]) <= 0.0:
			d["cool"] = float(ShipData.DRONES[d["id"]]["every"])
			_drone_fire(d)


# Where a drone circling their ship is, on its picture: round it, just outside the hull.
func _drone_spot(d: Dictionary) -> Vector2:
	var ship: Dictionary = _foe_val(int(d["foe"]), "foe")
	var size: Vector2 = ship.get("size", Vector2(120, 80))
	var a: float = float(d["a"])
	return size / 2.0 + Vector2(cos(a) * (size.x / 2.0 + 10.0), sin(a) * (size.y / 2.0 + 8.0))


# ... and on the page: kept inside their window; on its way out, between your bay and there.
func _drone_page(d: Dictionary) -> Vector2:
	var k: int = int(d["foe"])
	var win: Rect2 = (_foe_val(k, "FOE_WIN") as Rect2).grow(-8.0)
	var p: Vector2 = ((_foe_val(k, "foe_xf") as Transform2D) * _drone_spot(d)).clamp(win.position, win.end)
	if float(d["t"]) < 1.0:
		var from: Vector2 = _on_page(true, _room_center(true, _bay_room()))
		p = from.lerp(p, ease(float(d["t"]), 0.6))
	return p


# The room a laser or ion drone goes for next on its ship (a system room; any room if there are none), and the
# point in it it aims at.
func _drone_next_room(d: Dictionary) -> void:
	var ship: Dictionary = _foe_val(int(d["foe"]), "foe")
	var rooms: Array = (ship.get("rooms", []) as Array).filter(func(r): return str(r.get("sys", "")) != "")
	if rooms.is_empty():
		rooms = ship.get("rooms", [])
	if rooms.is_empty():
		d["room"] = ""
		d["aim"] = (ship.get("size", Vector2(120, 80)) as Vector2) / 2.0
		return
	var room: Dictionary = rooms[randi() % rooms.size()]
	d["room"] = str(room["id"])
	d["aim"] = (room["rect"] as Rect2).get_center() + Vector2(randf_range(-3, 3), randf_range(-3, 3))


# Page px per art pixel for a drone at their ship k: two art pixels to a ship unit, never under 14 page px across.
func _drone_scale(k: int) -> float:
	return maxf(0.5 * absf((_foe_val(k, "foe_xf") as Transform2D).y.y), 0.45)


# A drone's shot at the room it was aiming for, from its muzzle, dodged by their evasion, stopped by a shield layer
# like any laser; an ion bolt jams a layer or the room's system. A co-op guest's lands on the host's game, as its
# guns' shots do (_land_on). Then it picks its next room, and turns to it.
func _drone_fire(d: Dictionary) -> void:
	var dd: Dictionary = ShipData.DRONES[d["id"]]
	var k: int = int(d["foe"])
	if str(d.get("room", "")) == "":
		_drone_next_room(d)
	var xf: Transform2D = _foe_val(k, "foe_xf")
	var muzzle: Vector2 = _drone_page(d) + Vector2.from_angle(float(d["turn"])) * 13.0 * _drone_scale(k)
	var was: int = foe_at
	_use_foe(k)
	var ion: bool = str(dd.get("shot", "laser")) == "ion"
	shots.append({"weapon_id": str(d["id"]), "from": xf.affine_inverse() * muzzle, "to": d["aim"],
		"t": 0.0, "speed": 2.0, "dmg": int(dd.get("damage", 0)), "at_player": false, "foe": k, "room": str(d["room"]),
		"kind": "ion" if ion else "laser", "ion": float(dd.get("ion", 0.0)), "gas": 0.0, "hit": randf() * 100.0 >= _enemy_evasion(),
		"color": dd["color"], "heavy": false, "fire_chance": 0, "breach_chance": 0, "drone": true})
	_use_foe(was)
	d["shot_t"] = 0.0
	_drone_next_room(d)
	world.sfx("sh_ion" if ion else "sh_laser", 1.35, -9.0)


# ---------------------------------------------------------------- enemy crew

func _sys_room(sname: String) -> String:
	for room in foe["rooms"]:
		if str(room["sys"]) == sname:
			return str(room["id"])
	return ""


func _spare_room() -> String:
	var r: String = _sys_room("")
	return r if r != "" else str(foe["rooms"][0]["id"])


# Where crew member i stands in a room: at the console when they're on station in a room with one (Zachary, 21 Nov:
# "the rooms should just have consoles the people can work at"), otherwise the middle, spread out a little.
func _crew_spot(room_id: String, i: int, on_station: bool = false) -> Vector2:
	var room: Dictionary = _room(foe["rooms"], room_id)
	var r: Rect2 = room.get("rect", Rect2(40, 40, 10, 10))
	if on_station and room.has("console"):
		return _station_spot(room)
	var p: Vector2 = r.get_center() + CREW_SPOTS[i % CREW_SPOTS.size()]
	return _on_floor(r, p)


# A full console takes the tile touching the wall. At a hatch the controls
# sit on the jamb, so the operator steps back within the same tile.
func _station_spot(room: Dictionary, ship: Dictionary = {}) -> Vector2:
	if not room.has("console"):
		return (room["rect"] as Rect2).get_center()
	var mount: Dictionary = room.console
	var center := _floor_spot(foe if ship.is_empty() else ship, mount.desk)
	if mount.compact:
		return center + Vector2(-2, 2.5)
	# Side-facing sprites reach less far than front and back views.
	return center + Vector2(mount.side) * (5.5 if mount.side.x else 4.5)


func _at_console(c: Dictionary, room: Dictionary) -> bool:
	if c.get("walking", false) or c.get("brawl", false) or c.get("work", 0.0) > 0.0:
		return false
	if not room.has("console"):
		return not room.has("cells") # Legacy station maps without a floor grid.
	return c.get("cell") == room.console.desk


func _has_door(ship: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	for pair in ship.get("doors", []):
		if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
			return true
	return false


func _make_enemy_crew() -> void:
	e_crew_list.clear()
	e_room_repair.clear()
	for i in range(int(foe["crew"])):
		var home: String = ""
		if i < STATIONS.size():
			home = _sys_room(STATIONS[i])
		if home == "":
			home = _spare_room()
		var kinds: Variant = CREW_KIND.get(str(foe.get("kind_of", foe_id)), "rabble_pirate")
		var kind: String = str(kinds[i % (kinds as Array).size()]) if kinds is Array else str(kinds)
		e_crew_list.append({"home": home, "room": home, "target": home, "pos": _crew_spot(home, i, true), "hp": CREW_HP, "task": "station", "ship": "foe", "work": 0.0, "cell": Vector2i(-1, -1), "cells": [],
			"kind": kind, "face": Vector2.DOWN, "walking": false,
			"last": home, "path": [], "path_to": home})
	for c in e_crew_list:
		_place_in(c, foe, "foe", str(c["home"]), true)
	e_crew = e_crew_list.size()


# True when someone is standing at that system's station (manning it gives a small bonus, and nobody in the
# cockpit means no evasion).
func _manned(sname: String) -> bool:
	var rid: String = _sys_room(sname)
	if rid == "":
		return false
	for c in e_crew_list:
		if float(c["hp"]) > 0.0 and str(c["task"]) == "station" and str(c["room"]) == rid and str(c["home"]) == rid and str(c.get("ship", "foe")) == "foe":
			if _at_console(c, _room(foe.rooms, rid)):
				return true
	return false


func _enemy_evasion() -> int:
	var eng: int = _eff(e_sys, "engines")
	if eng <= 0 or _eff(e_sys, "pilot") <= 0 or not _manned("pilot"):
		return 0
	return 5 * eng + 5 + (5 if _manned("engines") else 0) + (10 if hazard == "nebula" else 0)


func _enemy_crew(delta: float) -> void:
	# Your boarders: send one of theirs for each of yours to the room they're in (never the pilot); they go back to
	# their stations once it's clear.
	var intruded: Dictionary = _intruded()
	for rid_b in intruded:
		var have := 0
		for c in e_crew_list:
			if float(c["hp"]) > 0.0 and str(c.get("ship", "foe")) == "foe" and str(c["task"]) == "fight" and str(c["target"]) == str(rid_b):
				have += 1
		while have < int(intruded[rid_b]):
			var pick := -1
			var pick_d := INF
			var to_b: Vector2 = _crew_spot(str(rid_b), 0)
			for i in range(e_crew_list.size()):
				var cb: Dictionary = e_crew_list[i]
				if float(cb["hp"]) <= 0.0 or str(cb.get("ship", "foe")) != "foe" or str(cb["task"]) == "fight" or str(cb["home"]) == _sys_room("pilot"):
					continue
				var db: float = (cb["pos"] as Vector2).distance_to(to_b)
				if db < pick_d:
					pick_d = db
					pick = i
			if pick < 0:
				break
			e_crew_list[pick]["task"] = "fight"
			e_crew_list[pick]["target"] = str(rid_b)
			have += 1
	# Send someone to each damaged room nobody is already seeing to. Never the pilot; spare hands first,
	# then whoever is nearest.
	for sname in REPAIR_ORDER:
		if not e_sys.has(sname) or int(e_sys[sname]["damage"]) <= 0:
			continue
		var rid: String = _sys_room(sname)
		if rid == "" or bool(_airlock_of(foe, rid).get("vented", false)):
			continue
		var covered := false
		for c in e_crew_list:
			if float(c["hp"]) > 0.0 and str(c["task"]) == "repair" and str(c["target"]) == rid:
				covered = true
		if covered:
			continue
		var best := -1
		var best_score := INF
		var to: Vector2 = _crew_spot(rid, 0)
		for i in range(e_crew_list.size()):
			var c2: Dictionary = e_crew_list[i]
			if float(c2["hp"]) <= 0.0 or str(c2["task"]) != "station" or str(c2["home"]) == _sys_room("pilot") or str(c2.get("ship", "foe")) != "foe":
				continue
			var spare: bool = str(_room(foe["rooms"], str(c2["home"])).get("sys", "")) == ""
			var score: float = (c2["pos"] as Vector2).distance_to(to) - (1000.0 if spare else 0.0)
			if score < best_score:
				best_score = score
				best = i
		if best >= 0:
			e_crew_list[best]["task"] = "repair"
			e_crew_list[best]["target"] = rid
	# Venting: a fire in a room with an airlock and nobody in it or on the way gets its airlock opened, and the fire
	# chokes out; the airlock shuts again once the fire is out.
	for d in foe.get("door_list", []):
		if not bool(d.get("airlock", false)):
			continue
		var vr: String = str(d["a"])
		var want: bool = foe_fires.has(vr) and not _crew_bound(vr)
		if want and not bool(d["open"]):
			d["open"] = true
			d["vented"] = true
			_pop(_on_page(false, _room_center(false, vr)) + Vector2(0, -12), "Venting", Color("dfe8ff"))
		elif not want and bool(d.get("vented", false)) and not foe_fires.has(vr):
			d["open"] = false
			d["vented"] = false
	# Fires and breaches: someone goes to put out each fire and patch each hole nobody is seeing to (never the
	# pilot), unless the room is being vented.
	var trouble: Array = foe_fires.keys()
	for rid_h in foe_breaches.keys():
		if not trouble.has(rid_h):
			trouble.append(rid_h)
	for rid_f in trouble:
		if bool(_airlock_of(foe, str(rid_f)).get("vented", false)):
			continue
		var covered_f := false
		for c in e_crew_list:
			if float(c["hp"]) > 0.0 and str(c["task"]) == "repair" and str(c["target"]) == str(rid_f):
				covered_f = true
		if covered_f:
			continue
		var best_f := -1
		var best_d := INF
		var to_f: Vector2 = _crew_spot(str(rid_f), 0)
		for i in range(e_crew_list.size()):
			var cf: Dictionary = e_crew_list[i]
			if float(cf["hp"]) <= 0.0 or str(cf["task"]) != "station" or str(cf["home"]) == _sys_room("pilot") or str(cf.get("ship", "foe")) != "foe":
				continue
			var dd: float = (cf["pos"] as Vector2).distance_to(to_f)
			if dd < best_d:
				best_d = dd
				best_f = i
		if best_f >= 0:
			e_crew_list[best_f]["task"] = "repair"
			e_crew_list[best_f]["target"] = str(rid_f)
	# Walk, and work.
	var working := {}
	for i in range(e_crew_list.size()):
		var c3: Dictionary = e_crew_list[i]
		if float(c3["hp"]) <= 0.0 or str(c3.get("ship", "foe")) != "foe":
			continue
		if str(c3["task"]) == "fight" and not intruded.has(str(c3["target"])):
			c3["task"] = "station"
			c3["target"] = c3["home"]
		if str(c3["task"]) == "repair":
			var tsys: String = str(_room(foe["rooms"], str(c3["target"])).get("sys", ""))
			if (not e_sys.has(tsys) or int(e_sys[tsys]["damage"]) <= 0) and not foe_fires.has(str(c3["target"])) \
					and not foe_breaches.has(str(c3["target"])):
				c3["task"] = "station"
				c3["target"] = c3["home"]
		# Cell to cell through the doors (Zachary, 22 Nov: crew move tile to tile), to a free cell of the room;
		# at their home station, the console's cell.
		_move_person(c3, foe, "foe", delta, str(c3["task"]) == "station" and str(c3["target"]) == str(c3["home"]))
		if not bool(c3["walking"]) and str(c3["room"]) == str(c3["target"]):
			if str(c3["task"]) == "repair" and not bool(c3.get("brawl", false)):
				working[c3["room"]] = int(working.get(c3["room"], 0)) + 1
	for rid2 in working:
		var sname2: String = str(_room(foe["rooms"], str(rid2)).get("sys", ""))
		if not e_sys.has(sname2):
			continue
		e_room_repair[rid2] = float(e_room_repair.get(rid2, 0.0)) + delta * int(working[rid2])
		if float(e_room_repair[rid2]) >= ShipData.ENEMY_REPAIR_TIME:
			e_room_repair[rid2] = 0.0
			e_sys[sname2]["damage"] = maxi(0, int(e_sys[sname2]["damage"]) - 1)
			e_sys[sname2]["power"] = int(e_sys[sname2]["max"]) - int(e_sys[sname2]["damage"])


# True when one of their crew is in that room or on the way to it.
func _crew_bound(rid: String) -> bool:
	for c in e_crew_list:
		if float(c["hp"]) > 0.0 and str(c.get("ship", "foe")) == "foe" and (str(c["room"]) == rid or str(c["target"]) == rid):
			return true
	return false


# A hit on an enemy room hurts whoever is standing in it. When the last of them goes down, the fight is won.
func _hurt_crew(room_id: String, dmg: int, where: Vector2) -> void:
	for mc in my_crew:
		if _standing(mc) and _aboard(mc, "foe") and str(mc["room"]) == room_id:
			mc["hp"] = maxf(0.0, float(mc["hp"]) - CREW_HIT * dmg)        # your boarders get caught in it too
	for c in e_crew_list:
		if float(c["hp"]) > 0.0 and str(c["room"]) == room_id and str(c.get("ship", "foe")) == "foe":
			c["hp"] = maxf(0.0, float(c["hp"]) - CREW_HIT * dmg)
			if float(c["hp"]) <= 0.0:
				_pop(where + Vector2(0, 10), "Crew down", Color("ffbeaa"))
	if coop_host and partner_in:
		_coop_send("roomhit", [room_id, dmg, foe_at])     # your partner's boarders in that room get caught in it too
	_count_crew(where)


# How many of their crew are still standing; when none are, the fight is won.
func _count_crew(_where: Vector2) -> void:
	if _mirror() or _foe_gone(foe_at):
		return                       # co-op guest: the host's game counts them, and says when the fight is won
	var standing := 0
	for c2 in e_crew_list:
		if float(c2["hp"]) > 0.0:
			standing += 1
	e_crew = standing
	if e_crew == 0 and e_hull > 0 and result == "":
		if _foe_falls("crew"):
			return                   # (two ships: this one drifts dark, and the other fights on)
		last_foe = foe_at
		result = "won"
		captured = true              # their crew is down and the ship is whole: it's yours (main.gd pays for it)
		_end_boarding(false)
		result_text = "Their crew is down" + _lost_line()
		end_timer = 2.0
		world.sfx("quest")


# A room's name for S.A.R.A.'s lines: "engine room", "drone bay"...
func _room_words(room: Dictionary) -> String:
	var words := {"engines": "engine room", "weapons": "weapons room", "drones": "drone bay", "life": "oxygen room",
		"shields": "shield room", "pilot": "cockpit"}
	return str(words.get(str(room.get("sys", "")), str(room.get("label", "room")).to_lower()))


func _tutorial_hints() -> void:
	if not my_breaches.is_empty() and not breach_hint_said:
		breach_hint_said = true
		paused = true
		world._say("Sara", [
			"Hull breach! That room's air is pouring out through the hole.",
			"Send someone in to patch it, or the drone. Shut the doors round it to keep the rest of the air in.",
		])
		return
	if not my_fires.is_empty() and not fire_hint_said:
		fire_hint_said = true
		paused = true
		world._say("Sara", [
			"Fire aboard! It eats the air and wrecks the room's system.",
			"Send the drone in to put it out, or click the striped airlock on that room to vent it. No air, no fire. Shut it again after.",
		])
		return
	if not bool(fight.get("tutorial", false)):
		return
	var any_target := false
	for w in weapons:
		if str(w["target"]) != "":
			any_target = true
	var hurt: Array = _damaged_rooms()
	if not tutorial_said.has("hit") and hurt.size() > 0:
		tutorial_said["hit"] = true
		paused = true
		var room: Dictionary = _room(me_ship["rooms"], str(hurt[0]))
		world._say("Sara", [
			"Your %s has been hit. A damaged room shows red, and its system loses bars until it's mended." % _room_words(room),
			"Click yourself, then click the %s: you walk there and mend it. Or click the drone and send it; it repairs whatever bay it's in." % _room_words(room),
			"Press Space when you're ready.",
		])
	elif tutorial_said.has("hit") and not tutorial_said.has("boost") and hurt.is_empty() and drone_room != _bay_room() and drone_path.is_empty():
		tutorial_said["boost"] = true
		world._say("Sara", [
			"[happy] Mended. And while the drone sits in a working bay, it boosts that system.",
			"Shields recharge faster, weapons charge faster, or the engines give you more evasion. Put it where it helps most.",
			"Ordering a crew about works the same way: click them, then click where they should go.",
		])
	elif not tutorial_said.has("power") and _eff(sys, "shields") < 2 and int(sys["shields"]["damage"]) == 0:
		tutorial_said["power"] = true
		paused = true
		world._say("Sara", ["Your shields are short of power. Click the Shield bars at the bottom to give them more."])
	elif not any_target and selected < 0 and not tutorial_said.has("aim") and float(weapons[0]["charge"]) >= float(ShipData.WEAPONS["burst_laser"]["charge"]):
		tutorial_said["aim"] = true
		paused = true
		world._say("Sara", ["Your laser is charged. Click it, then click their Shields room."])
# ---------------------------------------------------------------- input

# Places a controller can jump to that aren't buttons (scripts/gamepad.gd): the rooms the picked gun, pod, drone or
# crew member could be sent to, and the crew themselves (they have cards of their own in the list).
func pad_targets() -> Array:
	var out: Array = []
	if offer_open or look != "" or (result != "" and not calm):
		return out
	if selected >= 0 or pod_aim or drone_aim >= 0:
		for k in _foes_in():
			for room in (_foe_val(k, "foe") as Dictionary).get("rooms", []):
				out.append((_foe_val(k, "foe_xf") as Transform2D) * (room["rect"] as Rect2))
	elif drone_selected or (crew_sel >= 0 and str(my_crew[crew_sel]["ship"]) == "me"):
		for room in me_ship.get("rooms", []):
			out.append(my_xf * (room["rect"] as Rect2))
	elif crew_sel >= 0:
		var k: int = _foe_of(my_crew[crew_sel])
		for room in (_foe_val(k, "foe") as Dictionary).get("rooms", []):
			out.append((_foe_val(k, "foe_xf") as Transform2D) * (room["rect"] as Rect2))
	return out


func handle_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if offer_open:
		if key.physical_keycode == KEY_ESCAPE:
			_decline_surrender()
		elif key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_E:
			_accept_surrender()
		return
	if look != "" and key.physical_keycode == KEY_ESCAPE:
		look = ""                        # (zoomed in: Esc comes back out first)
		world.sfx("click")
		return
	match key.physical_keycode:
		KEY_SPACE, KEY_P:
			_toggle_pause()
		KEY_Z:
			_zoom(_window_at(screen.mouse))
		KEY_1, KEY_2, KEY_3:
			_pick_weapon(key.physical_keycode - KEY_1)
		KEY_ESCAPE, KEY_Q:
			# Escape with nothing picked opens the station menu (settings, quit), pausing the fight
			var picked: bool = selected >= 0 or drone_selected or crew_sel >= 0 or pod_aim or drone_aim >= 0
			selected = -1
			drone_selected = false
			crew_sel = -1
			pod_aim = false
			drone_aim = -1
			if key.physical_keycode == KEY_ESCAPE and not picked and world.datapad != null:
				if result == "":
					paused = true
				world.datapad.open_page("Pause")
		KEY_D, KEY_TAB:
			_select_drone()
		KEY_V:
			autofire = not autofire
			world.sfx("click")
		KEY_J:
			_jump()


func _toggle_pause() -> void:
	if result == "":
		paused = not paused
		world.sfx("click")


func _select_drone() -> void:
	if not repair_drone:
		return
	drone_selected = not drone_selected
	selected = -1
	crew_sel = -1
	world.sfx("click", 1.4)


func _pick_weapon(i: int) -> void:
	if i < 0 or i >= weapons.size() or str(weapons[i]["id"]) == "":
		return
	var w: Dictionary = weapons[i]
	if not bool(w["on"]):
		w["on"] = true
		_keep_power()
	var cost: int = int(ShipData.WEAPONS[w["id"]]["power"])
	if _eff(sys, "weapons") < cost:
		_add_power("weapons")
	selected = i if selected != i else -1
	if selected == i:
		# picking a gun drops its old aim, so it holds fire until you click a room (Zachary, 5 Dec: "selecting the
		# weapon should clear the target until you reclick somthing"; it used to fire at the old room meanwhile)
		w["target"] = ""
		w.erase("aim_a")
	beam_start = Vector2(-1, -1)
	drone_selected = false
	crew_sel = -1
	pod_aim = false
	drone_aim = -1
	world.sfx("click")


# A click on the page (ui/ship_screen.gd). id names a button or card; anything else is found by where it landed.
# Orders can be given while paused, as in FTL.
func _click(id: String, p: Vector2, button: int) -> void:
	if look != "":
		# zoomed in: the tabs along its top switch ships; Back, Zoom or a right-click in it comes back out. The view
		# only looks; the title row and the panels outside it work as usual.
		if id.begins_with("look/"):
			if button == MOUSE_BUTTON_LEFT:
				look = id.get_slice("/", 1)
				world.sfx("click")
			return
		if id == "zoom" or id == "look_back" or (button == MOUSE_BUTTON_RIGHT and SCENE_WIN.has_point(p)):
			look = ""
			world.sfx("click")
			return
		if SCENE_WIN.has_point(p):
			return
	if world.dialogue.active:
		if button == MOUSE_BUTTON_LEFT:
			world.dialogue.advance()
		return
	if offer_open:
		if button == MOUSE_BUTTON_LEFT and id == "offer_yes":
			_offer_click(true)
		elif button == MOUSE_BUTTON_LEFT and id == "offer_no":
			_offer_click(false)
		return
	if id == "zoom":
		_zoom("me")
		return
	if result != "" and not calm:
		return
	var left: bool = button == MOUSE_BUTTON_LEFT
	var right: bool = button == MOUSE_BUTTON_RIGHT
	if not left and not right:
		return
	if id == "jump":
		_jump()
		return
	if id == "solo":
		if left:
			world.ask_fly_solo()
		return
	if id == "pause":
		_toggle_pause()
		return
	if id == "auto":
		autofire = not autofire
		world.sfx("click")
		return
	if id.begins_with("dlaunch/"):
		if left:
			_launch_drone(int(id.get_slice("/", 1)))
		elif drone_aim == int(id.get_slice("/", 1)):
			drone_aim = -1
		return
	if drone_aim >= 0 and left:
		# the boarding drone: a room on their ship is where it goes (two ships: whichever window it's in)
		for k in _foes_in():
			_use_foe(k)
			for room in foe["rooms"]:
				if (foe_xf * (room["rect"] as Rect2)).has_point(p):
					_launch_boarder(drone_aim, str(room["id"]))
					_use_foe(0)
					return
		_use_foe(0)
	if id.begins_with("sys/"):
		var key: String = bar_sys[int(id.get_slice("/", 1))]
		if left:
			_add_power(key)
		else:
			_remove_power(key)
		return
	if id.begins_with("weapon/"):
		var i: int = int(id.get_slice("/", 1))
		if left:
			_pick_weapon(i)
		elif str(weapons[i]["id"]) != "":
			weapons[i]["target"] = ""
			weapons[i].erase("aim_a")
			weapons[i]["on"] = false
			_keep_power()
			if selected == i:
				selected = -1
		return
	if crew_mode and _crew_click(id, p, left):
		return
	# the drone: click it (on the ship or in the Aboard list) to select it
	if repair_drone and left and (id == "drone" or _drone_rect().has_point(p)):
		_select_drone()
		return
	# your doors: click one to shut it or open it again
	for d in me_ship.get("door_list", []):
		if _door_rect(d, my_xf).grow(3.0).has_point(p):
			d["open"] = not bool(d["open"])
			world.sfx("sh_door", 0.9 if bool(d["open"]) else 1.1, -4.0)
			if bool(d.get("airlock", false)):
				if bool(d["open"]):
					world.sfx("sh_vent", 1.0, -3.0)
				_pop(p + Vector2(0, -10), "Venting" if bool(d["open"]) else "Airlock shut", Color("dfe8ff"))
			return
	# crew mode: a picked crew member goes to the room clicked, on whichever ship they're on
	if crew_mode and crew_sel >= 0 and _order_click(p):
		return
	# a bay on your ship: with the drone selected, send it there (left or right click, as with crew in FTL)
	for room in (me_ship["rooms"] if not crew_mode or drone_selected else []):
		if (my_xf * (room["rect"] as Rect2)).has_point(p):
			if bool(room.get("crew", false)):
				if drone_selected:
					_pop(p, "Only you fit in here", DIM)
			elif drone_selected:
				drone_selected = false
				send_drone(str(room["id"]))
				world.sfx("click", 1.4)
			elif left:
				_pop(p, "Click the drone first", DIM)
			return
	if right:
		if selected >= 0 and selected < weapons.size():
			weapons[selected]["target"] = ""       # right click with a gun picked: no target (Zachary, 5 Dec)
			weapons[selected].erase("aim_a")
		selected = -1
		beam_start = Vector2(-1, -1)
		drone_selected = false
		crew_sel = -1
		pod_aim = false
		drone_aim = -1
		return
	# a room on their ship: aim
	if selected >= 0 and str(ShipData.WEAPONS[weapons[selected]["id"]].get("type", "")) == "beam":
		_aim_beam(p)
		return
	if selected >= 0:
		for k in _foes_in():         # (two enemy ships: whichever window the room is in)
			_use_foe(k)
			for room in foe["rooms"]:
				if (foe_xf * (room["rect"] as Rect2)).has_point(p):
					weapons[selected]["target"] = str(room["id"])
					weapons[selected]["foe"] = k
					var wd: Dictionary = ShipData.WEAPONS[weapons[selected]["id"]]
					var have: int = _loaded(weapons[selected], wd)
					weapons[selected]["want"] = have if have >= 1 else int(wd.get("stages", 1))
					selected = -1
					world.sfx("click", 1.2)
					_use_foe(0)
					return
		_use_foe(0)


# ---------------------------------------------------------------- your crew and boarding

# Zachary, 22 Nov (claude/echo-landing-boarding.md): crew you order room to room, FTL-style; a boarding pod that
# flies like a missile that always hits and puts your crew in the room you pick; RECALL brings them home once the
# pod room has recharged; the emergency tether brings back a boarder who goes down over there; a medbay heals.
# Freya and Ana go home to the station's Medbay (cross with you) when they go down; hired crew die.

func _standing(c: Dictionary) -> bool:
	return not bool(c.get("gone", false)) and float(c["hp"]) > 0.0


# ---- boarding with two enemy ships (7 Dec; Zachary asked why the boarding drone couldn't go with two ships about).
# Each of yours aboard an enemy ship (and each pod and boarding drone on its way) keeps which one, "foe" (0 with
# one ship). The code that handles boarders runs with that ship swapped into the globals (_use_foe), as the rest of
# the two-ship code does, and only counts boarders aboard the ship that's in there. Their crew still don't board
# you with two ships about.

# Which enemy ship one of yours (or your partner's) is aboard.
func _foe_of(c: Dictionary) -> int:
	return int(c.get("foe", 0))


# On that side ("me", "foe", "pod"...); on "foe", aboard the enemy ship now in the globals.
func _aboard(c: Dictionary, side: String) -> bool:
	return str(c.get("ship", "")) == side and (side != "foe" or int(c.get("foe", 0)) == foe_at)


# The two are on the same deck: the same side, and on "foe" the same enemy ship.
func _same_deck(a: Dictionary, b: Dictionary) -> bool:
	return str(a.get("ship", "")) == str(b.get("ship", "")) and (str(a.get("ship", "")) != "foe" or _foe_of(a) == _foe_of(b))


func _ship_of(side: String) -> Dictionary:
	if side == "partner":
		return partner_ship          # co-op: your partner's ship, built from the definition their game sent
	return me_ship if side == "me" else foe


# A point on one of the ships ("me", "foe", or "partner" for the partner's window), on the page.
func _side_page(side: String, at: Vector2) -> Vector2:
	if side == "partner":
		return _partner_xf() * at
	return _on_page(side == "me", at)


# The middle of a room on one of the ships, in that ship's own pixels.
func _side_center(side: String, rid: String) -> Vector2:
	var r: Rect2 = _room(_ship_of(side).get("rooms", []), rid).get("rect", Rect2(60, 40, 0, 0))
	return r.get_center()


func _make_my_crew() -> void:
	my_crew.clear()
	if not crew_mode:
		return
	var list: Array = [{"name": "You", "kind": "player", "named": true, "you": true, "room": "cockpit"}]
	list.append_array(fight.get("crew", []))
	for d in list:
		var rid: String = str(d.get("room", _pods_room()))
		if _room(me_ship["rooms"], rid).is_empty():
			rid = str(me_ship["rooms"][0]["id"])
		my_crew.append({"name": str(d.get("name", "Crew")), "kind": str(d.get("kind", "human")),
			"named": bool(d.get("named", false)), "you": bool(d.get("you", false)), "hp": CREW_HP, "ship": "me",
			# traits (23 Nov; ShipData.HIRE_KINDS, Freya and Ana): how hard they fight, repair and heal, and piloting
			"fight_x": float(d.get("fight_x", 1.0)), "repair_x": float(d.get("repair_x", 1.0)),
			"heal_x": float(d.get("heal_x", 1.0)), "pilot_bonus": int(d.get("pilot_bonus", 0)), "id": str(d.get("id", "")),
			"room": rid, "last": rid, "target": rid, "path": [], "path_to": rid, "walking": false,
			"face": Vector2.DOWN, "brawl": false, "foe_x": 0.0, "work": 0.0, "gone": false, "pos": Vector2.ZERO,
			"cell": Vector2i(-1, -1), "cells": []})
	for c in my_crew:
		_place_in(c, me_ship, "me", str(c["room"]), true)


# Your boarding pods room, or "" if the ship has none.
func _pods_room() -> String:
	for room in me_ship.get("rooms", []):
		if str(room["sys"]) == "pods":
			return str(room["id"])
	return ""


# Where someone stands in a room: at the console when they're the first of their side there in a station room,
# otherwise spread round the middle.
func _spot_on(ship: Dictionary, room_id: String, i: int, on_station: bool) -> Vector2:
	var room: Dictionary = _room(ship["rooms"], room_id)
	var r: Rect2 = room.get("rect", Rect2(40, 40, 10, 10))
	if on_station and room.has("console"):
		return _station_spot(room, ship)
	var p: Vector2 = r.get_center() + CREW_SPOTS[i % CREW_SPOTS.size()]
	return _on_floor(r, p)


func _my_spot(c: Dictionary, i: int) -> Vector2:
	var first := true
	for j in range(i):
		var o: Dictionary = my_crew[j]
		if _standing(o) and _same_deck(o, c) and str(o["target"]) == str(c["target"]):
			first = false
			break
	return _spot_on(_ship_of(str(c["ship"])), str(c["target"]), i + (0 if first else 1), first)


# ---- cells (Zachary, 22 Nov: "crew should move tile to tile, we already have the grid squares there"): everyone
# stands in the middle of a room cell, one to a cell where there's room, and walks cell to cell, through doors
# between rooms. "cell" is where they are (or last stood), "cells" the cells still to walk, "goal_cell" the one
# they're heading for.

# Zachary, 22 Nov: "the crew sprites aren't actually on the small square tiles, to fit 4 sprites in a 4 tile room".
# So the squares people stand on are the floor tiles, half a room cell each way (TILE): four to a cell, and a crew
# sprite fills one. "cell" in a person's data is one of these floor tiles.
const TILE := 12.0                # ShipData.CELL / 2


# Keep a spot on the room's floor, no nearer a wall than the middle of the outer row of floor tiles. Zachary, 7 Dec:
# "in FTL the floor is a grid and the the npcs can stand in each grid sqaure, our floors are also a grid but the
# sqaures are not where the NPCs stand". The cut-aways' floors are drawn a square to a tile now, with thin walls
# (tools/dev/ship_art/square_floors.py), so everyone stands in the middle of their square: no more pulling the
# outer row in from the art pack's thick walls (6 Dec, 7.5 x 8).
func _on_floor(room_rect: Rect2, pos: Vector2) -> Vector2:
	var inset := Vector2(TILE, TILE) * 0.5
	inset = inset.min(room_rect.size * 0.5)
	return pos.clamp(room_rect.position + inset, room_rect.end - inset)


func _floor_spot(ship: Dictionary, tile: Vector2i) -> Vector2:
	var center := (Vector2(tile) + Vector2(0.5, 0.5)) * TILE
	var room: Dictionary = _room(ship["rooms"], _tile_room(ship, tile))
	return _on_floor(room["rect"], center) if not room.is_empty() else center


# Approach and leave each door at its center, clear of the jambs before turning.
func _door_offset(door: Dictionary, destination: Vector2) -> Vector2:
	var delta := destination - (door["at"] as Vector2)
	return Vector2(signf(delta.x), 0) * 8.0 if door["across"] else Vector2(0, signf(delta.y)) * 8.0


# The room cell a floor tile is in.
func _parent(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(tile.x / 2.0), floori(tile.y / 2.0))


func _tile_room(ship: Dictionary, tile: Vector2i) -> String:
	return ShipData._room_at_cell(ship["rooms"], _parent(tile))


func _room_cells(room: Dictionary) -> Array:
	var out: Array = []
	if room.has("cells"):
		var r: Rect2i = room["cells"]
		for y in range(r.position.y * 2, r.end.y * 2):
			for x in range(r.position.x * 2, r.end.x * 2):
				out.append(Vector2i(x, y))
	return out


func _rest_spot(ship: Dictionary, rid: String, cell: Vector2i, station: bool) -> Vector2:
	var room: Dictionary = _room(ship.rooms, rid)
	if cell.x < 0:
		return (room.get("rect", Rect2()) as Rect2).get_center()
	if station and room.has("console") and cell == room.console.desk:
		return _station_spot(room, ship)
	return _floor_spot(ship, cell)


# Everyone standing on one side's ship ("me" or "foe"), theirs and yours.
func _people_on(side: String) -> Array:
	var out: Array = []
	for c in my_crew:
		if _standing(c) and _aboard(c, side):
			out.append(c)
	for e in e_crew_list:
		if float(e["hp"]) > 0.0 and str(e.get("ship", "foe")) == side:
			out.append(e)
	if coop and partner_in:
		# your partner's crew: on their own ship (the host's game walks their boarders round them), and their
		# boarders on the enemy ship beside yours
		var theirs: String = "me" if side == "partner" else ("foe" if side == "foe" else "")
		if theirs != "":
			for pc in partner.get("crew", []):
				if not bool(pc.get("gone", false)) and float(pc.get("hp", 0.0)) > 0.0 and _aboard(pc, theirs):
					out.append(pc)
	return out


# A free cell in the room for this person: the console's cell when they're going to man the station and nobody has
# it, otherwise the first cell nobody is standing in or heading for. In a full room, share floor space away from the controls.
func _pick_cell(side: String, ship: Dictionary, rid: String, who: Dictionary, station: bool, for_drone: bool = false) -> Vector2i:
	var room: Dictionary = _room(ship["rooms"], rid)
	var cells: Array = _room_cells(room)
	if cells.is_empty():
		return Vector2i(-1, -1)
	var taken := {}
	if for_drone:
		cells.reverse()  # service berth opposite the first crew station
	elif side == "me" and drone_tile.x >= 0:
		taken[drone_tile] = true
	for p in _people_on(side):
		if not is_same(p, who):
			taken[p.get("goal_cell", p.get("cell", Vector2i(-1, -1)))] = true
	var desk := Vector2i(-1, -1)
	var fixture := Vector2i(-1, -1)
	if room.has("console"):
		desk = room.console.desk
		fixture = room.console.fixture
	if station and desk.x >= 0 and not taken.has(desk):
		return desk
	for cell in cells:                   # leave the console's cell for whoever mans it
		if not taken.has(cell) and cell != desk and cell != fixture:
			return cell
	if desk.x >= 0 and not taken.has(desk):
		return desk
	for cell in cells:
		if cell != desk and cell != fixture:
			return cell
	return cells[0]


# The cells to walk from one cell to another: within a room to any neighbouring cell, between rooms only through a
# door. Empty when they're the same cell or there's no way.
func _cell_path(ship: Dictionary, from: Vector2i, to: Vector2i) -> Array:
	if from == to or from.x < 0:
		return []
	var came := {from: from}
	var queue: Array = [from]
	while queue.size() > 0:
		var here: Vector2i = queue.pop_front()
		if here == to:
			break
		var here_room: String = _tile_room(ship, here)
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = here + dir
			if came.has(n) or (n != to and ship.get("fixtures", {}).has(n)):
				continue
			var n_room: String = _tile_room(ship, n)
			if n_room == "":
				continue
			if n_room != here_room and not _has_door(ship, _parent(here), _parent(n)):
				continue
			came[n] = here
			queue.append(n)
	if not came.has(to):
		return []
	var path: Array = []
	var at: Vector2i = to
	while at != from:
		path.push_front(at)
		at = came[at]
	return path


# The door between two neighbouring cells, or {}.
func _door_between(ship: Dictionary, a: Vector2i, b: Vector2i) -> Dictionary:
	var across: bool = a.y == b.y
	var at := Vector2(maxi(a.x, b.x) * ShipData.CELL, (a.y + 0.5) * ShipData.CELL) if across else Vector2((a.x + 0.5) * ShipData.CELL, maxi(a.y, b.y) * ShipData.CELL)
	for d in ship.get("door_list", []):
		if (d["at"] as Vector2).distance_to(at) < 0.5:
			return d
	return {}


# Someone appears standing in a room (the start of a fight, or a pod landing, or coming home).
func _place_in(c: Dictionary, ship: Dictionary, side: String, rid: String, station: bool) -> void:
	var cell: Vector2i = _pick_cell(side, ship, rid, c, station)
	c["room"] = rid
	c["last"] = rid
	c["target"] = rid
	c["path_to"] = rid
	c["path"] = []
	c["cells"] = []
	c["door_steps"] = []
	c["walking"] = false
	c["cell"] = cell
	c["goal_cell"] = cell
	c["pos"] = _rest_spot(ship, rid, cell, station)


# Walk someone cell by cell to a free cell of their target room. Sets "walking", and "room" once they're there.
func _move_person(c: Dictionary, ship: Dictionary, side: String, delta: float, station: bool) -> void:
	if c.get("cell", Vector2i(-1, -1)).x < 0:
		_walk(c, ship, _spot_on(ship, str(c["target"]), 0, station), delta)      # a ship without cells
		return
	var retarget: bool = c.path_to != c.target
	# An operator may have left while another crew member was waiting in the room.
	if station and not retarget and not c.walking and c.room == c.target:
		var post := _room(ship.rooms, c.target)
		if post.has("console") and c.cell != post.console.desk:
			retarget = _pick_cell(side, ship, c.target, c, true) == post.console.desk
	if retarget and c.get("door_steps", []).is_empty():
		c["path_to"] = c["target"]
		var goal: Vector2i = _pick_cell(side, ship, str(c["target"]), c, station)
		c["goal_cell"] = goal
		c["cells"] = _cell_path(ship, c["cell"], goal)
	var at: Vector2 = c["pos"]
	var step: float = CREW_SPEED * delta
	var path: Array = c["cells"]
	if path.is_empty():
		var here: Vector2 = _rest_spot(ship, c.target, c.cell, station)
		if at.distance_to(here) > step:
			c["pos"] = at + (here - at).normalized() * step
			c["face"] = (here - at).normalized()
			c["walking"] = true
			c["room"] = ""
		else:
			c["pos"] = here
			c["walking"] = false
			c["room"] = _tile_room(ship, c["cell"])
			c["last"] = c["room"]
		return
	var next: Vector2i = path[0]
	var to: Vector2 = _floor_spot(ship, next)
	var passage: Array = c.get("door_steps", [])
	var room_now: String = _tile_room(ship, c["cell"])
	var room_next: String = _tile_room(ship, next)
	if room_now != room_next:
		var door: Dictionary = _door_between(ship, _parent(c["cell"]), _parent(next))
		if not door.is_empty():
			_door_pass(door)
			if passage.is_empty():
				var offset := _door_offset(door, to)
				passage = [door["at"] - offset, door["at"] + offset, to]
				c["door_steps"] = passage
			to = passage[0]
	if at.distance_to(to) <= step:
		c["pos"] = to
		if not passage.is_empty():
			passage.pop_front()
		if passage.is_empty():
			c["cell"] = next
			c["last"] = room_next
			path.pop_front()
	else:
		c["pos"] = at + (to - at).normalized() * step
	if at.distance_to(to) > 0.01:
		c["face"] = (to - at).normalized()
	c["walking"] = true
	c["room"] = ""


# One person walking to their target room on the ship they're on, room to room through the doors.
func _walk(c: Dictionary, ship: Dictionary, goal: Vector2, delta: float) -> void:
	if str(c["path_to"]) != str(c["target"]):
		c["path_to"] = c["target"]
		var steps: Array = []
		for st in ShipData.route(ship, str(c["last"]), str(c["target"])):
			steps.append({"pos": st["door"]["at"], "room": str(st["room"]), "door": st["door"]})
		c["path"] = steps
	var at: Vector2 = c["pos"]
	var step: float = CREW_SPEED * delta
	var path: Array = c["path"]
	if path.size() > 0:
		var wp: Dictionary = path[0]
		var to: Vector2 = wp["pos"]
		if at.distance_to(to) <= step:
			c["pos"] = to
			c["last"] = wp["room"]
			_door_pass(wp["door"])
			path.pop_front()
		else:
			c["pos"] = at + (to - at).normalized() * step
		if at.distance_to(to) > 0.01:
			c["face"] = (to - at).normalized()
		c["walking"] = true
		c["room"] = ""
	elif at.distance_to(goal) > step:
		c["pos"] = at + (goal - at).normalized() * step
		c["face"] = (goal - at).normalized()
		c["walking"] = true
		c["room"] = ""
	else:
		c["walking"] = false
		c["pos"] = goal
		c["room"] = c["target"]
		c["last"] = c["target"]


# The air where you are (your suit takes over below AIR_THIN).
func _your_air() -> float:
	if crew_mode:
		for c in my_crew:
			if bool(c["you"]) and _standing(c):
				if str(c["ship"]) == "pod":
					return 1.0
				var here: String = str(c["room"]) if str(c["room"]) != "" else str(c["last"])
				var air: Dictionary = my_air if str(c["ship"]) == "me" else (_foe_val(_foe_of(c), "foe_air") as Dictionary)
				return float(air.get(here, 1.0))
	return float(my_air.get("cockpit", 1.0))


# Rooms on their ship with your boarders in them (or walking out of them): room id -> how many.
func _intruded() -> Dictionary:
	var out := {}
	for c in my_crew:
		if _standing(c) and _aboard(c, "foe"):
			var here: String = str(c["room"]) if str(c["room"]) != "" else str(c["last"])
			out[here] = int(out.get(here, 0)) + 1
	if coop and partner_in:
		for pc in partner.get("crew", []):       # your partner's boarders count too: their crew go for both
			if not bool(pc.get("gone", false)) and float(pc.get("hp", 0.0)) > 0.0 and _aboard(pc, "foe"):
				var there: String = str(pc.get("room", "")) if str(pc.get("room", "")) != "" else str(pc.get("last", ""))
				out[there] = int(out.get(there, 0)) + 1
	return out


# A hit on your room hurts whoever is in it: your crew, and their boarders.
func _hurt_aboard(room_id: String, dmg: int, where: Vector2) -> void:
	var theirs := false
	var mirror: bool = _mirror()
	for c in my_crew:
		if _standing(c) and str(c["ship"]) == "me" and str(c["room"]) == room_id:
			c["hp"] = maxf(0.0, float(c["hp"]) - CREW_HIT * dmg)
	for e in e_crew_list:
		if float(e["hp"]) > 0.0 and str(e.get("ship", "foe")) == "me" and str(e["room"]) == room_id:
			if not mirror:
				e["hp"] = maxf(0.0, float(e["hp"]) - CREW_HIT * dmg)
			theirs = true
	if theirs and mirror:
		_coop_send("ehurt", [room_id, dmg])       # co-op guest: their crew's health is the host's game's to change
	elif theirs:
		_count_crew(where)


# Fights: anyone sharing a room with someone from the other side, both standing still, trades blows with them.
# ---------------------------------------------------------------- surrender, fleeing, hazards (23 Nov)
# Surrender: some enemies (fight "surrender": [effects]) offer a payment to be let go once they're down to 30% hull.
# Taking it ends the fight as "spared"; main.gd pays the offer. Refusing fights on (you may want the capture).
# Fleeing: ships that run (fight "flee": true) charge their fold drive at half hull; in about 20 s they're gone
# ("escaped"). Damaging their cockpit or engines stops the charge while it's down.
# Hazards at the stop (fight "hazard"): asteroids hit either ship now and then, a star's flares start fires on
# both, a nebula adds 10 evasion to both, and an ion storm halves your reactor (in start()).
const FLEE_TIME := 20.0

func _tick_space(delta: float) -> void:
	if bool(fight.get("story", false)):
		return
	var offer: Array = fight.get("surrender", [])
	if _mirror():
		pass                         # whether they yield or run is the host's game's to say
	elif foes.is_empty() and not surrender_asked and not offer.is_empty() and e_hull > 0 and e_hull * 10 <= e_hull_max * 3:
		surrender_asked = true
		paused = true
		offer_open = true
		offer_vote = ""
		offer_partner = ""
		world.sfx("hail")
		if coop and partner_in:
			_coop_send("offer", ["open", ""])     # the offer goes up on your partner's screen too: you vote on it
		return
	if _mirror():
		pass
	elif foes.is_empty() and bool(fight.get("flee", false)) and e_hull > 0 and e_hull * 2 <= e_hull_max:
		if e_flee < 0.0:
			e_flee = 0.0
			_pop(_on_page(false, Vector2((foe["size"] as Vector2).x / 2.0, 0)), "They're charging their fold drive!", GOLD)
			world.sfx("sh_ready", 0.8, -4.0)
		if _eff(e_sys, "pilot") > 0 and _eff(e_sys, "engines") > 0:
			e_flee = minf(100.0, e_flee + delta * 100.0 / FLEE_TIME)
		if e_flee >= 100.0:
			result = "escaped"
			_end_boarding(true)
			result_text = "%s jumped away" % str(foe["name"]) + _lost_line()
			end_timer = 1.6
			world.sfx("sh_fold", 1.2)
			return
	if hazard == "asteroids" or hazard == "flare":
		hazard_t -= delta
		if hazard_t <= 0.0:
			hazard_t = randf_range(9.0, 14.0) if hazard == "asteroids" else randf_range(18.0, 25.0)
			var sides: Array = [randf() < 0.5] if hazard == "asteroids" else [true, false]
			if _mirror():
				sides = sides.filter(func(mine): return mine)      # only what falls on your own ship
			for at_player in sides:
				if not at_player:
					var still: Array = _foes_in()           # (two enemy ships: it falls on one of them)
					if still.is_empty():
						continue
					_use_foe(int(still[randi() % still.size()]))
				var ship: Dictionary = me_ship if at_player else foe
				var rooms: Array = ship["rooms"]
				if rooms.is_empty():
					continue
				var room: Dictionary = rooms[randi() % rooms.size()]
				var where: Vector2 = _on_page(at_player, (room["rect"] as Rect2).get_center())
				if hazard == "asteroids":
					_pop(where + Vector2(0, -14), "Asteroid!", Color("c8b8a8"))
					_damage(at_player, str(room["id"]), 1, where)
				else:
					_pop(where + Vector2(0, -14), "Solar flare!", Color("ffb04a"))
					_set_fire(at_player, str(room["id"]), where)
			_use_foe(0)


# The offer window's two buttons. In a co-op fight a click is a vote (Zachary, 30 Nov): you see what your partner
# picked, you can change your mind, and it happens once you both pick the same. The host's game settles it.
func _offer_click(yes: bool) -> void:
	if coop and partner_in:
		offer_vote = "yes" if yes else "no"
		world.sfx("click")
		_coop_send("offer", ["vote", offer_vote])
		_offer_settle()
		return
	if yes:
		_accept_surrender()
	else:
		_decline_surrender()


func _offer_settle() -> void:
	if not coop_host or not offer_open or offer_vote == "" or offer_vote != offer_partner:
		return
	var yes: bool = offer_vote == "yes"
	_coop_send("offer", ["done", offer_vote])
	if yes:
		_accept_surrender()
	else:
		_decline_surrender()


func _accept_surrender() -> void:
	offer_open = false
	offer_vote = ""
	offer_partner = ""
	paused = false
	if result != "":
		return
	result = "spared"
	_end_boarding(false)
	result_text = "%s surrenders" % str(foe["name"])
	end_timer = 1.4
	world.sfx("coin")


func _decline_surrender() -> void:
	offer_open = false
	offer_vote = ""
	offer_partner = ""
	paused = false
	_pop(_on_page(false, Vector2((foe["size"] as Vector2).x / 2.0, 0)), "Offer refused", GOLD)


# The surrender window, over the middle of the page: who, what they offer, and two buttons.
func _paint_offer() -> void:
	var s := screen
	var tall: float = 166.0 if coop and partner_in else 150.0      # (room for the line about the votes)
	var r := Rect2(((s.page - Vector2(330, tall)) / 2.0).floor(), Vector2(330, tall))
	s.rect(Rect2(Vector2.ZERO, s.page), Color(0.06, 0.08, 0.1, 0.45))
	s.panel(r, "blaster", "Hail from the %s" % str(foe.get("name", "enemy")).to_lower())
	var y: float = s.wrap_text(r.position.x + 12, r.position.y + 32, r.size.x - 24, "\"Enough! We yield. Take this and let us go.\"", "label", MUTED, 16.0)
	y += 4.0
	for o in fight.get("surrender", []):
		var t: String = str(o)
		s.text(r.position.x + 16, y, "+ " + t.trim_prefix("+").replace("item: ", "").replace("_", " "), "label", GOOD.darkened(0.35))
		y += 15.0
	var yes_box := Rect2(r.position.x + 12, r.end.y - 34, 150, 24)
	var no_box := Rect2(r.end.x - 162, r.end.y - 34, 150, 24)
	s.solid_button("offer_yes", yes_box, "Let them go")
	s.button("offer_no", no_box, "Fight on", false)
	if coop and partner_in:
		# votes: yours is the orange bar on a button's left edge, your partner's the bar on its right in their colour
		for pair in [["yes", yes_box], ["no", no_box]]:
			var box: Rect2 = pair[1]
			if offer_vote == str(pair[0]):
				s.rect(Rect2(box.position.x, box.position.y, 3, box.size.y), ORANGE)
			if offer_partner == str(pair[0]):
				s.rect(Rect2(box.end.x - 3, box.position.y, 3, box.size.y), world.link.partner_colour)
		var words := "You both vote: it happens once you pick the same."
		if offer_vote != "" and offer_partner != "" and offer_vote != offer_partner:
			words = "You disagree. One of you has to change their vote."
		elif offer_vote != "":
			words = "Waiting for your partner's vote."
		elif offer_partner != "":
			words = "Your partner has voted. Your turn."
		s.text_center(r.get_center().x, r.end.y - 48, words, "micro", MUTED)


# The ship's alarm (23 Nov): a two-tone beep every few seconds while your ship burns, a room's air is thin, or
# the hull is down to a quarter. Crew blaster shots crackle while anyone is fighting.
var alarm_t := 0.0
var blaster_t := 0.0

func _tick_alarm(delta: float) -> void:
	alarm_t -= delta
	var trouble: bool = not my_fires.is_empty() or hull * 4 <= hull_max
	for rid in my_air:
		if float(my_air[rid]) < AIR_THIN:
			trouble = true
	if trouble and alarm_t <= 0.0:
		alarm_t = 3.0
		world.sfx("sh_alarm", 1.0, -9.0)
	blaster_t -= delta
	if blaster_t <= 0.0:
		for c in my_crew + e_crew_list:
			if bool(c.get("brawl", false)):
				blaster_t = randf_range(0.25, 0.45)
				world.sfx("sh_blaster", randf_range(0.9, 1.15), -7.0)
				break


func _tick_fights(delta: float) -> void:
	for c in my_crew:
		c["brawl"] = false
	for k in range(_foe_count()):        # (two ships: each one's crew, with that ship in the globals)
		_use_foe(k)
		_tick_fights_on(delta)
	_use_foe(0)


# co-op guest: their crew's health, and who they're fighting, come from the host's game (_coop_crew_tick does
# for your partner's crew what this does for yours). Your own crew's health is always your game's.
func _tick_fights_on(delta: float) -> void:
	var mirror: bool = _mirror()
	if not mirror:
		for e in e_crew_list:
			e["brawl"] = false
	if not crew_mode:
		return
	var downed := false
	for c in my_crew:
		if not _standing(c) or bool(c["walking"]) or str(c["ship"]) == "pod" or not _aboard(c, str(c["ship"])):
			continue
		for e in e_crew_list:
			if float(e["hp"]) > 0.0 and not bool(e.get("walking", false)) and str(e.get("ship", "foe")) == str(c["ship"]) and str(e["room"]) == str(c["room"]):
				# Garrick's 8, the Self-Defence Class: on your own deck your crew hit boarders half again as hard
				var home_x: float = SELF_DEFENCE_X if str(c["ship"]) == "me" and bool(fight.get("self_defence", false)) else 1.0
				if not mirror:
					e["hp"] = maxf(0.0, float(e["hp"]) - FIGHT_DPS * float(c.get("fight_x", 1.0)) * home_x * delta)
				c["xp_fight"] = float(c.get("xp_fight", 0.0)) + delta
				c["brawl"] = true
				c["foe_x"] = (e["pos"] as Vector2).x
				c["foe_pos"] = e["pos"]
				downed = downed or float(e["hp"]) <= 0.0
				break
	for e in e_crew_list:
		if float(e["hp"]) <= 0.0 or bool(e.get("walking", false)) or str(e.get("ship", "foe")) == "pod":
			continue
		for c in my_crew:
			if _standing(c) and not bool(c["walking"]) and _aboard(c, str(e.get("ship", "foe"))) and str(c["room"]) == str(e["room"]):
				c["hp"] = maxf(0.0, float(c["hp"]) - FIGHT_DPS * delta)
				e["brawl"] = true
				e["foe_x"] = (c["pos"] as Vector2).x
				e["foe_pos"] = c["pos"]
				break
	if downed:
		for e in e_crew_list:
			if float(e["hp"]) <= 0.0 and not bool(e.get("down_said", false)):
				e["down_said"] = true
				var on_me: bool = str(e.get("ship", "foe")) == "me"
				_pop(_on_page(on_me, e["pos"]) + Vector2(0, -10), "Down", Color("ffbeaa"))
		_count_crew(_on_page(false, (foe["size"] as Vector2) / 2.0))


# Your crew: walk where you sent them; at home they repair the room, put out its fire (in _tick_hazards), heal in
# the medbay and man the stations (_boosting); over there they wreck the room's system while nobody stops them.
func _my_crew_tick(delta: float) -> void:
	if not crew_mode:
		return
	if result == "" and _eff(sys, "pods") > 0 and pod_charge < POD_TIME:
		pod_charge = minf(POD_TIME, pod_charge + delta * (1.0 + 0.5 * (_eff(sys, "pods") - 1)))
	for i in range(my_crew.size()):
		var c: Dictionary = my_crew[i]
		if bool(c["gone"]):
			continue
		_use_foe(_foe_of(c) if str(c["ship"]) == "foe" else 0)     # (two ships: the one they're aboard)
		if float(c["hp"]) <= 0.0:
			_my_crew_down(c)
			continue
		if str(c["ship"]) == "pod":
			continue
		var on_me: bool = str(c["ship"]) == "me"
		_move_person(c, _ship_of(str(c["ship"])), str(c["ship"]), delta, on_me)
		var here: String = str(c["room"]) if str(c["room"]) != "" else str(c["last"])
		if not bool(c["you"]) and not bool(c.get("drone", false)) and float((my_air if on_me else foe_air).get(here, 1.0)) < AIR_THIN:
			c["hp"] = maxf(0.0, float(c["hp"]) - AIR_CHOKE * delta)
		if not on_me and foe_fires.has(here):
			c["hp"] = maxf(0.0, float(c["hp"]) - FIRE_CREW * delta)
		if bool(c["walking"]) or str(c["room"]) == "" or bool(c["brawl"]):
			c["work"] = 0.0
			continue
		var rid: String = str(c["room"])
		if on_me:
			var sname: String = str(_room(me_ship["rooms"], rid).get("sys", ""))
			if my_fires.has(rid) or my_breaches.has(rid):
				continue                 # the fire, then the hole, before the system
			if sys.has(sname) and int(sys[sname]["damage"]) > 0:
				c["work"] = float(c["work"]) + delta * float(c.get("repair_x", 1.0))
				if float(c["work"]) >= REPAIR_TIME:
					c["work"] = 0.0
					sys[sname]["damage"] = int(sys[sname]["damage"]) - 1
					c["xp_repair"] = int(c.get("xp_repair", 0)) + 1
					_pop(_on_page(true, c["pos"]) + Vector2(0, -10), "Fixed", GOOD)
					world.sfx("click", 1.6, -4.0)
			elif sname == "medbay" and _eff(sys, "medbay") > 0 and float(c["hp"]) < CREW_HP:
				c["hp"] = minf(CREW_HP, float(c["hp"]) + HEAL_RATE * _eff(sys, "medbay") * float(c.get("heal_x", 1.0)) * delta)
				c["work"] = 0.0
			else:
				c["work"] = 0.0
		else:
			var sname2: String = str(_room(foe["rooms"], rid).get("sys", ""))
			if e_sys.has(sname2) and int(e_sys[sname2]["damage"]) < int(e_sys[sname2]["max"]):
				c["work"] = float(c["work"]) + delta
				if float(c["work"]) >= SABOTAGE_TIME:
					c["work"] = 0.0
					if _mirror():
						_coop_send("sabo", [sname2, foe_at])     # co-op guest: the enemy's systems are the host's game's to change
					else:
						e_sys[sname2]["damage"] = int(e_sys[sname2]["damage"]) + 1
						_clip_power(e_sys)
						_pop(_on_page(false, c["pos"]) + Vector2(0, -10), "Sabotage", GOLD)
					world.sfx("hit", 1.3, -6.0)
			else:
				c["work"] = 0.0
	_use_foe(0)


# Someone of yours goes down. Over there with the tether: back in your pod room on a little health. You: the fight
# is lost. Freya and Ana: out of the run, they'll wake in the station's Medbay. Hired crew: gone.
func _my_crew_down(c: Dictionary) -> void:
	if bool(c.get("drone", false)):
		_lose_person(c)                  # (the tether doesn't reach a boarding drone)
		return
	if str(c["ship"]) == "foe" and tether:
		_bring_home(c)
		c["hp"] = TETHER_HP
		_pop(_on_page(true, c["pos"]) + Vector2(0, -12), "Tethered back", GOLD)
		world.sfx("warp", 1.4, -6.0)
		return
	if bool(c["you"]):
		c["gone"] = true
		_lose("You're knocked out")
		return
	_lose_person(c)


func _lose_person(c: Dictionary) -> void:
	var where: Vector2 = _on_page(str(c["ship"]) != "foe", c["pos"])
	c["gone"] = true
	c["hp"] = 0.0
	if bool(c.get("drone", false)):
		# a boarding drone: wreckage, not a loss to report; it rebuilds in the bay for another launch
		drone_wait[int(c.get("drone_slot", 0))] = ShipData.DRONE_REARM
		_pop(where + Vector2(0, -12), "Boarding drone destroyed", BAD)
		world.sfx("hit", 1.4, -4.0)
		if crew_sel >= 0 and is_same(my_crew[crew_sel], c):
			crew_sel = -1
		return
	world.sfx("crew_down")
	var words: String = ("%s is out: back to the station's Medbay" if bool(c["named"]) else "%s didn't make it") % str(c["name"])
	lost_words.append(words)
	_pop(where + Vector2(0, -12), words, BAD)
	if crew_sel >= 0 and is_same(my_crew[crew_sel], c):
		crew_sel = -1


func _bring_home(c: Dictionary) -> void:
	if bool(c.get("drone", false)):
		c["gone"] = true                 # a boarding drone doesn't come back
		return
	var pr: String = _pods_room()
	if pr == "":
		pr = str(me_ship["rooms"][0]["id"])
	c["ship"] = "me"
	c["room"] = pr
	c["last"] = pr
	c["target"] = pr
	c["path_to"] = pr
	c["path"] = []
	c["walking"] = false
	c["work"] = 0.0
	_place_in(c, me_ship, "me", pr, false)


# The fight is over while some of yours are over there: they come home, unless their ship blew up (or you jumped
# away) without the tether to pull them out.
func _end_boarding(lost_ship: bool) -> void:
	drones_out.clear()                   # (the drones out fly home: nothing to show for them after a fight)
	drone_aim = -1
	for c in my_crew:
		_off_their_ship(c, lost_ship)
	pods_flying = pods_flying.filter(func(pd): return not bool(pd["mine"]))


# One of yours over there as the fight with that ship ends: home, unless it blew up (or you jumped away) without
# the tether. A boarding drone is gone either way.
func _off_their_ship(c: Dictionary, lost_ship: bool) -> void:
	if bool(c.get("drone", false)):
		c["gone"] = true
		return
	if not _standing(c) or str(c["ship"]) == "me":
		return
	var was: int = foe_at
	if str(c["ship"]) == "foe":
		_use_foe(_foe_of(c))             # (two ships: theirs in the globals, for where the words go)
	if not lost_ship:
		_bring_home(c)
	elif tether:
		_bring_home(c)
		c["hp"] = minf(float(c["hp"]), TETHER_HP)
	elif bool(c["you"]):
		_bring_home(c)                   # you're the one flying: you're home either way
	else:
		_lose_person(c)
	_use_foe(was)


# Two ships: ship k is out of the fight and the other fights on. Yours aboard it come home (or, if it blew up,
# go with it unless the tether pulls them out); pods and a boarding drone on their way there turn back.
func _boarders_off(k: int, lost_ship: bool) -> void:
	for c in my_crew:
		if str(c["ship"]) == "foe" and _foe_of(c) == k:
			_off_their_ship(c, lost_ship)
	var keep: Array = []
	for pd in pods_flying:
		if bool(pd["mine"]) and int(pd.get("foe", 0)) == k:
			for c in pd["crew"]:
				_bring_home(c)
		else:
			keep.append(pd)
	pods_flying = keep


func _lost_line() -> String:
	return "" if lost_words.is_empty() else ". " + "; ".join(lost_words)


# The pod room's launch hatches (Zachary, 22 Nov): one on every floor tile, the room being only as big as its
# hatches; the covered fighter's one-cell pod room carries 4. Only crew standing on a hatch go.
func _hatch_tiles() -> Array:
	return _room_cells(_room(me_ship["rooms"], _pods_room()))


func _on_hatch(c: Dictionary) -> bool:
	return _standing(c) and str(c["ship"]) == "me" and not bool(c["walking"]) and str(c["room"]) == _pods_room() \
		and _hatch_tiles().has(c.get("cell", Vector2i(-1, -1)))


func _can_launch() -> bool:
	if result != "" or _eff(sys, "pods") <= 0 or pod_charge < POD_TIME:
		return false
	for c in my_crew:
		if _on_hatch(c):
			return true
	return false


func _can_recall() -> bool:
	if result != "" or _eff(sys, "pods") <= 0 or pod_charge < POD_TIME:
		return false
	for c in my_crew:
		if _standing(c) and str(c["ship"]) == "foe" and not bool(c.get("drone", false)):
			return true
	return false


func _launch_pod(target: String) -> void:
	var pr: String = _pods_room()
	var team: Array = []
	for c in my_crew:
		if _on_hatch(c):
			team.append(c)
	if team.is_empty():
		return
	for c in team:
		c["ship"] = "pod"
		c["brawl"] = false
	pods_flying.append({"mine": true, "t": 0.0, "from": _room_center(true, pr), "room": target, "crew": team, "foe": foe_at})
	pod_charge = 0.0
	world.sfx("sh_pod")


func _recall() -> void:
	for c in my_crew:
		if _standing(c) and str(c["ship"]) == "foe" and not bool(c.get("drone", false)):
			_bring_home(c)
	pod_charge = 0.0
	_pop(_on_page(true, _room_center(true, _pods_room())) + Vector2(0, -12), "Recalled", GOOD)
	world.sfx("warp", 1.2, -6.0)


# Their pod comes whenever none of their boarders are aboard a ship (and again once they're all down).
func _enemy_pod_tick(delta: float) -> void:
	if not e_pods or result != "":
		return
	var sides: Array = _board_sides()
	if sides.is_empty():
		return
	for e in e_crew_list:
		if float(e["hp"]) > 0.0 and str(e.get("ship", "foe")) != "foe":
			return
	e_pod_charge += delta
	if e_pod_charge >= E_POD_TIME:
		e_pod_charge = 0.0
		_enemy_launch(str(sides[randi() % sides.size()]))


# The ships their pod can go for: one with a crew aboard. Yours, and in a co-op fight your partner's.
func _board_sides() -> Array:
	var out: Array = []
	if boardable:
		out.append("me")
	if coop_host and partner_in and bool(partner.get("boardable", partner.get("crew_mode", false))) and not partner_ship.is_empty():
		out.append("partner")
	return out


# Their pod: two of their crew (never the pilot) fly over to one of your system rooms (co-op: or one of your
# partner's, side "partner").
func _enemy_launch(side: String = "me") -> void:
	var team: Array = []
	for e in e_crew_list:
		if team.size() >= 2:
			break
		if float(e["hp"]) > 40.0 and str(e.get("ship", "foe")) == "foe" and str(e["task"]) == "station" \
				and not bool(e.get("walking", false)) and str(e["home"]) != _sys_room("pilot"):
			team.append(e)
	var rooms: Array = []
	var systems: Dictionary = sys if side == "me" else partner.get("sys", {})
	for room in _ship_of(side).get("rooms", []):
		if systems.has(str(room["sys"])):
			rooms.append(str(room["id"]))
	if team.is_empty() or rooms.is_empty():
		return
	var to: String = rooms[randi() % rooms.size()]
	var from: Vector2 = team[0]["pos"]
	for e in team:
		e["ship"] = "pod"
		e["brawl"] = false
	pods_flying.append({"mine": false, "t": 0.0, "from": from, "room": to, "crew": team, "side": side})
	_pop(_on_page(false, from) + Vector2(0, -12), "Boarding pod!", BAD)
	world.sfx("sh_pod", 0.85)
	if side == "me":
		world.sfx("sh_alarm", 1.0, -4.0)
	if coop_host and partner_in:
		_coop_send("aboard", ["pod", "me" if side == "partner" else "partner"])     # (as their game sees it)


func _move_pods(delta: float) -> void:
	var left: Array = []
	for pd in pods_flying:
		pd["t"] = float(pd["t"]) + delta / POD_FLIGHT
		if float(pd["t"]) < 1.0:
			left.append(pd)
			continue
		var mine: bool = pd["mine"]
		var side: String = "foe" if mine else str(pd.get("side", "me"))
		var k: int = int(pd.get("foe", 0))
		if mine and _foe_gone(k):
			for c in pd["crew"]:
				_bring_home(c)               # (two ships: that one went while they were on their way)
			continue
		if mine:
			_use_foe(k)
		var ship: Dictionary = _ship_of(side)
		var rid: String = str(pd["room"])
		var n := 1
		for c in pd["crew"]:
			c["ship"] = side
			if mine:
				c["foe"] = k
			c["room"] = rid
			c["last"] = rid
			c["target"] = rid
			c["path_to"] = rid
			c["path"] = []
			c["walking"] = false
			c["work"] = 0.0
			_place_in(c, ship, side, rid, false)
			n += 1
		var where: Vector2 = _side_page(side, _side_center(side, rid))
		blasts.append({"pos": where, "t": 0.0, "k": _ship_scale(not mine)})
		_pop(where + Vector2(0, -14), "Boarded!" if mine else "Boarders!", GOLD if mine else BAD)
		world.sfx("hit", 0.8)
		if side == "partner":
			_coop_send("aboard", ["boarded", rid])        # their game shows it on its own ship
		elif mine and _mirror():
			_coop_send("aboard", ["theirs", rid, k])      # (a host's own "Boarded!" reaches its partner with the fx)
		_use_foe(0)
	pods_flying = left
	if coop and partner_in:
		# pods flown by your partner's game (theirs, and on a guest's game the enemy's): between two of their
		# messages they keep moving here, so they don't fly in steps
		for pp in partner.get("pods", []):
			pp[0] = float(pp[0]) + delta / POD_FLIGHT
		for ep in _foe_pods:
			ep[0] = float(ep[0]) + delta / POD_FLIGHT


# Their boarders on your ship: wreck the system in the room they're in, then go on to the next working one; they
# fight anyone of yours they meet (_tick_fights). Their pod comes again once they're all down.
func _boarders_tick(delta: float) -> void:
	if not crew_mode or _mirror():
		return                       # (co-op guest: the host's game moves their boarders, _coop_crew_tick)
	var hurt := false
	for i in range(e_crew_list.size()):
		var e: Dictionary = e_crew_list[i]
		if float(e["hp"]) <= 0.0 or str(e.get("ship", "foe")) != "me":
			continue
		_move_person(e, me_ship, "me", delta, false)
		var here: String = str(e["room"]) if str(e["room"]) != "" else str(e["last"])
		if float(my_air.get(here, 1.0)) < AIR_THIN:
			e["hp"] = maxf(0.0, float(e["hp"]) - AIR_CHOKE * delta)
			hurt = true
		if my_fires.has(here):
			e["hp"] = maxf(0.0, float(e["hp"]) - FIRE_CREW * delta)
			hurt = true
		if bool(e["walking"]) or str(e["room"]) == "" or bool(e.get("brawl", false)):
			continue
		var sname: String = str(_room(me_ship["rooms"], str(e["room"])).get("sys", ""))
		if sys.has(sname) and int(sys[sname]["damage"]) < int(sys[sname]["max"]):
			e["work"] = float(e.get("work", 0.0)) + delta
			if float(e["work"]) >= SABOTAGE_TIME:
				e["work"] = 0.0
				sys[sname]["damage"] = int(sys[sname]["damage"]) + 1
				_clip_power(sys)
				_pop(_on_page(true, e["pos"]) + Vector2(0, -10), "Sabotage!", BAD)
				world.sfx("hurt", 1.2, -6.0)
		else:
			var next: String = _boarder_target(e)
			if next != "" and next != str(e["target"]):
				e["target"] = next
	if hurt:
		_count_crew(_on_page(true, (me_ship["size"] as Vector2) / 2.0))


# The nearest room of yours with a system still working, or the cockpit. (Co-op: ship and systems are your
# partner's when the boarder is on their ship.)
func _boarder_target(e: Dictionary, ship: Dictionary = {}, systems: Dictionary = {}) -> String:
	if ship.is_empty():
		ship = me_ship
		systems = sys
	var best := ""
	var best_d := INF
	for room in ship["rooms"]:
		var sname: String = str(room["sys"])
		if not systems.has(sname) or int(systems[sname]["damage"]) >= int(systems[sname]["max"]):
			continue
		var d: float = (room["rect"] as Rect2).get_center().distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best = str(room["id"])
	if best == "" and not _room(ship["rooms"], "cockpit").is_empty():
		best = "cockpit"
	return best


# Clicks for your crew: a name in the crew panel or a crew member on either ship picks them; the pod tabs launch
# and recall; with LAUNCH clicked, a room on their ship is where the pod goes. True when the click was used.
func _crew_click(id: String, p: Vector2, left: bool) -> bool:
	if id.begins_with("crew/"):
		if left:
			_pick_crew(int(id.get_slice("/", 1)))
		return true
	if id == "pod/launch":
		if _can_launch():
			pod_aim = true
			selected = -1
			crew_sel = -1
			world.sfx("click")
		else:
			world.sfx("deny")
			_pop(p + Vector2(0, -10), _launch_why(), DIM)
		return true
	if id == "pod/recall":
		if _can_recall():
			_recall()
		else:
			world.sfx("deny")
		return true
	if pod_aim and left:
		for k in _foes_in():             # (two ships: whichever window the room is in)
			_use_foe(k)
			for room in foe["rooms"]:
				if (foe_xf * (room["rect"] as Rect2)).has_point(p):
					pod_aim = false
					_launch_pod(str(room["id"]))
					_use_foe(0)
					return true
		_use_foe(0)
	if left:
		var who: int = _crew_at(p)
		if who >= 0:
			_pick_crew(who)
			return true
	return false


func _launch_why() -> String:
	if _eff(sys, "pods") <= 0:
		return "The pods need power"
	if pod_charge < POD_TIME:
		return "Still recharging"
	return "Put crew on the pod room's hatches first"


func _pick_crew(i: int) -> void:
	if i < 0 or i >= my_crew.size() or not _standing(my_crew[i]) or str(my_crew[i]["ship"]) == "pod":
		return
	crew_sel = i if crew_sel != i else -1
	selected = -1
	pod_aim = false
	drone_selected = false
	world.sfx("click", 1.4)


# The crew member drawn under the pointer, or -1.
func _crew_at(p: Vector2) -> int:
	for i in range(my_crew.size()):
		var c: Dictionary = my_crew[i]
		if not _standing(c) or str(c["ship"]) == "pod":
			continue
		var mine: bool = str(c["ship"]) == "me"
		var xf: Transform2D = my_xf if mine else (_foe_val(_foe_of(c), "foe_xf") as Transform2D)
		var at: Vector2 = xf * (c["pos"] as Vector2)
		if at.distance_to(p) <= 7.0 * absf(xf.y.y):
			return i
	return -1


# With a crew member picked, a click on a room of the ship they're on sends them there.
func _order_click(p: Vector2) -> bool:
	var c: Dictionary = my_crew[crew_sel]
	var mine: bool = str(c["ship"]) == "me"
	var ship: Dictionary = me_ship if mine else (_foe_val(_foe_of(c), "foe") as Dictionary)
	var xf: Transform2D = my_xf if mine else (_foe_val(_foe_of(c), "foe_xf") as Transform2D)
	for room in ship["rooms"]:
		if (xf * (room["rect"] as Rect2)).has_point(p):
			c["target"] = str(room["id"])
			c["work"] = 0.0
			crew_sel = -1
			world.sfx("click", 1.2)
			return true
	return false


# Pose for anyone not on their own ship's crew routine (yours, boarders, anyone fighting).
func _pose_of(c: Dictionary, ship: Dictionary, fires: Dictionary) -> Array:
	var t: float = Time.get_ticks_msec() / 1000.0 + float(c.get("hp", 0.0)) * 0.01
	if float(c["hp"]) <= 0.0:
		return ["down", 0, false]
	if bool(c.get("walking", false)):
		var f: Vector2 = c.get("face", Vector2.DOWN)
		var step: int = int(t * 8.0) % 4
		if absf(f.x) > absf(f.y):
			return ["walk_right", step, f.x < 0.0]
		return ["walk_down" if f.y >= 0.0 else "walk_up", step, false]
	if bool(c.get("brawl", false)):
		# a shoot-out: the little blaster, at whoever they're fighting (Zachary, 22 Nov)
		return ["shoot", int(t * 5.0) % 4, float(c.get("foe_x", 0.0)) < (c["pos"] as Vector2).x]
	var room: Dictionary = _room(ship["rooms"], str(c["room"]))
	# at home: your crew on your ship, their crew on theirs. (Their crew's entries have a "home" room; yours and
	# your partner's don't, so a partner's boarder on the enemy ship reads as a boarder, not as one of theirs.)
	var theirs: bool = c.has("home")
	var at_home: bool = (not theirs and is_same(ship, me_ship)) or (theirs and is_same(ship, foe))
	if fires.has(str(c["room"])) and at_home:
		var mid: Vector2 = (room.get("rect", Rect2()) as Rect2).get_center()
		return ["extinguish", int(t * 8.0) % 4, mid.x < (c["pos"] as Vector2).x - 1.0]
	if at_home and (my_breaches if is_same(ship, me_ship) else foe_breaches).has(str(c["room"])):
		return ["repair", int(t * 6.0) % 4, false]      # patching the hole
	if float(c.get("work", 0.0)) > 0.0:
		if not at_home:
			# boarders smashing the room's system: punching, toward the console if there is one
			var side := Vector2i(1, 0)
			if room.has("console"):
				side = room.console.side
			return ["fight", int(t * 6.0) % 4, side == Vector2i(-1, 0)]
		return ["repair", int(t * 6.0) % 4, false]
	if at_home and room.has("console") and _at_console(c, room):
		return _work_pose(room.console.side, t)
	return ["idle", int(t * 1.5) % 2, false]


# People on one ship's picture: yours (green ring when picked) and, on your ship, their boarders.
func _paint_people(on_me: bool, xf: Transform2D, k: float) -> void:
	var side: String = "me" if on_me else "foe"
	var ship: Dictionary = _ship_of(side)
	var fires: Dictionary = my_fires if on_me else foe_fires
	if on_me:
		# their boarders: on your ship, or (while your partner's window is being painted) on your partner's
		var tag: String = "partner" if _painting_partner else "me"
		for e in e_crew_list:
			if str(e.get("ship", "foe")) == tag:
				_paint_person(ship, xf, k, e, str(e.get("kind", "rabble_pirate")), false, BAD, fires)
	elif coop and partner_in and not _painting_partner:
		# your partner's boarders on the enemy ship, with a bar in their colour under their feet
		for pc in partner.get("crew", []):
			if bool(pc.get("gone", false)) or not _aboard(pc, "foe"):
				continue
			var feet: Vector2 = xf * (pc["pos"] as Vector2)
			screen.rect(Rect2(feet + Vector2(-3.0, 4.0) * k, Vector2(6.0 * k, maxf(1.0, k))), world.link.partner_colour)
			_paint_person(ship, xf, k, pc, str(pc.get("kind", "human")), false, GOOD, fires)
	for i in range(my_crew.size()):
		var c: Dictionary = my_crew[i]
		if bool(c["gone"]) or not _aboard(c, side):
			continue
		_paint_person(ship, xf, k, c, str(c["kind"]), i == crew_sel, GOOD, fires)


func _paint_person(ship: Dictionary, xf: Transform2D, k: float, c: Dictionary, kind: String, picked: bool, tone: Color, fires: Dictionary) -> void:
	var s := screen
	var cpos: Vector2 = xf * (c["pos"] as Vector2)
	if picked:
		# picked (8 Dec, later: square corners round them, not a ring)
		_brackets(Rect2(cpos - Vector2(5.0, 6.0) * k, Vector2(10.0, 12.0) * k), GOOD, maxf(2.0, 2.5 * k), maxf(1.0, roundf(k * 0.5)))
	if kind == "boarding_drone" and not crew_texes.has(kind):
		# the boarding drone aboard is a robot boarder, drawn from its crew sheet like anyone (Zachary: "should look
		# kinda like a person or humanid robot once it enters the ship"). Without the sheet: the drone itself,
		# turned the way it faces, drilling while it fights or wrecks a system (7 Dec)
		var busy: bool = bool(c.get("brawl", false)) or float(c.get("work", 0.0)) > 0.0
		var bfr: int = int(Time.get_ticks_msec() / (70 if busy else 140)) % 4
		var face: Vector2 = c.get("face", Vector2.RIGHT)
		if not Cards.drone_turned(s, "boarding_drone", cpos - Vector2(0, 2.0 * k), face.angle(), 0.5 * k, 1 if busy else 0, bfr):
			Cards.drone_icon(s, Rect2(cpos - Vector2(8.0, 10.0) * k, Vector2(16, 16) * k), "boarding_drone", bfr)
	elif not _paint_crew(ship, xf, kind, c["pos"], _pose_of(c, ship, fires)):
		s.circle(cpos, 3.0 * k, tone)
		s.ring(cpos, 3.0 * k, Color("201010"))
	_paint_bolt(c, xf, k)
	var hp: float = float(c["hp"])
	if hp > 0.0 and hp < CREW_HP:
		var hp_bar := Rect2(cpos + Vector2(-4, 4) * k, Vector2(8.0 * k, maxf(1.0, k)))
		s.rect(hp_bar, Color("3c2020"))
		s.rect(Rect2(hp_bar.position, Vector2(hp_bar.size.x * hp / CREW_HP, hp_bar.size.y)), GOOD if hp > 35.0 else BAD)


# In a shoot-out, laser bolts from the little blaster to whoever they're fighting, a few a second.
func _paint_bolt(c: Dictionary, xf: Transform2D, k: float) -> void:
	if not bool(c.get("brawl", false)) or not c.has("foe_pos") or float(c["hp"]) <= 0.0:
		return
	var ms: float = Time.get_ticks_msec() / 1000.0
	var ph: float = fmod(ms * 2.5 + float(c.get("foe_x", 0.0)) * 0.037, 1.0)
	if ph >= 0.4:
		return
	var from: Vector2 = (c["pos"] as Vector2) + Vector2(0, -1)
	var to: Vector2 = (c["foe_pos"] as Vector2) + Vector2(0, -1)
	if from.distance_to(to) < 2.0:
		return
	var dir: Vector2 = (to - from).normalized()
	var head: Vector2 = from.lerp(to, ph / 0.4)
	screen.line(xf * (head - dir * 4.0), xf * head, Color("ff5a4a"), maxf(1.0, k * 0.9))
	screen.line(xf * (head - dir * 2.0), xf * head, Color("ffe6d2"), maxf(1.0, k * 0.45))


# ---- drones (7 Dec)

func _paint_drones_out() -> void:
	if result != "":
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	for d in drones_out:
		var k: int = int(d["foe"])
		var sc: float = _drone_scale(k)
		var p: Vector2 = _drone_page(d)
		var since: float = float(d.get("shot_t", 9.0))
		var row: int = 1 if since < 0.28 else 0                 # the shot: flash, flash, kick, settle
		var fr: int = int(since / 0.07) if row == 1 else int(now * 6.0 + float(d["slot"])) % 4
		if not Cards.drone_turned(screen, str(d["id"]), p, float(d.get("turn", 0.0)), sc, row, fr):
			Cards.drone_icon(screen, Rect2(p - Vector2(16, 16) * sc, Vector2(32, 32) * sc), str(d["id"]), fr)
	if not coop or not partner_in:
		return
	for pd in partner.get("cdrones", []):
		var k2: int = int(pd[0])
		if k2 >= _foe_count() or _foe_gone(k2) or not ShipData.DRONES.has(str(pd[3])):
			continue
		var xf: Transform2D = _foe_val(k2, "foe_xf")
		var win: Rect2 = (_foe_val(k2, "FOE_WIN") as Rect2).grow(-8.0)
		var at: Vector2 = (xf * Vector2(float(pd[1]), float(pd[2]))).clamp(win.position, win.end)
		var sc2: float = _drone_scale(k2)
		var turn: float = float(pd[4]) if (pd as Array).size() > 4 else 0.0
		var idle: int = int(now * 6.0) % 4
		if not Cards.drone_turned(screen, str(pd[3]), at, turn, sc2, 0, idle):
			Cards.drone_icon(screen, Rect2(at - Vector2(16, 16) * sc2, Vector2(32, 32) * sc2), str(pd[3]), idle)
		screen.rect(Rect2(at + Vector2(-10.0, 11.0) * sc2 * 1.2, Vector2(24.0 * sc2, 2)), world.link.partner_colour)


# A drone's shot: a short bolt from the drone straight at the room, inside their window (their ship in the globals).
func _paint_drone_shot(sh: Dictionary) -> void:
	var win: Rect2 = FOE_WIN.grow(-8.0)
	var a: Vector2 = (foe_xf * (sh["from"] as Vector2)).clamp(win.position, win.end)
	var b: Vector2 = foe_xf * (sh["to"] as Vector2)
	var head: Vector2 = a.lerp(b, clampf(float(sh["t"]), 0.0, 1.0))
	var dir: Vector2 = (b - a).normalized()
	var col: Color = sh["color"]
	screen.line(head - dir * 7.0, head, Color(col, 0.45), 3.0)
	screen.line(head - dir * 5.0, head, Color(1, 0.97, 0.9, 0.95), 1.0)


# Boarding pods in flight: out of one window and in at the other's near edge, nose first, thruster flickering.
func _paint_pods() -> void:
	for pd in pods_flying:
		var mine: bool = pd["mine"]
		var side: String = "foe" if mine else str(pd.get("side", "me"))
		if mine:
			_use_foe(int(pd.get("foe", 0)))
		_paint_pod(float(pd["t"]), _on_page(mine, pd["from"]), _side_page(side, _side_center(side, str(pd["room"]))),
				PARTNER_WIN if side == "partner" else MY_WIN, mine, str(pd.get("drone", "")))
		_use_foe(0)
	if not coop or not partner_in or partner_ship.is_empty():
		return
	# your partner's pods on their way over (from their pod room)
	var bay := Vector2(60, 40)
	for room in partner_ship.get("rooms", []):
		if str(room["sys"]) == "pods":
			bay = (room["rect"] as Rect2).get_center()
	for pp in partner.get("pods", []):
		var pk: int = int(pp[2]) if (pp as Array).size() > 2 else 0
		if pk >= _foe_count():
			continue
		_use_foe(pk)
		_paint_pod(float(pp[0]), _side_page("partner", bay), _side_page("foe", _side_center("foe", str(pp[1]))), PARTNER_WIN, true)
		_use_foe(0)
	# a guest's game: the enemy's pods, which the host's game flies
	for ep in _foe_pods:
		var to: String = str(ep[3])
		_paint_pod(float(ep[0]), _on_page(false, ep[1]), _side_page(to, _side_center(to, str(ep[2]))),
				PARTNER_WIN if to == "partner" else MY_WIN, false)


# One pod: from a on the page to b. Yours (and your partner's) leave the right edge of their window (near) and come
# in at the enemy window's left edge; theirs go the other way.
func _paint_pod(time: float, a: Vector2, b: Vector2, near: Rect2, mine: bool, drone_id: String = "") -> void:
	var t: float = clampf(time, 0.0, 1.0)
	var out_x: float = (near.end.x - 3.0) if mine else (FOE_WIN.position.x + 3.0)
	var in_x: float = (FOE_WIN.position.x + 3.0) if mine else (near.end.x - 3.0)
	var leave := Vector2(out_x, a.y)
	var enter := Vector2(in_x, lerpf(b.y, a.y, 0.25))
	var first: float = a.distance_to(leave)
	var split: float = first / maxf(1.0, first + enter.distance_to(b))
	var head: Vector2
	var dir: Vector2
	if t < split:
		head = a.lerp(leave, t / maxf(0.001, split))
		dir = (leave - a).normalized()
	else:
		head = enter.lerp(b, (t - split) / maxf(0.001, 1.0 - split))
		dir = (b - enter).normalized()
	if drone_id != "":
		# the boarding drone, flying itself over, drill first (7 Dec)
		var dsc: float = maxf(0.5 * _ship_scale(true), 0.45)
		var dfr: int = int(Time.get_ticks_msec() / 140) % 4
		if not Cards.drone_turned(screen, drone_id, head, dir.angle(), dsc, 0, dfr):
			Cards.drone_icon(screen, Rect2(head - Vector2(16, 16) * dsc, Vector2(32, 32) * dsc), drone_id, dfr)
		return
	var tex: Texture2D = pod_tex if mine else pod_rabble_tex
	var sc: float = _ship_scale(mine) / 2.0
	if tex == null:
		screen.circle(head, 4.0, GOOD if mine else BAD)
		return
	var frame: int = int(Time.get_ticks_msec() / 70) % 2
	var flip: float = -1.0 if dir.x < 0.0 else 1.0
	var m := Transform2D(dir.angle(), Vector2(sc, sc * flip), 0.0, head) * Transform2D(0.0, Vector2(-44, -11))
	screen.texture_xf(tex, m, Rect2(frame * 58, 0, 58, 22))


# ---------------------------------------------------------------- layout (page pixels)

func _sys_rect(i: int) -> Rect2:
	# the columns share the panel's width after the reactor's own stack (and the pods' tabs, beside their column)
	var pods_at: int = bar_sys.find("pods")
	var room: float = 168.0 + REACTOR_GROW - (POD_TABS if pods_at >= 0 else 0.0)
	var step: float = minf(42.0, floorf(room / maxf(1.0, float(bar_sys.size()))))
	var x: float = 87.0 + i * step + (POD_TABS if pods_at >= 0 and i > pods_at else 0.0)
	return Rect2(x, 322, minf(33.0, step - 4.0), 56)


func _weapon_rect(i: int) -> Rect2:
	var n: int = maxi(1, weapons.size())
	var w: float = floorf((284.0 + wide - (n - 1) * 6.0) / n)
	return Rect2(270 + REACTOR_GROW + i * (w + 6.0), 323, w, 51)


func _drone_rect() -> Rect2:
	var half: float = maxf(6.0, 4.0 * _ship_scale(true))
	return Rect2(_on_page(true, drone_pos) - Vector2(half, half), Vector2(half, half) * 2.0)


# ---------------------------------------------------------------- drawing

# The page as big as the window: the readings row along the top, the two ship windows filling the middle (yours
# a little wider), the panels along the bottom.
func _layout_page() -> void:
	var pg: Vector2 = screen.page
	var dy: float = pg.y - 388.0                 # the panels' designed bottom (380) lands at pg.y - 8 (no hint row, 8 Dec)
	shift_left = Vector2(EDGE - 53.0, dy)
	shift_right = Vector2(pg.x - EDGE - 715.0, dy)
	wide = shift_right.x - shift_left.x - REACTOR_GROW
	var top: float = TOP_ROW                     # (46 until 8 Dec: the readings strip was under the title row)
	var bottom: float = PANEL_TOP + dy - 5.0
	var total: float = pg.x - EDGE * 2.0
	var mine_w: float = _left_width(total, bottom - top)
	MY_WIN = Rect2(EDGE, top, mine_w, bottom - top)
	var theirs := Rect2(EDGE + mine_w + 6.0, top, total - mine_w - 6.0, bottom - top)
	SCENE_WIN = Rect2(MY_WIN.position, theirs.end - MY_WIN.position)
	_set_foe_val(0, "FOE_WIN", theirs)
	if foes.size() > 1:
		# two enemy ships: one above the other, as yours and your partner's are
		var first_h: float = roundf((theirs.size.y - 6.0) / 2.0)
		_set_foe_val(0, "FOE_WIN", Rect2(theirs.position, Vector2(theirs.size.x, first_h)))
		_set_foe_val(1, "FOE_WIN", Rect2(theirs.position + Vector2(0, first_h + 6.0), Vector2(theirs.size.x, theirs.size.y - first_h - 6.0)))
	if coop:
		# both ships on the left, yours above your partner's
		var high: float = bottom - top
		var mine_h: float = roundf((high - 6.0) / 2.0)          # the same size: you read both (8 Dec)
		MY_WIN = Rect2(EDGE, top, mine_w, mine_h)
		PARTNER_WIN = Rect2(EDGE, top + mine_h + 6.0, mine_w, high - mine_h - 6.0)


func _paint() -> void:
	_hover_room = ""
	_layout_page()
	_fit_ships()
	screen.case_fill("")             # (no IN COMBAT tag, 8 Dec: the corner names the stop's hazard, _paint_strip)
	_paint_strip()
	_paint_hazard_tag()
	_paint_space(SCENE_WIN)
	_paint_my_window()
	if coop:
		# a line between your side and your partner's (8 Dec)
		var mid: float = roundf((MY_WIN.end.y + PARTNER_WIN.position.y) / 2.0)
		screen.rect(Rect2(SCENE_WIN.position.x + 1, mid, MY_WIN.size.x - 1, 1), Color("bdb4a5"))
		_paint_partner_window()
	for k in range(_foe_count()):
		_use_foe(k)
		_paint_foe_window()
	_use_foe(0)
	_paint_shots()
	_paint_pods()
	_paint_drones_out()
	_paint_beams()
	_paint_blasts()
	for p in pops:
		var c: Color = p["color"]
		c.a = 1.0 - float(p["t"]) / 1.2
		var at: Vector2 = p["pos"]
		screen.text_center(at.x, at.y - float(p["t"]) * 12.0 - 8.0, str(p["text"]), "label", c)
	_paint_look()
	screen.shift(shift_left)
	_paint_reactor()
	_paint_weapons()
	screen.shift(shift_right)
	_paint_aboard()
	screen.shift(Vector2.ZERO)
	_paint_status()
	if offer_open:
		_paint_offer()


# The title row's middle (8 Dec): Jump, big, filling as the fold drive charges and lit once it can go, with Pause
# beside it. (Your readings were along a strip under the title row; they're on your card in your column now.)
func _paint_strip() -> void:
	var s := screen
	var cx: float = roundf(s.page.x / 2.0)
	var jr := Rect2(cx - 52.0, 7, 104, 20)
	var story: bool = bool(fight.get("story", false))
	var can_jump: bool = (fold >= 100.0 and not story and result == "") or calm
	s.button("pause", Rect2(jr.position.x - 60.0, 9, 54, 16), "Resume" if paused else "Pause", paused, "micro", result == "")
	if can_jump:
		s.solid_button("jump", jr, "JUMP")
		return
	s.frame(jr, Color("e6e4de"), Color("d0c9bb"), Color("f2f0ea"), Color("dcd7cc"))
	if not story:
		s.rect(Rect2(jr.position + Vector2(2, 2), Vector2(floorf((jr.size.x - 4.0) * fold / 100.0), jr.size.y - 4.0)), Color("f0d4b9"))
	s.text_center(cx, jr.position.y + 6, "NO JUMP THIS FLIGHT" if story else "FOLD DRIVE %d%%" % int(fold), "micro", MUTED)


# The title row's right end (8 Dec, later: it said IN COMBAT): the stop's hazard while the fight's on, if there is
# one, gold with a square; hovering it says what it does (on the tag at the foot of the space view).
func _paint_hazard_tag() -> void:
	var s := screen
	hazard_rect = Rect2()
	if hazard == "" or result != "":
		return
	var words: String = str(HAZARD_NAME.get(hazard, hazard.to_upper()))
	var w: float = float(s.width(words, "micro"))
	hazard_rect = Rect2(s.page.x - 56.0 - w, 10, w + 44.0, 16)
	# warning stripes at 45 beside its name (8 Dec, the depth pass)
	var plate := Rect2(hazard_rect.position.x + 2, 13, 26, 9)
	s.stripes(plate, Color("3c3428"), GOLD)
	s.outline(plate, Color("28221a"))
	s.text(hazard_rect.position.x + 32, 12, words, "micro", OCHRE)
	if s.hovering(hazard_rect):
		s.outline(hazard_rect, ORANGE)


# The one view of space behind every ship (8 Dec): the backdrop across the whole battle area, with a thin rim.
func _paint_space(r: Rect2) -> void:
	screen.backdrop(r, backdrop_tex, _scene())
	SpaceLife.paint(screen, backdrop_tex, str(fight.get("backdrop", "empty")), r, _scene())     # (twinkles etc., 8 Dec)
	screen.bezel(r)                  # (8 Dec, the depth pass: a recessed bezel, corners cut at 45)


func _paint_my_window() -> void:
	var s := screen
	_paint_side_column(MY_WIN, Array(win_label.split("    ")), uplink)
	var me: Dictionary = me_ship
	var size: Vector2 = me["size"]
	var k: float = _ship_scale(true)
	if jump_t >= 0.0:
		_paint_jump(size, k)
		return
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2.0 if shake > 0.0 else 0.0)
	var xf := Transform2D(0.0, Vector2(k, k), 0.0, my_xf.origin + off)
	# The cut-away when there is one; otherwise the hull with the rooms drawn over it.
	var inside: bool = interior_tex != null
	var bits_gone: bool = lose_t >= 0.3 and broken_tex != null
	var mounts_under_hull: bool = me.get("mounts_under_hull", false) and not me.has("mount_cover")
	if mounts_under_hull:
		_paint_guns(me, weapons, xf)
	if inside:
		s.texture(broken_tex if bits_gone else interior_tex, Rect2(xf.origin, size * k))
	elif ship_tex != null:
		var fw: float = ship_tex.get_width() / float(me["frames"])
		s.texture(ship_tex, Rect2(xf.origin, size * k), Rect2(fw * int(me["frame"]), 0, fw, ship_tex.get_height()))
	elif bool(me.get("frame_only", false)):
		_paint_frame_hull(me, xf, k)
	# the rooms: red while damaged, a name tag, and the system's bars
	var occupants := _cutaway_occupants(true, xf)
	for room in me["rooms"]:
		var rr: Rect2 = xf * (room["rect"] as Rect2)
		var sname: String = room["sys"]
		if rr.has_point(s.mouse):
			_hover_room = str(room["label"])
		var dmg: int = int(sys[sname]["damage"]) if sys.has(sname) else 0
		var crew_room: bool = bool(room.get("crew", false))
		if inside:
			if dmg > 0:
				s.rect(rr.grow(-2.0 * k), Color(0.86, 0.22, 0.16, 0.38))
		else:
			var fill := Color(0.92, 0.9, 0.86, 0.95) if crew_room else Color(0.38, 0.4, 0.46, 0.88)
			if dmg > 0:
				fill = fill.lerp(Color("a0463c"), 0.65)
			s.rect(rr, fill)
			s.outline(rr, Color("282834"))
		if not _room_icon(room, xf, k, dmg > 0, _ion_left(sys, sname, true)):
			_room_tag(rr, str(room["label"]), k, occupants)
		if sys.has(sname) and sname != "pilot":
			var bars: int = int(sys[sname]["max"])
			var bar_y := 3.0 * k if room.get("console", {}).get("side") == Vector2i.DOWN else rr.size.y - 5.0 * k
			for i in range(bars):
				var bar := Rect2(rr.position + Vector2(3.0 * k + i * 4.0 * k, bar_y), Vector2(3.0 * k, 2.0 * k))
				s.rect(bar, GOOD if i < bars - dmg else BAD)
		if drone_selected and not crew_room and result == "" and rr.has_point(s.mouse):
			s.outline(rr.grow(-1.0), GOOD, maxf(1.0, k * 0.5))
		if crew_sel >= 0 and str(my_crew[crew_sel]["ship"]) == "me" and result == "" and rr.has_point(s.mouse):
			s.outline(rr.grow(-1.0), GOOD, maxf(1.0, k * 0.5))
	_paint_hazards(true, xf, k)
	if not mounts_under_hull:
		_paint_guns(me, weapons, xf)
	if my_frame_tex != null and lose_t < 0.0:
		s.texture_xf(my_frame_tex, _art_xf(me, xf))
	_paint_shield(true, xf, layers)
	_paint_doors(me_ship, xf, k, true)
	if crew_mode:
		_paint_people(true, xf, k)
		if repair_drone:
			_paint_drone(xf, k)
		if lose_t >= 0.0:
			_paint_my_damage(xf, size, k)
		_paint_paused_tag()
		return
	# you, in the cockpit
	var cockpit_room: Dictionary = _room(me["rooms"], "cockpit")
	var cockpit: Rect2 = cockpit_room["rect"]
	var seat: Vector2i = cockpit_room.get("console", {}).get("side", Vector2i.RIGHT)
	var you_at := _station_spot(cockpit_room, me)
	var t_ms: float = Time.get_ticks_msec() / 1000.0
	if not _paint_crew(me, xf, "player", you_at, _work_pose(seat, t_ms)):
		var you: Vector2 = xf * (cockpit.get_center() + Vector2(-2, 0))      # in the seat, under the canopy
		s.circle(you, 5.0 * k, YOU)
		s.ring(you, 5.0 * k, Color("201e28"))
	_paint_drone(xf, k)
	if lose_t >= 0.0:
		_paint_my_damage(xf, size, k)
	_paint_paused_tag()


# The repair drone shows its welding cycle while a system is being mended.
func _paint_drone(xf: Transform2D, k: float) -> void:
	var s := screen
	var dp: Vector2 = xf * drone_pos
	var dh: float = 3.0 * k
	var body := Rect2(dp - Vector2(dh, dh), Vector2(dh, dh) * 2.0)
	if drone_selected:
		s.outline(body.grow(1.5 * k), GOOD, maxf(1.0, k * 0.5))
	if repair_drone_tex != null:
		var frame := int(Time.get_ticks_msec() / 140) % 4
		var row := 1 if drone_room != "" and drone_work > 0.0 else 0
		var sprite := Rect2(s.snap(dp - Vector2(5.0, 5.0) * k), Vector2(10.0, 10.0) * k)
		s.texture(repair_drone_tex, sprite, Rect2(frame * 20, row * 20, 20, 20))
	else:
		s.rect(body, DRONE)
		s.outline(body, Color("282018"))
	if drone_room != "" and drone_work > 0.0:
		s.rect(Rect2(dp + Vector2(-3, 4) * k, Vector2(6.0 * k * drone_work / ShipData.DRONE_REPAIR_TIME, maxf(1.0, k))), GOOD)


# Which ship's window is at a point on the page ("" for none): "me", "partner", "foe0" or "foe1".
func _window_at(p: Vector2) -> String:
	if MY_WIN.has_point(p):
		return "me"
	if coop and PARTNER_WIN.has_point(p) and not partner_ship.is_empty():
		return "partner"
	for k in range(_foe_count()):
		if (_foe_val(k, "FOE_WIN") as Rect2).has_point(p) and not (_foe_val(k, "foe") as Dictionary).is_empty():
			return "foe%d" % k
	return ""


# Zoom (8 Dec; it was Shift held, and nothing on screen said so): the ship under the pointer drawn again over the
# whole space view, as big as it allows (the Hymn at 1.5x at 1080p in co-op instead of 0.8x), to read its rooms,
# crew, fires and damage. Z, the Zoom button, Esc or a right-click in it comes back out; tabs along its top switch
# ships. The view only looks (orders wait); the title row and the panels below still work. Shots in flight stay in
# the small windows underneath.
func _zoom(which: String) -> void:
	if look != "":
		look = ""
	elif not world.dialogue.active and not offer_open:
		look = which if _look_tabs().has(which) else "me"
	world.sfx("click")


# The ships there are to zoom in on, in tab order, with their tabs' words.
func _look_tabs() -> Dictionary:
	var out := {"me": "Your ship"}
	if coop and partner_in and not partner_ship.is_empty():
		var who: String = _partner_called()
		out["partner"] = who if who != "" else "Partner"
	var n: int = _foe_count()
	for k in range(n):
		if not (_foe_val(k, "foe") as Dictionary).is_empty():
			out["foe%d" % k] = "Target" if n == 1 else "Target %d" % (k + 1)
	return out


func _paint_look() -> void:
	if look == "":
		return
	_hover_room = ""
	var big: Rect2 = SCENE_WIN
	# what was under the view can't be clicked while it's over it
	screen.hits = screen.hits.filter(func(h): return not big.intersects(h[1] as Rect2))
	_paint_space(big)
	var view := Rect2(big.position + Vector2(0, LOOK_TABS), big.size - Vector2(0, LOOK_TABS))   # (the tabs above)
	match look:
		"me":
			var keep_win: Rect2 = MY_WIN
			var keep_xf: Transform2D = my_xf
			MY_WIN = view
			my_xf = _fit(me_ship, _side_area(view), false, coop)
			_paint_my_window()
			MY_WIN = keep_win
			my_xf = keep_xf
		"partner":
			var keep: Rect2 = PARTNER_WIN
			PARTNER_WIN = view
			_paint_partner_window()
			PARTNER_WIN = keep
		_:
			_use_foe(int(look.substr(3)))
			var keep_win: Rect2 = FOE_WIN
			var keep_xf: Transform2D = foe_xf
			FOE_WIN = view
			foe_xf = _fit(foe, _foe_area(), foe.has("art"), _foe_column())
			_paint_foe_window()
			FOE_WIN = keep_win
			foe_xf = keep_xf
			_use_foe(0)
	# the tabs along the top, in the middle, then Back; PAUSED at the right while it is
	var tabs: Dictionary = _look_tabs()
	var tw := 70.0
	var x: float = roundf(big.get_center().x - (tabs.size() * (tw + 4.0) + 50.0) / 2.0)
	for key in tabs:
		screen.button("look/%s" % key, Rect2(x, big.position.y + 4, tw, 15), str(tabs[key]), key == look, "micro", true)
		x += tw + 4.0
	screen.button("look_back", Rect2(x, big.position.y + 4, 50, 15), "Back  Z", false, "micro", true)
	if paused and result == "":
		var tag := Rect2(big.end.x - 84.0, big.position.y + 5, 80, 13)
		screen.rect(tag, Color("f2c94c"))
		screen.text_center(tag.get_center().x, tag.position.y, "PAUSED", "micro", INK)


# The column at a ship's window's left (8 Dec): the ship's card (hull, shields and, for yours, evasion and air;
# your partner's has their name over it), then who's aboard, a paper card each, FTL-style. Its foot keeps room for
# Zoom (solo) or for Fly solo and Zoom (your partner's, in co-op).
func _paint_side_column(win: Rect2, _lines: Array, sara: bool) -> void:
	var x: float = win.position.x + 4.0
	var w: float = SIDE_COL - 8.0
	var y: float = win.position.y + 4.0
	y += _paint_ship_card(x, y, w, sara) + 4.0
	var foot: float = win.end.y - (4.0 if coop and not _painting_partner else 23.0)
	_paint_crew_column(Rect2(x, y, w, foot - y))
	if not coop and not _painting_partner:
		_paint_zoom_button(win)


# A ship's readings on a card (8 Dec, later: they were a strip under the title row): HULL n/n with the shield
# layers' squares beside it, the hull's pips under them, then (yours only) evasion and the air where you are, and
# S.A.R.A.'s uplink when it's on. The partner's is painted with their ship's numbers swapped in. Returns its height.
func _paint_ship_card(x: float, y: float, w: float, sara: bool) -> float:
	var s := screen
	var theirs: bool = _painting_partner
	var h: float = 33.0 if theirs else (42.0 if sara else 33.0)
	var card := Rect2(x, y, w, h)
	if theirs:
		s.frame_cut(card, Color("e7e3d8"), 6.0)
		s.text_fit(x + 5, y + 2, w - 16, "PARTNER  %s" % _partner_called().to_upper(), "micro", INK)
	else:
		s.frame_cut(card, Color("f0ede4"), 6.0)                 # (8 Dec: its corner cut at 45)
	var y0: float = y + (12.0 if theirs else 3.0)
	var low: bool = hull * 3 <= hull_max
	var top: int = _max_layers()
	s.text_fit(x + 5, y0, w - 14 - top * 8.0, "HULL %d/%d" % [hull, hull_max], "micro", ShipScreen.PIP_RED if low else INK)
	for i in range(top):
		var sq := Rect2(x + w - 5.0 - (top - i) * 8.0 + 2.0, y0 + 2.0, 6, 6)
		var from_sara: bool = uplink and i == top - 1
		s.rect(sq, (Color("78d8e6") if from_sara else ShipScreen.SHIELD) if i < layers else ShipScreen.PIP_OFF)
		s.outline(sq, Color("3f6a78"))
	var room: float = w - 10.0
	var step: float = minf(7.0, floorf(room / maxf(1.0, float(hull_max))))
	var gap: float = 2.0 if step >= 5.0 else 1.0
	s.pips(x + 5, y0 + 11, hull_max, hull, maxf(1.0, step - gap), 6.0, gap, ShipScreen.PIP_RED if low else ShipScreen.PIP_ON)
	if theirs:
		return h
	var on_suit: bool = suit_air < SUIT_AIR - 0.01 and _your_air() < AIR_THIN
	var air: String = ("SUIT %dS" % int(ceil(suit_air))) if on_suit else ("O2 %d%%" % int(oxygen))
	var air_w: float = float(s.width(air, "micro"))
	s.text_right(x + w - 5, y0 + 19, air, "micro", ShipScreen.PIP_RED if on_suit or oxygen <= 40.0 else MUTED)
	s.text_fit(x + 5, y0 + 19, w - 14 - air_w, "EVASION %d%%" % _my_evasion(), "micro", MUTED)
	if sara:
		s.text_fit(x + 5, y0 + 28, w - 10, "S.A.R.A. UPLINK", "micro", Color("4f9fb0"))
	return h


# Zoom (8 Dec): the button at the foot of the left column (where Fly solo is in co-op) that draws your ship over
# the whole space view; Z does the same for the ship under the pointer. While zoomed it reads Back.
func _paint_zoom_button(win: Rect2) -> void:
	var r := Rect2(win.position.x + (58.0 if coop else 4.0), win.end.y - 19.0, 50, 15)
	screen.button("zoom", r, "Back  Z" if look != "" else "Zoom  Z", look != "", "micro", true)


# What your partner's called, for their card (from the chat's list of players).
func _partner_called() -> String:
	if world == null or not ("players" in world):
		return ""
	for id in world.players:
		if world.players[id] != world.me:
			return str(world._player_called(int(id)))
	return ""


func _paint_paused_tag() -> void:
	if _painting_partner or look != "":
		return                           # (zoomed: the tag is by its tabs)
	var words := ""
	if paused and result == "" and not world.dialogue.active:
		words = "PAUSED"
	elif partner_hold and coop and partner_in and result == "":
		words = "WAITING FOR PARTNER"
	if words == "":
		return
	# at the top of your ship's part of the view (it was the column's top line, 8 Dec)
	var tag := Rect2(roundf(_my_area().get_center().x - 55.0), MY_WIN.position.y + 4, 110, 13)
	screen.rect(tag, Color("f2c94c"))
	screen.text_center(tag.get_center().x, tag.position.y, words, "micro", INK)


# The guns on their mounts, pointing at the nose (shapes until the weapon art exists). Drawn in ship-picture pixels
# through the ship's transform, so an enemy's guns are mirrored with it and point at you.
func _paint_guns(ship: Dictionary, list: Array, xf: Transform2D) -> void:
	var mounts: Array = ship.get("mounts", [])
	var art_xf: Transform2D = _art_xf(ship, xf)
	var a: float = float(ship.get("art_scale", 1))
	var mine: bool = is_same(ship, me_ship)
	var powered: Array = _powered_weapons() if mine else []
	for i in range(mini(mounts.size(), list.size())):
		var w: Dictionary = list[i]
		if str(w["id"]) == "":
			continue
		var m: Vector2 = mounts[i]
		var data: Dictionary = ShipData.WEAPONS[w["id"]]
		var tex: Texture2D = weapon_texes.get(str(w["id"]))
		if tex != null:
			var big: String = "big" if int(data["damage"]) >= 3 else "small"
			var fsize: Vector2 = GUN_FRAME[big]
			var c: float = float(w["charge"]) / _full_charge(w, data)
			if data.has("stages"):
				c = 0.5 * _loaded(w, data) + (0.4 if fmod(float(w["charge"]), float(data["charge"])) > 0.1 else 0.0)
			var frame := 0
			var fired: float = float(w.get("fired", 0.0))
			if fired > 0.15:
				frame = 4
			elif fired > 0.0:
				frame = 5
			elif mine and (not bool(w["on"]) or not bool(powered[i])):
				frame = 0
			elif c >= 1.0:
				frame = 3
			elif c >= 0.5:
				frame = 2
			elif c > 0.05:
				frame = 1
			var at: Transform2D = art_xf * Transform2D(0.0, m * a - (GUN_MOUNT[big] as Vector2) - Vector2(GUN_TUCK, 0))
			screen.texture_xf(tex, at, Rect2(frame * fsize.x, 0, fsize.x, fsize.y))
			continue
		var f: float = 1.7 if int(data["damage"]) >= 3 else 1.0
		screen.rect(xf * Rect2(m + Vector2(-6, -3) * f, Vector2(8, 6) * f), Color("3a3644"))
		screen.rect(xf * Rect2(m + Vector2(-5, -2) * f, Vector2(6, 4) * f), Color("5d5868"))
		screen.rect(xf * Rect2(m + Vector2(1, -1) * f, Vector2(10, 2) * f), Color("6e6a7c"))
		screen.rect(xf * Rect2(m + Vector2(9, -1) * f, Vector2(2, 2) * f), data["color"])
	# The asteroid platforms have metal sockets above the rock and below the room frame.
	if ship.has("mount_cover"):
		var path: String = ship["mount_cover"]
		if not mount_cover_texes.has(path):
			mount_cover_texes[path] = _load_tex(path)
		screen.texture_xf(mount_cover_texes[path], art_xf)


# Which frame a crew member shows: [row name, frame, mirrored]. Theirs on their ship; _pose_of for anyone else.
func _crew_pose(c: Dictionary) -> Array:
	if str(c.get("ship", "foe")) != "foe" or bool(c.get("brawl", false)):
		return _pose_of(c, _ship_of(str(c.get("ship", "foe"))), my_fires if str(c.get("ship", "foe")) == "me" else foe_fires)
	var t: float = Time.get_ticks_msec() / 1000.0 + float(c.get("hp", 0.0)) * 0.01
	if float(c["hp"]) <= 0.0:
		return ["down", 0, false]
	if bool(c.get("walking", false)):
		var f: Vector2 = c.get("face", Vector2.DOWN)
		var step: int = int(t * 8.0) % 4
		if absf(f.x) > absf(f.y):
			return ["walk_right", step, f.x < 0.0]
		return ["walk_down" if f.y >= 0.0 else "walk_up", step, false]
	var room: Dictionary = _room(foe["rooms"], str(c["room"]))
	if str(c["task"]) == "repair" and foe_fires.has(str(c["room"])):
		# spraying the fire, toward the middle of the room
		var mid: Vector2 = (room.get("rect", Rect2()) as Rect2).get_center()
		return ["extinguish", int(t * 8.0) % 4, mid.x < (c["pos"] as Vector2).x - 1.0]
	if str(c["task"]) == "repair":
		return ["repair", int(t * 6.0) % 4, false]
	if c.task == "station" and c.room == c.home and room.has("console") and _at_console(c, room):
		return _work_pose(room.console.side, t)
	return ["idle", int(t * 1.5) % 2, false]


# Typing at a console on the given side of the cell: [row, frame, mirrored]. The hands take turns on the keys.
func _work_pose(side: Vector2i, t: float) -> Array:
	var f: int = int(t * 6.0) % 4
	if side == Vector2i(0, -1):
		return ["work_up", f, false]
	if side == Vector2i(0, 1):
		return ["work_down", f, false]
	return ["work_right", f, side == Vector2i(-1, 0)]


# One crew sprite standing at pos (ship-picture px) on a ship drawn through xf. False if there's no sprite for them.
func _paint_crew(_ship: Dictionary, xf: Transform2D, kind: String, pos: Vector2, pose: Array) -> bool:
	var tex: Texture2D = crew_texes.get(kind)
	if tex == null:
		return false
	var row: int = int(CREW_ROW[pose[0]])
	var src := Rect2(int(pose[1]) * 48, row * 48, 48, 48)
	# Crew sheets use two art pixels per ship unit, independent of the hull texture.
	var m := xf * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, pos - Vector2(12, 12))
	m.origin = screen.snap(m.origin)
	if bool(pose[2]):
		m = m * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(48, 0))
	screen.texture_xf(tex, m, src)
	return true


# Leave space for the operator beside the system marker, even on mirrored decks.
func _room_icon(room: Dictionary, xf: Transform2D, k: float, hurt: bool, ion: float = 0.0) -> bool:
	var i: int = ROOM_ICONS.find(room.sys)
	if i < 0 or room_icons == null:
		return false
	var size := Vector2(8.0, 8.0) * k
	var col: Color = ICON_ION if ion > 0.0 else (ICON_HIT if hurt else ICON_OK)
	if not hurt and ion <= 0.0:
		col.a = 0.58
	var center: Vector2 = room.rect.get_center()
	if room.has("console"):
		var axis := 0 if room.console.side.y else 1
		var offset: float = center[axis] - (room.console.desk[axis] + 0.5) * TILE
		if absf(offset) < TILE:
			center[axis] += signf(offset) * 4.5
	var at: Vector2 = screen.snap(xf * center - size / 2.0)
	screen.texture(room_icons, Rect2(at, size), Rect2(i * 32, 0, 32, 32), col)
	if ion > 0.0:
		# how long it stays off, draining (8 Dec)
		var bar := Rect2(at.x, at.y + size.y + maxf(1.0, k), size.x, maxf(2.0, k))
		screen.rect(bar, Color(0.05, 0.06, 0.1, 0.75))
		screen.rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * ion), bar.size.y)), ICON_ION)
	return true


# How much of an ion hit's time a system has left, 0..1 (0: not ionised). Shields count their jam too (yours, and
# the enemy's in the globals).
func _ion_left(systems: Dictionary, sname: String, mine: bool) -> float:
	var part := 0.0
	if systems.has(sname):
		var st: Dictionary = systems[sname]
		var left: float = float(st.get("ion", 0.0))
		if left > 0.0:
			part = left / maxf(left, float(st.get("ion_full", left)))
	if sname == "shields" and not _painting_partner:
		part = maxf(part, (shield_jam if mine else e_shield_jam) / SHIELD_JAM)
	return clampf(part, 0.0, 1.0)


# Corner marks round a box: an L at each corner, arm long and th thick (the aim on a room, a picked crewmate).
func _brackets(r: Rect2, col: Color, arm: float, th: float) -> void:
	var s := screen
	var a: float = minf(arm, minf(r.size.x, r.size.y) / 2.0)
	for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var c: Vector2 = corner
		var dx: float = 1.0 if c.x == r.position.x else -1.0
		var dy: float = 1.0 if c.y == r.position.y else -1.0
		var x0: float = c.x if dx > 0.0 else c.x - th
		var y0: float = c.y if dy > 0.0 else c.y - th
		s.rect(Rect2(x0 if dx > 0.0 else c.x - a, y0, a, th), col)
		s.rect(Rect2(x0, y0 if dy > 0.0 else c.y - a, th, a), col)


# Project the visible units once per deck, using the same side and shake as the ship.
func _cutaway_occupants(mine: bool, xf: Transform2D) -> PackedVector2Array:
	var centers := PackedVector2Array()
	var side := "me" if mine else "foe"
	var enemy_side := "partner" if mine and _painting_partner else side
	for c in my_crew:
		if not c.get("gone", false) and _aboard(c, side):
			centers.append(xf * Vector2(c["pos"]))
	for c in e_crew_list:
		if c.get("ship", "foe") == enemy_side:
			centers.append(xf * Vector2(c["pos"]))
	if not mine and coop and partner_in:
		for c in partner.get("crew", []):
			if not c.get("gone", false) and _aboard(c, "foe"):
				centers.append(xf * Vector2(c["pos"]))
	if mine and repair_drone:
		centers.append(xf * drone_pos)
	return centers


# Ease the label out as a figure approaches its tile, then restore it in place.
func _room_tag(rr: Rect2, label: String, k: float, occupants: PackedVector2Array) -> void:
	if rr.size.y < 18.0:
		return
	var s := screen
	var words := label.to_upper()
	var room_w: float = rr.size.x - 4.0 * k - 2.0
	# The small decks leave room for crew and equipment. Show the full name on hover.
	if s.width(words, "micro") + 8.0 > room_w:
		return
	var w: float = s.width(words, "micro") + 4.0
	var at := rr.position + Vector2(2.0 * k, 2.0 * k)
	var bounds := Rect2(at, Vector2(w, 11))
	var opacity := 1.0
	for center in occupants:
		var nearest := center.clamp(bounds.position, bounds.end)
		opacity = minf(opacity, smoothstep(5.0 * k, 8.0 * k, center.distance_to(nearest)))
	if opacity > 0.0:
		s.rect(bounds, Color(0.08, 0.09, 0.12, 0.78 * opacity))
		s.text(at.x + 2, at.y - 2, words, "micro", Color(Color("fff6ea"), opacity))


# A door's slab, on the page. Doors sit in the gap the interior art leaves in the wall: 10 x 4 picture pixels.
func _door_rect(d: Dictionary, xf: Transform2D) -> Rect2:
	var at: Vector2 = xf * (d["at"] as Vector2)
	var k: float = absf(xf.y.y)
	var half := Vector2(2.0, 5.0) * k if bool(d["across"]) else Vector2(5.0, 2.0) * k
	return Rect2(at - half, half * 2.0)


# Doors (Zachary, 21 Nov): open (just the frame's ends), shut (an orange slab), or locked (red, door_level 2+).
# Someone walking through holds a door open for a moment. Your own doors light up under the pointer.
# Airlocks (22 Nov) are striped yellow and black; open, the room's air streams out of them into space.
func _paint_doors(ship: Dictionary, xf: Transform2D, k: float, mine: bool) -> void:
	var s := screen
	var locks: bool = int(ship.get("door_level", 1)) >= 2
	var air: Dictionary = my_air if mine else foe_air
	var ms: float = Time.get_ticks_msec() / 1000.0
	for d in ship.get("door_list", []):
		var slab := _door_rect(d, xf)
		var is_open: bool = bool(d["open"]) or float(d["pass"]) > 0.0
		if bool(d.get("airlock", false)):
			_paint_airlock(ship, d, slab, xf, k, is_open, float(air.get(str(d["a"]), 0.0)), ms)
		elif is_open:
			var e: float = maxf(1.0, k)
			if bool(d["across"]):
				s.rect(Rect2(slab.position, Vector2(slab.size.x, e)), DOOR)
				s.rect(Rect2(slab.position + Vector2(0, slab.size.y - e), Vector2(slab.size.x, e)), DOOR)
			else:
				s.rect(Rect2(slab.position, Vector2(e, slab.size.y)), DOOR)
				s.rect(Rect2(slab.position + Vector2(slab.size.x - e, 0), Vector2(e, slab.size.y)), DOOR)
		else:
			s.rect(slab, ShipScreen.PIP_RED if locks else DOOR)
			s.rect(slab.grow(-maxf(1.0, k * 0.5)), Color("ffa096") if locks else Color("ffd08a"))
		if mine and result == "" and slab.grow(3.0).has_point(s.mouse):
			s.outline(slab.grow(2.0), Color("fff6ea"))


const HAZARD_Y := Color("f2c94c")
const HAZARD_K := Color("24222c")


func _paint_airlock(ship: Dictionary, d: Dictionary, slab: Rect2, xf: Transform2D, k: float, is_open: bool, breath: float, ms: float) -> void:
	var s := screen
	var long_x: bool = slab.size.x >= slab.size.y
	var length: float = slab.size.x if long_x else slab.size.y
	var e: float = maxf(1.0, k)
	if is_open:
		# just the striped ends of the frame
		if long_x:
			s.rect(Rect2(slab.position, Vector2(2.0 * e, slab.size.y)), HAZARD_Y)
			s.rect(Rect2(Vector2(slab.end.x - 2.0 * e, slab.position.y), Vector2(2.0 * e, slab.size.y)), HAZARD_Y)
		else:
			s.rect(Rect2(slab.position, Vector2(slab.size.x, 2.0 * e)), HAZARD_Y)
			s.rect(Rect2(Vector2(slab.position.x, slab.end.y - 2.0 * e), Vector2(slab.size.x, 2.0 * e)), HAZARD_Y)
		# air streaming out, away from the room, while there's any left to lose
		if breath > 0.03:
			var room_c: Vector2 = xf * (_room(ship["rooms"], str(d["a"])).get("rect", Rect2(d["at"], Vector2.ZERO)) as Rect2).get_center()
			var out: Vector2 = (slab.get_center() - room_c).normalized()
			var side := Vector2(-out.y, out.x)
			for i in range(5):
				var t: float = fmod(ms * 1.6 + i * 0.21, 1.0)
				var p: Vector2 = slab.get_center() + out * (t * 16.0 * k) + side * ((i - 2) * 1.6 * k + sin(ms * 7.0 + i) * k)
				s.rect(Rect2(p - Vector2(e, e) * 0.5, Vector2(e, e)), Color(0.9, 0.96, 1.0, (1.0 - t) * minf(1.0, breath * 2.0)))
		return
	s.rect(slab, HAZARD_K)
	var n: int = maxi(3, int(length / (2.0 * e)))
	var seg: float = length / n
	for i in range(n):
		if i % 2 == 0:
			if long_x:
				s.rect(Rect2(slab.position + Vector2(i * seg, 0), Vector2(seg, slab.size.y)), HAZARD_Y)
			else:
				s.rect(Rect2(slab.position + Vector2(0, i * seg), Vector2(slab.size.x, seg)), HAZARD_Y)




# Both ship windows together: the one view of space the backdrop covers.
func _scene() -> Rect2:
	return SCENE_WIN


# Their window: the band with their name, hull, shields, evasion and crew, then the ship.
func _paint_foe_window() -> void:
	var s := screen
	_paint_target_frame()
	if _foe_column():
		_paint_foe_column()
	else:
		# two lines (8 Dec, later: it was a 44-px band, now the ship gets that room): the name, and HOSTILE or
		# how far their fold drive is when they're running; the hull's pips and the shields' squares, then their
		# evasion and crew. Ivan's overcharging cannon is a gold line under the pips.
		var x0: float = FOE_WIN.position.x + 11
		var y0: float = FOE_WIN.position.y + TAB_H
		var right: float = FOE_WIN.end.x - 11
		var out: String = str(foe_out[foe_at]) if not foes.is_empty() else ""      # (two ships: out of the fight)
		var state: String = {"destroyed": "DESTROYED", "crew": "CREW DOWN"}.get(out, "HOSTILE")
		var state_col: Color = ShipScreen.HOSTILE_TEXT if out == "" else Color("c8b8a8")
		if e_flee >= 0.0 and result == "" and out == "":
			state = "FOLD DRIVE %d%%" % int(e_flee)
			state_col = GOLD
		var state_w: float = float(s.width(state, "micro"))
		s.text_right(right, y0 + 4, state, "micro", state_col)
		s.text_fit(x0, y0 + 2, right - x0 - state_w - 8.0, str(foe.get("name", "")).to_upper(), "label", Color("f0e6d0"))
		var step: float = minf(7.0, floorf(120.0 / maxf(1.0, float(e_hull_max))))
		var gap: float = 2.0 if step >= 5.0 else 1.0
		s.pips(x0, y0 + 16, e_hull_max, e_hull, maxf(1.0, step - gap), 6.0, gap, Color("c9a46a"), Color("5a524c"), Color("3a2a22"), Color("6e625a"))
		var shield_x: float = x0 + e_hull_max * step + 5.0
		for i in range(_layers_of(e_sys)):
			var sq := Rect2(shield_x + i * 8.0, y0 + 16, 6, 6)
			s.rect(sq, ShipScreen.SHIELD if i < e_layers else Color("5a524c"))
			s.outline(sq, Color("3f6a78"))
		s.text_right(right, y0 + 14, "EVASION %d%%   CREW %d" % [_enemy_evasion(), e_crew], "micro", Color("c8b8a8"))
		if overcharged:
			for w in e_weapons:
				if str(w["id"]) == "ivan_cannon":
					var full: float = float(ShipData.WEAPONS["ivan_cannon"]["charge"])
					var bar_w: float = e_hull_max * step - gap
					s.rect(Rect2(x0, y0 + 23, bar_w, 2), Color("3c2a1e"))
					s.rect(Rect2(x0, y0 + 23, bar_w * float(w["charge"]) / full, 2), GOLD)
	var destroyed: bool = e_hull <= 0
	if break_t >= 0.0:
		if result != "done":
			_paint_break_up()
	else:
		if not (destroyed and (end_timer < 1.6 or result == "done")):
			_paint_enemy()
		if destroyed and result != "done":
			_paint_blast()


# Their window as a TARGET panel (8 Dec): a hostile tint over the space behind, the datapad's rim, and an ochre tab
# along its top naming it (TARGET, or TARGET 1 and TARGET 2 with two ships).
func _paint_target_frame() -> void:
	var s := screen
	var panel := Rect2(FOE_WIN.position + Vector2(0, TAB_H), FOE_WIN.size - Vector2(0, TAB_H))
	s.rect(panel, Color(0.27, 0.1, 0.09, 0.38))
	s.outline(panel, ShipScreen.HOSTILE_TEXT)
	var label: String = "TARGET" if foes.size() <= 1 else "TARGET %d" % (foe_at + 1)
	s.heading_tab(FOE_WIN.position, label, ShipScreen.OCHRE)


# Co-op with two enemy ships: the ship's name and readings down a column at the window's right (the outer edge).
func _paint_foe_column() -> void:
	var s := screen
	var col := Rect2(FOE_WIN.end.x - SIDE_COL + 2.0, FOE_WIN.position.y + TAB_H + 2.0, SIDE_COL - 4.0, FOE_WIN.size.y - TAB_H - 4.0)
	s.rect(col, Color(0.04, 0.05, 0.08, 0.35))
	var x0: float = col.position.x + 6.0
	var w: float = col.size.x - 12.0
	var y: float = col.position.y + 4.0
	s.text_fit(x0, y, w, str(foe.get("name", "")).to_upper(), "micro", Color("f0e6d0"))
	y += 13.0
	# the hull, a pip a point: one row, or two when a row would make them too thin
	var rows: int = 1 if e_hull_max * 5 <= int(w) else 2
	var per: int = int(ceil(float(e_hull_max) / float(rows)))
	var step: float = minf(7.0, floorf(w / maxf(1.0, float(per))))
	for row in range(rows):
		var first: int = row * per
		var count: int = mini(per, e_hull_max - first)
		s.pips(x0, y, count, clampi(e_hull - first, 0, count), step - 2.0, 7.0 if rows > 1 else 9.0, 2.0,
				Color("c9a46a"), Color("5a524c"), Color("3a2a22"), Color("6e625a"))
		y += 9.0 if rows > 1 else 12.0
	var top_layers: int = _layers_of(e_sys)
	if top_layers > 0:
		s.pips(x0, y, top_layers, e_layers, 7.0, 7.0, 3.0, ShipScreen.SHIELD, Color("5a524c"), Color("3f6a78"), Color("3f6a78"))
		y += 11.0
	var out: String = str(foe_out[foe_at]) if not foes.is_empty() else ""
	s.text(x0, y, {"destroyed": "DESTROYED", "crew": "CREW DOWN"}.get(out, "HOSTILE"), "micro",
			ShipScreen.HOSTILE_TEXT if out == "" else Color("c8b8a8"))
	y += 11.0
	s.text(x0, y, "EVASION %d%%" % _enemy_evasion(), "micro", Color("c8b8a8"))
	y += 11.0
	s.text(x0, y, "CREW %d" % e_crew, "micro", Color("c8b8a8"))
	y += 12.0
	if overcharged:
		for wpn in e_weapons:
			if str(wpn["id"]) == "ivan_cannon":
				var full: float = float(ShipData.WEAPONS["ivan_cannon"]["charge"])
				s.rect(Rect2(x0, y, w, 3), Color("3c2a1e"))
				s.rect(Rect2(x0, y, w * float(wpn["charge"]) / full, 3), GOLD)
				y += 6.0
	if e_flee >= 0.0 and result == "":
		s.text(x0, y, "FOLD DRIVE", "micro", GOLD)
		s.rect(Rect2(x0, y + 11.0, w, 3), Color("3c2a1e"))
		s.rect(Rect2(x0, y + 11.0, w * e_flee / 100.0, 3), GOLD)
		y += 17.0


func _paint_enemy() -> void:
	var s := screen
	var xf: Transform2D = foe_xf
	var k: float = _ship_scale(false)
	var size: Vector2 = foe["size"]
	var inside: bool = enemy_inside != null
	var mounts_under_hull: bool = foe.get("mounts_under_hull", false) and not foe.has("mount_cover")
	if mounts_under_hull:
		_paint_guns(foe, e_weapons, xf)
	if inside:
		s.texture_xf(enemy_inside, _art_xf(foe, xf))
	elif enemy_tex != null:
		s.texture_xf(enemy_tex, _art_xf(foe, xf))
	elif bool(foe.get("frame_only", false)):
		_paint_frame_hull(foe, xf, k)
	else:
		for fin in foe.get("fins", []):
			var pts := PackedVector2Array()
			for v in fin:
				pts.append(xf * (v as Vector2))
			s.polygon(pts, Color(foe.get("hull_color", Color("60463e"))).lightened(0.15))
		var shape := PackedVector2Array()
		for v in foe.get("shape", [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]):
			shape.append(xf * (v as Vector2))
		s.polygon(shape, foe.get("hull_color", Color("60463e")))
		shape.append(shape[0])
		s.polyline(shape, Color("241818"), 1.0)
		s.line(xf * Vector2(30, size.y / 2.0), xf * Vector2(size.x - 10, size.y / 2.0), foe.get("trim", Color("962828")), 2.0)
	var occupants := _cutaway_occupants(false, xf)
	for room in foe["rooms"]:
		var rr: Rect2 = xf * (room["rect"] as Rect2)
		var sname: String = room["sys"]
		if rr.has_point(s.mouse):
			_hover_room = str(room["label"])
		var dmg: int = int(e_sys[sname]["damage"]) if e_sys.has(sname) else 0
		if inside:
			if dmg > 0:
				s.rect(rr.grow(-2.0 * k), Color(0.86, 0.22, 0.16, 0.38))
			if not _room_icon(room, xf, k, dmg > 0, _ion_left(e_sys, sname, false)):
				_room_tag(rr, str(room["label"]), k, occupants)
		else:
			var fill := Color(0.69, 0.59, 0.53, 0.92)
			if dmg > 0:
				fill = fill.lerp(Color("a0463c"), 0.6)
			s.rect(rr, fill)
			s.outline(rr, Color("32221e"))
			if rr.size.y >= 18.0:
				s.text_fit(rr.position.x + 3, rr.position.y + 2, rr.size.x - 5, str(room["label"]), "micro", Color("281814"))
		if e_sys.has(sname) and sname != "pilot":
			var bars: int = int(e_sys[sname]["max"])
			var bar_y := 3.0 * k if room.get("console", {}).get("side") == Vector2i.DOWN else rr.size.y - 5.0 * k
			for i in range(bars):
				var bar := Rect2(rr.position + Vector2(3.0 * k + i * 4.0 * k, bar_y), Vector2(3.0 * k, 2.0 * k))
				s.rect(bar, GOOD if i < bars - dmg else BAD)
		if selected >= 0 and not _foe_gone(foe_at) and rr.has_point(s.mouse):
			s.outline(rr, BAD)
		if (pod_aim or drone_aim >= 0 or (crew_sel >= 0 and _aboard(my_crew[crew_sel], "foe"))) and rr.has_point(s.mouse):
			s.outline(rr, GOOD)
	_paint_hazards(false, xf, k)
	_paint_beam_aims(xf)
	if not mounts_under_hull:
		_paint_guns(foe, e_weapons, xf)
	if enemy_frame_tex != null and enemy_inside != null:
		s.texture_xf(enemy_frame_tex, _art_xf(foe, xf))
	_paint_shield(false, xf, e_layers)
	_paint_doors(foe, xf, k, false)
	# your boarders on their ship (and your partner's)
	if crew_mode or (coop and partner_in):
		_paint_people(false, xf, k)
	# their crew: red at stations, orange when repairing, a health bar once hurt
	for c in e_crew_list:
		if str(c.get("ship", "foe")) != "foe":
			continue
		var cpos: Vector2 = xf * (c["pos"] as Vector2)
		var cr: float = 3.0 * k
		if float(c["hp"]) <= 0.0:
			if not _paint_crew(foe, xf, str(c.get("kind", "rabble_pirate")), c["pos"], ["down", 0, false]):
				s.line(cpos + Vector2(-cr, -cr), cpos + Vector2(cr, cr), Color("5a4a48"), 1.0)
				s.line(cpos + Vector2(-cr, cr), cpos + Vector2(cr, -cr), Color("5a4a48"), 1.0)
			continue
		if not _paint_crew(foe, xf, str(c.get("kind", "rabble_pirate")), c["pos"], _crew_pose(c)):
			s.circle(cpos, cr, Color("f0a040") if str(c["task"]) == "repair" else Color("e65a50"))
			s.ring(cpos, cr, Color("201010"))
		_paint_bolt(c, xf, k)
		if float(c["hp"]) < CREW_HP:
			var hp_bar := Rect2(cpos + Vector2(-4, 4) * k, Vector2(8.0 * k, maxf(1.0, k)))
			s.rect(hp_bar, Color("3c2020"))
			s.rect(Rect2(hp_bar.position, Vector2(hp_bar.size.x * float(c["hp"]) / CREW_HP, hp_bar.size.y)), GOOD)
	# where your weapons are aimed (8 Dec, later: FTL-style, no ring): red corners round the room, and a red tab
	# at its top-left corner with each weapon's number aimed there
	var aimed := {}
	for i in range(weapons.size()):
		var tid: String = str(weapons[i]["target"])
		if tid == "" or int(weapons[i].get("foe", 0)) != foe_at:
			continue
		if not aimed.has(tid):
			aimed[tid] = []
		aimed[tid].append(i + 1)
	for tid in aimed:
		var room: Dictionary = _room(foe["rooms"], str(tid))
		if room.is_empty():
			continue
		var rr: Rect2 = (xf * (room["rect"] as Rect2)).abs()
		_brackets(rr.grow(-1.0), BAD, maxf(3.0, 3.0 * k), maxf(1.0, roundf(k * 0.5)))
		var words: String = " ".join(PackedStringArray((aimed[tid] as Array).map(func(n): return str(n))))
		var tab := Rect2(rr.position + Vector2(1, 1), Vector2(s.width(words, "micro") + 6.0, 10))
		s.rect(tab, BAD)
		s.text(tab.position.x + 3, tab.position.y, words, "micro", Color("fff2ea"))


# The bubble round a ship: its middle and half-size on the page.
func _shield_shape(mine: bool) -> Array:
	var ship: Dictionary = me_ship if mine else foe
	var size := _display_size(ship)
	var xf: Transform2D = my_xf if mine else foe_xf
	var k: float = _ship_scale(mine)
	var pad: float = COOP_ROOM if coop and (mine or _foe_column()) else 10.0       # (less room round it in co-op)
	# Give swept wings more clearance where the window has room. Impacts and
	# both shield rings use the same radii in solo, zoom and co-op views.
	var radius := size * k / 2.0 + Vector2(pad, pad)
	var area := _my_area() if mine else _foe_area()
	var spare := (area.size / 2.0 - radius - Vector2(5, 5)).max(Vector2.ZERO)
	radius += spare.min(radius * Vector2(0.06, 0.27))
	return [xf * (size / 2.0), radius.round()]


# Where a blocked shot meets the bubble: from the middle toward the shot's target, out to the rim.
func _shield_edge(mine: bool, where: Vector2) -> Vector2:
	var shape: Array = _shield_shape(mine)
	var mid: Vector2 = shape[0]
	var r: Vector2 = shape[1]
	var d: Vector2 = where - mid
	# the side the shot comes from: yours from the right, theirs from the left
	d.x = absf(d.x) * (1.0 if mine else -1.0) + (r.x * 0.6 if mine else -r.x * 0.6)
	var a: float = atan2(d.y / r.y, d.x / r.x)
	return mid + Vector2(cos(a) * r.x, sin(a) * r.y)


func _paint_shield(mine: bool, xf: Transform2D, up: int) -> void:
	var shape: Array = _shield_shape(mine)
	var mid: Vector2 = shape[0] + xf.origin - (my_xf if mine else foe_xf).origin
	var r: Vector2 = shape[1]
	var flash := 0.0
	for h in shield_hits:
		if bool(h["mine"]) == mine and (mine or int(h.get("foe", 0)) == foe_at):
			flash = maxf(flash, 1.0 - float(h["t"]) / 0.5)
	var fading_rim := up == 0 and flash > 0.0 and impact_sheets.has("shield_block")
	if up > 0 or fading_rim:
		var tex: Texture2D = _shield_tex(Vector2i(int(r.x * 2.0), int(r.y * 2.0)))
		var opacity := 0.75 * flash if fading_rim else minf(1.0, 0.6 + 0.1 * up + 0.4 * flash)
		screen.texture(tex, Rect2(screen.snap(mid - r), r * 2.0), Rect2(), Color(1, 1, 1, opacity))
		if up > 1:
			screen.ellipse(mid, r + Vector2(3, 3), Color(Color("9ae8ff"), 0.55), 1.0)
	# ripples where shots were stopped
	for h in shield_hits:
		if bool(h["mine"]) != mine or (not mine and int(h.get("foe", 0)) != foe_at):
			continue
		var t: float = float(h["t"]) / 0.5
		var p: Vector2 = h["pos"]
		if impact_sheets.has("shield_block"):
			# Follow the local normal of the elliptical shield, including its far and near edges.
			var normal := (p - mid) / (r * r)
			var row := posmod(roundi(normal.angle() * 16.0 / TAU), 16)
			var ship := me_ship if mine else foe
			var art_scale := absf(xf.y.y) / float(ship.get("art_scale", 1))
			_paint_effect_cell(impact_sheets["shield_block"], p, clampi(floori(t * 4.0), 0, 3), row, 32, MY_WIN if mine else FOE_WIN, art_scale)
			continue
		screen.ring(p, 2.0 + 12.0 * t, Color(0.85, 0.97, 1.0, 1.0 - t))
		screen.ring(p, 1.0 + 6.0 * t, Color(0.6, 0.88, 1.0, (1.0 - t) * 0.8))


# The bubble's picture at one size, in page pixels: see-through in the middle, a hex pattern that shows more toward
# the edge, and a bright rim. Made once per size.
func _shield_tex(sz: Vector2i) -> Texture2D:
	var key := "%dx%d" % [sz.x, sz.y]
	if shield_texes.has(key):
		return shield_texes[key]
	var img := Image.create_empty(maxi(sz.x, 2), maxi(sz.y, 2), false, Image.FORMAT_RGBA8)
	var c := Vector2(sz) / 2.0
	var rim: float = 1.0 - 1.6 / minf(c.x, c.y)
	var dirs: Array = [Vector2(1, 0), Vector2(0.5, 0.866), Vector2(-0.5, 0.866)]
	var cell := 7.0
	for y in range(sz.y):
		for x in range(sz.x):
			var u: float = (x + 0.5 - c.x) / c.x
			var v: float = (y + 0.5 - c.y) / c.y
			var r2: float = u * u + v * v
			if r2 > 1.0:
				continue
			var rr: float = sqrt(r2)
			var a: float = 0.05 + 0.22 * pow(rr, 6.0)
			var col := Color(0.42, 0.74, 1.0)
			var p := Vector2(x, y) - c
			for d in dirs:
				var t: float = p.dot(d) / cell
				if absf(t - roundf(t)) < 0.07:
					a += 0.1 * r2
					col = Color(0.6, 0.86, 1.0)
					break
			if rr > rim:
				a = 0.75
				col = Color(0.75, 0.94, 1.0)
			elif rr > rim - 0.03:
				a = maxf(a, 0.3)
			img.set_pixel(x, y, Color(col, minf(a, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	shield_texes[key] = tex
	return tex


# A ship's pieces (gib_N.png or chip_N.png, numbered from 1): each with where its middle is in the picture, the way
# it flies (out from the ship's middle) and how fast it turns.
func _pieces(pattern: String, ship: Dictionary) -> Array:
	var out: Array = []
	var a: float = float(ship.get("art_scale", 1))
	var mid: Vector2 = (ship["size"] as Vector2) * a / 2.0
	for i in range(1, 9):
		var tex: Texture2D = _load_tex(pattern % i)
		if tex == null:
			break
		var used: Rect2i = tex.get_image().get_used_rect()
		var c: Vector2 = Vector2(used.position) + Vector2(used.size) / 2.0
		var dir: Vector2 = (c - mid).normalized() if c.distance_to(mid) > 1.0 else Vector2.UP
		out.append({"tex": tex, "c": c, "dir": dir.rotated(randf_range(-0.35, 0.35)),
			"speed": randf_range(14.0, 26.0), "spin": randf_range(-0.9, 0.9)})
	return out


# Art pixels -> page for a ship drawn through xf (which works in 24-px cell units).
func _art_xf(ship: Dictionary, xf: Transform2D) -> Transform2D:
	var a: float = float(ship.get("art_scale", 1))
	return xf * Transform2D(0.0, Vector2(1.0 / a, 1.0 / a), 0.0, Vector2.ZERO)


# One piece of a ship, moved d page pixels and turned by ang about its own middle.
func _paint_piece(piece: Dictionary, art_xf: Transform2D, d: Vector2, ang: float, col: Color) -> void:
	var c: Vector2 = piece["c"]
	var m: Transform2D = Transform2D(0.0, d) * art_xf * Transform2D(0.0, c) * Transform2D(ang, Vector2.ZERO) * Transform2D(0.0, -c)
	screen.texture_xf(piece["tex"], m, Rect2(), col)


# A blast: an orange ball that swells and fades over life seconds.
func _puff(at: Vector2, t: float, life: float, size: float) -> void:
	if t < 0.0 or t > life:
		return
	var u: float = t / life
	screen.circle(at, size * (0.4 + u), Color(1.0, 0.85 - 0.5 * u, 0.35, 0.9 * (1.0 - u)))
	screen.circle(at, size * (0.2 + 0.5 * u), Color(1.0, 0.97, 0.8, 0.9 * (1.0 - u) * (1.0 - u)))


# The enemy breaking up: it flashes with blasts, then splits into its pieces, which drift apart, turn and fade.
func _paint_break_up() -> void:
	var k: float = _ship_scale(false)
	var size: Vector2 = foe["size"]
	var art_xf: Transform2D = _art_xf(foe, foe_xf)
	if break_t < BREAK_FLASH:
		if enemy_inside != null:
			screen.texture_xf(enemy_inside, _art_xf(foe, foe_xf))
		for i in range(5):
			var p: Vector2 = foe_xf * (size * Vector2(0.2 + 0.15 * i, 0.3 + 0.4 * float(i % 2)))
			_puff(p, break_t - i * 0.07, 0.4, 6.0 * k)
		return
	var t: float = break_t - BREAK_FLASH
	var fade: float = clampf(1.0 - (t - 1.7) / 0.8, 0.0, 1.0)
	for piece in foe_gibs:
		var d: Vector2 = (art_xf.basis_xform(piece["dir"]) as Vector2).normalized() * float(piece["speed"]) * t * k * 0.8
		_paint_piece(piece, art_xf, d, float(piece["spin"]) * t, Color(1, 1, 1, fade))
	# blasts where it tore apart, and a ring of debris
	var mid: Vector2 = foe_xf * (size / 2.0)
	_puff(mid, t, 0.6, 16.0 * k)
	for i in range(foe_gibs.size()):
		var piece: Dictionary = foe_gibs[i]
		var at: Vector2 = art_xf * (piece["c"] as Vector2)
		_puff(mid.lerp(at, 0.5), t - 0.08 * i, 0.5, 7.0 * k)
	for i in range(12):
		var a: float = i * TAU / 12.0 + 0.3
		var r: float = (20.0 + 50.0 * t) * k
		screen.rect(Rect2(mid + Vector2(cos(a), sin(a)) * r, Vector2(2, 2) * k), Color(0.62, 0.55, 0.5, maxf(0.0, 1.0 - t * 0.7)))


# Beaten: bits break off your fighter (with blasts where they tore), and the drive charges for the jump.
func _paint_my_damage(xf: Transform2D, size: Vector2, k: float) -> void:
	var art_xf: Transform2D = _art_xf(me_ship, xf)
	var t: float = lose_t - 0.3
	for i in range(my_chips.size()):
		var piece: Dictionary = my_chips[i]
		var at: Vector2 = art_xf * (piece["c"] as Vector2)
		_puff(at, t - 0.15 * i, 0.5, 5.0 * k)
		if t > 0.15 * i:
			var tt: float = t - 0.15 * i
			var d: Vector2 = (piece["dir"] as Vector2) * (float(piece["speed"]) + 20.0) * tt * k * 0.5
			_paint_piece(piece, art_xf, d, float(piece["spin"]) * 3.0 * tt, Color(1, 1, 1, clampf(1.0 - tt / 1.6, 0.0, 1.0)))
	if lose_t > 1.3:
		# the fold drive spooling up: a blue glow round the ship
		var u: float = clampf((lose_t - 1.3) / (JUMP_AT - 1.3), 0.0, 1.0)
		var mid: Vector2 = xf * (size / 2.0)
		screen.ellipse(mid, size * k / 2.0 + Vector2(4, 4) * (1.0 + u * 2.0), Color(0.55, 0.85, 1.0, 0.3 + 0.6 * u), 1.0 + u * 2.0)


# The jump: the ship stretches into a streak and is gone in a flash, leaving a fading line.
func _paint_jump(size: Vector2, k: float) -> void:
	var u: float = clampf(jump_t / 0.45, 0.0, 1.0)
	var start := Rect2(my_xf.origin, size * k)
	var tex: Texture2D = ship_tex if ship_tex != null else interior_tex
	if u < 1.0 and tex != null:
		var dx: float = u * u * 260.0
		var stretch: float = 1.0 + u * 2.5
		for j in range(3, -1, -1):
			var lag: float = float(j) * 0.12
			var x: float = maxf(0.0, dx - lag * 260.0 * u)
			var r := Rect2(start.position + Vector2(x, size.y * k * u * 0.15), Vector2(start.size.x * stretch, start.size.y * (1.0 - u * 0.3)))
			screen.texture(tex, r, Rect2(), Color(0.75, 0.9, 1.0, (1.0 - u) * (1.0 - j * 0.22)))
	var mid: Vector2 = start.get_center()
	var flash: float = clampf(1.0 - absf(jump_t - 0.4) / 0.25, 0.0, 1.0)
	if flash > 0.0:
		screen.circle(mid + Vector2(120, 0) * u, 18.0 * k * flash, Color(1, 1, 1, flash))
	var fade: float = clampf(1.0 - (jump_t - 0.4) / 0.7, 0.0, 1.0)
	if jump_t > 0.2 and fade > 0.0:
		screen.rect(Rect2(mid.x, mid.y - 1, MY_WIN.end.x - 8 - mid.x, 2), Color(0.75, 0.92, 1.0, fade))


func _paint_blast() -> void:
	var s := screen
	var k: float = _ship_scale(false)
	var c: Vector2 = foe_xf * ((foe["size"] as Vector2) / 2.0)
	var t: float = clampf(1.0 - (end_timer - 0.2) / 2.0, 0.0, 1.0)
	for i in range(4):
		var r: float = (10.0 + i * 12.0) * t * 1.6 * k
		s.circle(c + Vector2(i * 7 - 10, (i % 2) * 8 - 4) * k, r * 0.6, Color(1.0, 0.7 - i * 0.12, 0.2, maxf(0.0, 0.9 - t)))
	for i in range(10):
		var a: float = i * TAU / 10.0
		s.rect(Rect2(c + Vector2(cos(a), sin(a)) * 70.0 * t * k, Vector2(3, 2) * k), Color(0.6, 0.5, 0.45, maxf(0.0, 1.0 - t)))


# Shots leave the firing ship's window and come in from the near edge of the target's, as in FTL.
func _paint_shots() -> void:
	for k in range(_foe_count()):    # (two enemy ships: each one's shots, and those at it, with it in the globals)
		_use_foe(k)
		_paint_shots_of(k)
	_use_foe(0)


func _paint_shots_of(k: int) -> void:
	for sh in shots:
		if float(sh["t"]) < 0.0 or int(sh.get("foe", 0)) != k:
			continue
		if bool(sh.get("drone", false)):
			_paint_drone_shot(sh)
			continue
		var at_player: bool = sh["at_player"]
		_paint_shot(sh, _on_page(not at_player, sh["from"]), _on_page(at_player, sh["to"]),
				FOE_WIN if at_player else MY_WIN, MY_WIN if at_player else FOE_WIN)
	# co-op: the shots your partner's game flies (the enemy's at their ship, theirs at the enemy)
	for g in ghosts:
		if float(g["t"]) < 0.0 or partner_ship.is_empty() or int(g.get("foe", 0)) != k:
			continue
		var at_them: bool = str(g["to_side"]) == "partner"
		var a: Vector2 = _side_page(str(g["from_side"]), g["from"])
		var b: Vector2 = _side_page(str(g["to_side"]), g["to"])
		var out_x: float = (FOE_WIN.position.x + 3.0) if at_them else (PARTNER_WIN.end.x - 3.0)
		var in_x: float = (PARTNER_WIN.end.x - 3.0) if at_them else (FOE_WIN.position.x + 3.0)
		if str(g["kind"]) == "beam":
			_paint_ghost_beam(g, a, out_x, in_x)
		else:
			_paint_shot(g, a, b, FOE_WIN if at_them else PARTNER_WIN, PARTNER_WIN if at_them else FOE_WIN)


# A beam your partner's game is firing (or the enemy's at your partner): the gun's beam out of its window and in
# at the other's, cutting across the room, and the scar it leaves.
func _paint_ghost_beam(g: Dictionary, gun: Vector2, out_x: float, in_x: float) -> void:
	var t: float = float(g["t"])
	var col: Color = g["color"]
	var side: String = str(g["to_side"])
	var mid: Vector2 = g["to"]
	var dir: Vector2 = g["dir"]
	var half: float = float(g["len"]) / 2.0
	var fade: float = clampf((1.25 - t) / 0.25, 0.0, 1.0) if t > 1.0 else 1.0
	var a0: Vector2 = _side_page(side, mid - dir * half)
	var p: Vector2 = _side_page(side, (mid - dir * half).lerp(mid + dir * half, clampf(t, 0.0, 1.0)))
	screen.line(a0, p, Color(col, 0.5 * fade), 3.0)
	screen.line(a0, p, Color(1, 0.95, 0.85, 0.7 * fade), 1.0)
	if t > 1.0:
		return
	if g.get("weapon_id", "") == "prism_lance" and prism_contact != null:
		_paint_prism(gun, p, out_x, in_x, t, true, PARTNER_WIN if side == "partner" else FOE_WIN)
		return
	var wob: float = sin(Time.get_ticks_msec() / 30.0) * 0.5 + 0.5
	for seg in [[gun, Vector2(out_x, gun.y)], [Vector2(in_x, p.y), p]]:
		screen.line(seg[0], seg[1], Color(col, 0.35 + 0.15 * wob), 6.0)
		screen.line(seg[0], seg[1], col, 3.0)
		screen.line(seg[0], seg[1], Color(1, 1, 1, 0.9), 1.0)


# Shots cross the facing edges of the firing and target windows.
func _paint_shot(sh: Dictionary, a: Vector2, b: Vector2, source_win: Rect2, target_win: Rect2) -> void:
	var to_right := target_win.get_center().x > source_win.get_center().x
	var out_x := source_win.end.x - 3.0 if to_right else source_win.position.x + 3.0
	var in_x := target_win.position.x + 3.0 if to_right else target_win.end.x - 3.0
	var t: float = float(sh["t"])
	var leave := Vector2(out_x, a.y)
	var enter := Vector2(in_x, lerpf(b.y, a.y, 0.25))
	var first: float = a.distance_to(leave)
	var split: float = first / maxf(1.0, first + enter.distance_to(b))
	var heavy: bool = sh["heavy"]
	var tail: float = 12.0 if heavy else 8.0
	var head: Vector2
	var dir: Vector2
	if t < split:
		head = a.lerp(leave, t / maxf(0.001, split))
		dir = (leave - a).normalized()
		tail = minf(tail, head.distance_to(a))
	else:
		head = enter.lerp(b, (t - split) / maxf(0.001, 1.0 - split))
		dir = (b - enter).normalized()
		tail = minf(tail, head.distance_to(enter))
	var packet: Texture2D = custodian_packets.get(sh.get("weapon_id", ""))
	if packet != null:
		var leaving := t < split
		var window := source_win if leaving else target_win
		# Crop at the emitter and at the pane boundary while a packet is only partly visible.
		var begin_x := a.x if leaving else in_x
		var left := maxf(window.position.x, begin_x) if to_right else window.position.x
		var right := window.end.x if to_right else minf(window.end.x, begin_x)
		window = Rect2(left, window.position.y, maxf(0.0, right - left), window.size.y)
		var direction := posmod(roundi(dir.angle() * 16.0 / TAU), 16)
		_paint_effect_cell(packet, head, floori(t * 10.0) % 4, direction, 48, window)
		return
	var col: Color = sh["color"]
	if str(sh.get("kind", "")) == "missile" and missile_tex != null:
		# the missile sprite, nose along its path, flame flickering
		var frame: int = int(Time.get_ticks_msec() / 60) % 3
		var m: Transform2D = Transform2D(dir.angle(), head) * Transform2D(0.0, Vector2(-14, -4))
		screen.texture_xf(missile_tex, m, Rect2(frame * 16, 0, 16, 8))
		return
	# a laser bolt: a soft glow with a bright core
	screen.line(head - dir * (tail + 2.0), head + dir, Color(col, 0.45), 5.0 if heavy else 4.0)
	screen.line(head - dir * tail, head, col, 3.0 if heavy else 2.0)
	screen.line(head - dir * tail * 0.6, head, Color(1, 1, 1, 0.9), 1.0)


# Each atlas cell is drawn on whole device pixels, with its registered tip or contact at the given point.
func _paint_effect_cell(tex: Texture2D, at: Vector2, frame: int, row: int, cell: int, clip: Rect2, art_scale: float = 1.0) -> void:
	var unit := maxf(1.0, roundf(screen.px() * art_scale)) / screen.px()
	var origin := screen.snap(at - Vector2.ONE * (cell / 2.0) * unit)
	var first := ((clip.position - origin) / unit).ceil().max(Vector2.ZERO)
	var last := ((clip.end - origin) / unit).floor().min(Vector2.ONE * cell)
	if last.x <= first.x or last.y <= first.y:
		return
	var region := Rect2(Vector2(frame, row) * cell + first, last - first)
	screen.texture(tex, Rect2(origin + first * unit, region.size * unit), region)


func _paint_prism(gun: Vector2, contact: Vector2, out_x: float, in_x: float, t: float, show_glint: bool, target_win: Rect2) -> void:
	var unit := maxf(1.0, roundf(screen.px())) / screen.px()
	for span in [[gun, Vector2(out_x, gun.y)], [Vector2(in_x, contact.y), contact]]:
		var a := screen.snap(span[0])
		var b := screen.snap(span[1])
		screen.line(a, b, Color("286779"), 3.0 * unit)
		screen.line(a + Vector2.DOWN * unit, b + Vector2.DOWN * unit, Color("74c5cb"), unit)
		screen.line(a, b, Color("fff6de"), unit)
	if show_glint:
		_paint_effect_cell(prism_contact, contact, floori(t * 13.0) % 4, 0, 16, target_win)


# Beams: from the gun, out of its window, in at the near edge of the target's, to the point cutting across the
# rooms; the cut it leaves glows and fades.
func _paint_beams() -> void:
	for k in range(_foe_count()):    # (as _paint_shots)
		_use_foe(k)
		_paint_beams_of(k)
	_use_foe(0)


func _paint_beams_of(k: int) -> void:
	for bm in beams:
		var t: float = float(bm["t"])
		if t < 0.0 or int(bm.get("foe", 0)) != k:
			continue
		var at_player: bool = bm["at_player"]
		var col: Color = bm["color"]
		var tt: float = clampf(t, 0.0, 1.0)
		var fade: float = clampf((1.25 - t) / 0.25, 0.0, 1.0) if t > 1.0 else 1.0
		var p: Vector2 = _on_page(at_player, (bm["a"] as Vector2).lerp(bm["b"], tt))
		var a0: Vector2 = _on_page(at_player, bm["a"])
		# the scar
		screen.line(a0, p, Color(col, 0.5 * fade), 3.0)
		screen.line(a0, p, Color(1, 0.95, 0.85, 0.7 * fade), 1.0)
		if t > 1.0:
			continue
		var g0: Vector2 = _on_page(not at_player, bm["from"])
		var out_x: float = (FOE_WIN.position.x + 3.0) if at_player else (MY_WIN.end.x - 3.0)
		var in_x: float = (MY_WIN.end.x - 3.0) if at_player else (FOE_WIN.position.x + 3.0)
		if bm.get("weapon_id", "") == "prism_lance" and prism_contact != null:
			_paint_prism(g0, p, out_x, in_x, t, bool(bm["hit"]), MY_WIN if at_player else FOE_WIN)
			continue
		var wob: float = sin(Time.get_ticks_msec() / 30.0) * 0.5 + 0.5
		for seg in [[g0, Vector2(out_x, g0.y)], [Vector2(in_x, p.y), p]]:
			screen.line(seg[0], seg[1], Color(col, 0.35 + 0.15 * wob), 6.0)
			screen.line(seg[0], seg[1], col, 3.0)
			screen.line(seg[0], seg[1], Color(1, 1, 1, 0.9), 1.0)
		if bool(bm["hit"]):
			screen.circle(p, 3.0 + 2.0 * wob, Color(1, 0.9, 0.6, 0.9))


# Your beams' cuts on their ship: each aimed beam's line, faint, and the one you're aiming following the mouse.
func _paint_beam_aims(xf: Transform2D) -> void:
	for w in weapons:
		if w.has("aim_a") and str(w["target"]) != "" and int(w.get("foe", 0)) == foe_at:
			var col: Color = ShipData.WEAPONS[w["id"]]["color"]
			screen.line(xf * (w["aim_a"] as Vector2), xf * (w["aim_b"] as Vector2), Color(col, 0.55), 2.0)
			screen.rect(Rect2(xf * (w["aim_a"] as Vector2) - Vector2(2, 2), Vector2(4, 4)), col)
	if selected >= 0 and beam_start.x >= 0.0 and beam_foe == foe_at:
		var wd: Dictionary = ShipData.WEAPONS[weapons[selected]["id"]]
		var a: Vector2 = xf * beam_start
		var to: Vector2 = screen.mouse
		var dir: Vector2 = (to - a).normalized() if to.distance_to(a) > 2.0 else Vector2.DOWN
		var b: Vector2 = a + dir * float(wd.get("length", 60.0)) * _ship_scale(false)
		screen.line(a, b, Color(wd["color"], 0.9), 2.0)
		screen.rect(Rect2(a - Vector2(2, 2), Vector2(4, 4)), wd["color"])


# A bottom panel (8 Dec, last): the paper frame, its heading on an ochre tab inside the top-left corner, and a
# quiet tab after it for what goes with the heading ("" for none; red words when they're short).
func _panel_tabbed(r: Rect2, heading: String, extra: String = "", short: bool = false) -> void:
	var s := screen
	# (8 Dec, the depth pass: its top-right corner cut at 45, the tabs slanted at 45 and nested)
	s.frame_cut(r, Color("f0ede4"), 9.0, Color("bdb4a5"), true)
	var at := r.position + Vector2(3, 2)
	var w: float = s.heading_tab(at, heading)
	if extra != "":
		s.extra_tab(at, w, extra, BAD if short else MUTED)


func _paint_reactor() -> void:
	var s := screen
	var r := Rect2(53, PANEL_TOP, 206 + REACTOR_GROW, PANEL_H)
	var spare: int = spare_power()
	_panel_tabbed(r, "REACTOR", "%d FREE / %d" % [spare, reactor])
	for i in range(reactor):
		# one column up to 9 bars; past that (the dry dock's reactors) two thin ones, so the stack stays in the panel
		var unit := Rect2(62, 368 - i * 6, 13, 4)
		if reactor > 9:
			unit = Rect2(62 + (i / 9) * 7, 368 - (i % 9) * 6, 6, 4)
		if i < spare:
			s.led(unit, ShipScreen.PIP_ON)
		else:
			s.well(unit)
	for k in range(bar_sys.size()):
		var key: String = bar_sys[k]
		var box := _sys_rect(k)
		var x: float = box.position.x + 5
		var bw: float = box.size.x - 10.0
		var st: Dictionary = sys[key]
		var top: int = int(st["max"])
		var step: float = 8.0 if top <= 4 else floorf(32.0 / top)
		for i in range(top):
			var col := ShipScreen.PIP_OFF
			if i >= top - int(st["damage"]):
				col = ShipScreen.PIP_RED
			elif i < int(st["power"]):
				col = ShipScreen.PIP_ON
			var bar := Rect2(x, 354 - i * step, bw, step - 2.0)
			if col == ShipScreen.PIP_OFF:
				s.well(bar)                                          # (8 Dec: an empty slot)
			else:
				s.led(bar, col, Color("4d5a4e") if col == ShipScreen.PIP_ON else Color("7a2a22"))
		if _boosting(key):
			s.rect(Rect2(x + bw / 2.0 - 2.5, 326, 5, 5), DRONE)
			s.outline(Rect2(x + bw / 2.0 - 2.5, 326, 5, 5), Color("5a4512"))
		var ion: float = _ion_left(sys, key, true)
		if ion > 0.0:
			# ionised (8 Dec): a blue bar over the column, draining while the system stays off
			var ib := Rect2(x, 321, bw, 4)
			s.rect(ib, Color("2c2e36"))
			s.rect(Rect2(ib.position + Vector2(1, 1), Vector2(ceilf((bw - 2.0) * ion), 2)), ICON_ION)
		var icon_i: int = ROOM_ICONS.find(key)
		if room_icons != null and icon_i >= 0:
			var tint: Color = ICON_HIT if int(st["damage"]) > 0 else (ICON_POWERED if int(st["power"]) > 0 else ICON_OK)
			if ion > 0.0:
				tint = ICON_ION
			s.texture(room_icons, Rect2(x + bw / 2.0 - 8.0, 360, 16, 16), Rect2(icon_i * 32, 0, 32, 32), tint)
		else:
			s.text_center(x + bw / 2.0, 364, str(SYS_LABEL.get(key, key)), "micro", MUTED)
		if s.hovering(box):
			s.outline(box, ORANGE)
		s.hit("sys/%d" % k, box)
		if key == "pods":
			_paint_pod_tabs(Vector2(box.end.x + 3.0, 321.0))


# Which of your weapons the weapons system has power for, in slot order (as _charge_weapons spends it).
func _powered_weapons() -> Array:
	var budget: int = _eff(sys, "weapons")
	var out: Array = []
	for w in weapons:
		var ok := false
		if str(w["id"]) != "" and bool(w["on"]):
			var cost: int = int(ShipData.WEAPONS[w["id"]]["power"])
			if cost <= budget:
				budget -= cost
				ok = true
		out.append(ok)
	return out


# Each card shows the weapon's power use (Zachary, 21 Nov): one pip per bar it needs, lit while it has them.
func _paint_weapons() -> void:
	var s := screen
	var powered: Array = _powered_weapons()
	hover_weapon = -1
	var r := Rect2(264 + REACTOR_GROW, PANEL_TOP, 296 + wide, PANEL_H)
	var missiles := ""
	for w in weapons:
		if str(w["id"]) != "" and int(ShipData.WEAPONS[w["id"]].get("ammo", 0)) > 0:
			missiles = "MISSILES %d" % int(world.missiles)
			break
	_panel_tabbed(r, "WEAPONS", missiles, missiles != "" and int(world.missiles) <= 0)
	# Autofire (V): each charged weapon fires on its own at the room it was last aimed at (Zachary, 22 Nov: a
	# button for it here, by the weapons, as in FTL)
	s.button("auto", Rect2(r.end.x - 68, r.position.y + 2, 54, 12), "Autofire", autofire, "micro")   # (clear of the cut corner)
	for i in range(weapons.size()):
		var card := _weapon_rect(i)
		var w: Dictionary = weapons[i]
		if str(w["id"]) == "":
			# (8 Dec, the depth pass) recessed and hatched at 45
			s.well(card, Color("e8e3d6"))
			s.hatch(card.grow(-1.0), Color("d0c8b6"))
			var words := "EMPTY SLOT"
			var ww: float = s.width(words, "micro") + 8.0
			s.rect(Rect2(card.get_center().x - ww / 2.0, card.get_center().y - 6.0, ww, 11), Color("e2ddd0"))
			s.text_center(card.get_center().x, card.get_center().y - 5.0, words, "micro", MUTED)
			if s.hovering(card):
				hover_weapon = i               # (the tag says how to fill it)
			continue
		_paint_weapon_card(card, i, bool(powered[i]))
		if s.hovering(card) and selected != i:
			s.outline(card, ORANGE)
			hover_weapon = i
		s.hit("weapon/%d" % i, card)


# A weapon's card, FTL's box (8 Dec, last; Zachary: "we just need what FTL has, power reqs, and if its a missle
# launcher a little icon", then "just a outline easily readable, have the power bars goes verticale"): the charge
# bar up its left edge, the name (FTL's "Chain L." when it's long), a missile's outline if it uses missiles (red
# when you're out) or CHAIN +n while a chain laser's quickened, the power it needs as a column of bars like the
# Reactor's (filled while it has it), and its number in the corner. Its rim lights up when it's ready, and it's
# greyed while it has no power; picked to aim, a yellow rim. Hovering puts what it does on the tag at the foot of
# the space view.
func _paint_weapon_card(card: Rect2, i: int, powered: bool) -> void:
	var s := screen
	var w: Dictionary = weapons[i]
	var data: Dictionary = ShipData.WEAPONS[w["id"]]
	var full: float = _full_charge(w, data)
	var charged: bool = _loaded(w, data) >= 1
	var on: bool = bool(w["on"])
	var ready: bool = charged and on and powered
	s.frame(card, Color("f8f6ef") if powered else Color("e6e4de"))
	if ready:
		s.outline(card, ORANGE, 2.0)
	if selected == i:
		s.outline(card.grow(1.0), DRONE, 2.0)
	# the charge, filling up the left edge (stages marked across it)
	var bar := Rect2(card.position.x + 4, card.position.y + 4, 5, card.size.y - 8)
	s.well(bar)
	var fill: float = floorf(bar.size.y * clampf(float(w["charge"]) / full, 0.0, 1.0))
	if fill >= 1.0:
		var fc: Color = ORANGE if charged else Color("6f9fb4")
		s.led(Rect2(bar.position.x, bar.end.y - fill, bar.size.x, fill), fc, fc.darkened(0.3))
	var stages: int = int(data.get("stages", 1))
	for k in range(1, stages):
		s.rect(Rect2(bar.position.x, roundf(bar.end.y - bar.size.y * k / float(stages)), bar.size.x, 1), INK)
	# the name
	var x: float = card.position.x + 13
	s.text_fit(x, card.position.y + 3, card.size.x - 17, _short_name(str(data["name"]), card.size.x - 17), "label", INK if on else MUTED)
	# a missile's outline if it uses them; a chain laser's quickening
	if int(data.get("ammo", 0)) > 0:
		_missile_mark(Vector2(x, card.position.y + 17), BAD if int(world.missiles) < int(data["ammo"]) else INK)
	elif int(w.get("chain_n", 0)) > 0:
		s.text(x, card.position.y + 20, "CHAIN +%d" % int(w["chain_n"]), "micro", OCHRE)
	# the power it needs, a column of bars from the bottom up: filled while it has it
	var cost: int = int(data["power"])
	for k in range(cost):
		var pb := Rect2(x, card.end.y - 8.0 - k * 6.0, 12, 4)
		if powered:
			s.led(pb, ShipScreen.PIP_ON)
		else:
			s.outline(pb, Color("969288"))
	_slot_number(card, i)


# A weapon card's number, in a small box in its corner (FTL's).
func _slot_number(card: Rect2, i: int) -> void:
	var nb := Rect2(card.end.x - 14, card.end.y - 14, 10, 10)
	screen.well(nb, Color("ece8de"))
	screen.outline(nb, MUTED)
	screen.text_center(nb.get_center().x, nb.position.y, str(i + 1), "micro", MUTED)


# A weapon's name to fit a card: as it is, or FTL's way with the last word cut to its letter ("Missile L.").
func _short_name(name: String, room: float) -> String:
	if screen.width(name, "label") <= int(room):
		return name
	var words: PackedStringArray = name.split(" ")
	if words.size() < 2:
		return name
	var last: String = words[words.size() - 1]
	words[words.size() - 1] = last.left(1).to_upper() + "."
	return " ".join(words)


# A missile, outlined (pointing right): fins at its back, a body, a pointed nose. Each mark is 2 x 2 page px, so
# the lines are thick enough to read at a glance (24 x 14 in all).
const MISSILE_MARK := ["##..........", ".#########..", ".#........#.", ".#.........#", ".#........#.", ".#########..", "##.........."]


func _missile_mark(at: Vector2, col: Color) -> void:
	for row in range(MISSILE_MARK.size()):
		var line: String = MISSILE_MARK[row]
		for col_i in range(line.length()):
			if line[col_i] == "#":
				screen.rect(Rect2(at.x + col_i * 2.0, at.y + row * 2.0, 2, 2), col)


# What a weapon's card says, a word or two (8 Dec, later: "READY - CLICK TO AIM" and the like crowded the cards),
# and the longer words for the tag at the foot of the space view while the pointer is on the card: [short, long].
func _weapon_note(i: int, powered: bool) -> Array:
	var w: Dictionary = weapons[i]
	var data: Dictionary = ShipData.WEAPONS[w["id"]]
	var loaded: int = _loaded(w, data)
	var aimed: bool = str(w["target"]) != ""
	var cost: int = int(data["power"])
	if not bool(w["on"]):
		return ["OFF", "Off: click it to power it up."]
	if int(data.get("ammo", 0)) > 0 and int(world.missiles) < int(data["ammo"]):
		return ["NO MISSILES", "No missiles left to fire."]
	if not powered:
		return ["NO POWER", "Needs %d power: click it, or free some in the Reactor." % cost]
	if selected == i:
		return ["AIMING", ""]
	if data.has("stages"):
		var stages: int = int(data["stages"])
		if loaded >= stages:
			return ["FIRING", ""] if aimed else ["%d LOADED" % stages, "%d loaded: click it, then a room, to fire them all." % stages]
		if loaded >= 1:
			var want: int = mini(int(w.get("want", stages)), stages)
			return ["WAITING", "Aimed: it fires when %d are loaded." % want] if aimed \
					else ["%d LOADED" % loaded, "%d loaded: aim now to fire it, or wait for more." % loaded]
	if aimed:
		return ["AIMED", "Aimed: Autofire keeps firing at that room." if autofire else "Aimed: it fires as soon as it's charged."]
	if loaded >= 1:
		return ["READY", "Ready: click it, then a room on their ship."]
	return ["CHARGING", ""]


# The panel at the bottom right (8 Dec: it was the crew's, who are in the column by your ship now): the drone
# controls. The repair drone (D, then a room), a row for each drone in the bay that launches (click it; the boarding
# drone then wants a room on their ship), and your drone parts. (The pods' launch and recall tabs are by their bars.)
func _paint_aboard() -> void:
	var s := screen
	var r := Rect2(565, PANEL_TOP, 150, PANEL_H)
	var list: Array = _launchers()
	var parts := ""
	if not list.is_empty() or (sys.has("drones") and not repair_drone):
		parts = "%d PARTS" % int(world.drone_parts) if int(world.drone_parts) != 1 else "1 PART"
	_panel_tabbed(r, "DRONES", parts, int(world.drone_parts) <= 0)
	var right: float = r.end.x - 6.0
	var y := 322.0
	if repair_drone:
		var drow := Rect2(569, y - 1, right - 569, 12)
		s.frame(drow, Color("dcebd0") if drone_selected else Color("eef0e8"), Color("c9c1b2"))      # (8 Dec: raised)
		if drone_selected:
			s.outline(drow, GOOD.darkened(0.3))
		elif s.hovering(drow):
			s.outline(drow, ORANGE)
		s.led(Rect2(572, y + 1, 8, 8), DRONE, Color("5a4512"))
		s.text_fit(584, y, 50, "REPAIR", "micro", INK)
		var note := "READY"
		if drone_selected:
			note = "PICK A BAY"
		elif drone_path.size() > 0:
			note = "MOVING"
		elif drone_work > 0.0:
			note = "MENDING"
		else:
			for sname in ShipData.DRONE_BOOST:
				if _boosting(sname):
					note = "BOOST %s" % str(SYS_LABEL.get(sname, sname)).to_upper()
		s.text_right(right - 3, y, note, "micro", MUTED)
		s.hit("drone", drow)
		y += 13.0
	var frame: int = int(Time.get_ticks_msec() / 140) % 4
	for n in range(list.size()):
		var slot: int = int(list[n][0])
		var did: String = str(list[n][1])
		var row := Rect2(569, y - 1, right - 569, 12)
		var st: Array = _launch_state(slot, did)
		var can: bool = bool(st[1])
		s.frame(row, Color("e2ecdc") if can else Color("e6e4de"), Color("c9c1b2"), Color("f6faf2") if can else Color("f2f0ea"),
				Color("c8d4c0") if can else Color("d6d2c8"), not can)
		if drone_aim == slot or (can and s.hovering(row)):
			s.outline(row, ORANGE)
		Cards.drone_icon(s, Rect2(571, y, 10, 10), did, frame if _drone_is_out(slot) else 0)
		s.text_fit(584, y, 36, str(ShipData.DRONES[did]["name"]).get_slice(" ", 0).to_upper(), "micro", INK)
		s.text_fit(622, y, right - 625, str(st[0]), "micro", GOOD if can else MUTED)
		if drone_wait.has(slot):
			var left: float = clampf(float(drone_wait[slot]) / ShipData.DRONE_REARM, 0.0, 1.0)
			s.rect(Rect2(row.position.x + 1, row.end.y - 1, (row.size.x - 2) * (1.0 - left), 1), Color("6f9fb4"))
		s.hit("dlaunch/%d" % slot, row)
		y += 13.0
	if not repair_drone and list.is_empty():
		s.text(572, 326, "NO DRONE BAY", "micro", MUTED)
		s.text_fit(572, 339, 136, "Visit Freya's bench.", "micro", MUTED)


# The boarding pods' tabs, FTL-style, beside the pods' bars in the Reactor (8 Dec): launch (a crewmate and an
# arrow away to the right, green) and recall (the arrow coming back to them, yellow), grey while they can't, from
# art/ui/ship/pod_tabs.png (drawn as plain arrows if it's missing). Beside them the pods' timer, FTL's striped bar:
# it fills from the bottom while they recharge and turns green when they're ready (8 Dec, later: "how do we handle
# the cool down, in FTL they has a little timer").
func _paint_pod_tabs(at: Vector2) -> void:
	var s := screen
	var tabs := [["pod/launch", 0 if _can_launch() else 1, Rect2(at, Vector2(26, 24))],
		["pod/recall", 2 if _can_recall() else 3, Rect2(at + Vector2(0, 27), Vector2(26, 24))]]
	for tb in tabs:
		var box: Rect2 = tb[2]
		if tabs_tex != null:
			s.texture(tabs_tex, box, Rect2(int(tb[1]) * 54, 0, 54, 50))
		else:
			var lit: bool = int(tb[1]) % 2 == 0
			s.rect(box, Color("383a42"))
			s.outline(box, Color("e6ece6") if lit else Color("787a82"))
			_arrow(box.get_center(), str(tb[0]) == "pod/launch", (Color("78d46a") if int(tb[1]) == 0 else Color("ffc450")) if lit else Color("787a82"))
		if pod_aim and str(tb[0]) == "pod/launch":
			s.outline(box.grow(1.0), GOOD, 2.0)
		elif s.hovering(box):
			s.outline(box, ORANGE)
		s.hit(str(tb[0]), box)
	_paint_timer(Rect2(at + Vector2(29, 0), Vector2(6, 51)), pod_charge / POD_TIME, _eff(sys, "pods") > 0)


# A plain arrow, 12 px long, pointing right (or left), for when a tab's picture is missing.
func _arrow(c: Vector2, right: bool, col: Color) -> void:
	screen.rect(Rect2(c.x - (6.0 if right else 2.0), c.y - 1.0, 8.0, 3.0), col)
	for i in range(4):
		var hx: float = (c.x + 2.0 + i) if right else (c.x - 3.0 - i)
		screen.rect(Rect2(hx, c.y - 4.0 + i, 1.0, 9.0 - i * 2.0), col)


# A cooldown timer, FTL-style (8 Dec): a striped bar that fills from the bottom as it recharges (blue), full and
# green when ready, empty while it has no power.
func _paint_timer(r: Rect2, part: float, powered: bool) -> void:
	var s := screen
	var f: float = clampf(part, 0.0, 1.0) if powered else 0.0
	s.rect(r, Color("2c2e36"))
	var fill_h: float = floorf((r.size.y - 2.0) * f)
	var col: Color = Color("78d46a") if f >= 1.0 else Color("6f9fb4")
	s.rect(Rect2(r.position.x + 1, r.end.y - 1.0 - fill_h, r.size.x - 2.0, fill_h), col)
	var y: float = r.position.y + 3.0
	while y < r.end.y - 1.0:
		s.rect(Rect2(r.position.x + 1, y, r.size.x - 2.0, 1), Color(0.17, 0.18, 0.21, 0.55))   # the stripes
		y += 3.0
	s.outline(r, Color("787a82") if not powered else (Color("e6ece6") if f >= 1.0 else Color("8a8c94")))


# Who's aboard, down the column at a ship's window's left (8 Dec, FTL-style): a paper card each, with their
# picture, name, health and what they're doing; click one to pick them (not on your partner's side). A boarding
# drone comes first, so it's always there to pick. Without a crew (the first fighter) it's just you, flying. Cards
# get shorter when there are more than fit, and "+N MORE" past that.
func _paint_crew_column(area: Rect2) -> void:
	var s := screen
	var rows: Array = []
	if crew_mode:
		var order: Array = range(my_crew.size()).filter(func(j): return bool(my_crew[j].get("drone", false))) \
				+ range(my_crew.size()).filter(func(j): return not bool(my_crew[j].get("drone", false)))
		for i in order:
			if not bool(my_crew[i].get("gone", false)):
				rows.append(i)
	var count: int = maxi(1, rows.size())
	var tall: bool = count * 25.0 <= area.size.y
	var h: float = 25.0 if tall else 14.0
	var room_for: int = maxi(1, int(floorf(area.size.y / h)))
	var y: float = area.position.y
	var paper := Color("f0ede4") if not _painting_partner else Color("dcd8cd")
	if not crew_mode:
		var card := Rect2(area.position.x, y, area.size.x, 22)
		s.frame(card, paper)
		_crew_portrait(Rect2(card.position.x + 3, y + 2, 14, 18), "player")
		var who: String = _partner_called() if _painting_partner else "You"
		s.text_fit(card.position.x + 20, y + 2, card.size.x - 24, who if who != "" else "Pilot", "micro", INK)
		s.text_fit(card.position.x + 20, y + 11, card.size.x - 24, "FLYING", "micro", MUTED)
		return
	var shown := 0
	for i in rows:
		if shown >= room_for:
			var more := Rect2(area.position.x, y, area.size.x, 11)
			s.frame(more, paper)
			s.text_fit(more.position.x + 4, y + 1, more.size.x - 8, "+%d MORE" % (rows.size() - shown), "micro", MUTED)
			break
		var c: Dictionary = my_crew[i]
		var card := Rect2(area.position.x, y, area.size.x, h - 3.0)
		s.frame(card, paper)
		if not _painting_partner:
			if i == crew_sel:
				s.outline(card, ORANGE, 2.0)
				s.rect(Rect2(card.position, Vector2(3, card.size.y)), ORANGE)
			elif s.hovering(card):
				s.outline(card, ORANGE)
		var note := "HOME"
		if str(c.get("ship", "me")) == "pod":
			note = "IN POD"
		elif str(c.get("ship", "me")) == "foe":
			note = "ABOARD"
		elif bool(c.get("walking", false)):
			note = "MOVING"
		elif bool(c.get("brawl", false)):
			note = "FIGHTING"
		var name_text: String = str(c.get("name", "Crew"))
		if _painting_partner and bool(c.get("you", false)) and _partner_called() != "":
			name_text = _partner_called()             # (their "You")
		var hp: float = clampf(float(c.get("hp", CREW_HP)) / CREW_HP, 0.0, 1.0)
		var col := GOOD if float(c.get("hp", CREW_HP)) > 35.0 else BAD
		if tall:
			_crew_portrait(Rect2(card.position.x + 3, y + 2, 14, 18), str(c.get("kind", "human")))
			var tx: float = card.position.x + 20.0
			s.text_fit(tx, y + 1, card.end.x - tx - 3, name_text, "micro", INK)
			var bar := Rect2(tx, y + 14, 36, 4)
			s.well(bar)
			s.rect(Rect2(bar.position, Vector2(bar.size.x * hp, bar.size.y)), col)
			s.rect(Rect2(bar.position, Vector2(bar.size.x * hp, 1)), s.lit(col, 0.35))
			s.text_fit(tx + 39, y + 11, card.end.x - tx - 42, note, "micro", MUTED)
		else:
			s.text_fit(card.position.x + 4, y + 1, 42, name_text, "micro", INK)
			var bar2 := Rect2(card.position.x + 48, y + 4, 18, 4)
			s.well(bar2)
			s.rect(Rect2(bar2.position, Vector2(bar2.size.x * hp, bar2.size.y)), col)
			s.text_fit(card.position.x + 69, y + 1, card.end.x - card.position.x - 72, note, "micro", MUTED)
		if not _painting_partner:
			s.hit("crew/%d" % i, card)
		y += h
		shown += 1


# A crew member's picture for the column: their standing frame, cut close round the figure.
func _crew_portrait(r: Rect2, kind: String) -> void:
	if r.size.x <= 0.0:
		return
	# (8 Dec, the depth pass) in a dark recessed screen, faint lines across it
	var well := r.grow(1.0)
	screen.rect(well, Color("343a42"))
	screen.rect(Rect2(well.position, Vector2(well.size.x, 1)), Color("1c2026"))
	screen.rect(Rect2(well.position, Vector2(1, well.size.y)), Color("22262c"))
	screen.rect(Rect2(well.position.x, well.end.y, well.size.x + 1, 1), Color(1, 1, 0.97, 0.9))
	var ly: float = well.position.y + 2.0
	while ly < well.end.y - 1.0:
		screen.rect(Rect2(well.position.x + 1, ly, well.size.x - 1, 0.4), Color(0.47, 0.59, 0.55, 0.09))
		ly += 3.0
	var tex: Texture2D = crew_texes.get(kind, crew_texes.get("human"))
	if tex == null:
		screen.rect(r.grow(-3.0), YOU)
		return
	var row: int = int(CREW_ROW["idle"])
	screen.texture(tex, r, Rect2(16, row * 48 + 14, 16, 20))


func _paint_status() -> void:
	var s := screen
	var line := ""                    # (no key hints now, 8 Dec: only what to do next, when there's something)
	var col := INK
	if look != "":
		line = ""                         # (zoomed in: its tabs and Back say it)
	elif calm and crew_sel < 0 and not drone_selected:
		line = "Mend your ship if you need to: click yourself or the drone, then a room. Jump when you're ready."
	elif result != "" and result != "done" and not calm:
		line = ""                         # (the banner in the middle says it)
	elif world.dialogue.active:
		line = ""
	elif paused:
		line = "Paused for you both. You can still give orders; Space or Resume carries on." if coop and partner_in \
				else "Paused. You can still give orders; Space or Resume carries on."
	elif coop and partner_in and partner_hold:
		line = "Waiting for your partner: they have a menu, a talk or a surrender offer open."
	elif pod_aim:
		line = "Click a room on their ship to send the boarding pod."
	elif drone_aim >= 0:
		line = "Click a room on their ship to send the boarding drone. Right click to cancel."
	elif crew_sel >= 0:
		line = "Click a room to send %s there. Right click or Esc to cancel." % str(my_crew[crew_sel]["name"])
	elif drone_selected:
		line = "Click a bay on your ship to send the drone there."
	elif selected >= 0 and str(ShipData.WEAPONS[weapons[selected]["id"]].get("type", "")) == "beam":
		line = ("Now click which way the %s cuts. Right click to cancel." if beam_start.x >= 0.0 else "Click where the %s's cut starts, inside one of their rooms.") \
				% str(ShipData.WEAPONS[weapons[selected]["id"]]["name"])
	elif selected >= 0:
		line = "Click a room on their ship to aim the %s." % str(ShipData.WEAPONS[weapons[selected]["id"]]["name"])
	elif hazard_rect.size.x > 0.0 and s.hovering(hazard_rect):
		line = "An ion storm, but Jorvik's stabilizer keeps your reactor whole." if hazard == "ion_storm" \
				and bool(fight.get("stabilizer", false)) else str(ShipRuns.HAZARD_ABOUT.get(hazard, ""))
	elif hover_weapon >= 0 and hover_weapon < weapons.size() and str(weapons[hover_weapon]["id"]) == "":
		line = "An empty slot: buy or salvage a weapon to fill it."
	elif hover_weapon >= 0 and hover_weapon < weapons.size():
		var hw: Dictionary = ShipData.WEAPONS[weapons[hover_weapon]["id"]]
		var odds: String = ShipData.effect_words(hw)
		var how: String = str(_weapon_note(hover_weapon, bool(_powered_weapons()[hover_weapon]))[1])
		line = (how + "   " if how != "" else "") + "%s: %s" % [str(hw["name"]), str(hw.get("about", ""))] \
				+ ("   (%s)" % odds.to_lower() if odds != "" else "")
	if _hover_room != "" and not world.dialogue.active and not offer_open:
		line = _hover_room if line == "" else _hover_room + "    " + line
	if line != "":
		# a tag at the foot of the space view
		var w: float = minf(SCENE_WIN.size.x - 24.0, float(s.width(line, "label")) + 16.0)
		var tag := Rect2(roundf(SCENE_WIN.get_center().x - w / 2.0), SCENE_WIN.end.y - 19.0, w, 15)
		s.rect(tag, Color(0.04, 0.05, 0.08, 0.78))
		s.outline(tag, Color("5a605c"))
		s.text_fit(tag.position.x + 8, tag.position.y + 1, w - 16, line, "label", ShipScreen.SCOPE_TEXT if col == INK else col)
	if result != "" and result != "done":
		var box := Rect2(roundf(screen.page.x / 2.0 - 150.0), roundf(MY_WIN.get_center().y - 17.0), 300, 34)
		if not calm:
			s.frame(box, Color("f8f7f1"))      # (after a win the banner sits lower, below; this one was left empty)
		var tone := OCHRE
		if result == "won":
			tone = Color("3f7a4c")
		elif result == "lost":
			tone = Color("a43a2a")
		var words: String = "Emergency jump: heading home" if result == "lost" and jump_t >= 0.0 else result_text
		if calm:
			box = Rect2(box.position.x, MY_WIN.end.y - 56.0, box.size.x, 30)   # moved down, out of the way of repairs
			s.frame(box, Color("f8f7f1"))
			s.text_center(box.get_center().x, box.position.y + 4, words, "strong", tone)
			s.text_center(box.get_center().x, box.position.y + 18, "Repair what you need, then press Jump", "micro", MUTED)
			return
		s.text_center(box.get_center().x, box.position.y + 9, words, "strong", tone)


# ---------------------------------------------------------------- two enemy ships (co-op, 3 Dec)
# Zachary: "sometimes 2 enemy ships appear like how we have 2 co op player ships". Only on co-op runs, never for a
# boss, a story fight, a contract or a quest (main.gd _begin_fight picks the second ship, fight["enemy2"]).
# Everything above is written for one enemy, in the globals (foe, e_hull, e_weapons ...). With two, the other
# ship's state waits in foes[] and is swapped in (_use_foe) whenever something is about it: its clock (_tick_foe),
# its window, a shot or beam going to it, a click on it. Outside those, the first ship (0) is always the one in the
# globals. Each ship has its own window, one above the other on the right, as yours and your partner's are on the
# left. Both fire every volley at both player ships, as one enemy does in co-op ("if its too hard just have both
# ships fire volley at both ships"). A ship wrecked or with its crew down is out (foe_out): it breaks up or drifts
# dark, its guns go quiet, and your guns aimed at it lose their aim; the fight is won when both are out. No
# surrender and no running with two ships about, and their crew don't board you. Yours can board either ship
# (7 Dec): each boarder, pod and boarding drone keeps which ship it's on (_foe_of, _aboard), and when one ship
# goes out of the fight, yours aboard it come home, or go with it if it blew up (_boarders_off). The pay is the
# usual one ("just keep the regular pool").
const FOE_VARS := ["foe", "foe_id", "e_hull", "e_hull_max", "e_sys", "e_layers", "e_shield_timer", "e_shield_jam",
	"e_weapons", "e_crew", "e_crew_list", "e_room_repair", "foe_fires", "foe_breaches", "foe_gas", "foe_air",
	"enemy_tex", "enemy_inside", "enemy_frame_tex", "foe_gibs", "break_t", "foe_xf", "FOE_WIN", "e_flee", "e_pods",
	"e_pod_charge", "overcharged"]
var foes: Array = []                 # with two ships: each one's state (FOE_VARS) while it isn't in the globals
var foe_at := 0                      # which ship is in the globals
var foe_out: Array = []              # with two ships: "" while each is in the fight, then "destroyed" or "crew"
var last_foe := 0                    # the ship that went out last (the one the fight was won on)
var beam_foe := 0                    # the ship your beam's first click (beam_start) was on


func _foe_count() -> int:
	return maxi(1, foes.size())


# The ships still in the fight: [0] with one enemy (whatever has happened to it).
func _foes_in() -> Array:
	if foes.is_empty():
		return [0]
	var out: Array = []
	for k in range(foes.size()):
		if str(foe_out[k]) == "":
			out.append(k)
	return out


func _foe_gone(k: int) -> bool:
	return not foes.is_empty() and k >= 0 and k < foe_out.size() and str(foe_out[k]) != ""


func _foe_state() -> Dictionary:
	var st := {}
	for v in FOE_VARS:
		st[v] = get(v)
	return st


# Puts ship k in the globals (the one there now goes back to foes[]). Call it back with the one that was there.
func _use_foe(k: int) -> void:
	if foes.is_empty() or k == foe_at or k < 0 or k >= foes.size():
		return
	foes[foe_at] = _foe_state()
	var st: Dictionary = foes[k]
	for v in FOE_VARS:
		set(v, st[v])
	foe_at = k


# One of ship k's values, wherever it is.
func _foe_val(k: int, what: String) -> Variant:
	if foes.is_empty() or k == foe_at or k < 0 or k >= foes.size():
		return get(what)
	return foes[k][what]


func _set_foe_val(k: int, what: String, value: Variant) -> void:
	if foes.is_empty() or k == foe_at:
		set(what, value)
	elif k >= 0 and k < foes.size():
		foes[k][what] = value


# A fresh enemy ship in the globals: its systems, guns, crew, air and pictures. Every dictionary and array is new,
# so two of the same ship share nothing.
func _foe_setup(id: String) -> void:
	foe_id = id
	foe = ShipData.enemy(foe_id)
	e_hull_max = int(foe["hull"])
	# Co-op (Zachary, 3 Dec): "for the boss fights in co op runs they have 125% health" (main.gd _begin_fight marks
	# them: the story fights, the stronghold and the Nest)
	if bool(fight.get("coop", false)) and bool(fight.get("boss", false)):
		e_hull_max = int(ceil(e_hull_max * COOP_BOSS_HULL))
	e_hull = e_hull_max
	e_sys = _make_systems(foe["systems"])
	e_layers = _layers_of(e_sys)
	e_shield_timer = 0.0
	e_shield_jam = 0.0
	e_weapons = []
	for wid in foe["weapons"]:
		# Enemies start part-charged so the first shots don't all land together.
		e_weapons.append({"id": str(wid), "charge": randf_range(1.0, 4.0), "target": "", "on": true})
	foe_fires = {}
	foe_breaches = {}
	foe_gas = {}
	foe_air = {}
	_fill_air(foe, foe_air)
	e_crew_list = []
	e_room_repair = {}
	_make_enemy_crew()
	e_pods = false
	e_pod_charge = 0.0
	e_flee = -1.0
	overcharged = false
	enemy_tex = _load_tex(str(foe.get("art", "")))
	enemy_inside = _load_tex(str(foe.get("interior", "")))
	enemy_frame_tex = _load_tex(str(foe.get("interior", "")).replace("interior", "frame"))
	var art: String = str(foe.get("art", ""))
	foe_gibs = _pieces(art.get_basename().replace("hull", "gib") + "_%d.png", foe) if art != "" else []
	break_t = -1.0


# The ship in the globals is out of the fight: wrecked ("destroyed") or with its crew down ("crew"). True while the
# other ship fights on (this one breaks up or drifts dark, and the fight goes on); false when it was the last (or
# there's only one), and the fight ends as it always has.
func _foe_falls(how: String) -> bool:
	if foes.is_empty():
		return false
	if str(foe_out[foe_at]) != "":
		return not _foes_in().is_empty()
	foe_out[foe_at] = how
	_drop_aims(foe_at)
	if _foes_in().is_empty():
		return false
	_boarders_off(foe_at, how == "destroyed")
	if how == "destroyed":
		break_t = 0.0                # (the break-up's flash and blasts, even for a ship with no pieces drawn)
		shake = maxf(shake, 0.6)
		world.sfx("sh_explode")
	else:
		world.sfx("quest", 1.2, -6.0)
	if not _mirror():                # (a guest's game gets the words with the host's others, fx)
		_pop(_on_page(false, Vector2((foe["size"] as Vector2).x / 2.0, 0)),
				("%s destroyed" if how == "destroyed" else "%s: crew down") % str(foe.get("name", "Enemy")), GOLD)
	return true


# Your guns aimed at ship k lose their aim (it's out of the fight).
func _drop_aims(k: int) -> void:
	for w in weapons:
		if str(w["target"]) != "" and int(w.get("foe", 0)) == k:
			w["target"] = ""
			w.erase("aim_a")
	if beam_foe == k:
		beam_start = Vector2(-1, -1)


# The break-ups under way, on every ship.
func _advance_breaks(delta: float) -> void:
	for k in range(_foe_count()):
		var t: float = float(_foe_val(k, "break_t"))
		if t >= 0.0:
			_set_foe_val(k, "break_t", t + delta)


# The enemy ship whose window holds that point on the page (grown by grow), or -1.
func _foe_slot_at(p: Vector2, grow: float) -> int:
	for g in [0.0, grow]:
		for k in range(_foe_count()):
			if (_foe_val(k, "FOE_WIN") as Rect2).grow(g).has_point(p):
				return k
	return -1


# One enemy ship's own clock (the one in the globals): its shields, guns, crew, doors, fires and air. Run by the
# game that runs the enemy (not a co-op guest's while the host's ship is in the fight).
func _tick_foe(delta: float) -> void:
	e_shield_jam = maxf(0.0, e_shield_jam - delta)
	for key in e_sys:
		e_sys[key]["ion"] = maxf(0.0, float(e_sys[key].get("ion", 0.0)) - delta)
	_tick_hazards(delta, [false])
	var e_top := _layers_of(e_sys)
	if e_layers > e_top:
		e_layers = e_top
	if e_layers < e_top and e_shield_jam <= 0.0:
		e_shield_timer += delta
		if e_shield_timer >= ShipData.SHIELD_RECHARGE * (0.9 if _manned("shields") else 1.0):
			e_shield_timer = 0.0
			e_layers += 1
	else:
		e_shield_timer = 0.0
	_charge_weapons(e_weapons, e_sys, delta, false)
	for w in e_weapons:
		w["fired"] = maxf(0.0, float(w.get("fired", 0.0)) - delta)
	_enemy_crew(delta)
	_enemy_pod_tick(delta)
	_tick_doors(foe, delta)
	_tick_air(false, delta)


# ---------------------------------------------------------------- co-op fights (29 Nov)
# Zachary: "two player ships on same screen, synced combat ... like our FTL co-op mod". Design:
# claude/echo-landing-coop.md, section 6.
#
# Each game flies its own ship exactly as in a fight alone. The enemy is one ship: the host's game runs it (its
# crew, shields, guns, fires, air, whether it yields or runs), and a guest's game shows it as the host has it and
# doesn't run it at all (_mirror). So:
# - a guest's shots fly on the guest's screen, and when one arrives the host's game lands it (land, beam) and sends
#   back what happened over the enemy (fx) for the guest to see;
# - the enemy fires every volley at both ships at the same time (30 Nov; it was each ship in turn before, which
#   halved what each ship took). The guest's copy is flown and landed by the guest's game (volley), against its
#   own shields and evasion, aimed at a room of its own choosing;
# - each game sends its own ship as it stands (me) for the other's partner window, which is _paint_my_window
#   painted again with the partner's ship put in your own ship's place for the length of the call;
# - the pause is shared; a menu, a talk or a surrender offer open on one game holds the other;
# - a ship that is beaten or folds away leaves (out), and the other fights on. If the host's ship leaves, the
#   guest's game runs the enemy from there, from the state it last had.
# A surrender offer goes up on both screens and is voted on (offer): it happens once both pick the same.
# Boarding (30 Nov). Each game keeps its own crew: where they walk, their health, their pod. The host's game keeps
# the enemy's crew, wherever they are. So:
# - your boarders walk the enemy ship on your own game and show on your partner's from your state (me); their
#   crew go for both sets of boarders (_intruded), and one of theirs in a room with boarders from both ships
#   hurts one from each;
# - the harm your crew do to theirs is done on the host's game: its own crew's in _tick_fights, a guest's crew's
#   in _coop_crew_tick, from the guest's state. A guest's sabotage goes across (sabo), and a hit on an enemy room
#   comes back (roomhit) so the guest's boarders are caught in it;
# - their pod goes for either ship that carries a crew (_board_sides). On a guest's ship the host's game walks
#   them (it has the guest's ship from hello and its fires, air and systems from me), and sends each system they
#   wreck (aboard sab); the guest's game takes the damage, and its crew fight them as they would alone;
# - when a ship leaves the fight, their boarders on it go with it, and a pod on its way there turns back.
# Each player flies their own ship, whatever its type: its definition goes across in hello, upgrades and all.
# If the two games lose each other (nothing heard for COOP_QUIET seconds, or they turn out to be in different
# fights), the fight splits: each ship fights its own enemy from the state it has, the run is marked apart
# (scripts/net.gd set_apart), and the next stop you both vote for puts the two games back together.
#
# Messages go by scripts/net.gd battle_send and arrive at coop_got:
#   hello  [def, want one back, enemy, fight number]   your ship's definition, for your partner's window, and
#                                        which fight this is (two games in different fights split at once)
#   me     [state]                       your ship as it stands, eight times a second
#   foe    [state]                       host: the enemy as it stands
#   volley [gun, charge]                 host: the enemy fires this gun (at the guest's ship as well as its own)
#   land   [shot]                        guest: one of its shots has reached the enemy
#   beam   [room, damage, fire, where]   guest: its beam crosses that room
#   fx     [list]                        host: words, blasts and shield ripples over the enemy
#   sabo   [system]                      guest: one of its boarders has wrecked a bar of that enemy system
#   ehurt  [room, damage]                guest: a hit on that room of its ship caught their boarders in it
#   roomhit [room, damage]               host: that enemy room was hit (the guest's boarders in it are hurt)
#   aboard [what, room]                  boarding news: "pod" (theirs is on its way; room is "me" if it's coming
#                                        for you), "boarded" (it has reached that room of yours), "sab" (their
#                                        boarders wrecked a bar of that room's system), "theirs" (a guest's pod
#                                        has reached that enemy room)
#   offer  [what, vote]                  a surrender offer: "open" (host: it's up), "vote" (yes or no), "done"
#                                        (host: you both voted that)
#   shot   [weapon, slot, room, count]   your guns have fired at that enemy room (for your partner to see fly)
#   pfx    [list]                        words, blasts and shield ripples over your own ship, for the partner window
#   pause  [on]   hold [on]
#   result [what, hull, words, captured] host: won, escaped or spared
#   out    [why]                         this ship has left the fight: lost or fled

# A guest's game, while the host's ship is still in the fight: the enemy is the host's to run.
func _mirror() -> bool:
	return coop and not coop_host and partner_in


func _coop_send(what: String, args: Array, sure: bool = true) -> void:
	if coop and world.link != null:
		world.link.battle_send(what, args, sure)


# Every frame of a co-op fight, whatever else is going on (paused, a talk open, the fight over).
func _coop_frame(delta: float) -> void:
	if world.link == null or not world.link.together():
		coop_partner_gone()
		return
	if not partner_in:
		return
	# nothing from your partner's game for too long: the fight splits, and you meet up at the next beacon
	# (scripts/net.gd set_apart, which reaches both games if the link still carries anything)
	_coop_quiet += minf(delta, 0.25)
	if result == "" and _coop_quiet > (COOP_QUIET if _coop_heard else COOP_QUIET_START):
		world.link.set_apart("no word from your partner's game for %d seconds of a fight" % int(_coop_quiet))
		coop_partner_gone("split")
		return
	if paused != _coop_paused:
		_coop_paused = paused
		_coop_send("pause", [paused])
	var hold: bool = world.dialogue.active or (world.datapad != null and world.datapad.blocking()) or offer_open
	if hold != _coop_hold:
		_coop_hold = hold
		_coop_send("hold", [hold])
	if result != _coop_result:
		_coop_result = result
		if result == "lost" or result == "fled":
			_coop_send("out", [result])
		elif coop_host and (result == "won" or result == "escaped" or result == "spared" or result == "break"):
			# (two enemy ships: the one it was won on, which a guest's game puts in its globals for the ending)
			_coop_send("result", [result, int(_foe_val(last_foe, "e_hull")), result_text, captured, last_foe])
	_coop_t -= delta
	if _coop_t <= 0.0:
		_coop_t = 0.125
		_coop_send("me", [_coop_my_state()], false)
		if coop_host:
			for k in range(_foe_count()):
				_use_foe(k)
				_coop_send("foe", [_coop_foe_state(), k], false)
			_use_foe(0)
	_coop_send_fx()


# Your ship, for your partner's window: everything _paint_my_window reads.
func _coop_my_state() -> Dictionary:
	var doors: Array = []
	for d in me_ship.get("door_list", []):
		doors.append([bool(d["open"]), float(d["pass"])])
	var flying: Array = []               # your pods on their way over: [how far, the room they're going to]
	for pd in pods_flying:
		if bool(pd["mine"]):
			flying.append([float(pd["t"]), str(pd["room"]), int(pd.get("foe", 0))])
	return {"hull": hull, "hull_max": hull_max, "layers": layers, "uplink": uplink, "sys": sys, "w": weapons,
		"fires": my_fires, "breaches": my_breaches, "air": my_air, "crew": my_crew, "crew_mode": crew_mode, "boardable": boardable, "drone": drone_pos,
		"drone_room": drone_room, "drone_work": drone_work, "doors": doors, "lose_t": lose_t, "jump_t": jump_t,
		"pods": flying, "sd": bool(fight.get("self_defence", false)), "rdrone": repair_drone, "cdrones": _coop_drones()}


# Your laser and ion drones round their ship, for your partner's window: [ship, x, y (its picture), id].
func _coop_drones() -> Array:
	var out: Array = []
	for d in drones_out:
		if float(d["t"]) >= 1.0:
			var at: Vector2 = _drone_spot(d)
			out.append([int(d["foe"]), at.x, at.y, str(d["id"]), float(d.get("turn", 0.0))])
	return out


# The enemy, whole, for a guest's game to show (and to carry on from if the host's ship leaves).
func _coop_foe_state() -> Dictionary:
	var doors: Array = []
	for d in foe.get("door_list", []):
		doors.append([bool(d["open"]), float(d["pass"])])
	var flying: Array = []               # their pods in flight: [how far, from, the room, the ship it's going to]
	for pd in pods_flying:
		if not bool(pd["mine"]):
			flying.append([float(pd["t"]), pd["from"], str(pd["room"]), str(pd.get("side", "me"))])
	return {"hull": e_hull, "layers": e_layers, "jam": e_shield_jam, "sys": e_sys, "w": e_weapons, "crew": e_crew_list,
		"fires": foe_fires, "breaches": foe_breaches, "gas": foe_gas, "air": foe_air, "doors": doors, "flee": e_flee, "asked": surrender_asked,
		"repair": e_room_repair, "pods": flying, "pod_t": e_pod_charge, "out": str(foe_out[foe_at]) if not foes.is_empty() else ""}


func _coop_take_foe(st: Dictionary) -> void:
	if not _mirror() or result != "":
		return
	e_hull = int(st["hull"])
	e_layers = int(st["layers"])
	e_shield_jam = float(st["jam"])
	e_sys = st["sys"]
	e_weapons = st["w"]
	e_crew_list = st["crew"]
	foe_fires = st["fires"]
	foe_breaches = st.get("breaches", {})
	foe_gas = st["gas"]
	foe_air = st["air"]
	e_flee = float(st["flee"])
	surrender_asked = bool(st["asked"])
	e_room_repair = st["repair"]
	var doors: Array = st["doors"]
	var list: Array = foe.get("door_list", [])
	for i in mini(doors.size(), list.size()):
		list[i]["open"] = bool(doors[i][0])
		list[i]["pass"] = float(doors[i][1])
	var standing := 0
	for c in e_crew_list:
		if float(c["hp"]) > 0.0:
			standing += 1
		# which ship one of their crew is on is written from the host's side: "me" there is your partner's ship here
		var on: String = str(c.get("ship", "foe"))
		if on == "me":
			c["ship"] = "partner"
		elif on == "partner":
			c["ship"] = "me"
	e_crew = standing
	e_pod_charge = float(st.get("pod_t", 0.0))
	_foe_pods = st.get("pods", [])
	for ep in _foe_pods:
		ep[3] = "partner" if str(ep[3]) == "me" else "me"
	# two ships: the host's game has this one out of the fight (the last one out comes with the result instead)
	var out: String = str(st.get("out", ""))
	if out != "" and not _foe_gone(foe_at):
		_foe_falls(out)


# Host: what has just happened over the enemy (words, blasts, shield ripples), for the guest's screen. Places go
# across in the enemy picture's own pixels, since each screen fits the ships its own way.
func _coop_send_fx() -> void:
	var out: Array = []                  # over the enemy (the host's game only: it lands everything there)
	var own: Array = []                  # over your own ship, for your partner's window
	var back_me: Transform2D = my_xf.affine_inverse()
	# each enemy ship's picture pixels, and which ship (the last item; two ships, 3 Dec)
	for p in pops:
		if not p.has("told"):
			p["told"] = true
			var at: Vector2 = p["pos"]
			if MY_WIN.has_point(at):
				own.append(["pop", back_me * at, str(p["text"]), p["color"]])
			elif coop_host and not PARTNER_WIN.has_point(at):
				var k: int = _foe_slot_at(at, 24.0)
				if k >= 0:
					out.append(["pop", _foe_back(k) * at, str(p["text"]), p["color"], k])
	for b in blasts:
		if not b.has("told"):
			b["told"] = true
			var impact: String = b.get("impact", "blast")
			# Older peers can still show a regular hull hit. A room ion arc has its own visual message.
			var tag := "ion_arc" if impact == "ion_arc" else "blast"
			if MY_WIN.has_point(b["pos"]):
				own.append([tag, back_me * (b["pos"] as Vector2), impact])
			elif coop_host:
				var k: int = _foe_slot_at(b["pos"], 0.0)
				if k >= 0:
					out.append([tag, _foe_back(k) * (b["pos"] as Vector2), k, impact])
	for h in shield_hits:
		if not h.has("told"):
			h["told"] = true
			if bool(h["mine"]):
				own.append(["shield", back_me * (h["pos"] as Vector2)])
			elif coop_host:
				var k: int = int(h.get("foe", 0))
				out.append(["shield", _foe_back(k) * (h["pos"] as Vector2), k])
	if not out.is_empty():
		_coop_send("fx", [out])
	if not own.is_empty():
		_coop_send("pfx", [own])


# Page -> enemy ship k's picture pixels.
func _foe_back(k: int) -> Transform2D:
	return (_foe_val(k, "foe_xf") as Transform2D).affine_inverse()


# The layout can arrive after a live update or be rebuilt by a second hello.
# Keep the partner's most recent door positions and passage timers in either order.
func _apply_partner_doors() -> void:
	var doors: Array = partner.get("doors", [])
	var list: Array = partner_ship.get("door_list", [])
	for i in mini(doors.size(), list.size()):
		list[i]["open"] = bool(doors[i][0])
		list[i]["pass"] = float(doors[i][1])


# A message from your partner's game (scripts/net.gd).
func coop_got(what: String, args: Array) -> void:
	if not open or not coop:
		return
	_use_foe(0)                      # (a safety net: the first enemy ship is the one in the globals between frames)
	_coop_quiet = 0.0
	_coop_heard = true
	match what:
		"hello":
			if args.size() >= 4 and (str(args[2]) != str(fight.get("enemy", "")) or int(args[3]) != int(fight.get("seed", 0))):
				# your partner's game is in a different fight from this one
				world.link.set_apart("the two games are in different fights (%s here, %s there)" % [str(fight.get("enemy", "")), str(args[2])])
				coop_partner_gone("split")
				return
			var def: Dictionary = args[0]
			partner_ship = ShipData.build(def)
			_apply_partner_doors()
			var inside: String = str(def.get("interior", ""))
			partner_tex = {"ship": _load_tex(str(def.get("art", ""))), "interior": _load_tex(inside),
				"frame": _load_tex(inside.replace("interior", "frame")),
				"broken": _load_tex(inside.replace("interior.png", "interior_broken.png"))}
			if bool(args[1]):
				_coop_send("hello", [fight.get("player_def", ShipData.STARTER), false, str(fight.get("enemy", "")), int(fight.get("seed", 0))])
		"me":
			if not partner_in:
				return
			partner = args[0]
			_apply_partner_doors()
		"foe":
			var k: int = int(args[1]) if args.size() > 1 else 0      # (which of two enemy ships)
			if k < _foe_count():
				_use_foe(k)
				_coop_take_foe(args[0])
				_use_foe(0)
		"volley":
			var gun := int(args[0])
			var k: int = int(args[4]) if args.size() > 4 else 0      # (which of two enemy ships fires it)
			if k < _foe_count():
				_use_foe(k)
			if result == "" and k < _foe_count() and gun >= 0 and gun < e_weapons.size():
				var w: Dictionary = e_weapons[gun]
				w["charge"] = float(args[1])
				# the room of your ship the host's game picked for it, and the room of the host's ship its own
				# copy goes for (drawn here, landed there)
				var mine: String = str(args[2]) if args.size() > 2 else ""
				w["target"] = mine if not _room(me_ship["rooms"], mine).is_empty() else _enemy_pick_room()
				if args.size() > 3:
					_ghost_volley(w, str(args[3]), gun)
				_fire(w, true, gun)
			_use_foe(0)
		"land":
			if _mirror() or result != "":
				return
			var shot: Dictionary = args[0]
			shot["at_player"] = false
			_land(shot)
		"beam":
			var k: int = int(args[6]) if args.size() > 6 else 0      # (which of two enemy ships it crosses)
			if _mirror() or result != "" or k >= _foe_count() or _foe_gone(k):
				return
			_use_foe(k)
			_coop_beam(args)
			_use_foe(0)
		"fx":
			for item in args[0]:
				# which of two enemy ships it's over: the last item (a pop's fifth, a blast's or ripple's third)
				var last: int = 4 if str(item[0]) == "pop" else 2
				var k: int = int(item[last]) if item.size() > last else 0
				if k >= _foe_count():
					k = 0
				var at: Vector2 = (_foe_val(k, "foe_xf") as Transform2D) * (item[1] as Vector2)
				match str(item[0]):
					"pop":
						var words := str(item[2])
						pops.append({"pos": at, "text": words, "t": 0.0, "color": item[3], "told": true})
						if words.begins_with("-"):
							world.sfx("sh_hit", randf_range(0.95, 1.1), -2.0)
						elif words == "Miss":
							world.sfx("sh_miss", randf_range(0.9, 1.1), -6.0)
					"blast", "ion_arc":
						var impact := str(item[3]) if item.size() > 3 else str(item[0])
						blasts.append({"impact": impact, "pos": at, "t": 0.0, "k": absf((_foe_val(k, "foe_xf") as Transform2D).y.y), "told": true})
					"shield":
						shield_hits.append({"mine": false, "foe": k, "pos": at, "t": 0.0, "told": true})
						world.sfx("sh_shield", 1.15, -4.0)
		"sabo":
			# guest: one of its boarders has wrecked a bar of that system (on which of two enemy ships)
			var wrecked := str(args[0])
			var sk: int = int(args[1]) if args.size() > 1 else 0
			if _mirror() or result != "" or sk >= _foe_count() or _foe_gone(sk):
				return
			_use_foe(sk)
			if e_sys.has(wrecked) and int(e_sys[wrecked]["damage"]) < int(e_sys[wrecked]["max"]):
				e_sys[wrecked]["damage"] = int(e_sys[wrecked]["damage"]) + 1
				_clip_power(e_sys)
				_pop(_on_page(false, _room_center(false, _sys_room(wrecked))) + Vector2(0, -10), "Sabotage", GOLD)
				world.sfx("hit", 1.3, -6.0)
			_use_foe(0)
		"ehurt":
			# guest: a hit on one of its rooms caught their boarders in it
			if _mirror() or result != "":
				return
			for e in e_crew_list:
				if float(e["hp"]) > 0.0 and str(e.get("ship", "foe")) == "partner" and str(e["room"]) == str(args[0]):
					e["hp"] = maxf(0.0, float(e["hp"]) - CREW_HIT * int(args[1]))
			_count_crew(_on_page(false, (foe["size"] as Vector2) / 2.0))
		"roomhit":
			# host: that room of the enemy ship has been hit; your boarders in it get caught in it
			var hit_k: int = int(args[2]) if args.size() > 2 else 0      # (which of two enemy ships)
			for mc in my_crew:
				if _standing(mc) and str(mc["ship"]) == "foe" and _foe_of(mc) == hit_k and str(mc["room"]) == str(args[0]):
					mc["hp"] = maxf(0.0, float(mc["hp"]) - CREW_HIT * int(args[1]))
		"aboard":
			_coop_aboard(str(args[0]), str(args[1]), int(args[2]) if args.size() > 2 else 0)
		"pfx":
			# what has just happened over your partner's ship (hits, misses, shields), for their window here
			if partner_ship.is_empty():
				return
			var pxf: Transform2D = _partner_xf()
			for item in args[0]:
				var spot: Vector2 = pxf * (item[1] as Vector2)
				match str(item[0]):
					"pop":
						pops.append({"pos": spot, "text": str(item[2]), "t": 0.0, "color": item[3], "told": true})
					"blast", "ion_arc":
						var impact := str(item[2]) if item.size() > 2 else str(item[0])
						blasts.append({"impact": impact, "pos": spot, "t": 0.0, "k": absf(pxf.y.y), "told": true})
					"shield":
						partner_hits.append({"mine": true, "pos": spot, "t": 0.0, "told": true})
		"shot":
			# your partner's guns have fired at the enemy: drawn here from their ship, landed by the host's game
			var k: int = int(args[4]) if args.size() > 4 else 0      # (at which of two enemy ships)
			if k < _foe_count():
				_use_foe(k)
				_ghost_shots(str(args[0]), "partner", "foe", int(args[1]), str(args[2]), int(args[3]))
				_use_foe(0)
			var gun_kind: String = str(ShipData.WEAPONS.get(str(args[0]), {}).get("type", "laser"))
			var gun_sound: String = {"missile": "sh_missile", "ion": "sh_ion", "flak": "sh_flak", "poison": "sh_dart", "beam": "sh_beam"}.get(gun_kind, "sh_laser")
			world.sfx(gun_sound, randf_range(0.95, 1.05), -9.0)
		"offer":
			match str(args[0]):
				"open":
					# host: they're offering to surrender. The window goes up here too.
					if result == "":
						offer_open = true
						offer_vote = ""
						offer_partner = ""
						world.sfx("hail")
				"vote":
					offer_partner = str(args[1])
					world.sfx("click", 1.5, -8.0)
					_offer_settle()
				"done":
					# host: you both answered the same (its result, if they're let go, comes as "result")
					# ("Offer refused" comes over the enemy with the host's other words, fx)
					offer_open = false
					offer_vote = ""
					offer_partner = ""
		"pause":
			paused = bool(args[0])
			_coop_paused = paused
		"hold":
			partner_hold = bool(args[0])
		"result":
			var k: int = int(args[4]) if args.size() > 4 else 0      # (the enemy ship it was won on)
			if k < _foe_count():
				_use_foe(k)
			_coop_take_result(str(args[0]), int(args[1]), str(args[2]), bool(args[3]))
			_use_foe(0)
		"out":
			coop_partner_gone(str(args[0]))


# Host: a guest's beam crossing a room of the enemy ship in the globals: [room, damage, fire chance, where, breach
# chance, pierce, (which ship)].
func _coop_beam(args: Array) -> void:
	var raw := int(args[1])
	var where: Vector2 = _on_page(false, args[3])
	var held: int = maxi(0, e_layers - (int(args[5]) if args.size() > 5 else 0))
	if held >= maxi(1, raw):
		_pop(where, "Blocked", SHIELD_BLUE)
		shield_hits.append({"mine": false, "foe": foe_at, "pos": _shield_edge(false, where), "t": 0.0})
	else:
		_damage(false, str(args[0]), raw - held, where)
		var fire_pc: int = (100 if bool(args[2]) else 0) if typeof(args[2]) == TYPE_BOOL else int(args[2])
		_roll_effects(false, str(args[0]), fire_pc, int(args[4]) if args.size() > 4 else 0, where)


# Guest: the host's game says how the fight ended.
func _coop_take_result(what: String, hull_left: int, words: String, was_captured: bool) -> void:
	if result != "" or not _mirror():
		return
	_coop_result = what
	e_hull = hull_left
	match what:
		"won":
			if e_hull <= 0:
				_win(true)               # it breaks up here too
				_coop_result = result
			else:
				last_foe = foe_at
				result = "won"
				captured = was_captured
				_end_boarding(false)
				result_text = words
				end_timer = 2.0
				world.sfx("quest")
		"escaped":
			result = "escaped"
			_end_boarding(true)
			result_text = words
			end_timer = 1.6
			world.sfx("sh_fold", 1.2)
		"spared":
			result = "spared"
			_end_boarding(false)
			result_text = words
			end_timer = 1.4
			world.sfx("coin")
		"break":                         # a story break (Ana's fight, 3 Dec): main.gd carries the story on
			result = "break"
			_end_boarding(false)
			result_text = words
			end_timer = 1.0


# Your partner's ship has left the fight (beaten, folded away, or their game has gone). You fight on; a guest's
# game runs the enemy itself from here.
func coop_partner_gone(why: String = "") -> void:
	if not partner_in:
		return
	partner_in = false
	partner_hold = false
	offer_partner = ""               # (an offer still up is yours alone to answer now)
	_coop_boarders_left()
	if result == "":
		if world.link != null and world.link.is_guest():
			world.link.own_pay = true    # the enemy is this game's to run from here, and what it leaves is counted here
		var words: String = {"lost": "Your partner's ship is beaten", "fled": "Your partner has folded away",
			"split": "Lost touch: fight on alone", "solo": "Flying solo: this one's yours"}.get(why, "Your partner has gone")
		_pop(PARTNER_WIN.get_center(), words, GOLD)


# Your partner's ship has left: their crew who were aboard it went with it (they count as down), and a pod of
# theirs on its way there turns back. On a guest's game, which runs the enemy from here, their crew caught in a
# pod the host's game was flying go back to their stations.
func _coop_boarders_left() -> void:
	var lost := false
	for e in e_crew_list:
		if float(e["hp"]) > 0.0 and str(e.get("ship", "foe")) == "partner":
			e["hp"] = 0.0
			e["down_said"] = true
			lost = true
	var keep: Array = []
	for pd in pods_flying:
		if not bool(pd["mine"]) and str(pd.get("side", "me")) == "partner":
			for e in pd["crew"]:
				_coop_back_to_post(e)
		else:
			keep.append(pd)
	pods_flying = keep
	if not coop_host:
		_foe_pods = []
		for e in e_crew_list:
			if float(e["hp"]) > 0.0 and str(e.get("ship", "foe")) == "pod":
				_coop_back_to_post(e)
	if lost and result == "":
		_count_crew(_on_page(false, (foe["size"] as Vector2) / 2.0))


func _coop_back_to_post(e: Dictionary) -> void:
	e["ship"] = "foe"
	e["task"] = "station"
	e["target"] = e["home"]
	e["work"] = 0.0
	_place_in(e, foe, "foe", str(e["home"]), true)


# Host, each tick of a co-op fight: the crew business that involves your partner's ship. Only the host's game can
# settle it, because it runs the enemy and their crew.
# - Your partner's crew trade blows with theirs: their boarders on the enemy ship, and their crew at home against
#   boarders. The harm to the enemy's crew is done here; the harm to your partner's crew is done by their own
#   game, which keeps their health.
# - Their boarders on your partner's ship walk, choke, burn and wreck systems here, from your partner's ship as
#   their game last sent it. Each bar wrecked goes across (aboard sab) and their game takes the damage.
func _coop_crew_tick(delta: float) -> void:
	for k in range(_foe_count()):        # (two ships: each one's crew, with that ship in the globals)
		_use_foe(k)
		_coop_crew_tick_on(delta)
	_use_foe(0)


func _coop_crew_tick_on(delta: float) -> void:
	var downed := false
	for pc in partner.get("crew", []):
		if bool(pc.get("gone", false)) or float(pc.get("hp", 0.0)) <= 0.0 or bool(pc.get("walking", false)):
			continue
		var on: String = str(pc.get("ship", ""))
		var tag: String = "foe" if on == "foe" else ("partner" if on == "me" else "")
		if tag == "" or str(pc.get("room", "")) == "" or (tag == "foe" and _foe_of(pc) != foe_at):
			continue
		for e in e_crew_list:
			if float(e["hp"]) <= 0.0 or bool(e.get("walking", false)) or str(e.get("ship", "foe")) != tag \
					or str(e["room"]) != str(pc["room"]):
				continue
			var home_x: float = SELF_DEFENCE_X if tag == "partner" and bool(partner.get("sd", false)) else 1.0
			e["hp"] = maxf(0.0, float(e["hp"]) - FIGHT_DPS * float(pc.get("fight_x", 1.0)) * home_x * delta)
			e["brawl"] = true
			e["foe_x"] = (pc["pos"] as Vector2).x
			e["foe_pos"] = pc["pos"]
			if float(e["hp"]) <= 0.0:
				downed = true
				if not bool(e.get("down_said", false)):
					e["down_said"] = true
					_pop(_side_page(tag, e["pos"]) + Vector2(0, -10), "Down", Color("ffbeaa"))
			break
	if not partner_ship.is_empty():
		var p_sys: Dictionary = partner.get("sys", {})
		var p_air: Dictionary = partner.get("air", {})
		var p_fires: Dictionary = partner.get("fires", {})
		for e in e_crew_list:
			if float(e["hp"]) <= 0.0 or str(e.get("ship", "foe")) != "partner":
				continue
			_move_person(e, partner_ship, "partner", delta, false)
			var here: String = str(e["room"]) if str(e["room"]) != "" else str(e["last"])
			if float(p_air.get(here, 1.0)) < AIR_THIN:
				e["hp"] = maxf(0.0, float(e["hp"]) - AIR_CHOKE * delta)
			if p_fires.has(here):
				e["hp"] = maxf(0.0, float(e["hp"]) - FIRE_CREW * delta)
			if float(e["hp"]) <= 0.0:
				downed = true
				continue
			if bool(e["walking"]) or str(e["room"]) == "" or bool(e.get("brawl", false)):
				continue
			var sname: String = str(_room(partner_ship["rooms"], str(e["room"])).get("sys", ""))
			if p_sys.has(sname) and int(p_sys[sname]["damage"]) < int(p_sys[sname]["max"]):
				e["work"] = float(e.get("work", 0.0)) + delta
				if float(e["work"]) >= SABOTAGE_TIME:
					e["work"] = 0.0
					_coop_send("aboard", ["sab", str(e["room"])])
			else:
				var next: String = _boarder_target(e, partner_ship, p_sys)
				if next != "" and next != str(e["target"]):
					e["target"] = next
	if downed:
		_count_crew(_on_page(false, (foe["size"] as Vector2) / 2.0))


# Shots your partner's game flies, drawn on this one (ghosts). wid: the weapon; slot: which gun on the firing
# ship; room: the room they're going for on the other ship; count: how many leave, one after another.
func _ghost_shots(wid: String, from_side: String, to_side: String, slot: int, room: String, count: int) -> void:
	if partner_ship.is_empty() or not ShipData.WEAPONS.has(wid):
		return
	var data: Dictionary = ShipData.WEAPONS[wid]
	var from := _shot_origin(_ship_of(from_side), slot, wid, _side_center(from_side, "weapons"))
	var to: Vector2 = _side_center(to_side, room)
	var kind: String = str(data.get("type", "laser"))
	if kind == "beam":
		ghosts.append({"weapon_id": wid, "from_side": from_side, "to_side": to_side, "foe": foe_at, "from": from, "to": to, "t": -0.15, "kind": kind,
			"color": data["color"], "heavy": false, "dir": Vector2.DOWN.rotated(randf_range(-0.6, 0.6)),
			"len": float(data.get("length", 40.0))})
		return
	for i in range(clampi(count, 1, 12)):
		ghosts.append({"weapon_id": wid, "from_side": from_side, "to_side": to_side, "foe": foe_at, "from": from,
			"to": to + Vector2(randf_range(-3, 3), randf_range(-3, 3)), "t": -0.3 * i, "kind": kind,
			"color": data["color"], "heavy": int(data["damage"]) >= 3})


# The enemy's volley at your partner's ship, as it leaves this gun (called before _fire empties it).
func _ghost_volley(w: Dictionary, room: String, slot: int) -> void:
	if room == "" or not ShipData.WEAPONS.has(str(w["id"])):
		return
	var data: Dictionary = ShipData.WEAPONS[w["id"]]
	var volleys: int = maxi(1, _loaded(w, data)) if data.has("stages") else 1
	_ghost_shots(str(w["id"]), "foe", "partner", slot, room, int(data["shots"]) * volleys)


func _move_ghosts(delta: float) -> void:
	if ghosts.is_empty():
		return
	var left: Array = []
	for g in ghosts:
		var beam: bool = str(g["kind"]) == "beam"
		g["t"] = float(g["t"]) + delta / (BEAM_TIME if beam else ShipData.SHOT_TIME)
		if float(g["t"]) < (1.25 if beam else 1.0):
			left.append(g)
	ghosts = left


# Boarding news from your partner's game (see "aboard" in the list of messages above).
func _coop_aboard(what: String, rid: String, k: int = 0) -> void:
	match what:
		"pod":
			world.sfx("sh_pod", 0.85)
			if rid == "me":
				world.sfx("sh_alarm", 1.0, -4.0)
		"boarded":
			var where: Vector2 = _on_page(true, _room_center(true, rid))
			blasts.append({"pos": where, "t": 0.0, "k": _ship_scale(true), "told": true})
			pops.append({"pos": where + Vector2(0, -14), "text": "Boarders!", "t": 0.0, "color": BAD, "told": true})
			world.sfx("hit", 0.8)
		"sab":
			var sname: String = str(_room(me_ship["rooms"], rid).get("sys", ""))
			if result == "" and sys.has(sname) and int(sys[sname]["damage"]) < int(sys[sname]["max"]):
				sys[sname]["damage"] = int(sys[sname]["damage"]) + 1
				_clip_power(sys)
				_pop(_on_page(true, _room_center(true, rid)) + Vector2(0, -10), "Sabotage!", BAD)
				world.sfx("hurt", 1.2, -6.0)
		"theirs":
			if k >= _foe_count():
				return
			_use_foe(k)                  # (which of two enemy ships they boarded)
			var at: Vector2 = _on_page(false, _room_center(false, rid))
			blasts.append({"pos": at, "t": 0.0, "k": _ship_scale(false), "told": true})
			pops.append({"pos": at + Vector2(0, -14), "text": "Partner aboard!", "t": 0.0, "color": GOLD, "told": true})
			world.sfx("hit", 0.8)
			_use_foe(0)


# Your partner's ship, in its window under yours: _paint_my_window, with their ship in your ship's place while it
# paints. Nothing in it can be clicked.
const PARTNER_SWAP := ["MY_WIN", "my_xf", "me_ship", "ship_tex", "interior_tex", "my_frame_tex", "broken_tex", "my_chips",
	"hull", "hull_max", "layers", "uplink", "sys", "weapons", "my_fires", "my_breaches", "my_air", "my_crew", "crew_mode", "crew_sel",
	"drone_pos", "drone_room", "drone_work", "drone_selected", "jump_t", "lose_t", "shake", "shield_hits", "win_label", "repair_drone"]

func _paint_partner_window() -> void:
	var s := screen
	if partner.is_empty() or partner_ship.is_empty() or not partner_in:
		var card := Rect2(PARTNER_WIN.position.x + 4, PARTNER_WIN.position.y + 4, SIDE_COL - 8, 24)
		s.frame(card, Color("e7e3d8"), Color("bdb4a5"), Color("f6f3ea"), Color("d2ccbf"))
		s.text_fit(card.position.x + 5, card.position.y + 2, card.size.x - 10, "PARTNER  %s" % _partner_called().to_upper(), "micro", INK)
		s.text_center(_side_area(PARTNER_WIN).get_center().x, PARTNER_WIN.get_center().y - 4,
				"JOINING THE FIGHT ..." if partner_in else "LEFT THE FIGHT", "micro", ShipScreen.SCOPE_TEXT)
		if partner_in and result == "":
			s.button("solo", Rect2(PARTNER_WIN.position.x + 4.0, PARTNER_WIN.end.y - 19.0, 50, 15), "Fly solo", false, "micro", true)
		_paint_zoom_button(PARTNER_WIN)
		return
	var st: Dictionary = partner
	var theirs := {"MY_WIN": PARTNER_WIN, "my_xf": _partner_xf(), "me_ship": partner_ship,
		"ship_tex": partner_tex.get("ship"), "interior_tex": partner_tex.get("interior"),
		"my_frame_tex": partner_tex.get("frame"), "broken_tex": partner_tex.get("broken"), "my_chips": [],
		"hull": int(st["hull"]), "hull_max": int(st["hull_max"]), "layers": int(st["layers"]), "uplink": bool(st["uplink"]),
		"sys": st["sys"], "weapons": st["w"], "my_fires": st["fires"], "my_breaches": st.get("breaches", {}), "my_air": st["air"], "my_crew": st["crew"],
		"crew_mode": bool(st["crew_mode"]), "crew_sel": -1, "drone_pos": st["drone"], "drone_room": str(st["drone_room"]),
		"drone_work": float(st["drone_work"]), "drone_selected": false, "jump_t": float(st["jump_t"]),
		"lose_t": float(st["lose_t"]), "shake": 0.0, "shield_hits": partner_hits,
		"repair_drone": bool(st.get("rdrone", (st["sys"] as Dictionary).has("drones"))),
		"win_label": "PARTNER    HULL %d/%d  SHIELDS %d" % [int(st["hull"]), int(st["hull_max"]), int(st["layers"])]}
	var mine := {}
	for key in PARTNER_SWAP:
		mine[key] = get(key)
		set(key, theirs[key])
	_painting_partner = true
	_paint_my_window()
	_painting_partner = false
	for key in PARTNER_SWAP:
		set(key, mine[key])
	# Fly solo (Zachary, 30 Nov: a button to leave the co-op run): the fight splits, each ship with its own enemy
	if result == "":
		s.button("solo", Rect2(PARTNER_WIN.position.x + 4.0, PARTNER_WIN.end.y - 19.0, 50, 15), "Fly solo", false, "micro", true)
	_paint_zoom_button(PARTNER_WIN)

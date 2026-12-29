extends Node
# Co-op over the internet, two players (claude/echo-landing-coop.md, step 3, 29 Nov).
#
# How it works:
# - The host plays their own save and opens it (title screen > Co-op > Host). The guest types the host's address
#   (title > Co-op > Join): over Hamachi that's the host's 25.x.x.x address. Port PORT, UDP.
# - The guest's game sends hello with its own id (a number kept in user://coop_id.cfg, so the host remembers who
#   they are). The host saves, then sends its whole save file and the guest's own things (bag, hearts, looks) back.
#   The guest's game writes that to GUEST_SAVE (never touching the guest's own save) and reloads the scene with it.
#   The connection lives on the SceneTree, so it survives the reload; `mode` and `pending` are static for the same
#   reason.
# - While playing, each game sends where its player is ten times a second (_pose), with the host's clock. Shared
#   things are watched and their changes sent: the farm, the chests, the shipping crate, story flags and the credits
#   (as amounts added or taken). Cavern floors are made from the same seed on both games (_floor).
# - Bedtime: each player goes to bed; once both are in bed (or it's 1:00 am) the host ends the day, saves, and sends
#   the save to the guest, who reloads with it. That also puts right anything that drifted during the day (placed
#   furniture and machines are only put right this way for now).
# Each game runs its own copy of the residents (from the same schedules and clock) and of the cave creatures (which
# chase whichever player is nearest; only the player on that screen gets bitten).

const PORT := 24680
const POSE_EVERY := preload("res://scripts/walk_cycle.gd").POSE_INTERVAL
const SYNC_EVERY := 0.25
const BLOCK_EVERY := 3.0
const SCENE_LOAD_MS := 30000
const GUEST_SAVE := "user://coop_join.cfg"
const ID_PATH := "user://coop_id.cfg"
# Track outside soil a tile at a time so two people can work the same clearing.
const SHARED := ["farm", "spring_plots", "outside_plots.east", "outside_plots.tidelight",
	"outside_plots.timber", "outside_plots.upperlake", "chests", "shipping", "story_flags", "machines", "trees_felled",
	"board_state"]        # (25 Dec) what's taken, handed in and done on the notice boards, entry by entry
# The host records shared progress from individual contributions and
# broadcasts the totals. Two whole snapshots can overwrite simultaneous work.
const HOST_TOTALS := ["relic_given", "bundles_due", "bundles_done", "hunt_kills", "tunnel_kills", "home_paper",
	"flat_works", "station_due"]
# Shared progress, sent whole whenever it changes on either game (the last change wins): quests and story, the
# caverns' lift, the Custodians, the museum, station repairs, mail (shared for now), doors. Without these a
# guest's progress was lost each morning, when their game takes the host's save again. (Ships aren't here: each
# player has their own hangar, SHIP_OWN below. Eshu's contracts and his hire board are the station's, so shared.)
const VALUES := ["job_quest", "tunnel_kills", "hunt_kills", "caverns_open", "cav_lift", "cav_deepest", "leviathan_slain",
	"sun_camp", "sun_deepest",
	"repair_stage", "welcomed", "rusk_cask", "relics_found", "museum_gifts", "museum_thanked", "aquarium_fish", "aquarium_thanked", "custodians_found",
	"relic_given", "bundles_due", "bundles_done", "station_fixed", "station_due", "forage_taken", "garden_watered_day",
	"door_locks", "flights", "artie_found_day", "ana_found_day", "said_goodbye",
	"nest_done", "shops.known_recipes", "contracts", "contracts_done", "board_hired",
	# 25 Dec: which notes are on the boards this week (the host puts them up on Monday). 30 Nov: what a player can
	# change at the hotel during the day: rooms open or closed, the guests' lunch, the blueprint.
	# (The hotel's guests, stars and stage change overnight on the host's game and come with the morning's save.)
	"board_quests",
	"hotel.room_open", "hotel.lunch_dish", "hotel.plan",
	# 2 Dec: the hearts between the two players, whether they're partners and the flat they keep. Only the host's
	# game changes it (main.gd bond_add, bond_asked); a guest's game asks (bond_ask below).
	"coop_bond",
	# 3 Dec: Freya's work on the covered fighter is one restoration for both of you (Zachary: "maybe they jsut work
	# on the one to unlock for both"). Either of you pays for a stage; when the last is done it's in both hangars.
	"covered_stage",
	# 3 Dec: each flat's works (home expansion, main.gd flat_works). Each player orders their own flat's; both games
	# draw both flats.
	"flat_works",
	# 4 Dec: the wallpaper in each flat's rooms (main.gd home_paper), so both games draw both flats papered.
	"home_paper"]
# Each player's own hangar (Zachary, 29 Nov: "owned ships and upgrades should be separate, so we can fly our own
# ships no matter the type"): the ships they own and which one flies, its upgrades and augments, its hull, fuel
# and guns, and their crew. (Freya's work on the covered fighter was each player's own until 3 Dec: now VALUES.) The host's are in the save as always; a guest's
# are kept with their own things in the host's save (PlayerState.ship) and put back when they join.
# Each player's own progress (30 Nov; decided 29 Nov: "recipes can be shared, everything else separate"). These
# are plain variables in main.gd, so a guest's game got the host's with every morning's save and lost its own.
# Now a guest's are kept with their own things in the host's save (PlayerState.own) and put back when they join:
# skill experience and perk picks, the gift tastes they've learned, the fish log, who they're married or engaged
# to, the water in their can, and whether S.A.R.A. has explained free flights to them.
# (2 Dec: the mailbox too. Letters are each player's own, as in Stardew and as decided on 29 Nov: main.gd send_mail.)
const SELF_OWN := ["skill_xp", "skill_perks", "gift_known", "fish_caught", "spouse", "wedding_day", "married_day", "spouse_deed",
	"spouse_heard", "date_day", "can_water", "said_run_hint",
	"mail_waiting", "mail_days", "mail_due"]
const OWN_MAIL := ["mail_waiting", "mail_days", "mail_due"]
const SHIP_OWN := ["ship_hull", "fuel", "missiles", "drone_parts", "ship_weapons", "active_ship", "ship_hulls", "ship_loadouts",
	"ships_owned", "ship_ups", "augments", "said_covered", "crew_roster", "crew_taking", "crew_cross",
	"starter_two_guns", "weapon_stock", "space_quests", "space_quests_done", "ship_power", "drone_stock", "ship_drones"]
# (2 Dec: space quest chains are each player's own too, like the hangar: each of you follows your own leads, and on
# a co-op run the host's game marks both players' next steps on the map; main.gd make_run_stops, coop_sync.)
# What a guest whose kept hangar is older than these starts with, rather than a copy of the host's.
const SHIP_FRESH := {"weapon_stock": [], "space_quests": {}, "space_quests_done": [], "ship_power": {}, "drone_stock": [], "ship_drones": {}}
const ACTS := ["tool_action", "show_tool", "swing", "flash", "set_carrying", "show_emote", "set_sitting", "eat", "pickup",
	"put_away_pickup", "scatter", "shutter", "splash", "set_overhead", "aim_blaster"]

signal status(text: String)

# Kept across the guest's scene reloads.
static var mode := ""            # "", "host" or "guest"
static var return_to_title := false
var ending := false
var _desktop := false
var _exit_timeout := 0
static var pending := {}         # guest: the host's save and the guest's own things, to load after the reload
static var farewell := ""        # a toast to show after a reload (the connection dropped)

var world
var chat                         # scripts/coop_chat.gd: chat and who's here (C), made once the world is up
static var told_chat := false    # the "press C" line has been shown this run
static var said: Array = []      # the last lines said: [who, colour, text] (kept across the guest's morning reload)
var _put_off := false            # guest: the host has removed you (the next lost connection is that)
var ready_peers := {}            # host: peer id -> true once their game has loaded the world
var _pose_t := 0.0
var _sync_t := 0.0
var _block_t := 0.0
var _last := {}                  # shared dictionaries as last sent or received: name -> deep copy
var _last_credits := 0
var _last_values := {}           # VALUES as last sent or received: name -> its text (var_to_str)
var _last_pos := Vector2.ZERO    # where your figure was at the last update (to tell whether you're walking)
var _watching := false
var _seated := false             # guest: playing on the host's station (after the reload), not still at the title
var remote_floors := {}          # last shared roll and changes on each visited floor
var _peer_floor := 0             # reliable arrival/departure, independent of motion packets


func _ready() -> void:
	var mp := multiplayer
	if not mp.peer_connected.is_connected(_on_peer_connected):
		mp.peer_connected.connect(_on_peer_connected)
		mp.peer_disconnected.connect(_on_peer_disconnected)
		mp.connected_to_server.connect(_on_connected)
		mp.connection_failed.connect(_on_failed)
		mp.server_disconnected.connect(_on_lost)


func active() -> bool:
	var peer := multiplayer.multiplayer_peer
	return mode != "" and peer != null and not (peer is OfflineMultiplayerPeer) \
		and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


# Back to no connection: closes whatever was open (so its port is free again) and puts Godot's own offline
# peer back.
func _offline() -> void:
	var old := multiplayer.multiplayer_peer
	if old != null and not (old is OfflineMultiplayerPeer):
		old.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	said = []                    # the chat's lines belong to the game that's over


func is_guest() -> bool:
	return mode == "guest"


func is_host() -> bool:
	return mode == "host"


# Someone is here to play with (the host has a guest whose game is loaded, or this is the guest).
func together() -> bool:
	return active() and ((is_guest() and _seated) or (is_host() and not ready_peers.is_empty()))


# ---------------------------------------------------------------- leaving a session

# The last inventory update may still be several seconds away. Use reliable
# messages in order: world changes, private backpack, host save, confirmation.
func end_session(desktop: bool) -> void:
	if ending:
		return
	ending = true
	_desktop = desktop
	if not together():
		_save_and_close()
		return
	_exit_timeout = Time.get_ticks_msec() + 10000
	world._toast("Saving co-op progress…")
	if is_guest():
		_submit_final()
	else:
		_request_final.rpc()


@rpc("authority", "reliable")
func _request_final() -> void:
	if is_guest() and not ending:
		end_session(false)


func _submit_final() -> void:
	if _outstanding > 0:
		return
	_send_changes()
	_final_block.rpc_id(1, _my_block())


@rpc("any_peer", "reliable")
func _final_block(block: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id) or not world.players.has(id):
		return
	world.players[id].from_dict(block)
	var saved: bool = world._save_game() == OK
	_saved.rpc_id(id, saved)
	if not saved:
		_save_failed()


@rpc("authority", "reliable")
func _saved(ok: bool) -> void:
	if not is_guest() or not ending:
		return
	if ok:
		_close_session()
	else:
		_save_failed()


func _save_failed() -> void:
	ending = false
	_exit_timeout = 0
	world._toast("Couldn't save the session. Check your storage and try again.")


func _save_and_close() -> void:
	if not is_guest() and world._save_game() != OK:
		_save_failed()
		return
	_close_session()


func _close_session() -> void:
	ending = true
	_exit_timeout = 0
	mode = ""
	pending = {}
	ready_peers.clear()
	_drop_run()
	_offline.call_deferred()
	if _desktop:
		get_tree().quit.call_deferred()
	else:
		return_to_title = true
		get_tree().reload_current_scene.call_deferred()


# ---------------------------------------------------------------- starting

func start_host() -> String:
	if mode == "host" and active():
		# already hosting in this run (back at the title after a new game): the connection outlives the restart,
		# so carry on with it. Opening the port a second time is what failed before (29 Nov).
		print("[coop] already hosting on port %d" % PORT)
		world.unlock_coop_door()
		return ""
	_offline()
	mode = ""
	var peer := ENetMultiplayerPeer.new()
	# two connections, one guest: a guest whose game crashed can come straight back while the old link times out
	var err := peer.create_server(PORT, 2)
	if err != OK:
		print("[coop] couldn't open port %d: error %d" % [PORT, err])
		return "Couldn't start hosting: port %d is busy. Another copy of Echo Landing is probably still running. Close it (check Task Manager for Godot too), then try again. (Error %d)" % [PORT, err]
	multiplayer.multiplayer_peer = peer
	mode = "host"
	print("[coop] hosting on port %d" % PORT)
	world.unlock_coop_door()
	return ""


# Host: stop hosting (a new game erases the station the guest was on). The port is free again at once, and the
# guest's game goes back to their own station.
func stop_hosting() -> void:
	if mode != "host":
		return
	print("[coop] hosting stopped")
	mode = ""
	ready_peers = {}
	_drop_run()
	_offline()


func start_join(address: String) -> String:
	address = address.strip_edges()
	if address == "":
		return "Type the host's address first."
	_offline()                       # drop an earlier try (or your own hosting) first
	mode = ""
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, PORT)
	if err != OK:
		print("[coop] couldn't start connecting to %s: error %d" % [address, err])
		return "Couldn't start connecting to %s. Check the address. (Error %d)" % [address, err]
	multiplayer.multiplayer_peer = peer
	mode = "guest"
	print("[coop] connecting to %s port %d" % [address, PORT])
	status.emit("Connecting to %s ... (this can take up to half a minute)" % address)
	return ""


# The host's addresses, for the Co-op page: Hamachi's are 25.x.x.x, Tailscale's 100.x.x.x.
static func addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var s := str(a)
		if s.contains(":") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		if s.begins_with("25."):
			out.push_front(s + "  (Hamachi)")
		elif s.begins_with("100."):
			out.append(s + "  (Tailscale)")
		else:
			out.append(s)
	return out


static func my_uuid() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(ID_PATH) == OK and str(cfg.get_value("coop", "id", "")) != "":
		return str(cfg.get_value("coop", "id"))
	var id := "%d%d" % [Time.get_unix_time_from_system(), randi()]
	cfg.set_value("coop", "id", id)
	cfg.save(ID_PATH)
	return id


func _on_connected() -> void:
	print("[coop] connected to the host")
	status.emit("Connected. Loading the host's station ...")
	_hello.rpc_id(1, my_uuid())
	get_tree().create_timer(15.0).timeout.connect(_no_welcome)


# Guest: connected, but the host's station hasn't come after fifteen seconds. Two different versions of the game
# can't talk to each other (Godot refuses when the two games' messages don't match), and this is what that looks
# like. (A very slow link looks the same for a while: the station still loads when it arrives.)
func _no_welcome() -> void:
	if mode == "guest" and pending.is_empty() and not _seated:
		print("[coop] connected, but the host's game didn't answer")
		status.emit("Still waiting for the host's station ... If nothing comes, you're probably on different versions of the game: both download the latest update, then try again.")


func _drop_run() -> void:
	coop_run = false
	run_ready = {}
	votes = {}
	apart = false
	own_pay = false
	run_rings = 0
	_ready_rings = {}
	_vote_fuel = {}


func _on_failed() -> void:
	print("[coop] couldn't reach the host")
	status.emit("Couldn't reach the host. Check the address, that they pressed Start hosting, and that Hamachi is on for you both.")
	mode = ""
	_offline.call_deferred()


func _on_lost() -> void:
	if mode != "guest":
		return
	if ending and _desktop:
		_close_session()
		return
	return_to_title = true
	_drop_run()
	mode = ""
	pending = {}
	farewell = "The host's game has gone. Back to your own station."
	if _put_off:
		farewell = "The host has put you off their station. Back to your own."
	print("[coop] the host has gone")
	_offline.call_deferred()
	get_tree().reload_current_scene.call_deferred()


func _on_peer_connected(_id: int) -> void:
	pass                         # the guest says hello once its end is ready


func _on_peer_disconnected(id: int) -> void:
	_guest_gone(id)


# Host: a guest has left (or a new arrival is taking a stale one's place). Their own things are kept in the save.
func _guest_gone(id: int) -> void:
	if mode != "host" or id == 1 or not world.players.has(id):
		return
	print("[coop] guest %d has left" % id)
	var ps = world.players[id]
	if ps.uuid != "":
		world.coop_saved[ps.uuid] = ps.to_dict()
	world.remove_player(id)
	ready_peers.erase(id)
	reset_floors()
	if ending:
		_save_and_close()
		return
	if coop_run:
		world._toast("You fly on alone.")
	_drop_run()
	if world.battle != null and world.battle.open:
		world.battle.coop_partner_gone()
	world._toast("Your co-op partner has left.")
	world._save_game()
	host_sleep_check()


# ---------------------------------------------------------------- joining

# A guest rebuilding the station can't poll ENet until the new scene is ready.
# On a fast LAN even a six-second load can otherwise look like a lost peer.
func _guest_loading(id: int, loading: bool) -> void:
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if transport == null or not multiplayer.get_peers().has(id):
		return
	var peer := transport.get_peer(id)
	if peer != null and peer.is_active():
		# Zero restores ENet's default for that parameter.
		var grace := SCENE_LOAD_MS if loading else 0
		peer.set_timeout(0, grace, grace)


@rpc("any_peer", "reliable")
func _hello(uuid: String) -> void:
	if mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	print("[coop] guest %d says hello" % id)
	for old in world.players.keys():         # one guest at a time: a new arrival takes a stale one's place
		if int(old) != 1 and int(old) != id:
			_guest_gone(int(old))
			if multiplayer.get_peers().has(int(old)):
				multiplayer.multiplayer_peer.disconnect_peer(int(old))
	var ps = world.add_player(id)
	ps.uuid = uuid
	ps.from_dict(world.coop_saved.get(uuid, {}))
	# Reconcile a restored solo save before sharing the door table.
	# Otherwise a later lock change can re-seal the guest apartment.
	world.unlock_coop_door()
	world._save_game()
	var text := FileAccess.get_file_as_string(world.save_path)
	_watch()                         # from this save on, every change to what's shared is sent once they're in
	_guest_loading(id, true)
	_welcome.rpc_id(id, text, ps.to_dict())


@rpc("authority", "reliable")
func _welcome(save_text: String, block: Dictionary) -> void:
	_reload_with(save_text, block)


# recap: last night's summary as the host's game showed it (main.gd _end_day), shown here once the new morning has
# loaded (main.gd show_day_recap). How many residents you spoke to is your own, counted before the reload.
@rpc("authority", "reliable")
func _morning(save_text: String, block: Dictionary, recap: Dictionary) -> void:
	recap["talked"] = world.talked_today_count()
	# Your mailbox as this game has it, which is newer than the host's copy of it: a letter the host's game sent
	# you as the night's work was done (a mend finished, a wing opened) came after your last word to the host.
	var own: Dictionary = block.get("own", {})
	if own.has("skill_xp"):
		for what in OWN_MAIL:
			own[what] = world.get(what)
		block["own"] = own
	_reload_with(save_text, block, recap)


func _reload_with(save_text: String, block: Dictionary, recap: Dictionary = {}) -> void:
	print("[coop] got the host's station (%d characters)" % save_text.length())
	var f := FileAccess.open(GUEST_SAVE, FileAccess.WRITE)
	if f == null:
		status.emit("Couldn't write the co-op save.")
		return
	f.store_string(save_text)
	f.close()
	pending = {"block": block, "recap": recap}
	get_tree().reload_current_scene.call_deferred()


# Guest: the scene has reloaded with the host's save. The save's player is the host; take the guest's own seat.
func guest_pending() -> bool:
	return mode == "guest" and not pending.is_empty()


func take_guest_seat() -> void:
	var host_ps = world.me
	# Before switching to the guest's gear, include the host's equipped top
	# in the avatar look, just as send_look() does after a wardrobe change.
	host_ps.set_remote_look(world.worn_look())
	host_ps.id = 1
	var g = world.add_player(multiplayer.get_unique_id())
	g.from_dict(pending.get("block", {}))
	if not g.events_seen.has("prologue"):
		g.events_seen.append("prologue")         # the station is past its first morning
	if g.items.is_empty():                       # a new guest: the basic hoe, can and laser
		g.items = {"hoe": 1, "watering_can": 1, "laser": 1}
	world.players = {1: host_ps, g.id: g}
	world.me = g
	world.actor = g
	world.harvest_drops.restore(world, g.own.get("harvest_drops", []))
	if world.shops != null:
		world.shops.wearing = (g.wearing as Dictionary).duplicate()      # your gear, not the host's
		if not g.worn_apart:
			world.shops.take_worn_from_bag()
			g.worn_apart = true
	# your own hangar as you left it, not the host's. A guest who has no hangar here yet (new, or from before
	# hangars were each player's own) starts with the first fighter, as the host did.
	if (g.ship as Dictionary).has("ships_owned"):
		world.starter_two_guns = false       # (a hangar kept from before the second gun gets it now: check_hangar)
		for what in SHIP_OWN:
			if (g.ship as Dictionary).has(what):
				world.set(what, g.ship[what])
			elif SHIP_FRESH.has(what):
				world.set(what, SHIP_FRESH[what].duplicate())
		world.check_hangar()
	else:
		world.fresh_hangar()
	# your own progress, not the host's: skills, gift tastes, the fish log, who you married (SELF_OWN). A guest
	# with none kept here yet (new, or from before these were each player's own) starts from nothing.
	if (g.own as Dictionary).has("skill_xp"):
		for what in SELF_OWN:
			if (g.own as Dictionary).has(what):
				world.set(what, g.own[what])
		world.set_own_flags(g.own.get("own_flags", []))
	else:
		world.fresh_progress()
	world._sync_slots()
	world._make_avatar(host_ps)
	world.season_news = str((pending.get("recap", {}) as Dictionary).get("season_news", ""))     # (guest_morning says it)
	world.unlock_coop_door()


# Guest: everything is set up; tell the host, and start watching the shared things.
func guest_ready() -> void:
	_seated = true
	_watch()
	_ready_now.rpc_id(1, world.worn_look())      # (11 Dec: with your outfit on)
	world.guest_morning()                # the post: a guest's game brings its own (the host's did, overnight)


@rpc("any_peer", "reliable")
func _ready_now(look: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != "host" or not world.players.has(id):
		return
	_guest_loading(id, false)
	ready_peers[id] = true
	print("[coop] guest %d is in" % id)
	_set_look(id, look)
	_day_so_far.rpc_id(id, world.static_node_hits(), world.static_enemy_hp())
	# Someone could have moved a chest or picked up a stack between the
	# welcome snapshot and the guest finishing the scene load.
	_worksites_now.rpc_id(id, world.placed, world.spills.goods)
	# A guest can join while the host is already on a solo floor.
	if world.cav_floors.has(world.me.cav_floor):
		floor_changed(world.cav_floors[world.me.cav_floor])
	world._toast("Your co-op partner has arrived.")


# A new look from the character screen.
func send_look() -> void:
	if together():
		for id in _others():
			_look.rpc_id(id, world.worn_look())


@rpc("any_peer", "reliable")
func _look(look: Dictionary) -> void:
	_set_look(multiplayer.get_remote_sender_id(), look)


func _set_look(id: int, look: Dictionary) -> void:
	if not world.players.has(id):
		return
	var ps = world.players[id]
	ps.set_remote_look(look)
	world._make_avatar(ps)


func _others() -> Array:
	if mode == "guest":
		return [1]
	return ready_peers.keys()


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if ending:
		if _exit_timeout > 0 and Time.get_ticks_msec() >= _exit_timeout:
			ending = false
			_exit_timeout = 0
			world._toast("No reply from your partner. Check the connection and try again.")
		return
	_chat_up()
	if not together() or world == null:
		return
	_pose_t -= delta
	if _pose_t <= 0.000001:
		# Carry frame rounding into the next interval without sending a
		# burst of samples after a scene load.
		_pose_t = POSE_EVERY + maxf(-POSE_EVERY * 0.5, _pose_t)
		var me = world.me
		var here: Vector2 = world.player.position
		var moving: bool = world.player.is_walking() and here.distance_to(_last_pos) > 0.3
		_last_pos = here
		for id in _others():
			_pose.rpc_id(id, world.current_area, here, int(world.player._dir), moving, me.busy or me.sleeping,
				int(me.cav_floor), int(world.day), float(world.minutes),
				world.cutscene != null and world.cutscene.running)
		if mode == "host":
			_send_enemy_places()
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = SYNC_EVERY
		_send_changes()
	if coop_run:
		_cursor_t -= delta
		if _cursor_t <= 0.0:
			_cursor_t = POSE_EVERY
			var scr = world.coop_screen()
			if scr != null:
				for id in _others():
					_cursor.rpc_id(id, scr.mouse)
	if mode == "guest" and offering_pending.is_empty() and repair_pending == "":
		_block_t -= delta
		if _block_t <= 0.0:
			_block_t = BLOCK_EVERY
			_block.rpc_id(1, _my_block())


# Small ten-Hz position samples have their own ordered stream. ENet
# can drop the first seconds of unreliable motion during a heavy join.
# Keep the steps independent of inventory, terrain and save transfers.
@rpc("any_peer", "call_remote", "reliable", 1)
# scene: a scene is playing on their game. A scene is each player's own, as in Stardew: your partner isn't in yours
# and you aren't in theirs (main.gd _place_others), so nobody walks through anybody.
func _pose(area: String, pos: Vector2, dir: int, moving: bool, busy: bool, cav: int, day: int, minutes: float,
		scene: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not world.players.has(id):
		return
	var ps = world.players[id]
	ps.area = area
	ps.pos = pos
	ps.dir = dir
	ps.moving = moving
	ps.busy = busy
	ps.remote_cav = cav
	if scene != bool(ps.in_scene):
		ps.in_scene = scene
		world.partner_scene(id, scene)
	if mode == "guest" and id == 1 and day == int(world.day):
		world.minutes = minutes              # the host's clock is the station's clock


@rpc("any_peer", "reliable")
func _block(block: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == "host" and world.players.has(id):
		world.players[id].from_dict(block)


# ---------------------------------------------------------------- shared things

func _watch() -> void:
	_watching = true
	_last_credits = int(world.credits)
	for what in SHARED:
		_last[what] = (_shared(what) as Dictionary).duplicate(true)
	for what in VALUES:
		_last_values[what] = var_to_str(_shared(what))


# A shared value by name ("shops.known_recipes" is the shops' own, "hotel.plan" the hotel's).
func _shared(what: String) -> Variant:
	if what.contains("."):
		var holder = world.get(what.get_slice(".", 0))
		return holder.get(what.get_slice(".", 1)) if holder != null else null
	return world.get(what)


func _send_changes() -> void:
	if not _watching:
		return
	var c := int(world.credits)
	if c != _last_credits:
		for id in _others():
			_credits.rpc_id(id, c - _last_credits)
		_last_credits = c
	for what in SHARED:
		var now: Dictionary = _shared(what)
		var was: Dictionary = _last.get(what, {})
		var changed := {}
		var removed: Array = []
		for k in now:
			if what == "story_flags" and world.is_own_flag(str(k)):
				continue                     # a perk or a keepsake a resident gave you: yours, not the station's
			if not was.has(k) or str(was[k]) != str(now[k]):
				changed[k] = now[k]
		for k in was:
			if not now.has(k) and not (what == "story_flags" and world.is_own_flag(str(k))):
				removed.append(k)
		if changed.is_empty() and removed.is_empty():
			continue
		for id in _others():
			_changes.rpc_id(id, what, changed, removed)
		_last[what] = now.duplicate(true)
	for what in VALUES:
		if is_guest() and what in HOST_TOTALS:
			continue
		var value: Variant = _shared(what)
		var text := var_to_str(value)
		if text != str(_last_values.get(what, "")):
			_last_values[what] = text
			for id in _others():
				_value.rpc_id(id, what, value)


@rpc("any_peer", "reliable")
func _credits(delta: int) -> void:
	world.credits += delta
	_last_credits += delta
	world.partner_money(multiplayer.get_remote_sender_id(), delta)      # on tonight's summary, under their name


@rpc("any_peer", "reliable")
func _value(what: String, value: Variant) -> void:
	if not VALUES.has(what):
		return
	if is_host() and what in HOST_TOTALS:
		return   # Never replace the station's totals with a guest snapshot.
	if what == "tunnel_kills" and world.tunnel_kills < world.TUNNEL_GOAL and int(value) >= world.TUNNEL_GOAL:
		world._tunnels_cleared()
	if what == "custodians_found" and value is Array:
		var discoveries: int = value.size()
		for cid in world.custodians_found:
			if not value.has(cid):
				value.append(cid)
		if value.size() > discoveries:
			# Echo the union if we found different crystals at the same time.
			for id in _others():
				_value.rpc_id(id, what, value)
	if what.contains("."):
		var holder = world.get(what.get_slice(".", 0))
		if holder != null:
			holder.set(what.get_slice(".", 1), value)
	else:
		world.set(what, value)
	_last_values[what] = var_to_str(_shared(what))
	world.shared_value_set(what)


@rpc("any_peer", "reliable")
func _changes(what: String, changed: Dictionary, removed: Array) -> void:
	if not SHARED.has(what):
		return
	var d: Dictionary = _shared(what)
	# Only acknowledge the entries the sender actually changed. Replacing
	# this whole snapshot can swallow a local edit to a different machine.
	if not _last.has(what):
		_last[what] = {}
	for k in changed:
		d[k] = changed[k]
		_last[what][k] = changed[k].duplicate(true) if changed[k] is Dictionary or changed[k] is Array else changed[k]
	for k in removed:
		d.erase(k)
		_last[what].erase(k)
	if what == "chests" and (changed.has(world.open_chest) or removed.has(world.open_chest)):
		world.Stock.refresh(world, world.open_chest)
	if what in ["farm", "spring_plots"]:
		world.sync_fields("agri" if what == "farm" else "springfarm")
	elif what.begins_with("outside_plots."):
		world.sync_fields(what.get_slice(".", 1))
	if what == "story_flags" and (changed.has("spring_farm_open") or removed.has("spring_farm_open")):
		world.wellspring.sync_gate(world)
	if what == "trees_felled":
		world.trees_changed()                # a tree your partner felled is a stump here too
	if what == "story_flags":
		world.flags_from_partner(changed)    # (the resident you're seeing has married your partner)
		world.flats_from_partner(changed, removed)    # (a marriage or a parting changes a flat: home expansion)
	if what == "story_flags" and world.wing_sealed and changed.has("hotel_wing"):
		world._sync_hotel_wing()             # your partner's bundle unsealed the hotel's east wing (30 Nov)
	if what == "story_flags" and changed.has("kiosks"):
		world._sync_kiosks()                 # your partner's bundle lit the Spaceport kiosks (11 Dec)
	if what == "machines":                   # a furnace you built at home lights or goes out with what's in it
		for k in changed:
			world._furnace_look(str(k))
		for k in removed:
			world._furnace_look(str(k))


# ---------------------------------------------------------------- cavern floors

# A session has one host and one guest. Both know the guest ID even
# before the first floor packet. The pair gets a fresh set each morning.
func expedition_seed(n: int) -> int:
	var guest_id: int = multiplayer.get_unique_id() if is_guest() else int(ready_peers.keys()[0])
	var previous: Dictionary = remote_floors.get(n, {})
	return hash([guest_id, int(world.day), n, int(previous.get("seed", -1))])


func expedition_layout(n: int, layouts: Array) -> String:
	# Shuffle once per band without consuming the gameplay RNG. Going down
	# adjacent floors never repeats a map, even when players arrived separately.
	var rng := RandomNumberGenerator.new()
	rng.seed = expedition_seed(0) ^ hash(layouts[0])
	var order := layouts.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	# Keep odd/even floors distinct on return trips. Stepping out together
	# and coming back changes both the layout and the contents.
	var last := order.find(remote_floors.get(n, {}).get("key", ""))
	var index := n if last < 0 else last + 2
	return str(order[index % order.size()])


# The other player's floor n, if they're on it now ({} if not): its map and seed, so this game makes the same floor.
func partner_floor(n: int) -> Dictionary:
	return remote_floors.get(n, {}) if together() and _peer_floor == n else {}


func reset_floors() -> void:
	remote_floors.clear()
	_peer_floor = 0


func leave_floor(n: int) -> void:
	if together():
		_left_floor.rpc(n)


@rpc("any_peer", "reliable")
func _left_floor(n: int) -> void:
	if n == _peer_floor:
		_peer_floor = 0


func floor_changed(rec: Dictionary) -> void:
	if not together():
		return
	# (kept here too, so if you climb out and back while your partner is still down there, you get the floor as
	# you both left it, your own cuts included)
	remote_floors[int(rec["n"])] = {"key": str(rec["key"]), "seed": int(rec["seed"]), "broken": rec["broken"].duplicate(),
		"shaft_at": rec["shaft_at"], "dead": rec["dead"].duplicate(), "hits": rec["hits"].duplicate(),
		"reserved": rec.get("reserved", {})}
	for id in _others():
		_floor.rpc_id(id, int(rec["n"]), str(rec["key"]), int(rec["seed"]), rec["broken"], rec["shaft_at"], rec["dead"], rec["hits"], rec.get("reserved", {}))


@rpc("any_peer", "reliable")
func _floor(n: int, key: String, floor_seed: int, broken: Array, shaft_at: Vector2i, dead: Array, hits: Dictionary, reserved := {}) -> void:
	var info := {"key": key, "seed": floor_seed, "broken": broken, "shaft_at": shaft_at, "dead": dead, "hits": hits, "reserved": reserved}
	_peer_floor = n
	var local: Dictionary = world.cav_floors.get(n, {})
	if not local.is_empty() and (local.seed != floor_seed or local.key != key):
		# Crossing on the ladder as a floor empties, or joining an existing
		# solo floor. Never apply one layout's changes to the other layout.
		if is_host():
			floor_changed(local)
			return
		remote_floors[n] = info
		world._enter_cavern(n)
		return
	remote_floors[n] = info
	world.apply_partner_floor(n, info)


# Guest: your own things as they stand, for the host to keep (what you wear lives in the shops' script).
func _my_block() -> Dictionary:
	if world.shops != null:
		world.me.wearing = (world.shops.wearing as Dictionary).duplicate()
	var ship := {}
	for what in SHIP_OWN:
		ship[what] = world.get(what)
	world.me.ship = ship
	var own := {}
	for what in SELF_OWN:
		own[what] = world.get(what)
	own["own_flags"] = world.own_flags()         # the perks and keepsakes residents have given you
	own["harvest_drops"] = world.harvest_drops.snapshot()
	world.me.own = own
	return world.me.to_dict()


# ---------------------------------------------------------------- bedtime

# Called when this game's player gets into bed (main.gd _try_sleep).
func going_to_bed() -> void:
	world.me.sleeping = true
	if mode == "guest":
		if _outstanding == 0:
			_send_changes()          # anything just changed reaches the host before the day can end
			_sleeping.rpc_id(1, _my_block(), int(world.day))
		world._toast("Waiting for your partner to go to bed ...")
	else:
		if not host_sleep_check():
			world._toast("Waiting for your partner to go to bed ...")


@rpc("any_peer", "reliable")
func _sleeping(block: Dictionary, night: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != "host" or not ready_peers.has(id) or night != int(world.day) or not world.players.has(id) or world.players[id].sleeping:
		return
	world.players[id].from_dict(block)
	world.players[id].sleeping = true
	if not host_sleep_check():
		world._toast("Your partner has gone to bed.")


# A connected guest still counts during scene loads, when ready_peers is empty.
func crew_asleep() -> bool:
	if mode != "host" or world.players.size() < 2:
		return true
	for ps in world.players.values():
		if not ps.sleeping:
			return false
	return true


func host_sleep_check() -> bool:
	if mode != "host" or not world.me.sleeping or not crew_asleep():
		return false
	world._end_day()
	return true


# Host: the day has ended (in bed, or passed out at 1:00 am) and been saved. Send each guest the new morning.
func after_day_end(recap: Dictionary = {}) -> void:
	for id in world.players:
		world.players[id].sleeping = false
	if mode != "host":
		return
	world._save_game()               # exactly as things stand now, so the watch below starts from what's sent
	var text := FileAccess.get_file_as_string(world.save_path)
	for id in ready_peers.keys():
		if world.players.has(id):
			ready_peers.erase(id)             # until their game has reloaded with the new morning
			_guest_loading(id, true)
			_morning.rpc_id(id, text, world.players[id].to_dict(), recap.merged({"season_news": world.season_news}))
	_watch()


# ---------------------------------------------------------------- co-op ship runs (29 Nov)
# Zachary: at launch control in multiplayer you either fly solo or ready up for a co-op run ("0/2 ready"); once
# both are ready, both ships go out. On the jump map and in events, clicking votes instead of choosing: you see
# your partner's pointer and what they voted for, and it happens once you both vote the same, as in the FTL co-op
# mod. Each game runs the stops from the same stops and seed, and fights are fought together (ship_battle.gd).
# Each player flies their own ship, so:
# - the run goes as far out as the smaller of the two tanks reaches (run_rings);
# - each ship burns its own fuel. A ship with none left rides its partner's fold wake; when neither has any,
#   folding home is all that's left;
# - if the two games come apart (a fight each on your own, see ship_battle.gd), `apart` is set, and the next stop
#   you both vote for puts it right: the host's map and where the ships are go out with the act (_act's sync).

const PARTNER_COLOUR := Color("3aa7c9")
var partner_colour := PARTNER_COLOUR    # (for the map and event window to read)

var run_ready := {}              # peer id -> true: waiting at launch control for a co-op run
var coop_run := false            # out on a co-op run with your partner now
var votes := {}                  # peer id -> what they clicked: "stop/3", "fold", "choice/1"
var partner_cursor := Vector2(-99, -99)    # the partner's pointer on the shared screen, in page pixels
var _cursor_t := 0.0
var run_rings := 0               # rings open on this co-op run (0: not on one)
var apart := false               # the two games have come apart on this run; put right at the next stop you both pick
var own_pay := false             # guest: the host's ship left this fight, so what yours salvages is counted on your game
var _ready_rings := {}           # host: peer id -> how far out that player's ship reaches (sent as they ready up)
var _vote_fuel := {}             # host: peer id -> the fuel that ship had when it voted


func set_run_ready(on: bool) -> void:
	if together():
		_run_ready.rpc(multiplayer.get_unique_id(), on, int(world.own_rings()))


func am_ready() -> bool:
	return run_ready.has(multiplayer.get_unique_id())


@rpc("any_peer", "call_local", "reliable")
func _run_ready(id: int, on: bool, rings: int) -> void:
	if on:
		run_ready[id] = true
		_ready_rings[id] = rings
	else:
		run_ready.erase(id)
		_ready_rings.erase(id)
	world._toast("Co-op run: %d/2 ready" % run_ready.size())
	if mode == "host" and run_ready.size() >= 2 and int(world.flights) < 2:
		# the story's first two flights, flown together (3 Dec; Zachary: "since they introduce new villigers i think
		# we have to make them co op"): the first flight's locked route, or Ana's ambush (main.gd coop_story_flight)
		_story_begin.rpc(int(world.flights), randi())
		return
	if mode == "host" and run_ready.size() >= 2:
		var reach := 5                   # as far out as the smaller tank reaches
		for id2 in run_ready:
			reach = mini(reach, int(_ready_rings.get(id2, 5)))
		var stops: Array = world.make_run_stops(reach)
		_run_begin.rpc(stops, randi(), reach)


@rpc("authority", "call_local", "reliable")
func _run_begin(stops: Array, run_seed: int, rings: int) -> void:
	run_ready = {}
	_ready_rings = {}
	votes = {}
	_vote_fuel = {}
	apart = false
	own_pay = false
	coop_run = true
	run_rings = rings
	partner_cursor = Vector2(-99, -99)
	world.open_run(stops, run_seed)
	world._toast("Co-op run! Click a stop to vote for it; you jump once you both pick the same one.")
	if int(world.own_rings()) > rings:
		world._toast("Rings 1 to %d are open: as far as your partner's tank reaches." % rings)


@rpc("authority", "call_local", "reliable")
func _story_begin(which: int, run_seed: int) -> void:
	run_ready = {}
	_ready_rings = {}
	votes = {}
	_vote_fuel = {}
	apart = false
	own_pay = false
	coop_run = true
	run_rings = 1
	partner_cursor = Vector2(-99, -99)
	world.run_rng.seed = run_seed
	world.coop_story_flight(which)


func vote(what: String) -> void:
	_vote.rpc(multiplayer.get_unique_id(), what, int(world.fuel))


@rpc("any_peer", "call_local", "reliable")
func _vote(id: int, what: String, fuel_left: int) -> void:
	if not coop_run:
		return
	if id != multiplayer.get_unique_id() and not apart and world.coop_vote_odd(what):
		# they voted on something this game isn't showing: the two games met different things here
		set_apart("your partner voted \"%s\", which doesn't fit what this game is showing" % what)
		return
	if apart and what.begins_with("choice/"):
		return                       # (apart: an event's choices are each player's own)
	votes[id] = what
	_vote_fuel[id] = fuel_left
	if id != multiplayer.get_unique_id():
		world.sfx("click", 1.5, -8.0)
		if what == "fold":
			world._toast("Your partner wants to fold home.")
	if mode != "host" or votes.size() < 2:
		return
	for v in votes.values():
		if str(v) != what:
			return
	if what.begins_with("stop/"):
		var any_fuel := false
		for f in _vote_fuel.values():
			if int(f) > 0:
				any_fuel = true
		if not any_fuel:
			_no_fuel.rpc()
			return
		# the host's map and where the ships are go with it: whatever happened to either game since the last
		# stop, both jump from the same place to the same place
		_act.rpc(what, randi(), world.coop_sync())
	else:
		_act.rpc(what, randi(), {})


@rpc("authority", "call_local", "reliable")
func _no_fuel() -> void:
	votes = {}
	_vote_fuel = {}
	world.sfx("deny")
	world._toast("Neither ship has any fuel left. Fold home.")


# (act_seed: both games roll what happens next from the same number, whatever each rolled before. sync: with a
# jump, the host's stops, the stop the ships are at and the events already met, main.gd coop_sync)
@rpc("authority", "call_local", "reliable")
func _act(what: String, act_seed: int, sync: Dictionary) -> void:
	votes = {}
	_vote_fuel = {}
	if what == "fold":
		coop_run = false
	world.coop_act(what, act_seed, sync)


# Together on a co-op run: an event's choices are voted on. (A stop to jump to and folding home are always voted
# on, apart or not: that is how you meet up again.)
func voting() -> bool:
	return coop_run and not apart


# The two games have come apart on this run: a fight where one stopped hearing from the other, or one met
# something at a stop that the other didn't. Zachary, 29 Nov: "if there is a problem then we fight on our own and
# resync at the next beacon". From here each ship flies on alone: its fights are its own, an event's choices are
# its own to make, and what it earns is counted on its own game. The next stop you both vote for puts it right
# (_act's sync, main.gd coop_resync).
func set_apart(why: String) -> void:
	if coop_run and not apart:
		_apart.rpc(why)


@rpc("any_peer", "call_local", "reliable")
func _apart(why: String) -> void:
	if not coop_run or apart:
		return
	apart = true
	votes = {}
	_vote_fuel = {}
	print("[coop] the run has come apart: %s" % why)
	world._toast("You and your partner have come apart. Carry on alone: you meet up at the next stop you both pick.")
	world.coop_went_apart()


# The Fly solo button (main.gd ask_fly_solo; Zachary, 30 Nov): the co-op run becomes two runs. Each ship flies on
# alone from where it is, with no more votes; a fight you share splits, each ship with its own copy of the enemy.
# It's the way out of anything that leaves you waiting on your partner.
func go_solo() -> void:
	if coop_run:
		_solo.rpc()


@rpc("any_peer", "call_local", "reliable")
func _solo() -> void:
	if not coop_run:
		return
	var from: int = multiplayer.get_remote_sender_id()
	var mine: bool = from == 0 or from == multiplayer.get_unique_id()
	_drop_run()
	print("[coop] the co-op run is two solo runs now")
	world._toast("You fly on alone." if mine else "Your partner has chosen to fly solo. You fly on alone.")
	world.coop_went_apart("solo")


# Guest: home from a run during which the station's clock stood still. The host keeps the clock: it goes to 8 pm
# there, as it does in a game alone (main.gd _home_at_eight).
func clock_to_eight() -> void:
	if mode == "guest" and active():
		_eight.rpc_id(1)


@rpc("any_peer", "reliable")
func _eight() -> void:
	if mode == "host":
		world.home_clock()


func my_vote() -> String:
	return str(votes.get(multiplayer.get_unique_id(), ""))


func partner_vote() -> String:
	for id in votes:
		if int(id) != multiplayer.get_unique_id():
			return str(votes[id])
	return ""


# This game's ship has left the run (folded home, or beaten): the partner flies on alone.
func leave_run() -> void:
	if not coop_run:
		return
	_drop_run()
	for id in _others():
		_run_left.rpc_id(id)


@rpc("any_peer", "reliable")
func _run_left() -> void:
	if coop_run:
		_drop_run()
		world._toast("Your partner's ship has gone home. You fly on alone.")


@rpc("any_peer", "unreliable_ordered")
func _cursor(pos: Vector2) -> void:
	partner_cursor = pos


# The partner's pointer and their vote marker, drawn by the jump map and the event window: a small diamond (no
# circles) with a P2 tag.
func draw_cursor(scr) -> void:
	if not coop_run or partner_cursor.x < -50.0:
		return
	var p: Vector2 = partner_cursor
	scr.line(p + Vector2(0, -5), p + Vector2(5, 0), PARTNER_COLOUR, 2.0)
	scr.line(p + Vector2(5, 0), p + Vector2(0, 5), PARTNER_COLOUR, 2.0)
	scr.line(p + Vector2(0, 5), p + Vector2(-5, 0), PARTNER_COLOUR, 2.0)
	scr.line(p + Vector2(-5, 0), p + Vector2(0, -5), PARTNER_COLOUR, 2.0)
	scr.text(p.x + 7, p.y + 2, "P2", "micro", PARTNER_COLOUR)


# Ctrl+F7 on either game (main.gd debug_free_flights): the other game skips ahead too.
func send_free_flights() -> void:
	for id in _others():
		_free_flights.rpc_id(id)


@rpc("any_peer", "reliable")
func _free_flights() -> void:
	world.debug_free_flights(false)


# ---------------------------------------------------------------- what your partner's figure does

# Your figure used a tool, swung, ate, sat ... (main.gd player_did): your partner's copy of you does the same.
func send_act(what: String, args: Array, dir: int) -> void:
	if not together():
		return
	for id in _others():
		if what == "laser":
			_laser.rpc_id(id, args[0], int(args[1]), str(args[2]))
		else:
			_did.rpc_id(id, what, args, dir)


@rpc("any_peer", "reliable")
func _did(what: String, args: Array, dir: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if ACTS.has(what) and world.players.has(id):
		world.partner_did(world.players[id], what, args, dir)


@rpc("any_peer", "unreliable")
func _laser(target: Vector2, icon: int, tool_id: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if world.players.has(id) and world.players[id].avatar != null:
		world.players[id].avatar.remote_laser(target, icon, tool_id)


# ---------------------------------------------------------------- handing things over (main.gd _hand_to, 30 Nov)

# What you're holding goes to your partner. It has already left your pack; if theirs has no room, it comes back.
# A guest's pack is kept in the host's save from what the guest sends every few seconds, so a guest sends it at
# once after giving or getting something: a day that ends in between can't lose it or make two of it.
func send_gift(to_id: int, item: String, n: int) -> void:
	_gift.rpc_id(to_id, item, n)
	if mode == "guest":
		_block.rpc_id(1, _my_block())


@rpc("any_peer", "reliable")
func _gift(item: String, n: int) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not world.players.has(from):
		return
	if not world.take_gift(from, item, n):
		_gift_back.rpc_id(from, item, n)
	elif mode == "guest":
		_block.rpc_id(1, _my_block())


@rpc("any_peer", "reliable")
func _gift_back(item: String, n: int) -> void:
	world.gift_came_back(multiplayer.get_remote_sender_id(), item, n)
	if mode == "guest":
		_block.rpc_id(1, _my_block())


# ---------------------------------------------------------------- festivals (main.gd festival_main_from, 30 Nov)

# Where you are with today's festival and what you put in its pot, whenever either changes (main.gd _fest_tell):
# the pot is one pot, judged on what everyone there put in.
func festival_mine(state: String, pot: String) -> void:
	for id in _others():
		_fest_mine.rpc_id(id, state, pot)


@rpc("any_peer", "reliable")
func _fest_mine(state: String, pot: String) -> void:
	world.partner_fest[multiplayer.get_remote_sender_id()] = [state, pot]


# One of you asked the host of today's festival to start its main event: it starts on both games.
func festival_main(id: String) -> void:
	_fest_main.rpc(id)


@rpc("any_peer", "call_local", "reliable")
func _fest_main(id: String) -> void:
	var from := multiplayer.get_remote_sender_id()
	world.festival_main_from(id, from == multiplayer.get_unique_id(), from)


# ---------------------------------------------------------------- chat and who's here (scripts/coop_chat.gd, 2 Dec)

func chatting() -> bool:
	return chat != null and chat.typing


func _chat_up() -> void:
	if chat == null and world != null:
		chat = load("res://scripts/coop_chat.gd").new()
		chat.setup(world, self)
		add_child(chat)
		for line in said:
			chat.say(str(line[0]), line[1], str(line[2]), false)
	if chat != null and together() and not told_chat:
		told_chat = true
		world._toast("Press C to chat, and to see where your partner is.")


func send_chat(text: String) -> void:
	text = text.strip_edges().left(160)
	if text != "" and together():
		_chat.rpc(text)


@rpc("any_peer", "call_local", "reliable")
func _chat(text: String) -> void:
	if chat == null:
		return
	var id := multiplayer.get_remote_sender_id()
	var mine: bool = id == multiplayer.get_unique_id()
	var line := ["You" if mine else world._player_called(id), Color("69877d") if mine else partner_colour, text.left(160)]
	said.append(line)
	while said.size() > 8:
		said.pop_front()
	chat.say(str(line[0]), line[1], str(line[2]))
	if not mine:
		world.sfx("click")
	if mode == "host":                                 # each player's first line of the day (main.gd bond_add)
		if mine:
			for other in _others():
				world.bond_add(int(other), "talk")
		else:
			world.bond_add(id, "talk", true)


# The host puts a guest off the station (the chat panel's Remove, pressed twice).
func remove_guest(id: int) -> void:
	if mode != "host" or not ready_peers.has(id):
		return
	_removed.rpc_id(id)                                # told first, so their game can say why
	get_tree().create_timer(0.4).timeout.connect(_remove_now.bind(id))


func _remove_now(id: int) -> void:
	var peer := multiplayer.multiplayer_peer
	if mode == "host" and peer != null and not (peer is OfflineMultiplayerPeer):
		peer.disconnect_peer(id)
	_guest_gone(id)                                    # (does nothing a second time, when the peer's own signal comes)


@rpc("authority", "reliable")
func _removed() -> void:
	_put_off = true


# ---------------------------------------------------------------- the two players (main.gd "the two players", 2 Dec)

# Guest: have the host's game change your track ("pair" with the flat you keep, or "part").
func bond_ask(what: String, arg: String = "") -> void:
	if mode == "guest" and together():
		_bond_ask.rpc_id(1, what, arg)


@rpc("any_peer", "reliable")
func _bond_ask(what: String, arg: String) -> void:
	if mode == "host":
		world.bond_asked(multiplayer.get_remote_sender_id(), what, arg)


# An Oath-Crest held out to your partner (main.gd _offer_crest), and their answer.
func crest_offer(to_id: int) -> void:
	if together():
		_crest_offer.rpc_id(to_id)


@rpc("any_peer", "reliable")
func _crest_offer() -> void:
	world.crest_offered(multiplayer.get_remote_sender_id())


# "yes", "no", "busy" (in a scene or a talk) or "taken" (with a resident).
func crest_answer(to_id: int, answer: String) -> void:
	if together():
		_crest_answer.rpc_id(to_id, answer)


@rpc("any_peer", "reliable")
func _crest_answer(answer: String) -> void:
	world.crest_answered(multiplayer.get_remote_sender_id(), answer)


# ---------------------------------------------------------------- the Fishing Derby's one board (main.gd, 2 Dec)

func derby_mine(points: int, fish: int, done: bool) -> void:
	for id in _others():
		_derby.rpc_id(id, points, fish, done)


@rpc("any_peer", "reliable")
func _derby(points: int, fish: int, done: bool) -> void:
	world.derby_partner(multiplayer.get_remote_sender_id(), points, fish, done)


# ---------------------------------------------------------------- letters (main.gd send_mail, 2 Dec)

# A letter about the station (a repair, a quest, a festival) goes to both of you; each mailbox is its player's own.
func send_mail(id: String, days: int) -> void:
	for peer in _others():
		_mail.rpc_id(peer, id, days)


@rpc("any_peer", "reliable")
func _mail(id: String, days: int) -> void:
	world.send_mail(id, days, true)


# A sound you made with your hands or tools (main.gd sfx): your partner hears it if they're where you are.
func send_sound(sound_name: String, pitch: float, volume_db: float) -> void:
	for id in _others():
		_sound.rpc_id(id, sound_name, pitch, volume_db)


@rpc("any_peer", "unreliable")
func _sound(sound_name: String, pitch: float, volume_db: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if world.players.has(id):
		world.partner_sound(world.players[id], sound_name, pitch, volume_db)


# Is this game, right now, doing something because a message from your partner's game told it to? (A sound made
# then is theirs: it isn't sent back.)
func in_partner_call() -> bool:
	var id: int = multiplayer.get_remote_sender_id()
	return id != 0 and id != multiplayer.get_unique_id()


# Two players can confirm at the same crystal on the same frame. Commit
# against one ledger and send the guest an itemised receipt. Keep ordinary
# inventory packets behind it so a disconnect cannot restore spent supplies.
const Offerings = preload("res://scripts/offerings.gd")
var offering_pending := {}


func request_offering(cid: String, only: String, flying: bool, approved: Dictionary) -> void:
	if not offering_pending.is_empty():
		return
	offering_pending = {"cid": cid, "flying": flying}
	_send_changes()
	_offer.rpc_id(1, cid, only, approved, _my_block())
	_wait_for_crystal()


func _wait_for_crystal() -> void:
	if not offering_pending.is_empty():
		world._say("", ["The crystal hums under your hand..."])
		world._say_then(_wait_for_crystal)


@rpc("any_peer", "reliable")
func _offer(cid: String, only: String, approved: Dictionary, block: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id) or not world.players.has(id):
		return
	var bag: Dictionary = block.get("items", {})
	var result := Offerings.accept(world, cid, only, bag, approved)
	world.players[id].from_dict(block)
	_send_changes()
	if not result.takes.is_empty() or not result.finished.is_empty():
		world._save_game()
	_offered.rpc_id(id, result)


@rpc("authority", "reliable")
func _offered(result: Dictionary) -> void:
	if offering_pending.is_empty():
		return
	for item in result.takes:
		world.take_stack(item, result.takes[item])
	var pending_offer := offering_pending
	offering_pending = {}
	Offerings.receipt(world, pending_offer.cid, result, pending_offer.flying)
	_block.rpc_id(1, _my_block())


func _guest_home(id: int) -> String:
	var bond: Dictionary = world.coop_bond.get(world._bond_key(id), {})
	return str(bond.get("flat", "aptPlayer")) if bond.get("pair", false) else "aptCoop"


@rpc("any_peer", "reliable")
func debug_finish_room() -> void:
	var id := multiplayer.get_remote_sender_id()
	if OS.is_debug_build() and is_host() and ready_peers.has(id) and world.players.has(id):
		world.finish_room_tonight(_guest_home(id))


# Two quarters can be ordered on the same tick. The host books each job
# against the balance left by the last one. Hold the supplies and scrip on
# the guest until the receipt, including when they go straight to bed.
var repair_pending := ""
var _repair_supplies := {}


func request_repair(key: String, base: String) -> void:
	if repair_pending != "":
		return
	repair_pending = key
	_outstanding += 1
	_send_changes()
	_repair_order.rpc_id(1, key, base, int(world.day), _my_block())
	_repair_supplies = world.take_repair_supplies(key)
	var cost := int(world.StationRepair.REPAIRS[key].cost)
	world._money(-cost, world.repair_account(key))
	_last_credits -= cost  # This payment has its own receipt. Never echo it as a second debit.


@rpc("any_peer", "reliable")
func _repair_order(key: String, base: String, day: int, block: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id) or not world.players.has(id):
		return
	var ok := false
	if world.day == day and world.StationRepair.REPAIRS.has(key) and _guest_home(id) == base:
		var buyer = world.players[id]
		buyer.from_dict(block)
		ok = world.as_player(buyer, world.book_repair.bind(key, base, id))
		if ok:
			_last_credits -= int(world.StationRepair.REPAIRS[key].cost)
			world._save_game()
	_send_changes()
	_repair_answer.rpc_id(id, key, ok)


@rpc("authority", "reliable")
func _repair_answer(key: String, ok: bool) -> void:
	if key != repair_pending:
		return
	var status: String
	if ok:
		status = world.repair_booked(key)
	else:
		for item in _repair_supplies:
			world._give(item, _repair_supplies[item])
		var cost := int(world.StationRepair.REPAIRS[key].cost)
		world._money(cost, world.repair_account(key))
		_last_credits += cost
		world.sfx("deny")
		status = "The order changed. You kept your scrip and materials."
		if world.repair_state(key) in ["due", "open"]:
			status = "Already ordered. You kept your scrip and materials."
	var page = world.repair_view
	if page.open and page.showing == key:
		page.message = status
	else:
		world._toast(str(world.StationRepair.REPAIRS[key].name) + " ordered." if ok else status)
	repair_pending = ""
	_repair_supplies.clear()
	_acknowledge()


# Updating one wall can't overwrite another player's simultaneous edit.
# A refund belongs to the person who used the roll, even when sharing a flat.
func request_paper(base: String, room: String, was: String, item: String) -> void:
	_outstanding += 1
	_paper_request.rpc_id(1, base, room, was, item)


@rpc("any_peer", "reliable")
func _paper_request(base: String, room: String, was: String, item: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id) or not world.players.has(id):
		return
	var ok: bool = _guest_home(id) == base and world.apply_paper(base, room, was, item)
	_send_changes()
	_paper_reply.rpc_id(id, base, room, was, item, ok)


@rpc("authority", "reliable")
func _paper_reply(base: String, room: String, was: String, item: String, ok: bool) -> void:
	world.paper_receipt(base, room, was, item, ok)
	_acknowledge()


# Only the host opens Wellspring. Include the farmer's current bag so a
# resin pickup on this very frame counts. Both confirmations can arrive
# together, but only one can own the cost.
func request_spring_repair() -> void:
	_spring_request.rpc_id(1, _my_block())


@rpc("any_peer", "reliable")
func _spring_request(block: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id) or not world.players.has(id):
		return
	var bag: Dictionary = block.get("items", {})
	var ok: bool = not world._flag("spring_farm_open") and world.wellspring.can_repair(bag)
	if ok:
		for item in world.wellspring.MATERIALS:
			bag[item] -= world.wellspring.MATERIALS[item]
		world.players[id].from_dict(block)
		world.wellspring.open_gate(world)
	_spring_answer.rpc_id(id, ok)


@rpc("authority", "reliable")
func _spring_answer(accepted: bool) -> void:
	world.wellspring.answer(world, accepted)
	_block.rpc_id(1, _my_block())


# Send blade contact to the host so simultaneous swings choose one final hitter and one fall direction.
func request_tree_hit(index: int, tier: int, away: Vector2, hit_day: int) -> void:
	_tree_contact.rpc_id(1, index, tier, away, hit_day)


@rpc("any_peer", "reliable")
func _tree_contact(index: int, tier: int, away: Vector2, hit_day: int) -> void:
	var hitter := multiplayer.get_remote_sender_id()
	if is_host() and ready_peers.has(hitter):
		world.resolve_tree_hit(index, tier, away, hitter, hit_day)


func send_tree_hit(index: int, hits: int, need: int, away: Vector2, hitter: int, hit_day: int) -> void:
	for id in _others():
		_tree_result.rpc_id(id, index, hits, need, away, hitter, hit_day)


@rpc("authority", "reliable")
func _tree_result(index: int, hits: int, need: int, away: Vector2, hitter: int, hit_day: int) -> void:
	world.apply_tree_hit(index, hits, need, away, hitter, hit_day)


# ---------------------------------------------------------------- veins, rocks and creatures on the station

# A vein or rock in the mine or the North Cave was cut (main.gd _mine): it's cut on your partner's game too.
func send_node(index: int, hits: int) -> void:
	if together():
		for id in _others():
			_node.rpc_id(id, index, hits)


@rpc("any_peer", "reliable")
func _node(index: int, hits: int) -> void:
	world.apply_node_hits({index: hits})


# Host to a guest who has just arrived (or woken on a new morning): the veins already cut today and the
# creatures already hurt or beaten.
@rpc("authority", "reliable")
func _day_so_far(nodes: Dictionary, foes: Dictionary) -> void:
	world.apply_node_hits(nodes)
	for id in foes:
		world.partner_set_enemy(str(id), int(foes[id]))


# You hit a creature (scripts/enemy.gd hurt): the same blow lands on your partner's copy of it.
func send_enemy_hit(id: String, amount: int, push: Vector2) -> void:
	if together() and id != "":
		for peer in _others():
			_enemy_hit.rpc_id(peer, id, amount, push)


@rpc("any_peer", "reliable")
func _enemy_hit(id: String, amount: int, push: Vector2) -> void:
	world.partner_hit_enemy(id, amount, push)


# Host, ten times a second: where the creatures are in the area you and a guest are both in, so they see each one
# where you do. (In an area only one of you is in, that player's game moves them.)
func _send_enemy_places() -> void:
	for peer in _others():
		if not world.players.has(peer) or not world._with_me(world.players[peer]):
			continue
		var ids: Array = []
		var places := PackedVector2Array()
		for en in world.enemies:
			if en.alive and str(en.area) == str(world.current_area):
				var id: String = world.enemy_id(en)
				if id != "":
					ids.append(id)
					places.append(en.position)
		if not ids.is_empty():
			_enemy_places.rpc_id(peer, str(world.current_area), ids, places)


@rpc("authority", "unreliable_ordered")
func _enemy_places(area: String, ids: Array, places: PackedVector2Array) -> void:
	if area != str(world.current_area):
		return
	var by_id := {}
	for en in world.enemies:
		if str(en.area) == area:
			by_id[world.enemy_id(en)] = en
	for i in mini(ids.size(), places.size()):
		var en = by_id.get(str(ids[i]))
		if en != null:
			en.follow_host(places[i])


# ---------------------------------------------------------------- the Leviathan fight (scripts/leviathan_boss.gd, 3 Dec)

# Your copy of the fight to your partner's: who runs it, each phase, throw and tentacle, the health, your hits.
# to_id 0 = everyone else; else just that player (an answer).
func boss_send(what: String, args: Array, to_id: int = 0) -> void:
	if not together():
		return
	for id in _others():
		if to_id == 0 or id == to_id:
			_boss.rpc_id(id, what, args)


@rpc("any_peer", "reliable")
func _boss(what: String, args: Array) -> void:
	world.leviathan_net(what, args, multiplayer.get_remote_sender_id())


# Your blaster bolt, for your partner's screen if they're where you are (main.gd partner_bolt).
func send_bolt(area: String, floor_n: int, at: Vector2, aim: Vector2) -> void:
	if not together():
		return
	for id in _others():
		_bolt.rpc_id(id, area, floor_n, at, aim)


@rpc("any_peer", "unreliable")
func _bolt(area: String, floor_n: int, at: Vector2, aim: Vector2) -> void:
	world.partner_bolt(multiplayer.get_remote_sender_id(), area, floor_n, at, aim)


# ---------------------------------------------------------------- furniture and machines

@rpc("authority", "reliable")
func _worksites_now(pieces: Array, stacks: Dictionary) -> void:
	var live := {}
	for entry in pieces:
		live[world._placed_key(entry)] = entry
	for entry in world.placed.duplicate():
		var key: String = world._placed_key(entry)
		if live.get(key) != entry:
			_picked_up(key)
	for entry in pieces:
		world.partner_placed(entry)
	for ticket in world.spills.goods.keys():
		if not stacks.has(ticket):
			world.spills.resolve(world, ticket, false)
	world.spills.receive(world, stacks)


# Guest inventory acknowledgements must precede the last backpack at
# bedtime or sign-out. A busy customer can be at the chest as it breaks.
var _outstanding := 0


func _acknowledge() -> void:
	_outstanding = maxi(0, _outstanding - 1)
	if _outstanding > 0:
		return
	if ending:
		_submit_final()
	elif world.me.sleeping:
		_send_changes()
		_sleeping.rpc_id(1, _my_block(), int(world.day))
	else:
		_block.rpc_id(1, _my_block())


# Only the host commits a new footprint. The guest sets the item aside
# until the host either records the piece or returns it to the pack.
func request_build(e: Dictionary) -> void:
	_outstanding += 1
	_build_request.rpc_id(1, e)


@rpc("any_peer", "reliable")
func _build_request(e: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id):
		return
	if not world.PLACEABLE.has(e.get("item", "")) or not world.area_nodes.has(e.get("area", "")):
		return
	var accepted: bool = not world.Placement.conflict(world, e)
	if accepted:
		world._install(e)
	_build_result.rpc_id(id, str(e.item), accepted)


@rpc("authority", "reliable")
func _build_result(item: String, accepted: bool) -> void:
	if not accepted:
		world._give(item, 1)
		world.sfx("deny")
		world._toast("Your partner just used that space. You kept the %s." % world._item_name(item).to_lower())
	else:
		world._placement_sound(item)
	_acknowledge()


func send_placed(e: Dictionary) -> void:
	if together():
		for id in _others():
			_placed.rpc_id(id, e)


@rpc("any_peer", "reliable")
func _placed(e: Dictionary) -> void:
	world.partner_placed(e)


func request_pickup(key: String, stamp: int) -> void:
	_outstanding += 1
	_pickup_request.rpc_id(1, key, stamp)


@rpc("any_peer", "reliable")
func _pickup_request(key: String, stamp: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id):
		return
	var e: Dictionary = world._decor_entry(key)
	if e.is_empty() or int(e.get("stamp", 0)) != stamp:
		_pickup_reply.rpc_id(id, "", "It's already been moved")
		return
	var problem: String = world._pickup_problem(key, e.item)
	if problem == "":
		world._remove_placed(key)
		send_picked_up(key)
	_pickup_reply.rpc_id(id, e.item, problem)


@rpc("authority", "reliable")
func _pickup_reply(item: String, problem: String) -> void:
	world._pickup_result(item, problem)
	_acknowledge()


func send_picked_up(key: String) -> void:
	if together():
		for id in _others():
			_picked_up.rpc_id(id, key)


@rpc("authority", "reliable")
func _picked_up(key: String) -> void:
	world.partner_picked_up(key)
	# The host owns this removal. Never send it back as a guest edit.
	for what in ["chests", "machines"]:
		_last.get(what, {}).erase(key)


# Chests and machines are serialized by the host. Deposits and ingredients
# have already been set aside, so a refusal returns them to the guest.
func request_stock(key: String, op: String, data: Dictionary) -> void:
	_outstanding += 1
	var e: Dictionary = world._decor_entry(key)
	_stock_action.rpc_id(1, key, int(e.get("stamp", 0)), op, data)


@rpc("any_peer", "reliable")
func _stock_action(key: String, stamp: int, op: String, data: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id):
		return
	var result: Dictionary = world.Stock.transact(world, key, stamp, op, data)
	_send_changes()
	_stock_reply.rpc_id(id, key, op, data, result)


@rpc("authority", "reliable")
func _stock_reply(key: String, op: String, data: Dictionary, result: Dictionary) -> void:
	world.Stock.receipt(world, key, op, data, result)
	_acknowledge()


func send_spill(key: String, records: Dictionary, at: Vector2) -> void:
	if together() and is_host():
		_spill.rpc(key, records, at)


@rpc("authority", "reliable")
func _spill(key: String, records: Dictionary, at: Vector2) -> void:
	if world.placed_nodes.has(key):
		world._decor_break_fx(key)
		var th: Dictionary = world.placed_nodes[key].thing
		if th.area == world.current_area:
			world._toast("%s knocked loose. Pick it up before morning." % world._item_name(th.item))
	_picked_up(key)
	world.spills.receive(world, records, at)


# Claim a whole stack or leave it in the world. A second request, including
# one on the frame of the host's own pickup, cannot grant it twice.
func request_stack(ticket: int, day: int) -> void:
	_outstanding += 1
	# Pose packets are intentionally lossy. Keep the contact point with
	# the reliable request even when the player has just changed area.
	_claim_stack.rpc_id(1, ticket, day, world.current_area, world.player.position)


@rpc("any_peer", "reliable")
func _claim_stack(ticket: int, day: int, area: String, feet: Vector2) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not ready_peers.has(id) or not world.players.has(id):
		return
	var row: Dictionary = world.spills.goods.get(ticket, {})
	var granted: bool = not row.is_empty() and day == world.day and row.day == day
	if granted:
		# Include the short pull to a moving farmer after the stack lifts.
		if area != row.area or not feet.is_finite() or feet.distance_to(row.at) > world.HarvestDrops.RANGE + 40.0:
			_stack_retry.rpc_id(id, ticket)
			return
		world.spills.resolve(world, ticket, false)
	_stack_reply.rpc_id(id, ticket, granted)


@rpc("authority", "reliable")
func _stack_retry(ticket: int) -> void:
	world.spills.waiting.erase(ticket)
	if world.spills.visuals.has(ticket):
		world.spills.visuals[ticket].settle()
	_acknowledge()


@rpc("authority", "reliable")
func _stack_reply(ticket: int, granted: bool) -> void:
	world.spills.resolve(world, ticket, granted)
	_acknowledge()


func stack_taken(ticket: int) -> void:
	_stack_taken.rpc(ticket)


@rpc("authority", "reliable")
func _stack_taken(ticket: int) -> void:
	world.spills.resolve(world, ticket, false)


# A decoration's state changed (a gate opened, a keepsake knocked over).
func send_decor_state(key: String, state: Dictionary) -> void:
	if together():
		for id in _others():
			_decor_state.rpc_id(id, key, state)


@rpc("any_peer", "reliable")
func _decor_state(key: String, state: Dictionary) -> void:
	world.partner_decor_state(key, state)


# ---------------------------------------------------------------- co-op fights (scripts/ship_battle.gd, its last section)

# Host: a fight on a co-op run is starting. The guest's game starts the same one from this.
func send_fight(base: Dictionary) -> void:
	if together():
		for id in _others():
			_fight.rpc_id(id, base)


@rpc("authority", "reliable")
func _fight(base: Dictionary) -> void:
	world.coop_fight_from_host(base)


# Guest: your game has reached a fight and waits for the host's word on it. The host's game may still be showing
# what led to the fight; this moves it on (main.gd coop_partner_waits).
func send_fight_wanted() -> void:
	if mode == "guest" and active():
		_fight_wanted.rpc_id(1)


@rpc("any_peer", "reliable")
func _fight_wanted() -> void:
	if mode == "host":
		world.coop_partner_waits()


# Between the two games' battles. sure: must arrive, in order (orders, shots, results); otherwise it's a state
# sent many times a second, where only the newest matters.
func battle_send(what: String, args: Array, sure: bool = true) -> void:
	if not together():
		return
	for id in _others():
		if sure:
			_battle.rpc_id(id, what, args)
		else:
			_battle_now.rpc_id(id, what, args)


@rpc("any_peer", "reliable")
func _battle(what: String, args: Array) -> void:
	if world.battle != null:
		world.battle.coop_got(what, args)


@rpc("any_peer", "unreliable_ordered")
func _battle_now(what: String, args: Array) -> void:
	if world.battle != null:
		world.battle.coop_got(what, args)

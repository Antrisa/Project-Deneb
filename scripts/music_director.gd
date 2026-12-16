extends Node
# Which song plays when: Zachary's soundtrack (21 Nov), files in audio/music/. Like Stardew, a song plays through,
# then there's quiet for a while (Zachary: "there can be long breaks inbetween songs"): one to three minutes on the
# station, less where a place has its own songs, and only a few seconds on a flight. Then the next song is chosen
# for where and when you are. Each place and time has a small playlist; the song is picked at random from it,
# never the same one twice running.
#   character screen                   A New Path (it carries on into the first morning)
#   flying (launch to landing)         Next Beacon, Nebula Waltz, Clearing the Rings (6 Dec)
#   a space battle                     Space Battle (the prologue's ambush), Battle 2 (6 Dec)
#   the Mine, North Cave, caverns      Crystal Seam
#   Bram's Sundries                    Bram's Stall Chirp
#   the Mess hall                      Lit Mess-Window
#   Survey Level (S.A.R.A.'s core)     The AI Core
#   Observation Lounge                 Nebula Waltz
#   Everlight Falls / Nightfall        Lit Window Across the Station / Stary Night, at any base hour
#   Wellspring Farm and its buildings Tram Past Greenhouses and Greenhouse Plucks
#   hotel                              Nebula Waltz and Lunch Ran Long
#   an arcade cabinet's game           Belt Runner's song; The Gloaming Table's theme, by dealer (two table versions
#                                      turn about; the hard dealers and free play get the heavier one), looping
#   Agri Complex, 06:00-21:00          Greenhouse Plucks, Tram Past Greenhouses
#   anywhere else on the station:
#     06:00                            Moonlit Morning (both takes), A New Path
#     09:00 and 15:00                  the season's songs, Station Beeps at Echo Landing, Echo Landing
#     12:00                            Lunch Ran Long, Station Beeps at Echo Landing
#     18:00                            Lit Window Across the Station
#     21:00                            Stary Night, Lit Window Across the Station
#   the season's songs                 Spring: Moon-Green Awakening, Spring Shift. Summer: Sun Under the Dome,
#                                      Recycling Summer Breeze. Autumn: Fall in the Landing, Autumn in Space.
#                                      Winter: Frost on the Glass, Winter Lights in the Station.
# Walking into a place with its own songs plays one at once (fading out whatever was on). Coming back out onto the
# station picks up a song that visit cut short, from where it stopped, if it was within a minute and a half (a
# quick visit to Bram's); otherwise the station stays quiet until its next song is due. Walking about the station
# lets a song finish, so the hour changes the music gently. Waking on a new day starts a morning song.
# main.gd owns the player (`music`, which the title screen pauses while it is open), keeps `music_on` (M), and
# calls update() every frame.

const MUSIC_DIR := "res://audio/music/"
const BASE_DB := -6.0          # how loud the music sits under the sound effects
const QUIET := Vector2(60.0, 180.0)        # seconds of quiet after a song on the station (shortest, longest)
const PLACE_QUIET := Vector2(20.0, 45.0)   # ... where a place has its own songs (the mines, Bram's, the lounge)
const SPACE_QUIET := Vector2(4.0, 8.0)     # ... on a flight
const FADE := 1.65             # most changes overlap by a little under two seconds
const DOOR_DELAY := 0.24       # ignore a threshold crossed and immediately crossed back
const RESUME_FOR := 90.0       # seconds a cut-short song remembers where it was

# Song id -> file in audio/music/, and the gain (dB) that brings it to -16 LUFS like the others.
const SONGS := {
	"moonlit_morning": ["moonlit_morning.mp3", -0.6],
	"moonlit_morning_2": ["moonlit_morning_2.mp3", -0.6],      # the second, longer take
	"a_new_path": ["a_new_path.mp3", -0.6],
	"moon_green_awakening": ["moon_green_awakening.mp3", -0.4],
	"spring_shift": ["spring_shift.mp3", 0.2],
	"sun_under_the_dome": ["sun_under_the_dome.mp3", -0.8],
	"fall_in_the_landing": ["fall_in_the_landing.mp3", 0.5],
	"frost_on_the_glass": ["frost_on_the_glass.mp3", -1.2],
	"recycling_summer_breeze": ["recycling_summer_breeze.mp3", -0.2],          # 6 Dec
	"autumn_in_space": ["autumn_in_space.mp3", -0.4],                          # 6 Dec
	"winter_lights_in_the_station": ["winter_lights_in_the_station.mp3", -0.5],   # 6 Dec (the Winter song at last)
	"station_beeps": ["station_beeps.mp3", -0.3],
	"echo_landing": ["echo_landing.mp3", 0.2],             # added 22 Nov
	"lunch_ran_long": ["lunch_ran_long.mp3", -0.1],
	"lit_window_across_the_station": ["lit_window_across_the_station.mp3", 0.2],
	"stary_night": ["stary_night.mp3", -0.1],
	"crystal_seam": ["crystal_seam.mp3", 1.0],
	"brams_stall_chirp": ["brams_stall_chirp.mp3", 0.1],
	"lit_mess_window": ["lit_mess_window.mp3", -2.9],
	"the_ai_core": ["the_ai_core.mp3", 0.9],
	"nebula_waltz": ["nebula_waltz.mp3", -0.7],
	"battle_2": ["battle_2.mp3", -0.4],                  # 6 Dec: fights, with Space Battle
	"clearing_the_rings": ["clearing_the_rings.mp3", -0.9],   # 6 Dec: flying
	"greenhouse_plucks": ["greenhouse_plucks.mp3", 0.1],
	"tram_past_greenhouses": ["tram_past_greenhouses.mp3", -0.2],
	"next_beacon": ["next_beacon.mp3", -1.0],
	"space_battle": ["space_battle.mp3", 0.2],          # 25 Nov: the prologue's ambush (a scene score, below)
	"lunar_discovery": ["lunar_discovery.mp3", 0.6],    # 25 Nov: the prologue's Mother-Drone (a scene score)
	# 9 Dec: the two arcade cabinets (Zachary: "we just need music for each game"). The files in are stand-ins
	# built from tones (tools/dev/arcade_music.py, saved as .ogg); a real song saved under the .mp3 name replaces one.
	"arcade_belt_runner": ["arcade_belt_runner.mp3", -3.0],
	# 10 Dec: The Gloaming Table's theme. Claude wrote the tune (tools/dev/gloaming_theme_music.py), Zachary had Suno
	# play it with real instruments, and the two table versions were cut to loops (tools/dev/music_loops/). The game
	# says which one it wants (scripts/arcade_cards.gd music()): the two table themes turn about, the hard dealers
	# and free play get the heavier one.
	# (10 Dec, Zachary: "the music can be a touch louder": all four up 3 dB)
	"gloaming_table_main": ["gloaming_table_main.mp3", 2.0],
	"gloaming_table_main_2": ["gloaming_table_main_2.mp3", 1.0],
	"gloaming_table_boss": ["gloaming_table_boss.mp3", 1.2],
	# 10 Dec: the title's music: the full Suno take's own wind-up, then the main theme; the title lands as the band comes in
	# (tools/dev/gloaming_title_music.py). It plays on through the first dealer.
	"gloaming_table_title": ["gloaming_table_title.mp3", 2.0],
}
# Songs that go round from a point past their start (an intro that plays once): seconds.
const LOOP_FROM := {"gloaming_table_title": 18.03}
# Scene scores (25 Nov, Zachary: "not the whole songs but the ends fit to the end of each scene"). A cutscene plays
# the end of a song timed to it: from a starting point, holding on a stretch while the player reads (it loops, whole
# bars), then jumping on to a cue the scene needs on time: Space Battle's breakdown and last big hit under the FTL
# jump, Lunar Discovery's wind-down ending as the Mother-Drone dies. Jumps land on the next bar (a song with a beat
# grid here) or at once, cross-faded (one without). Where the score is keeps counting even with the music turned
# off, so the scene keeps its timing. Steps: scripts/cutscene.gd "score", "score_cue", "score_wait", "score_end".
# Beat grids measured from the files (25 Nov): beat length and the time of a downbeat, in seconds; bars of four.
const SCORE_GRID := {
	"space_battle": [0.39535, 0.0939, 4],     # 151.8 bpm
}
const PLACE_SONGS := {
	"creator": ["a_new_path"],
	"space": ["next_beacon", "nebula_waltz", "clearing_the_rings"],
	"battle": ["space_battle", "battle_2"],
	"mines": ["crystal_seam"],
	"bram": ["brams_stall_chirp"],
	"mess": ["lit_mess_window"],
	"top": ["the_ai_core"],
	"lounge": ["nebula_waltz"],
	"hotel": ["nebula_waltz", "lunch_ran_long"],
	"everlight": ["lit_window_across_the_station"],
	"wellspring": ["tram_past_greenhouses", "greenhouse_plucks"],
	"nightfall": ["stary_night"],
	"glare": ["crystal_seam"],
}
const AGRI_SONGS := ["greenhouse_plucks", "tram_past_greenhouses"]
const MORNING_SONGS := ["moonlit_morning", "moonlit_morning_2", "a_new_path"]
const LUNCH_SONGS := ["lunch_ran_long", "station_beeps"]
const EVENING_SONGS := ["lit_window_across_the_station"]
const NIGHT_SONGS := ["stary_night", "lit_window_across_the_station"]
const DAY_SONGS := ["station_beeps", "echo_landing"]          # join the season's songs at 09:00 and 15:00
const SEASON_SONGS := {
	"Spring": ["moon_green_awakening", "spring_shift"],
	"Summer": ["sun_under_the_dome", "recycling_summer_breeze"],
	"Autumn": ["fall_in_the_landing", "autumn_in_space"],
	"Winter": ["frost_on_the_glass", "winter_lights_in_the_station"],
}
const Bridge = preload("res://scripts/datapad_bridge.gd")
# The Gloaming Table's song in layers (10 Dec, Zachary: "games like balatro and gambonaza have very mesmorizing sounds
# and soundtracks"). Four stems of the same length (tools/dev/gloaming_music.py) play together, round and round, and
# each is turned up or down with the game's music_mood() (scripts/arcade_cards.gd), so the one song shifts between the
# table, the market and the high-stakes dealers without ever stopping. Without the stem files the cabinet's single
# song above plays as before. A real stem saved as audio/music/<name>.mp3 replaces one.
const STEMS := ["gt_stem_base", "gt_stem_table", "gt_stem_market", "gt_stem_tense"]
const STEM_DB := [0.0, 0.5, 0.5, -1.5]
const STEM_MIX := {
	"table": [1.0, 1.0, 0.0, 0.0],
	"market": [0.8, 0.0, 1.0, 0.0],
	"tense": [1.0, 1.0, 0.0, 1.0],
	"over": [0.5, 0.0, 0.0, 0.0],
}
const STEM_FADE := 0.8        # gain per second: about a second and a bit to cross between moods
var _stem_players: Array = []
var _stem_gain: Array = [0.0, 0.0, 0.0, 0.0]
var _stem_ok := -1            # -1 not checked yet, 0 the files aren't there, 1 they are

var world                      # main.gd
var player: AudioStreamPlayer
const Blend = preload("res://scripts/audio_blend.gd")
var _songs := Blend.new()
var _beds := Blend.new()
var environment := preload("res://scripts/environment_audio.gd").new()
var _place := ""
var _candidate := ""
var _arrival := 0.0
var _paused := false
var _trim := 0.0
var _day := -1
var _state := "idle"           # idle, playing, resting
var _song := ""                # the song in the player
var _last := ""                # the song heard last, not to be picked again straight away
var _timer := 0.0
var _clock := 0.0              # real seconds, for _resume
var _resume := {}              # song -> [position, _clock when it was cut short]
var _streams := {}
var _rng := RandomNumberGenerator.new()
# Stereo beds are intentionally quiet. Near sounds and incidental events
# live in environment_audio.gd. Scripted scene beds keep their original IDs.
const AMB_DB := -6.0
var amb: AudioStreamPlayer
var _amb_name := ""
var _amb_streams := {}
var _sc := ""                 # the scene score playing ("": none)
var _sc_pos := 0.0            # where it is, in seconds into the song
var _sc_len := 0.0
var _sc_loop := Vector2(-1.0, -1.0)
var _sc_cue := -1.0           # jump here at the next bar (or at once)
var _sc_players: Array = []   # two players, so a jump can cross-fade
var _sc_live := 0
var _sc_fade := 0.0           # seconds of cross-fade left
var _sc_fade_len := 0.03
var _sc_off := false          # the music was off: start the score again where it is when it comes back on


func setup(main_world, music_player: AudioStreamPlayer) -> void:
	world = main_world
	player = music_player
	add_child(_songs)
	_songs.setup(player)
	_songs.finished.connect(_on_finished)
	_rng.randomize()
	amb = AudioStreamPlayer.new()
	amb.bus = &"Ambience"
	amb.volume_db = -60.0
	add_child(amb)
	add_child(_beds)
	_beds.setup(amb)
	add_child(environment)
	for i in 2:
		var sp := AudioStreamPlayer.new()
		sp.bus = player.bus
		add_child(sp)
		_sc_players.append(sp)
	for i in STEMS.size():
		var sp := AudioStreamPlayer.new()
		sp.bus = player.bus
		sp.volume_db = -80.0
		add_child(sp)
		_stem_players.append(sp)


func update(delta: float) -> void:
	_clock += delta
	var menu: bool = world.title != null and world.title.open
	var place := "" if menu else _place_now()
	var talking: bool = world.dialogue != null and world.dialogue.active
	# A short release keeps the mix from pumping between dialogue boxes.
	var target := -2.5 if talking else 0.0
	_trim = lerpf(_trim, target, 1.0 - exp(-delta * (6.0 if talking else 1.45)))
	_update_ambient(delta, place)
	if world.get("player") != null:
		environment.update(world, delta, place, _amb_name, _trim)
	if _paused != menu:
		_paused = menu
		_songs.pause(menu)
		for voice in _stem_players + _sc_players:
			if voice.playing:
				voice.stream_paused = menu
	if menu:
		return
	var scene: String = str(world.cutscene.music_mode) if world.cutscene != null and world.cutscene.running else ""
	if _sc != "":
		if scene == "score":
			_score_update(delta)  # the cue clock must keep ticking even with M off
			return
		score_stop()
	if not world.music_on:
		if _state != "idle":
			_remember()
			_songs.stop()
			_stems_stop()
			_clear_song()
			_state = "idle"
			_place = ""
			_candidate = ""
		return
	_songs.advance(delta, _trim)
	if scene != "":
		_scene_music(scene)
		return
	if place == "arcade:opening":
		# The cabinet's opening owns a separate, picture-synced score.
		if _place != place:
			_quiet(2.0, .38)
			_stems_stop()
			_place = place
		return
	if _stems_update(delta):
		return
	# Commit ordinary door changes only after the player has actually
	# arrived. Game clocks, fights, festival cues and cabinet intros are
	# immediate. The audible song keeps running while a door is pending.
	var day: int = int(world.day)
	if place != _candidate:
		_candidate = place
		_arrival = 0.0
	_arrival += delta
	var first := _place == ""
	var new_day := day != _day
	if place != _place or new_day:
		if not (first or new_day or _urgent(place) or _urgent(_place)) and _arrival < DOOR_DELAY:
			return
		var previous := _place
		_place = place
		_day = day
		var songs := playlist()
		if not (_state == "playing" and songs.has(_song)):
			var song := _choose(songs)
			if first or new_day or _has_own_songs() or _resumable(song) or previous in ["space", "battle"]:
				_switch_to(song, _transition_time(previous))
			elif previous.begins_with("scene:"):
				_quiet(3.0)
			else:
				_quiet()
	if _state == "idle":
		_switch_to(_choose(playlist()), 0.9)
	elif _state == "resting":
		_timer -= delta
		if _timer <= 0.0:
			_switch_to(_choose(playlist()), 0.9)


func _urgent(place: String) -> bool:
	return (place in ["creator", "battle", "space"] or place.begins_with("arcade:")
		or place.begins_with("fest:") or place.begins_with("scene:"))


func _transition_time(previous: String) -> float:
	if _place.begins_with("arcade:"): return 0.38
	if _place == "battle": return 0.5
	if _urgent(_place) or _urgent(previous): return 0.85
	return FADE if _song != "" else 0.9


func _scene_music(mode: String) -> void:
	if mode == "score":
		return
	if _place != "scene:" + mode:
		_place = "scene:" + mode
		_candidate = ""
		_stems_stop()
		if mode == "silence":
			_quiet(3.0, 0.75)
	if mode != "silence" and (_song != mode or not player.playing):
		_switch_to(mode, 0.7)


# ---------------------------------------------------------------- the Gloaming Table's stems (10 Dec)
func _stems_wanted() -> bool:
	if world.community_game == null or not world.community_game.open or str(world.community_game.kind) != "cards":
		return false
	if _exists("gloaming_table_main"):
		return false                     # Zachary's theme (Suno) is in: it plays instead of the stand-in layers
	if _stem_ok == -1:
		_stem_ok = 1
		for i in STEMS.size():
			var stream = _stem_stream(str(STEMS[i]))
			if stream == null:
				_stem_ok = 0
				break
			var sp: AudioStreamPlayer = _stem_players[i]
			sp.stream = stream
	return _stem_ok == 1


func _stem_stream(stem: String):
	for ext in ["mp3", "ogg", "wav"]:
		var path: String = MUSIC_DIR + stem + "." + ext
		if ResourceLoader.exists(path):
			var stream = load(path)
			if stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				(stream as AudioStreamWAV).loop_end = (stream as AudioStreamWAV).data.size() / 4
			elif "loop" in stream:
				stream.loop = true
			return stream
	return null


# True while the stems have the music (the single-song player is faded out and resting).
func _stems_update(delta: float) -> bool:
	var want := _stems_wanted()
	var first: AudioStreamPlayer = _stem_players[0] if not _stem_players.is_empty() else null
	if not want:
		if first != null and first.playing:            # leaving the table: the layers fade out together
			var all_quiet := true
			for i in _stem_players.size():
				_stem_gain[i] = move_toward(float(_stem_gain[i]), 0.0, 1.5 * delta)
				_stem_level(i)
				if float(_stem_gain[i]) > 0.0:
					all_quiet = false
			if all_quiet:
				_stems_stop()
		return false
	if _place != "arcade:cards":
		_quiet(2.0, 0.65)
		_place = "arcade:cards"
	if not first.playing:
		for i in _stem_players.size():
			_stem_gain[i] = 0.0
			_stem_level(i)
		for sp: AudioStreamPlayer in _stem_players:   # all at once, so the layers stay in step
			sp.play(0.0)
	else:
		var at: float = first.get_playback_position()     # keep them locked together
		for i in range(1, _stem_players.size()):
			var sp: AudioStreamPlayer = _stem_players[i]
			if absf(sp.get_playback_position() - at) > 0.05 and at > 0.5:
				sp.seek(at)
	var mood := "table"
	var game = world.community_game.game
	if game != null and game.has_method("music_mood"):
		mood = str(game.music_mood())
	var mix: Array = STEM_MIX.get(mood, STEM_MIX["table"])
	for i in _stem_players.size():
		_stem_gain[i] = move_toward(float(_stem_gain[i]), float(mix[i]), STEM_FADE * delta)
		_stem_level(i)
	return true


func _stem_level(i: int) -> void:
	var sp: AudioStreamPlayer = _stem_players[i]
	sp.volume_db = BASE_DB + float(STEM_DB[i]) + linear_to_db(maxf(float(_stem_gain[i]), 0.0001))


func _stems_stop() -> void:
	for i in _stem_players.size():
		(_stem_players[i] as AudioStreamPlayer).stop()
		_stem_gain[i] = 0.0


# ---------------------------------------------------------------- scene scores

# Starts song at from (seconds); loop: hold on [x, y) until a cue (x < 0: no hold).
func score_play(song: String, from: float, loop: Vector2 = Vector2(-1.0, -1.0)) -> void:
	_remember()
	_songs.stop()
	_stems_stop()
	_place = "scene:score"
	_candidate = ""
	_clear_song()
	_state = "resting"
	_timer = 3.0
	for sp in _sc_players:
		sp.stop()
	var stream := _stream(song)
	_sc = song
	_sc_pos = from
	_sc_loop = loop
	_sc_cue = -1.0
	_sc_fade = 0.0
	_sc_len = stream.get_length() if stream != null else from + 30.0
	_sc_live = 0
	_sc_off = not world.music_on
	if stream != null:
		for sp in _sc_players:
			sp.stream = stream
		if world.music_on:
			_sc_players[0].volume_db = _level(song)
			_sc_players[0].play(from)


# Moves the score on to `to` at the next bar (straight away, cross-faded, for a song without a beat grid), and lets
# go of any hold. Nothing happens if it's already there or past it.
func score_cue(to: float) -> void:
	if _sc != "" and _sc_pos < to:
		_sc_cue = to


func score_pos() -> float:
	return _sc_pos if _sc != "" else 1e9


func score_done() -> bool:
	return _sc == "" or _sc_pos >= _sc_len - 0.05


func score_stop() -> void:
	for sp in _sc_players:
		sp.stop()
	_sc = ""


func _score_next_bar(t: float) -> float:
	if not SCORE_GRID.has(_sc):
		return t
	var g: Array = SCORE_GRID[_sc]
	var bar: float = float(g[0]) * float(g[2])
	return float(g[1]) + ceilf((t - float(g[1])) / bar - 0.0001) * bar


func _score_update(delta: float) -> void:
	var live: AudioStreamPlayer = _sc_players[_sc_live]
	var audible: bool = world.music_on and live.playing
	if world.music_on and _sc_off and _sc_pos < _sc_len - 0.1 and live.stream != null:
		_sc_off = false
		live.volume_db = _level(_sc)          # the music came back on: pick the score up where it is
		live.play(_sc_pos)
		audible = true
	elif not world.music_on:
		_sc_off = true
		for sp in _sc_players:
			sp.stop()
	var pos: float = (live.get_playback_position() + AudioServer.get_time_since_last_mix()) if audible else _sc_pos + delta
	if audible and pos < _sc_pos - 1.0 and _sc_loop.x < 0.0:
		pos = _sc_pos + delta                 # the player wrapped round at the song's end
	if _sc_cue >= 0.0:
		var at := _score_next_bar(_sc_pos)
		if pos >= at:
			var to := _sc_cue + (pos - at)
			_sc_cue = -1.0
			_sc_loop = Vector2(-1.0, -1.0)
			_score_jump(to, 0.03 if SCORE_GRID.has(_sc) else 0.6)
			pos = to
	elif _sc_loop.x >= 0.0 and pos >= _sc_loop.y:
		pos = _sc_loop.x + (pos - _sc_loop.y)
		_score_jump(pos, 0.03 if SCORE_GRID.has(_sc) else 0.35)     # on the bar, or a soft seam
	_sc_pos = minf(pos, _sc_len)
	if _sc_fade > 0.0:
		_sc_fade = maxf(0.0, _sc_fade - delta)
		var k := _sc_fade / _sc_fade_len
		_sc_players[_sc_live].volume_db = _level(_sc) - 40.0 * k
		var old: AudioStreamPlayer = _sc_players[1 - _sc_live]
		old.volume_db = _level(_sc) - 40.0 * (1.0 - k)
		if _sc_fade <= 0.0:
			old.stop()


func _score_jump(to: float, fade: float) -> void:
	if not world.music_on:
		return
	_sc_live = 1 - _sc_live
	var sp: AudioStreamPlayer = _sc_players[_sc_live]
	sp.volume_db = _level(_sc) - 40.0
	sp.play(to)
	_sc_fade = fade
	_sc_fade_len = fade


# The songs that suit where and when the player is now (only those whose files are in).
func playlist() -> Array:
	var hour := float(world.minutes) / 60.0
	var names: Array = []
	if PLACE_SONGS.has(_place):
		names = PLACE_SONGS[_place]
	elif _place.begins_with("arcade:"):
		names = [_place.substr(7)]       # the one song the cabinet's game asked for, round and round
	elif _place.begins_with("fest:"):
		names = [_place.substr(5)]
	elif _place == "agri" and hour >= 6.0 and hour < 21.0:
		names = AGRI_SONGS
	elif hour < 9.0:
		names = MORNING_SONGS
	elif hour >= 21.0:
		names = NIGHT_SONGS
	elif hour >= 18.0:
		names = EVENING_SONGS
	elif hour >= 12.0 and hour < 15.0:
		names = LUNCH_SONGS
	else:
		var date: Array = Bridge.season_date(int(world.day))
		var season: Array = SEASON_SONGS.get(str(date[0]), [])
		names = season + DAY_SONGS
	var songs: Array = []
	for song: String in names:
		if _exists(song):
			songs.append(song)
	if songs.is_empty():
		songs.append("moonlit_morning")
	return songs


# A song cut short a moment ago comes back first; otherwise any but the one just heard.
func _choose(songs: Array) -> String:
	var recent := ""
	for song: String in songs:
		if _resumable(song) and (recent == "" or _resume[song][1] > _resume[recent][1]):
			recent = song
	if recent != "":
		return recent
	var options: Array = []
	for song: String in songs:
		if song != _last and song != _song:
			options.append(song)
	if options.is_empty():
		options = songs
	return str(options[_rng.randi_range(0, options.size() - 1)])


func _resumable(song: String) -> bool:
	if not _resume.has(song):
		return false
	var saved: Array = _resume[song]
	return _clock - float(saved[1]) < RESUME_FOR


# Somewhere with its own songs (Bram's, the mines, a flight, the greenhouse by day...) rather than the station's.
func _has_own_songs() -> bool:
	if PLACE_SONGS.has(_place) or _place.begins_with("fest:") or _place.begins_with("arcade:"):
		return true
	var hour := float(world.minutes) / 60.0
	return _place == "agri" and hour >= 6.0 and hour < 21.0


func _place_now() -> String:
	if world.creator != null and world.creator.open:
		return "creator"
	if world.community_game != null and world.community_game.open:
		var song := _arcade_song()
		if song != "":
			return "arcade:" + song
	var festival: String = world.festival_song()
	if festival != "":
		return "fest:" + festival
	if world.battle != null and world.battle.open and (PLACE_SONGS["battle"] as Array).any(_exists):
		return "battle"
	if world._in_space():
		return "space"
	var area: String = world.current_area
	if area.begins_with("sun_"):
		return "glare"
	if area in ["mine", "tunnels", "lake"] or area.begins_with("cav_"):
		return "mines"
	if area in ["springfarm", "el_farmhouse", "el_farmshed"]:
		return "wellspring"
	if area.begins_with("nightfall") or area == "warden":
		return "nightfall"
	if _everlight(area):
		return "everlight"
	if area == "hotel":
		return "hotel"
	if area.begins_with("aptPlayer") or area.begins_with("aptCoop"):     # (and their bigger versions, 3 Dec)
		return "agri"          # the apartments open onto the farm's porch: the farm's songs carry on indoors
	if area == "bram" or area == "mess" or area == "top" or area == "lounge" or area == "agri":
		return area
	return "station"


# The song a cabinet's game wants now ("" for none): Belt Runner has one; The Gloaming Table picks by dealer.
func _arcade_song() -> String:
	var cabinet = world.community_game
	var song := ""
	if str(cabinet.kind) == "rocks":
		song = "arcade_belt_runner"
	elif str(cabinet.kind) == "cards" and cabinet.game != null and cabinet.game.has_method("music"):
		song = str(cabinet.game.music())
		if song == "" and ResourceLoader.exists("res://opening/opening.tscn"):
			return "opening"
		if song != "" and not _exists(song):
			song = "gloaming_table_main"
	return song if _exists(song) else ""


func _ambient_now(place: String) -> String:
	if world.title != null and world.title.open:
		return ""
	if world.cutscene != null and world.cutscene.running and str(world.cutscene.amb_mode) != "":
		return "" if str(world.cutscene.amb_mode) == "none" else str(world.cutscene.amb_mode)
	if place == "creator":
		return ""
	# Glimmerjack (The Gloaming Table): no room bed under its music. Its far-off voices droned against the Suno theme
	# (Zachary, 10 Dec: "this deep ahhhhh ahhhh voice like sound in the backgorund ... please remove").
	if world.community_game != null and world.community_game.open and str(world.community_game.kind) == "cards":
		return ""
	# The Reliquary, the Custodians' screen: its own slow glow of glass tones while it's open (30 Nov, Zachary:
	# "some magical ambiance for the relics"), in place of wherever you're standing.
	if world.datapad != null and world.datapad.pad != null and str(world.datapad.pad.page) == "Relics":
		return "amb_reliquary"
	if world.battle != null and world.battle.open:
		return "amb_ship"                # inside your ship in a fight: engine throb and console blips (29 Nov)
	if place == "space" or place == "battle":
		return "amb_space"
	if place.begins_with("fest:"):
		return "amb_festival" if str(world.fest_state) == "on" else ""     # the crowd, while it's on (30 Nov)
	var area: String = world.current_area
	if area.begins_with("sun_"):
		return "amb_glare"               # the Glare (9 Dec): hot wind over glass, and glass ticking as it cools
	if place == "mines" or area == "lake":
		return "ambience/hollow"
	# 24 Nov, Zachary: the old station bed was "a static noise in the background ... very annoying". The 29 Nov beds
	# (tools/el_sounds.py) have no hiss: a low hum with something far off now and then, and crickets in the
	# Agri Complex at night. The Agri Complex stays quiet by day.
	var hour := float(world.minutes) / 60.0
	if place == "agri":
		return "amb_crickets" if hour >= 20.0 or hour < 6.0 else ""
	# Everlight Falls (29 Nov, tools/el_sounds.py group everlight). The falls and the stream are heard on top of the
	# village's bed as you get near them (environment_audio.gd). Nightfall is the uneasy deep bed until the
	# Warden's ward lamps are lit, then the calmer night.
	if area in ["tidelight", "timber", "sunward", "springfarm"]:
		return "ambience/evening"
	if area == "upperlake":
		return "ambience/upland"
	if area.begins_with("nightfall") or area == "warden":
		return "amb_nightfall" if bool(world.story_flags.get("ward_lamps", false)) else "amb_nightfall_deep"
	if area.begins_with("el_"):
		return ""                        # inside the villagers' houses: quiet (29 Nov)
	if area == "crash_site":
		return ""                        # the crash site has its cutscene's
	return "ambience/habitat"


func _amb_stream(bed: String):
	if not _amb_streams.has(bed):
		var found = null
		for ext in ["ogg", "wav"]:
			var path := "res://audio/%s.%s" % [bed, ext]
			if ResourceLoader.exists(path):
				found = _looping(load(path))
				break
		_amb_streams[bed] = found
	return _amb_streams[bed]


func _update_ambient(delta: float, place: String) -> void:
	_beds.advance(delta, _trim)
	var want := _ambient_now(place)
	if want == _amb_name:
		return
	_amb_name = want
	var stream: AudioStream = _amb_stream(want) if want != "" else null
	if stream == null:
		_beds.silence(.65)
		return
	var level := AMB_DB
	if want in ["amb_crickets", "amb_nightfall", "amb_nightfall_deep"]:
		level -= 3.0
	amb = _beds.cue(want, stream, level, 1.45)


func _remember() -> void:
	if _song == "" or not player.playing or LOOP_FROM.has(_song):
		return
	var at := player.get_playback_position()
	# A few seconds of an ending can sound like a broken arrival cue.
	if player.stream.get_length() - at > 4.0:
		_resume[_song] = [at, _clock]


func _clear_song() -> void:
	_song = ""
	_timer = 0.0


func _quiet(wait := -1.0, seconds := FADE) -> void:
	_remember()
	_songs.silence(seconds)
	var left := _timer if _state == "resting" else 0.0
	_clear_song()
	_rest()
	_timer = wait if wait >= 0.0 else maxf(left, _timer)


func _rest() -> void:
	var span := QUIET
	if _place in ["space", "battle"]:
		span = SPACE_QUIET
	elif _has_own_songs():
		span = PLACE_QUIET
	_state = "resting"
	_timer = _rng.randf_range(span.x, span.y)


func _switch_to(song: String, seconds := FADE) -> void:
	if _song == song and player.playing:
		return
	var stream := _stream(song)
	if stream == null:
		_quiet()
		return
	_remember()
	var at := float(_resume[song][0]) if _resumable(song) else 0.0
	_resume.erase(song)
	# The title animation uses this track's playhead. On a new visit
	# it always needs the intro, even if the previous one is fading out.
	player = _songs.cue(song, stream, _level(song), seconds, at, LOOP_FROM.has(song))
	world.music = player
	_song = song
	_last = song
	_state = "playing"


# The Gloaming Table's title lands on the downbeat of the incoming song.
func song_time(song: String) -> float:
	if _song != song or _state != "playing" or not player.playing:
		return -1.0
	return player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func _on_finished() -> void:
	_resume.erase(_song)
	if _place.begins_with("arcade:") and world.music_on:
		# Fallback for a cabinet theme in a format without native loop points.
		player = _songs.cue(_song, _stream(_song), _level(_song), 0.0, float(LOOP_FROM.get(_song, 0.0)))
		world.music = player
		return
	_clear_song()
	_rest()


func _level(song: String) -> float:
	if not SONGS.has(song):
		return BASE_DB
	var entry: Array = SONGS[song]
	return BASE_DB + float(entry[1])


func _exists(song: String) -> bool:
	return _path(song) != ""


# The song's file: as named in SONGS, or the same name as .ogg or .wav (free music often comes as those).
func _path(song: String) -> String:
	if not SONGS.has(song):
		return ""
	var named: String = MUSIC_DIR + str(SONGS[song][0])
	for p in [named, named.get_basename() + ".ogg", named.get_basename() + ".wav"]:
		if ResourceLoader.exists(p):
			return p
	return ""


func _stream(song: String) -> AudioStream:
	if _streams.has(song):
		return _streams[song]
	if not _exists(song):
		return null
	var stream: AudioStream = load(_path(song))
	if song.begins_with("gloaming_table_") or song == "arcade_belt_runner":
		stream = _looping(stream, float(LOOP_FROM.get(song, 0.0)))
	_streams[song] = stream
	return stream


# Use sample-accurate looping. The cache can also hold the same asset as
# a one-shot, so do not change the imported resource's playback settings.
static func _looping(source: AudioStream, offset := 0.0) -> AudioStream:
	var loop: AudioStream = source.duplicate()
	if loop is AudioStreamOggVorbis or loop is AudioStreamMP3:
		loop.loop_offset = offset
		loop.loop = true
	elif loop is AudioStreamWAV:
		loop.loop_begin = roundi(offset * loop.mix_rate)
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return loop


# ---------------------------------------------------------------- Everlight Falls (29 Nov)
# The twilight planet's sectors and the villagers' houses (keys starting "el_"): no clock, one long dusk.
static func _everlight(area: String) -> bool:
	return area in ["tidelight", "springfarm", "sunward", "upperlake", "timber", "warden"] or area.begins_with("nightfall") or area.begins_with("el_")



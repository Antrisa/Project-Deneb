extends SceneTree

const Director = preload("res://scripts/music_director.gd")
const Bus = preload("res://scripts/sound_bus.gd")

class Table:
	var song := ""
	func music() -> String:
		return song

class Stage extends Node:
	var music := AudioStreamPlayer.new()
	var current_area := "main"
	var music_on := true
	var title := {"open": false}
	var ship_map := {"open": false}
	var battle := {"open": false}
	var creator := {"open": false}
	var community_game := {"open": false, "kind": "cards", "game": Table.new()}
	var dialogue := {"active": false}
	var cutscene := {"running": false, "music_mode": "", "amb_mode": ""}
	var datapad := {"pad": {"page": "HUD"}}
	var story_flags := {}
	var fest_state := ""
	var minutes := 800.0
	var day := 4

	func _in_space() -> bool:
		return ship_map.open or battle.open

	func festival_song() -> String:
		return "spring_shift" if fest_state == "on" else ""

var game := Stage.new()
var director := Director.new()
var failed := 0
var count := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	count += 1
	if not ok:
		push_error(message)
		failed += 1


func tick(seconds: float):
	var n := ceili(seconds * 60)
	for i in n:
		director.update(seconds / n)


func playing(group) -> int:
	var n := 0
	for c in group.channels:
		if c.player.playing:
			n += 1
	return n


func check_fade(group, label: String) -> void:
	var total := 0.0
	for c in group.channels:
		if c.player.playing:
			var gain := db_to_linear(c.player.volume_db - c.db)
			total += gain * gain
	check(playing(group) == 2, label + " overlap")
	check(is_equal_approx(total, 1.0), label + " equal power")


func visit(area: String, target: String, bed: String) -> void:
	game.current_area = area
	tick(2.4)
	check(director._place == target and director.playlist().has(director._song), "arrival " + area)
	check(director._amb_name == bed and playing(director._beds) == int(bed != ""), "sound bed " + area)
	check(game.music == director.player and playing(director._songs) == 1, "single foreground " + area)


func run():
	root.add_child(game)
	Bus.ensure(&"Music")
	Bus.ensure(&"Sounds")
	Bus.ensure(&"Ambience", &"Sounds")
	game.music.bus = &"Music"
	game.add_child(game.music)
	game.add_child(director)
	director.setup(game, game.music)
	director._rng.seed = 741
	visit("main", "station", "ambience/habitat")
	var original := game.music
	var first := director._song
	game.current_area = "bram"
	tick(.13)
	game.current_area = "main"
	tick(.5)
	check(game.music == original and playing(director._songs) == 1, "skimming a threshold")
	game.music.seek(19.5)
	await create_timer(.24).timeout
	game.current_area = "bram"
	tick(1.05)
	check_fade(director._songs, "shop")
	check(original.playing and game.music != original, "shop runs on second transport")
	game.current_area = "main"
	tick(.26)
	check(game.music == original and director._song == first, "reverse a fade in place")
	tick(1.8)
	check(playing(director._songs) == 1, "reverse releases the second channel")
	visit("bram", "bram", "ambience/habitat")
	visit("main", "station", "ambience/habitat")
	await create_timer(.25).timeout
	check(director._song == first and game.music.get_playback_position() >= 19.4, "resume track position")
	game.current_area = "tidelight"
	tick(1.05)
	check_fade(director._songs, "Everlight")
	check_fade(director._beds, "wind")
	visit("tidelight", "everlight", "ambience/evening")
	check(director._song == "lit_window_across_the_station", "summer sunset")
	original = game.music
	game.minutes = 390
	visit("el_wren", "everlight", "")
	visit("timber", "everlight", "ambience/evening")
	visit("upperlake", "everlight", "ambience/upland")
	check(game.music == original, "cottage, forest and lake share the same song")
	visit("nightfall", "nightfall", "amb_nightfall_deep")
	check(director._song == "stary_night", "dark side music")
	game.story_flags.ward_lamps = true
	visit("warden", "nightfall", "amb_nightfall")
	visit("sun_1", "glare", "amb_glare")
	visit("springfarm", "wellspring", "ambience/evening")
	original = game.music
	visit("el_farmhouse", "wellspring", "")
	visit("el_farmshed", "wellspring", "")
	check(game.music == original, "carry farm song indoors")
	visit("hotel", "hotel", "ambience/habitat")
	visit("mine", "mines", "ambience/hollow")
	visit("lake", "mines", "ambience/hollow")
	visit("agri", "agri", "")
	visit("aptPlayer_msc", "agri", "")
	game.minutes = 1320
	tick(2)
	check(director._amb_name == "amb_crickets", "evening in the dome")
	visit("top", "top", "ambience/habitat")
	game.fest_state = "on"
	visit("top", "fest:spring_shift", "amb_festival")
	visit("tidelight", "fest:spring_shift", "amb_festival")
	game.fest_state = ""
	game.ship_map.open = true
	visit("top", "space", "amb_space")
	game.battle.open = true
	visit("top", "battle", "amb_ship")
	game.battle.open = false
	game.ship_map.open = false
	visit("top", "top", "ambience/habitat")
	game.dialogue.active = true
	tick(1.0)
	check(game.music.volume_db < director._level(director._song) - 2, "dialogue softens the score")
	game.dialogue.active = false
	tick(4.0)
	check(absf(game.music.volume_db - director._level(director._song)) < .05, "release under dialogue")
	game.current_area = "springfarm"
	tick(.52)
	game.current_area = "nightfall"
	tick(.45)
	var power := 0.0
	for c in director._songs.channels:
		power += c.power
	check(power > .9, "two quick thresholds preserve the audible part of the first song")
	game.current_area = "mess"
	tick(.55)
	check(director._songs.channels.size() <= 3 and director._beds.channels.size() <= 3, "bounded rapid changes")
	game.title.open = true
	tick(.75)
	for c in director._songs.channels:
		check(not c.player.playing or c.player.stream_paused, "menu pauses all music")
	check(playing(director._beds) == 0, "title room is quiet")
	game.title.open = false
	tick(.01)
	game.music_on = false
	tick(.01)
	check(playing(director._songs) == 0, "M stops both sides of a mix")
	game.music_on = true
	visit("mess", "mess", "ambience/habitat")
	game.community_game.open = true
	tick(2.0)
	check(playing(director._songs) == 0 and playing(director._beds) == 0, "no score over the arcade's own intro")
	game.community_game.game.song = "gloaming_table_title"
	tick(.6)
	await create_timer(.27).timeout
	check(director.song_time("gloaming_table_title") >= 0.0, "cabinet clock")
	check(game.music.stream.loop and absf(game.music.stream.loop_offset - 18.03) < .001, "go round after the intro")
	game.community_game.game.song = "gloaming_table_boss"
	tick(.8)
	check(director._song == "gloaming_table_boss" and game.music.stream.loop, "change dealers")
	game.community_game.open = false
	visit("top", "top", "ambience/habitat")
	game.cutscene.running = true
	game.cutscene.music_mode = "space_battle"
	game.cutscene.amb_mode = "amb_space_storm"
	tick(2)
	check(director._song == "space_battle" and director._amb_name == "amb_space_storm", "scripted override")
	game.cutscene.music_mode = "silence"
	game.cutscene.amb_mode = "none"
	tick(.82)
	check(playing(director._songs) + playing(director._beds) == 0, "scripted silence")
	game.cutscene.music_mode = "score"
	game.music_on = false
	director.score_play("space_battle", 1.0)
	tick(.5)
	check(absf(director.score_pos() - 1.5) < .01, "muted score still advances")
	director.score_cue(17.1)
	tick(2.0)
	check(director.score_pos() >= 17.1, "bar-aligned cue while muted")
	game.music_on = true
	tick(.016)
	check(director._sc_players[director._sc_live].playing, "resume the scene score")
	game.cutscene.running = false
	visit("top", "top", "ambience/habitat")
	check(director._sc.is_empty(), "scene score released")
	# Complete a song in an ordinary room. Keep the long quiet interval
	# even when the next door leads to another ordinary room.
	visit("agri", "agri", "amb_crickets")
	game.current_area = "main"
	tick(2.0)
	director._songs.stop()
	director._on_finished()
	check(director._timer >= 60.0 and director._timer <= 180.0, "long station rest")
	game.current_area = "library"
	tick(2.0)
	check(playing(director._songs) == 0, "walking in a quiet interval")
	game.queue_free()
	await create_timer(.36).timeout
	print("Music director: %d checks, %d failed" % [count, failed])
	quit(failed)

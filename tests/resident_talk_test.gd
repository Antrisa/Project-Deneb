extends SceneTree
# What residents say when you chat (scripts/resident_talk.gd) and to each other (scripts/overheard.gd).
#   godot --headless --script res://tests/resident_talk_test.gd
const ResidentTalk = preload("res://scripts/resident_talk.gd")
const PlayerState = preload("res://scripts/player_state.gd")
var s
var fails := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)


func fresh_day(day: int) -> void:
	s.day = day
	for who in s.persons:
		s.persons[who]["talked_today"] = false
		s.persons[who]["talks_today"] = 0


func run() -> void:
	s = load("res://main.tscn").instantiate()
	root.add_child(s)
	await process_frame
	s.set_process(false)
	s.creator.open = false
	s.title.open = false
	var t = s.talk
	s.minutes = 720.0
	s.energy = s.max_energy

	s.leviathan_slain = false          # (whatever save this machine has)
	s.story_flags.clear()
	s.events_seen.clear()
	s.spouse = ""
	s.partner = ""
	for who in s.persons:
		s.persons[who]["friendship"] = 0
		s.persons[who]["heard"] = {}

	# every "when" word means something, for every line (an unknown one pushes an error and is caught here)
	var kinds := ["news", "old", "seen", "flag", "no", "eve", "after", "bday", "here", "sky", "night", "new", "last"]
	var plain := ["spring", "summer", "autumn", "winter", "early", "late", "hurt", "tired", "dating", "missed", "thanks", "ate"]
	var total := 0
	for who in t._lines:
		check(s.persons.has(who), "%s isn't a resident" % who)
		for e in t._lines[who]:
			total += 1
			for word in str(e[0]).split(" ", false):
				check(kinds.has(word.get_slice(":", 0)) or plain.has(word) or word.begins_with("@")
					or (word.length() == 2 and word[0] in ["h", "u"] and word[1].is_valid_int()), "%s: '%s'" % [who, word])
				t.holds(word, who)
	for c in s.overheard.Data.TALK:
		check(s.persons.has(c[1]) and s.persons.has(c[2]), "overheard: %s, %s" % [c[1], c[2]])
		t.holds(c[0], c[1])
	print("%d lines, %d overheard conversations" % [total, s.overheard.Data.TALK.size()])

	# a new game: nothing is news, and nobody repeats themselves for as long as they've something else to say
	t.note_news()
	fresh_day(2)
	s.persons["Zaas"]["met"] = true
	var heard := {}
	var repeats := 0
	for i in 14:                       # a week, two chats a day, friendship growing as it does in play
		if i % 2 == 0:
			fresh_day(2 + i / 2)
			s.persons["Zaas"]["last_talk"] = s.day - 1
			t.spoke("Zaas")
			s._add_friendship("Zaas", 20)
		var line: String = t.chat("Zaas", s._day_line("Zaas"))
		if heard.has(line) and i - int(heard[line]) < 8:
			repeats += 1
			print("again: ", line)
		heard[line] = i
	check(repeats == 0, "Zaas said the same thing within four days, %d times" % repeats)

	# hearts open up more
	check(not t.holds("h4", "Zaas"), "no hearts yet")
	s.persons["Zaas"]["friendship"] = 400
	check(t.holds("h4", "Zaas") and not t.holds("h6", "Zaas") and t.holds("u6", "Zaas"), "four hearts")

	# news: said first, once, and only while it's fresh
	fresh_day(20)
	s.persons["Garrick"]["met"] = true
	s.persons["Garrick"]["last_talk"] = 19
	s.leviathan_slain = true
	t.note_news()
	check(int(s.story_flags["news_leviathan"]) == 20, "the Leviathan's day is written down")
	t.spoke("Garrick")
	var news: String = t.chat("Garrick", "a weekday line")
	check(news.contains("under the floor"), "Garrick brings up the Leviathan, said: " + news)
	check(t.chat("Garrick", "a weekday line") == "a weekday line", "then the weekday line")
	check(t.chat("Garrick", "a weekday line") != "a weekday line", "and that only once")
	fresh_day(21)
	t.spoke("Garrick")
	check(t.timely("Garrick", true) != news, "news isn't repeated")
	check(t.holds("news:leviathan", "Garrick"), "still news the day after")
	s.day = 20 + ResidentTalk.NEWS_DAYS + 1
	check(not t.holds("news:leviathan", "Garrick") and t.holds("old:leviathan", "Garrick"), "old news later")

	# a save from before this: what had already happened isn't fresh
	for key in s.story_flags.keys():
		if str(key).begins_with("news_"):
			s.story_flags.erase(key)
	t.note_news()
	check(not t.holds("news:leviathan", "Garrick") and t.holds("old:leviathan", "Garrick"), "an old save's news is old")

	# a week away, a gift, a wound, a collapse, a strange night
	fresh_day(40)
	s.persons["Moro"]["last_talk"] = 30
	t.spoke("Moro")
	check(t.holds("missed", "Moro") and t.timely("Moro").contains("cup"), "Moro missed you")
	t.gift("Tikka", "crater_potato")
	check(not t.holds("ate", "Tikka"), "not the same day")
	s.day = 41
	check(t.holds("ate", "Tikka") and not t.holds("thanks", "Tikka"), "a potato is eaten")
	t.gift("Tikka", "iron_bar")
	s.day = 42
	check(t.holds("thanks", "Tikka") and not t.holds("ate", "Tikka"), "an iron bar is kept")
	check(not t._filled("Tikka", "Your {gift}.").contains("{"), "the gift has a name")
	s.story_flags[ResidentTalk.FELL] = 42
	check(t.holds("news:collapse", "Pip") and s.is_own_flag(ResidentTalk.FELL), "a collapse is your own news")
	s.night_events.record = {"log": {"meteors": 42}}
	check(t.holds("night:meteors", "Kit") and not t.holds("night:tremor", "Kit"), "last night's meteors")
	s.day = 45
	check(not t.holds("night:meteors", "Kit"), "and not three days later")

	# the person you marry doesn't congratulate you
	s.spouse = "Freya"
	s.married_day = 45
	check(not t.holds("news:wedding", "Freya") and t.holds("news:wedding", "Saffi"), "wedding wishes")
	for i in 10:
		check(not t.at_home("Freya").contains("{"), "a line at home is whole")
	s.spouse = ""

	# festivals
	for d in range(1, 124):
		if s.festival_on(d) == "landing_day":
			s.day = d - 2
			check(t.holds("eve:landing_day", "Saffi"), "two days before Landing Day")
			s.day = d + 2
			check(t.holds("after:landing_day", "Saffi") and not t.holds("eve:landing_day", "Saffi"), "two days after")
			break

	# kept in the save, per player
	var kept: Dictionary = s.me.to_dict()["bonds"]["Garrick"]
	check((kept["heard"] as Dictionary).size() == (s.persons["Garrick"]["heard"] as Dictionary).size(), "heard lines go with the player")
	var other = PlayerState.make(2, 100, 270)
	other.meet_everyone_from(s.persons)
	check((other.persons["Garrick"]["heard"] as Dictionary).is_empty(), "a second player has heard nothing")
	other.persons["Garrick"]["heard"][1] = 1         # not a shared or read-only dictionary
	check(not (s.persons["Garrick"]["heard"] as Dictionary).has(1), "and keeps their own")
	for i in 200:
		t._mark("Garrick", i)
	check((s.persons["Garrick"]["heard"] as Dictionary).size() == ResidentTalk.HEARD_KEPT, "memory has a limit")

	# talking to everyone, everywhere they go, for a week
	var said := {}
	for d in range(50, 57):
		fresh_day(d)
		for m in [560, 760, 1130]:
			s.minutes = m
			s._snap_residents()
			for r in s.residents:
				if r.away:
					continue
				var line: String = t.chat(r.who, s._day_line(r.who))
				check(line.length() > 1 and not line.begins_with("@") and not line.contains("{gift}"), "%s: '%s'" % [r.who, line])
				said[line] = true
	print("%d different lines in a week of talking to everyone" % said.size())

	# overheard: a pair near you start by themselves, and stop when you talk to someone
	s.day = 50
	var o = s.overheard
	var began := false
	for m in range(700, 1200, 20):
		s.minutes = m
		s._snap_residents()
		for r in s.residents:
			if r.away or not r._settled or r._act == "sleep":
				continue
			s.current_area = r.area
			s.player.position = r.position
			for other_r in s.residents:
				other_r.visible = not other_r.away and other_r.area == r.area
			o._start()
			if not o.speaking.is_empty():
				began = true
				break
		if began:
			break
	check(began, "someone was talking that day")
	if began:
		o._area = s.current_area
		o.tick(0.1, false)
		check(not o.speaking.is_empty(), "they carry on")
		o.tick(20.0, false)
		check(o._at == 1 or o.speaking.is_empty(), "the other one answers")
		o.tick(0.1, true)
		check(o.speaking.is_empty(), "a talk breaks it off")
	print("PASS: resident talk" if fails == 0 else "%d FAILED" % fails)
	for n in s.find_children("*", "AudioStreamPlayer", true, false):
		n.stop()
		n.stream = null
	s.queue_free()
	await process_frame
	quit(1 if fails > 0 else 0)

extends RefCounted
# Festivals (Zachary, 29 Nov: "do we need to do holidays" ... "yah like stardew where you cant enter whatever sector
# they are taking part in before the festival starts"). Stardew Valley's rules, in scripts/main.gd (festivals):
#   - On the day, everyone on the station is in the festival's sector setting up, out of sight, and the sector is
#     closed: its doors, lifts, walkways and S.A.R.A.'s pad turn you back until "opens".
#   - Walk in between "opens" and "last_entry" and the festival starts: the set dressing goes up, everyone is at
#     their spot, the arrival scene plays, and the clock stands still while you're there.
#   - Talk to everyone (each has a line for the day), do the day's activity, then talk to the host (or use the
#     "bell" prop) to start the main event. It ends the festival: the clock jumps to "ends" and everyone goes home.
#   - Walking out first asks, and ends it too. Not there by "last_entry": everyone goes back to their day.
#   - The station calendar marks the day, the morning toast says so, and a letter comes the day before (mail_data).
#
# FESTIVALS: id -> {
#   "name", "season", "date": the day it falls on (scripts/datapad_bridge.gd season_date: Spring has 28 days,
#           the others 31), "area": the sector it takes over, "where": what the toasts call it,
#   "opens", "last_entry", "ends": minutes after midnight,
#   "host": who starts the main event; "ask": the host's question; "start": the answer that starts it,
#   "arrive": the scene as you walk in, "main": the main event (both in scripts/story_scenes.gd),
#   "music": the song while it's on (scripts/music_director.gd), "news": the morning toast,
#   "mail": a letter that comes the morning after the main event (scripts/mail_data.gd),
#   "props": set dressing while it's on, [art, x, y, w, h, title] as CONCOURSE_PROPS (art/lunar/<art>.png); each
#            blocks its tiles. "use": props you can use, title -> what ("pot": the potluck, "bell": the main event),
#   "spots": who stands where while it's on, [x, y, facing]; anyone on the station who isn't listed keeps their day,
#   "lines": what each says to you there (S.A.R.A. from her pad). Lines by Claude, for Zachary to change.
# }
# tests/check_heart_events.py checks every spot is open floor, off the props, and nobody shares one.
#
# Still outlines (docs/story/STORY_ARCS.md section 6): the Grand Hotel Inspection, Midsummer Star-Gaze, the Forge
# Tourney, the Potluck Cook-Off, the Founders' Fair, the Deep-Core Soak, Terran Yule Tide and Winter Lights.

const FESTIVALS := {
	"landing_day": {
		"name": "Landing Day", "season": "Spring", "date": 20,
		"area": "main", "where": "the Concourse",
		"opens": 540, "last_entry": 840, "ends": 1320,
		"host": "Saffi",
		"ask": "[happy] Shall we ring the bell? Once it goes, it's the pot, a speech, and the photo.",
		"start": "Ring the bell",
		"arrive": "landing_day_arrive", "main": "landing_day_main",
		"music": "echo_landing", "mail": "landing_day_photo",
		"news": "Landing Day! Saffi's potluck on the Concourse, from 9:00 am. Bring something for the pot.",
		"props": [
			["mess_table", 112, 101, 3, 2, "Potluck table"],
			["festival_pot", 116, 101, 1, 2, "Saffi's helmet pot"],
			["festival_bell", 108, 94, 1, 2, "The transport's bell"],
			["banner_pole", 106, 85, 1, 2, "Landing Day banner"],
			["banner_pole", 124, 85, 1, 2, "Landing Day banner"],
			["banner_pole", 106, 105, 1, 2, "Landing Day banner"],
			["banner_pole", 124, 105, 1, 2, "Landing Day banner"],
		],
		"use": {"Saffi's helmet pot": "pot", "The transport's bell": "bell"},
		"spots": {
			"Saffi": [115, 100, "d"], "Jasper": [113, 100, "d"], "Evarra": [111, 101, "r"],
			"Garrick": [109, 96, "d"], "Kit": [110, 97, "r"],
			"Pip": [120, 96, "l"], "Nub": [120, 95, "l"],
			"Rusk": [123, 92, "d"], "Bram": [123, 98, "l"],
			"Tikka": [107, 90, "r"], "Sesska": [108, 90, "l"],
			"Maren": [106, 99, "r"], "Owen": [107, 99, "l"], "Quill": [106, 101, "u"],
			"Tobbin": [118, 104, "u"], "Merrow": [119, 104, "l"],
			"Freya": [110, 88, "d"], "Job": [111, 88, "l"],
			"Zaas": [119, 90, "u"], "Tar'Besh": [113, 91, "d"],
			"Vzz'ket": [128, 96, "l"], "Ix'ali": [127, 94, "l"], "Ooma": [131, 94, "l"],
			"Artie": [121, 101, "u"], "Stu": [109, 103, "u"], "Eshu": [127, 103, "l"], "Ana": [128, 104, "l"],
		},
		"lines": {
			"Saffi": ["[happy] Happy Landing Day! Put something in the pot, have a word with everyone, then come and find me."],
			"Garrick": ["That bell came off the transport. Every year I carry it down from Reception, and every year it's heavier.",
				"[happy] Don't tell Saffi I said that."],
			"Kit": ["[happy] I was a baby when we landed! In a sling! I don't remember any of it.",
				"Mum says I cried the whole way down. Dad says that was him."],
			"Jasper": ["[happy] I am not cooking today. I am a guest.", "...I may have put a little something in the pot. Professionally."],
			"Evarra": ["Half this table is Jasper's and half is mine, and we have argued about which half all morning.",
				"[happy] Try my bread, then try his, then tell me mine is better."],
			"Bram": ["[happy] One day a year nobody buys anything, and I don't mind. Don't tell anyone. It would ruin me."],
			"Rusk": ["Drinks are free today, from the tap marked FREE. The tap marked RUSK is mine. Learn the difference early."],
			"Tikka": ["[happy] I hung every one of those banners. All four hands. Sesska supervised."],
			"Sesska": ["The banners are my weaving: the moon over the crater, the night they came down.",
				"Tikka hung them. Crooked. I love her anyway."],
			"Maren": ["I'm off duty. Mostly. Somebody always eats too many of Evarra's buns, and it's always Nub."],
			"Owen": ["The library keeps a copy of every Landing Day photo. Forty faces in the first one. Look how many there are now."],
			"Quill": ["[surprised] There are a great many people here and none of them have washed their hands. I counted.",
				"...It is a lovely day, though."],
			"Pip": ["[happy] Gran says I can have two buns. So I'm going to have two buns. Twice."],
			"Nub": ["[happy] Did you put something in the pot? Was it on fire? I put in a potato. It's a good potato."],
			"Tobbin": ["I built that table. Well. I built most of that table. The leg on the left is a promise."],
			"Merrow": ["Every drop in that pot came through my pipes. I like to think that makes me the main ingredient."],
			"Freya": ["[happy] Best day of the year! No ships, no heaters, nothing to hit. I keep reaching for a spanner."],
			"Job": ["Back home we'd have a crawfish boil for a day like this, cher. Up here we got Saffi's helmet.",
				"[happy] Ain't complainin'."],
			"Zaas": ["[happy] Ahoy! A fine muster. All hands present and accounted for. I counted twice. Once was the fountain."],
			"Tar'Besh": ["The hull plate they all signed is in my museum. Kit's handprint is very small.",
				"It is the only exhibit I dust twice."],
			"Vzz'ket": ["I am not guarding today. Saffi was very clear.", "...I am standing near the exits. That is different."],
			"Ix'ali": ["Where I come from, a feast day means a tourney. Here it means soup.", "...I am coming round to soup."],
			"Ooma": ["Ahh. The kiosk is shut today. On Landing Day, even Ooma gives things away. Small things. Do not tell my cousins."],
			"Artie": ["I slept through who knows how many holidays in that pod. This one, I'm staying awake for."],
			"Stu": ["[happy] I brought the hotel's best tray! The hotel doesn't know. Nobody tell the hotel."],
			"Eshu": ["The post doesn't stop for Landing Day. But the courier does, for an hour. Or three."],
			"Ana": ["[sad] Saffi asked me to come. I didn't think she meant it.", "...The soup smells good. Don't tell anyone I said so."],
			"Sara": ["[happy] Happy Landing Day, {name}! I talked forty people down into this crater, once. Now look at them.",
				"Don't miss the photo. I take it every year, and I am getting rather good at it."],
		},
	},
	# The Everlight Fishing Derby (30 Nov, Zachary: "a fishing contest at everlight falls, once a year"). By the
	# stream bar; Moro hosts. His bell starts the derby itself: two and a half minutes to land the best haul
	# (main.gd _derby_start; each fish scores 10 a point of fight). Moro, Tav'rin, Wren and Okko fish too, and the
	# best haul wins Moro's trophy. "derby": true marks it: there's no main-event scene.
	"fishing_derby": {
		"name": "the Fishing Derby", "season": "Summer", "date": 14,
		"area": "tidelight", "where": "Moro's stream bar",
		"opens": 540, "last_entry": 900, "ends": 1260,
		"host": "Moro",
		"ask": "Ready? When I ring it, you've two and a half minutes. Biggest haul wins. Junk scores nothing, and I'm watching.",
		"start": "Ring the bell", "derby": true, "arrive": "derby_arrive",
		"music": "sun_under_the_dome", "mail": "derby_after",
		"news": "The Fishing Derby at Everlight Falls today, by Moro's stream bar, from 9:00 am.",
		"props": [
			["festival_bell", 56, 51, 1, 2, "The derby bell"],
			["banner_pole", 46, 45, 1, 2, "Derby banner"],
			["banner_pole", 62, 42, 1, 2, "Derby banner"],
		],
		"use": {"The derby bell": "bell"},
		"spots": {
			"Moro": [53, 50, "d"], "Tav'rin": [49, 52, "l"], "Wren": [51, 52, "d"], "Okko": [55, 52, "d"],
			"Garo": [54, 51, "d"], "Ilvessa": [49, 50, "r"], "Corvin": [56, 49, "l"],
		},
		"lines": {
			"Moro": ["Derby day. Once a year the whole village stands on my bank and tells me how to fish."],
			"Tav'rin": ["[happy] This year I'm beating Moro. I've been practising. In secret. Don't tell Moro.",
				"...He knows, doesn't he."],
			"Wren": ["I mapped every pool on this stream last week. For science. Not for the derby. Definitely not for the derby."],
			"Okko": ["I don't fish. I judge. Measure four times, weigh once."],
			"Garo": ["Forty years I've watched this. Moro wins. Moro always wins.", "[happy] Surprise me."],
			"Ilvessa": ["The first derby was the week after the storm cut us off. We had to eat what we caught.",
				"[happy] Now we only have to brag about it."],
			"Corvin": ["I'm selling commemorative bait. It's ordinary bait. In a nicer tin."],
		},
	},
}

# The derby's rivals (main.gd _derby_end): [who, lowest score, highest score]. Scores are 10 a point of fight.
const DERBY_RIVALS := [["Moro", 90, 170], ["Tav'rin", 40, 120], ["Wren", 50, 110], ["Okko", 20, 70]]
const DERBY_SECONDS := 150.0
# Prizes by place: [scrip, item, count]
const DERBY_PRIZES := [[800, "derby_trophy", 1], [300, "glow_bait", 20], [100, "glow_bait", 5]]

# How the pot turns out (Landing Day; Stardew's luau soup): by how filling your dish is (its "energy" in
# scripts/item_data.gd), and the friendship it brings with everyone who came.
const POT_GRADES := [[140, "best", 80], [80, "great", 50], [40, "good", 30], [0, "simple", 10]]
const POT_NONE := ["none", 0]
const POT_WORDS := {"best": "the best in years", "great": "a great one", "good": "a good one", "simple": "plain and honest"}

const Bridge = preload("res://scripts/datapad_bridge.gd")


# The festival on this day of the game (day 1 is the first morning), or "".
static func on_day(day: int) -> String:
	var date: Array = Bridge.season_date(day)
	for id in FESTIVALS:
		var f: Dictionary = FESTIVALS[id]
		if str(f["season"]) == str(date[0]) and int(f["date"]) == int(date[1]):
			return id
	return ""


# What the station calendar says about it.
static func label(id: String) -> String:
	var f: Dictionary = FESTIVALS.get(id, {})
	if f.is_empty():
		return ""
	var h: int = int(f["opens"]) / 60
	return "%s on %s, from %d:%02d %s" % [f["name"], f["where"], (h + 11) % 12 + 1, int(f["opens"]) % 60, "am" if h < 12 else "pm"]


# [grade, friendship] for a dish put in the pot ("" for none).
static func pot_grade(energy: int, put_in: bool) -> Array:
	if not put_in:
		return POT_NONE
	for g in POT_GRADES:
		if energy >= int(g[0]):
			return [g[1], g[2]]
	return POT_NONE

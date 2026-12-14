extends RefCounted
# Letters that come to your mailbox (Zachary, 23 Nov: "a message system like in stardew you can get mail from the
# NPCs"). The post comes every morning (scripts/main.gd _deliver_mail). A letter waits in your mailbox, the message
# pad on the agri complex's front porch, until you read it (an envelope bobs over the pad), and
# you can read it again any time after: the pad keeps them all (scripts/mail_reader.gd).
#
# LETTERS: id -> {"from": who sent it, "title": what the list of letters shows, "body": [paragraphs],
#                 "sign": the sign-off, "gift": {item: count} (optional)}. Keep a letter to about four short
#                 paragraphs, so it fits on the page, and a little shorter with a gift (the gift takes the foot of
#                 the page). tests/check_mail.py measures every letter against the smallest page.
#   A gift goes in your pack the first time you open its letter (main.gd read_letter), as Stardew's do.
#   Plain ASCII only: the datapad font has no curly quotes, long dashes or accents (Cafe, not Café).
# DATED: letters that come on a fixed day (day 1 is the first morning of the game).
# Everything else is sent by the story, with main.gd send_mail(id, days): it comes with the post that many
# mornings later. "vzzket_caverns" is sent when you finish Job's north tunnels (job_quest 5); "sara_ponds" was sent when the
# Leviathan was slain, and is retired (RETIRED, below).
#
# Heart events send letters with a ["mail", id, days] step (scripts/heart_events.gd; 23 Nov, Zachary: "if it makes
# sense in any of the previous arcs add and next morning get mail from the person or gifts. and keep in mind for
# future arcs"). Most come the next morning: a thank-you, a recipe, a few seeds. The ones below are grouped by
# the event that sends them; a letter sent from inside a choice only comes if you made that choice.
#
# The wording of these letters is a first draft by Claude, for Zachary to change.

# Letters no longer sent, kept so saves that already have them can still open them: S.A.R.A.'s "The springs are
# quiet" is now said at the springs door (StoryScenes "leviathan_quiet", 2 Dec).
const RETIRED := ["sara_ponds"]

const LETTERS := {
	"tarbesh_book": {
		"from": "Tar'Besh", "title": "Mind the ink",
		"body": ["There is a second hand in my catalogue. It has copied a sign from the last repair. I keep the book locked in my desk. Nobody has the key but me.",
			"Will you help me look for the others? Open the Field book in Relics. I have clipped little enamel markers to the places worth a look.",
			"Try a word of your own for each one. I shall put it down exactly as you say it."],
		"sign": "Tar'Besh"
	},
	"job_soundings": {
		"from": "Job", "title": "Got a minute to listen?",
		"body": ["You were down on twenty-five when the pen started moving. Hadn't put a drop of ink on paper in sixty years. Now I've changed the roll twice.",
			"Meet me at the survey console, in the blue room down in the southwest corner of the mine. Vzz'ket's got a reader with three fire opals in it. They're yours if we can get a chart out of the thing."],
		"sign": "Job"
	},
	"welcome": {
		"from": "S.A.R.A.",
		"title": "Welcome home",
		"body": [
			"Good morning, and welcome to Echo Landing.",
			"The apartment on the right of this porch is yours for as long as you stay. It belonged to the agri keeper, before the dome broke, and nobody has lived in it since. I aired it out. Twice.",
			"This pad is your mailbox. The post comes every morning; until the station has a courier again, my maintenance drones carry it. They are punctual, and they do not read your letters. I have asked.",
			"The crate across the porch is Bram's. Put in anything he buys and he collects it overnight, and pays in the morning. The workbench in your workshop, along the west link, is yours too.",
		],
		"sign": "S.A.R.A.",
	},
	"vzzket_caverns": {
		"from": "Vzz'ket",
		"title": "The gate",
		"body": [
			"Pilot.",
			"Job says the north tunnels are quiet. I went up and listened. He is right.",
			"Come to the cavern gate, at the bottom of the mine. I will tell you what is under it. Then I will open it.",
			"Come rested. Bring food.",
		],
		"sign": "Vzz'ket",
	},
	"sara_storage": {
		"from": "S.A.R.A.",
		"title": "The storage dome",
		"body": [
			"A small matter of housekeeping.",
			"Between your field and your workshop is the agri dome's old storage dome. A pressure seal failed there years ago, and I closed the doors on it. It has been full of broken glass ever since.",
			"My drones can repair it, for Scrip and a few materials. Ask at either of its doors and I will show you what it needs.",
			"You will want somewhere to keep things. Everyone does, eventually.",
		],
		"sign": "S.A.R.A.",
	},
	"sara_ponds": {
		"from": "S.A.R.A.",
		"title": "The springs are quiet",
		"body": [
			"Since the Leviathan went down, the pressure in the spring pipes has held. Nothing is cracking them any more.",
			"That means I can repair the hot springs and the fish ponds, east of your porch. They have been sealed since long before you came.",
			"Ask at either of their doors and I will tell you what it costs.",
			"I would very much like a warm bath on this station again. Not for me. I have no use for one. For the station.",
		],
		"sign": "S.A.R.A.",
	},
	# Zaas, once the sea under the mine is open (30 Nov, Zachary: "zaas can teach you after doing that"): he
	# teaches you to fish when you next talk to him (main.gd _zaas_teaches_fishing)
	"zaas_fishing": {
		"from": "Zaas",
		"title": "A SEA. I said so.",
		"body": [
			"I have been to the bottom of the mine and seen it with my own eyes. Water, as far as the lamp reaches. A sea, under the station. I will accept apologies from Job in writing.",
			"A sea needs fishermen, and a captain needs a crew. Come and find me. I have something for you that has waited a very long time to get wet.",
		],
		"sign": "Captain Zaas",
	},
	# ---- from heart events (the next morning)
	# Freya 2, The Stubborn Heating Pump
	"freya_pump": {
		"from": "Freya",
		"title": "Two-person job",
		"body": [
			"Boss!",
			"Sector Three's been warm all night. Garrick took his coat off on watch. First time all season, he says.",
			"Found these in Dad's offcut bin. He always said good copper's wasted sitting in a bin, so they're yours. Make something that turns.",
		],
		"sign": "Freya",
		"gift": {"copper_bar": 2},
	},
	# Freya 6, Test Flight: Tikka was in the launch booth for Jorvik's last run, and for this one
	"tikka_test_flight": {
		"from": "Tikka",
		"title": "A better memory",
		"body": [
			"{name},",
			"Since Jorvik's last run, every launch I've called has sounded like that one to me. Right up until the shaking.",
			"Last night one went right. A clean note, all the way out past the doors. I'm keeping that one instead.",
			"Thank you for easing off. And for taking her with you. Bring her back in one piece. The ship too, if you can manage both.",
		],
		"sign": "Tikka, launch control",
	},
	# Jasper 2, The Butter Tin
	"jasper_wheat": {
		"from": "Jasper",
		"title": "For the croissants",
		"body": [
			"Mon ami,",
			"Madame Ooma has my Scrip and my button, and I have one season. But a croissant is only as good as its flour, and the flour on the supply run tastes of the crate it came in.",
			"So, enclosed: moon wheat, from Evarra's seed drawer. She says it wants water and patience. I have neither. You have a field.",
		],
		"sign": "Jasper",
		"gift": {"moon_wheat_seeds": 5},
	},
	# Evarra 2, The Window-Box Herb
	"evarra_lavender": {
		"from": "Evarra",
		"title": "Something that grows",
		"body": [
			"Dear neighbour,",
			"The seed bank won't part with lavender. I asked nicely, then S.A.R.A. asked even more nicely, and it still said no.",
			"So here are star tomatoes. They aren't flowers, but they're stubborn and they love a grow-lamp. A farm has to start with something that wants to grow.",
		],
		"sign": "Evarra",
		"gift": {"star_tomato_seeds": 3},
	},
	# Job 2, Gumbo in the Breakroom
	"job_gumbo": {
		"from": "Job",
		"title": "Mama's gumbo",
		"body": [
			"Cher,",
			"Wrote it down for you, near as I can. First, the roux: flour and oil, low heat, and stir till it's the colour of an old penny. Don't walk away. Don't you dare walk away.",
			"Then the holy trinity: onion, pepper, celery, whatever the hydroponics will spare. Then the spice. The spice I can't write down. It's in a tin, and the tin's mine.",
			"Bring a bowl to the breakroom any day after four. There's always a pot.",
		],
		"sign": "Job",
	},
	# Job 4, Cave-In on Shaft Four: only if you dug out Zaas's crate
	"zaas_hydrophones": {
		"from": "Zaas",
		"title": "Still listening",
		"body": [
			"To the one who dug,",
			"My hydrophones survived. Two dents and a great deal of shale, which I have been picking out with tweezers all night. Merrow says I am being sentimental. I am.",
			"I put them back on the rock to be sure they work. They do. And far down under the rock, there is still that sound. Water, moving.",
			"I will tell you about it one day, when I am sure.",
		],
		"sign": "Zaas",
	},
	# Quill 2, The Spilled Apothecary
	"quill_spores": {
		"from": "Quill",
		"title": "Do not tell Maren",
		"body": [
			"Dear friend,",
			"Thank you for not stepping in the spores. Only three vials were lost, which by my standards is a triumph.",
			"Enclosed: two medpacks, made by my own hands, which were steady the entire time. Please take them into the mine. Please do not need them.",
			"P.S. Maren found a glowing spot under the bench. I said it was a reflection.",
		],
		"sign": "Quill",
		"gift": {"medpack": 2},
	},
	# Ix'ali 6, Sparring at the Cavern Gate
	"ixali_bout": {
		"from": "Ix'ali",
		"title": "The book of bouts",
		"body": [
			"Honoured friend,",
			"The armoury keeps a book of every bout fought at the cavern gate since the gate was built. Last night I wrote ours in it.",
			"Yours is the first Terran name in the book. Garrick says my handwriting is too large. I say a first deserves large handwriting.",
			"Come to the armoury when you are ready. I have taken your measure, and the Aegis plate will not fold itself.",
		],
		"sign": "Ix'ali",
	},
	# Artie 4, The Junior Scouts: from Pip, Kit and Nub
	"scouts_knots": {
		"from": "The Junior Scouts",
		"title": "From the Junior Scouts",
		"body": [
			"We practised the square knot 100 times. Kit says 200. Kit is wrong. - Pip",
			"Mine is better than Pip's now. We found a shiny rock by the fountain and voted you get it. - Kit",
			"NUB TIED THE ENVELOPE. NUB'S IS A REAL KNOT. - Nub",
		],
		"sign": "The Junior Scouts",
		"gift": {"quartz": 1},
	},
	# Stu 6, A Name on the Door
	"stu_address": {
		"from": "Stu",
		"title": "My own address",
		"body": [
			"Hi!",
			"This is the first letter I've ever sent. I didn't know who to send it to, and then I did.",
			"It's from East Home 2. That's me. I'm writing it at my own table, and I've been grinning at the return address for ten minutes.",
			"The U is still on. Tobbin came back after dark to check it anyway.",
		],
		"sign": "Stu",
	},
	# Ana 2, A Seat at the Table
	"ana_seat": {
		"from": "Ana",
		"title": "The seat",
		"body": [
			"I don't write letters. Ivan read everything that came aboard, so nobody did.",
			"But you sat down. In front of everyone. You knew what it would cost you, and you did it anyway.",
			"On the way out, two more people nodded at me. I counted.",
			"That's all. Thank you.",
		],
		"sign": "Ana",
	},
	# S.A.R.A. 6, Walkabout
	"sara_walk": {
		"from": "S.A.R.A.",
		"title": "Something to hold",
		"body": [
			"Good morning.",
			"I had my drones bring this, instead of saying it from a pad. A letter is something you can hold, and I wanted you to have something to hold.",
			"Last night I looked at the fountain from my usual camera. It is the same fountain. It looks different now that I have stood beside it.",
			"I am keeping a list of places to go. It is short. I am in no hurry.",
		],
		"sign": "S.A.R.A.",
	},
	# Tar'Besh 4, Next Assignment: only if you told him they meant him to die and he lived anyway
	# The museum's thanks (main.gd _museum_thanks): 5 relics in the cases, then 10
	# The first morning a Custodian bundle has mended something (main.gd _custodian_rewards, 24 Nov).
	"sara_mending": {
		"from": "S.A.R.A.",
		"title": "Something odd overnight",
		"body": [
			"Good morning. At 03:12 last night a part of my station mended itself. None of my drones were there. I have checked their logs. Twice.",
			"Tar'Besh tells me the crystals in his Sanctum did it, that you asked them to, and that I am not to put any of this in writing.",
			"I am putting it in writing. I have run this station alone for a very long time, and I would like to thank whoever is helping.",
			"If they need anything from me, I am listening. I am always listening. That is rather the point of me.",
		],
		"sign": "S.A.R.A.",
	},
	# The morning after the Harbinger's blast (main.gd _custodian_fix "blast", 24 Nov).
	"tarbesh_harbinger": {
		"from": "Tar'Besh",
		"title": "A new crystal",
		"body": [
			"Friend,",
			"The whole station shook at midnight. S.A.R.A. says the sea under the caverns is open, the Underground Lake is unsealed, and there is water in the East Complex's old garden dome.",
			"And this morning there is a crystal the colour of embers sitting in one of my empty cradles. Nobody brought it. I asked.",
			"I assume this is your doing. Come and introduce us. I would like to know its name.",
		],
		"sign": "Tar'Besh, curator",
	},
	# The morning after the Chancellor's Structural Framing bundle (main.gd _custodian_fix "hotel_wing", 30 Nov).
	"sara_east_wing": {
		"from": "S.A.R.A.",
		"title": "The east wing",
		"body": [
			"Good morning. Something braced the hotel's east wing overnight. Every beam is straight, every seal holds, and none of my drones were asked.",
			"The crates are cleared from its doorway. It is yours to build in: walls, doors and beds, the same as the west wing.",
			"More rooms, more guests. I have already drafted a welcome card. Several, actually.",
		],
		"sign": "S.A.R.A.",
	},
	# The morning after The Secret of Annex 4 (main.gd, "annex_secret", 30 Nov).
	"garrick_charges": {
		"from": "Garrick",
		"title": "The magazine",
		"body": [
			"Went down under the Engineering Level last night with a torch. The magazine's where the reel said. Forty charges, wired, green lights, dust on all of them.",
			"Tikka says they'd sooner rust than go off. I don't like \"sooner\". I've put a lock on the hatch.",
			"Codebook's back in its locker, signed in. And I've signed for the charges. Somebody should.",
		],
		"sign": "Garrick",
	},
	# The morning after the Forgemaster's FTL Drive Core bundle (main.gd _custodian_fix "shipyard", 30 Nov).
	"freya_dry_dock": {
		"from": "Freya",
		"title": "We have a dry dock",
		"body": [
			"I came in this morning and the old cradle at the back of the Bay was standing up straight. Gantry, clamps, the lot. It hasn't done that in a hundred years.",
			"With a proper dock I can take your ships further than I dared on the bench: more shield and engine bars, a bigger reactor, thicker plating.",
			"It'll cost you titanium and cobalt on top of the usual. Come and see me at the bench.",
		],
		"sign": "Freya",
	},
	# The morning after the Shepherd's lullaby ends the Great Storm (main.gd _custodian_fix "storm_ends", 24 Nov).
	"sara_tidelight": {
		"from": "S.A.R.A.",
		"title": "Where the storm was",
		"body": [
			"Good morning. The Great Storm in Collective space is gone. My long-range sensors say so, and so does every trader on the band, loudly.",
			"Where it was, there is a world: tidally locked, one face to its sun, with a ring of permanent sunset between day and night.",
			"There is also a Collective distress beacon on it, calling on a frequency nobody has used in a hundred years. Somebody set it.",
			"Tar'Besh asks me to tell you there is a new violet crystal in his Sanctum. He seems very pleased with you.",
		],
		"sign": "S.A.R.A.",
	},
	# The morning after the Warden's last bundle (main.gd _custodian_fix "warden_home", 24 Nov).
	"tarbesh_warden": {
		"from": "Tar'Besh",
		"title": "Six",
		"body": [
			"Friend,",
			"There is a sixth crystal in my Sanctum this morning, the colour of a sunset, with a dried flower stuck to its base. Every cradle that was empty is full.",
			"They have gone very quiet, all six, the way a room goes quiet before someone speaks.",
			"Come to the Sanctum. Bring S.A.R.A. I think they are waiting for us.",
		],
		"sign": "Tar'Besh, curator",
	},
	# The morning after the Neutral Zone Summit (scripts/summit.gd done, 2 Dec): one or the other, by how the
	# Navy's claim went.
	"sara_no_orders": {
		"from": "S.A.R.A.",
		"title": "No orders",
		"body": [
			"Good morning.",
			"The Navy team came at dawn, and Garrick watched every bolt. The charges are on their way to a ship. The magazine is just a room now. Tobbin has already asked if he can have it.",
			"I checked the crew roster three times. My name isn't on it. Nobody's is. I am not on duty.",
			"I am going to run the hotel anyway. Nobody ordered me to. That's the best part.",
		],
		"sign": "S.A.R.A.",
	},
	"sara_charter": {
		"from": "S.A.R.A.",
		"title": "A free port",
		"body": [
			"Good morning.",
			"Owen has framed the charter and hung it in the hotel lobby, where everyone who checks in has to walk past it. He says that is the point of a lobby.",
			"Three ships came in overnight that would never have come before: a Navy courier, a Temple pilgrim boat and a Collective trader. All three asked for rooms.",
			"I gave them the good ones. A free port should start as it means to go on.",
		],
		"sign": "S.A.R.A.",
	},
	# The morning after the vision, if Artie is here (1 Dec): Tar'Besh told him who took him.
	"tarbesh_artie": {
		"from": "Tar'Besh",
		"title": "Mister Vance",
		"body": [
			"Friend,",
			"Last night, after the Sanctum, I went to Mister Vance and told him what the Custodians showed us. It should come from a friend, and you were asleep.",
			"He laughed first. Then he sat on his doorstep a long while and said nothing at all.",
			"Then he knocked on three doors and took Pip, Kit and Nub up to the Observation Lounge to look at the green storm. He told them it is a baby, that it is learning, and that everyone is clumsy at first.",
			"Nub has named it Sprout. I have entered the name in the catalogue.",
		],
		"sign": "Tar'Besh, curator",
	},
	"tarbesh_museum_5": {
		"from": "Tar'Besh",
		"title": "Five cases",
		"body": [
			"Friend,",
			"Five cases that were empty are not empty. I have stood in front of each one longer than a curator should admit.",
			"A museum is a promise that somebody will remember. You are keeping it for people you never met.",
			"Job says the caverns keep their best things wrapped in rock. Here are three. Take them to his bench.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"cavern_geode": 3},
	},
	"tarbesh_museum_10": {
		"from": "Tar'Besh",
		"title": "Ten",
		"body": [
			"Friend,",
			"Ten. The children have begun arguing about which case is best. That is how you know a museum is alive.",
			"This sapphire came to me my first year here, in a pilgrim's offering bowl. I never knew what it was for. Now I do.",
			"Keep looking. The cases are patient, and so am I.",
		],
		"sign": "Tar'Besh",
		"gift": {"void_sapphire": 1},
	},
	# The Mineralogy cases (10 Dec): at 5, 10 and 15 gems and minerals on show, and all of them (main.gd _mineral_thanks)
	"tarbesh_minerals_5": {
		"from": "Tar'Besh",
		"title": "Five stones",
		"body": [
			"Friend,",
			"Five stones in the Mineralogy cases. The Zaa'sh say a stone is a prayer the world said slowly. I am inclined to agree.",
			"Job brought me this cluster years ago and I never found it a case. It belongs with you now. Set it wherever the light is good.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"geode_cluster": 1},
	},
	"tarbesh_minerals_10": {
		"from": "Tar'Besh",
		"title": "Ten stones",
		"body": [
			"Friend,",
			"Ten. Owen has started bringing the children to the middle of the hall to name the colours. They are wrong about most of them, loudly.",
			"Here is a crystal spire from the deep caverns. It hums if you stand close enough. I have decided not to find that alarming.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"crystal_spire": 1},
	},
	"tarbesh_minerals_15": {
		"from": "Tar'Besh",
		"title": "Fifteen stones",
		"body": [
			"Friend,",
			"Fifteen. I catch myself straightening the cases at night, which is the first sign of a curator who is happy.",
			"This piece fell on the moon long before the station did. It came a very long way to sit still. I think you should have it.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"meteorite_chunk": 1},
	},
	"tarbesh_minerals_all": {
		"from": "Tar'Besh",
		"title": "Every stone",
		"body": [
			"Friend,",
			"Every stone this moon has shown us is in a case. I have walked the hall three times today just to look.",
			"The Assembly once told me the stars were silent. They were wrong, and so were the rocks. Thank you for letting them speak.",
			"I sent the museum's thanks to your account. Spend it on something that makes you happy, and tell me what it was.",
		],
		"sign": "Tar'Besh, curator",
	},
	# Lexicon shards (11 Dec, main.gd _lexicon_mail): the museum's, the Sanctum's and the Gloaming Table's. Lines by Claude.
	"lexicon_museum": {
		"from": "Tar'Besh",
		"title": "A full house",
		"body": [
			"Friend,",
			"Every relic we know of is in its case. I did not think I would live to write that sentence.",
			"This crystal sat in my desk drawer for eleven years. It hums when you are in the hall, and only then. I think it was waiting for you.",
			"Whatever it is, it is not a museum piece. It is yours.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"lexicon_shard": 1},
	},
	"lexicon_sanctum": {
		"from": "The Custodians",
		"title": "Six voices",
		"body": [
			"Small walker,",
			"Six of us, whole again. The station breathes, and we remember our makers more clearly than we have in an age.",
			"We have shaped a little of what they left in us into this shard. Take it into yourself. The Lexicon in you should not stay a whisper.",
		],
		"sign": "The Sovereign, the Chancellor, the Forgemaster, the Harbinger, the Shepherd, the Warden",
		"gift": {"lexicon_shard": 1},
	},
	"lexicon_gloaming": {
		"from": "The Gloaming Table",
		"title": "Winnings",
		"body": [
			"To the one who won their name back,",
			"The Queen's hoard was mostly glamour, and glamour fades by morning. One thing in it did not fade.",
			"It is not of Faerie. It is older than Faerie. We would rather it were in your pocket than on our felt.",
		],
		"sign": "Sorrel, for the Table",
		"gift": {"lexicon_shard": 1},
	},
	# The aquarium wall (10 Dec): at 5, 10 and 15 kinds of fish in the museum's tanks, and all of them (main.gd _aquarium_thanks)
	"tarbesh_aquarium_5": {
		"from": "Tar'Besh",
		"title": "Five fish",
		"body": [
			"Friend,",
			"Five kinds of fish in the wall. I did not know a museum could breathe. Now it bubbles, faintly, all night.",
			"I have put a little Scrip in your account for the trouble of carrying them up in a bucket. Moro says glow bait finds the shy ones. Here is some.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"glow_bait": 10},
	},
	"tarbesh_aquarium_10": {
		"from": "Tar'Besh",
		"title": "Ten fish",
		"body": [
			"Friend,",
			"Ten. Pip has named every one of them, twice. Nub says the carp is his. I have not told the carp.",
			"A tank of your own, for your rooms. A curator should not be the only one who gets to watch them sleep.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"fish_tank": 1},
	},
	"tarbesh_aquarium_15": {
		"from": "Tar'Besh",
		"title": "Fifteen fish",
		"body": [
			"Friend,",
			"Fifteen. Visitors stand at the glass longer than they stand at my relics. I am trying not to be jealous of a perch.",
			"More glow bait, for the deep ones. The coelacanth is still out there. I can feel it.",
		],
		"sign": "Tar'Besh, curator",
		"gift": {"glow_bait": 20},
	},
	"tarbesh_aquarium_all": {
		"from": "Tar'Besh",
		"title": "Every fish",
		"body": [
			"Friend,",
			"Every fish the moon's waters hold, and Everlight's, in one wall. The Zaa'sh say water remembers every shape that swam in it. Ours remembers all of them now.",
			"I sent the museum's thanks to your account. Come and sit by the glass some evening. The koi glow.",
		],
		"sign": "Tar'Besh, curator",
	},
	"tarbesh_letter": {
		"from": "Tar'Besh",
		"title": "A better letter",
		"body": [
			"Friend,",
			"The last letter I was sent told me where to go, and how long the rations would last. I keep it among the candles, so I will not forget it.",
			"It seemed to me tonight that a man should own at least one better letter. So I am writing one, to someone who listened.",
			"Out of spite, then out of habit. I have decided that is a respectable reason to be alive.",
		],
		"sign": "Tar'Besh, well fed",
	},
	# Zaas 6, First Splash: Merrow, about the sea he named after her
	"merrow_plaque": {
		"from": "Merrow",
		"title": "About the plaque",
		"body": [
			"Tar'Besh put the plaque up on the shore last night. THE MERROW DEEP, in letters you can read from across the water. I asked him to take it down. He said a plaque is a prayer that stays put.",
			"The chief was in the water until dark. I keep every drop on this station clean, and he floated on his back in it, singing.",
			"Thank you for being there when he went in. Somebody had to see it who wasn't me. Don't tell him I wrote.",
		],
		"sign": "Merrow",
	},
	# Vzz'ket 8, The Watch Changes: his first night's sleep
	"vzzket_sleep": {
		"from": "Vzz'ket",
		"title": "The box chirped",
		"body": [
			"Pilot.",
			"The machine's box chirped in the night. A rock-crawler, on the third landing. She told me what and where. I went down. It was.",
			"I went back to my bedroll. It chirped once more before morning. I did not get up. S.A.R.A. says that is the point.",
			"I slept until Tikka's drill woke me. Tell no one.",
		],
		"sign": "Vzz'ket",
	},
	# Rusk 8, The First Page: how Ilsa grew her vine (scripts/main.gd CROPS nebula_grape, _rusk_cask_fill)
	"rusk_ilsa_vine": {
		"from": "Rusk",
		"title": "How Ilsa grew them",
		"body": [
			"{name},",
			"Ilsa wrote this on the back of a menu. I'll keep the menu.",
			"Dig a bed or set down a hydroponic one, and keep it watered. Eight days to the first bunch, then a bunch every three days while you tend it. Plant a bunch and it grows you another vine.",
			"Bring me five and I'll fill the cask. Three days, and you've a bottle of Nebula wine. Ship it: Bram's cousins pay what it's worth, and it's worth a lot.",
		],
		"sign": "Rusk",
	},
	# Bram 4, Quiet Credit
	"bram_seeds": {
		"from": "Bram",
		"title": "You heard nothing",
		"body": [
			"Friend.",
			"About this morning. You heard nothing. I said nothing. The freighter flew, and that is the end of the matter.",
			"Enclosed: crater potato seeds. They were going stale. This is not generosity. This is stock control.",
			"Do not tell anyone about the seeds either.",
		],
		"sign": "Bram Ollo",
		"gift": {"crater_potato_seeds": 5},
	},
	# Maren's 4, her hot cup of tea (not if you told her it was only tea)
	"maren_tea": {
		"from": "Maren",
		"title": "Hot tea",
		"body": [
			"{name},",
			"Thirty-one minutes of quiet. I timed it. The tea was hot the whole way down.",
			"Pip says you turned him round 'like a door'. He wants to know how you did it. I've told him it's a doctor's secret.",
		],
		"sign": "Maren",
	},
	# Owen's 4, the morning after the Kestrel's recorder
	"owen_recorder": {
		"from": "Owen",
		"title": "Good company",
		"body": [
			"{name},",
			"I've put the recorder in the drawer with Tam's first school report and Ines's flight licence. It seemed like the right company.",
			"I listened once more, alone, for the green stars. Then I closed the drawer. That was enough for now.",
			"Thank you for staying.",
		],
		"sign": "Owen",
	},
	# Pip's 4, Lost and Found (not if you told him finders keepers)
	"pip_found": {
		"from": "Pip",
		"title": "Found it",
		"body": [
			"Dear {name},",
			"I found this by the bins. It's a geode. Job says you crack them. I didn't crack it. I thought you should.",
			"Finders keepers is a real rule. But Gran says giving things away is a better rule.",
		],
		"sign": "Pip (age 9)",
		"gift": {"geode": 1},
	},
	# the family's side arc 6, Lanterns
	"pip_lanterns": {
		"from": "Pip",
		"title": "Green stars",
		"body": [
			"Dear {name},",
			"Grandad played me the message. Dad sounds like Grandad but younger. Gran cried and then she laughed and then she made toast.",
			"I'm going to be a pilot and check the drive every time. You can come too. You can check it as well.",
		],
		"sign": "Pip",
	},
	# Tikka's 4, if you let Freya take Owen's lamp
	"freya_lamp": {
		"from": "Freya",
		"title": "She let me",
		"body": [
			"Boss!",
			"Owen's lamp still works. I checked it this morning. Don't tell Tikka I checked it. She'd be so proud, and then she'd check it too.",
			"She watched me do a whole repair and only said 'hm' once. Once! I'm painting it on the bay wall.",
			"Thanks for saying it. I couldn't have.",
		],
		"sign": "Freya",
	},
	# Sesska's 2, unless you told her it was only a jacket
	"sesska_offcuts": {
		"from": "Sesska",
		"title": "Offcuts",
		"body": [
			"Dear {name},",
			"There were offcuts from your jacket. There are always offcuts. Offcuts become caps.",
			"I guessed the size of your head. My guesses are good. If it doesn't fit, your head is wrong.",
		],
		"sign": "Sesska",
		"gift": {"knit_cap": 1},
	},
	# Tikka & Sesska's anniversary (the side arc's 6): both write, and Tikka's idea of thanks is coil wire
	"forty_years": {
		"from": "Tikka and Sesska",
		"title": "Forty years and a day",
		"body": [
			"{name},",
			"The music box played all night. Tikka checked it twice, then a third time, and then I hid it. - S.",
			"Enclosed, the highest honour I give: coil wire. Sesska says this is not how thanks work. Sesska is wrong. - T.",
		],
		"sign": "Tikka and Sesska",
		"gift": {"coil_wire": 2},
	},
	# Tobbin's 4, the morning after the garden dome's first limb
	"tobbin_planks": {
		"from": "Tobbin",
		"title": "Two planks",
		"body": [
			"{name},",
			"The limb is drying in my workshop, and the whole shop smells like a forest. Nub says it smells like 'outside'. He's never been outside.",
			"Two planks from the first cut. Not for selling: for making something badly, the way everyone starts. Mind the grain. It goes where it wants.",
		],
		"sign": "Tobbin",
		"gift": {"real_wood": 2},
	},
	# Merrow's 4, the morning after her star-tomatoes
	"merrow_seeds": {
		"from": "Merrow",
		"title": "For your beds",
		"body": [
			"{name},",
			"Seeds from the scrubber corner. They grew on a cup of water a day and a borrowed socket, so a proper bed will spoil them rotten.",
			"Put this letter in the recycler when you've read it. It all comes through my fountain in the end, so I'll know.",
		],
		"sign": "Merrow",
		"gift": {"star_tomato_seeds": 6},
	},
	# Nub's 6, the morning after Tar'Besh makes him Junior Curator
	"nub_curator": {
		"from": "Nub",
		"title": "JUNIOR CURATOR",
		"body": [
			"Dear {name},",
			"I am a JUNIOR CURATOR. Mr Tar'Besh gave me pins. Pins are better than tape but you can't put them in your mouth.",
			"This is a bug shell. It's for your museum. You haven't got a museum, so this is the first thing in it.",
		],
		"sign": "Nub (Junior Curator)",
		"gift": {"chitin": 1},
	},
	# Tobbin, Merrow & Nub's side arc 6, The First Tree
	"moogli_tree": {
		"from": "Merrow",
		"title": "Tree",
		"body": [
			"{name},",
			"Tree has a third leaf. Nub announced it at breakfast like a birth. Tobbin cried into his porridge, which he says was steam.",
			"Thank you for being there. A family's first tree needs witnesses.",
		],
		"sign": "Merrow, Tobbin and Nub (and Tree)",
	},
	# Garrick's 4, the morning after his rounds
	"garrick_issue": {
		"from": "Garrick",
		"title": "Quartermaster's issue",
		"body": [
			"{name},",
			"Signed out to you from stores: one medpack. You'll need it more than the shelf does.",
			"Same time tonight. Bring your own lamp.",
		],
		"sign": "G.",
		"gift": {"medpack": 1},
	},
	# Saffi's 6, the morning after the hull plate
	"saffi_soup": {
		"from": "Saffi",
		"title": "The helmet soup",
		"body": [
			"{name},",
			"One ginger root, two potatoes, a ration bar, and forty people. I've sent the potatoes. You bring the people.",
			"Sunday, at the fountain. I'm keeping you a seat by Rusk.",
		],
		"sign": "Saffi",
		"gift": {"crater_potato": 2},
	},
	# Kit's 4, the morning after the beacon
	"kit_coordinates": {
		"from": "Kit",
		"title": "THE BEACON",
		"body": [
			"Dear {name},",
			"Three long. Two short. Every night at 19:40. Mum helped me work out where: it's on the second ring, near the Reach.",
			"Take your ship. Bring me something back. Not treasure. Well. Treasure if there's treasure.",
		],
		"sign": "Kit (security chief, nearly)",
	},
	# Garrick, Saffi & Kit's side arc 6, Brave Together
	"guard_double": {
		"from": "Saffi",
		"title": "Double",
		"body": [
			"{name},",
			"Kit is grounded until he's forty. Garrick says thirty. We've settled on Tuesday.",
			"Thank you for coming. And thank Vzz'ket for us again, if he'll let you. He won't let us.",
		],
		"sign": "Saffi, Garrick and Kit",
	},
	# Landing Day (scripts/festival_data.gd, 29 Nov): Saffi's notice the morning before (Spring 19 of your first
	# year), and the photo the morning after you've been (its "mail").
	"landing_day": {
		"from": "Saffi",
		"title": "Landing Day, tomorrow",
		"body": [
			"{name},",
			"Tomorrow is Landing Day! Every Spring 20 the whole station turns out on the Concourse for my potluck.",
			"We set up from first thing, so the Concourse is shut until nine. Come any time after that, up to two.",
			"Bring one thing for the pot, anything you can eat. It needn't be fancy. The first one was soup in a helmet.",
		],
		"sign": "Saffi",
	},
	# Refugee Night (scripts/story_scenes.gd, 29 Nov): Captain Venn, a week after the Halfway leaves
	# (main.gd _heart_event_done "refugee_morning").
	"refugee_letter": {
		"from": "Captain Venn",
		"title": "From the Halfway",
		"body": [
			"{name},",
			"We made port at Tessaly Ring with every one of the forty-one, and the coupling hasn't complained once. Tell Tikka.",
			"The little girl still has the blanket. She won't let anyone wash it. Tell Pip.",
			"These were in the hold. We'll never plant them, and you look like someone who would.",
		],
		"sign": "Odile Venn, master of the Halfway",
		"gift": {"nebula_grape_seeds": 5},
	},
	# Everlight Falls (30 Nov; scripts/main.gd _deliver_mail and _custodian_fix): after you first land, Ilvessa
	# (the next morning), Corvin (three mornings on) and Wren (five); after each of the Warden's bundles, Okko
	# (Kindling), Garo (The Hunt) and Tav'rin (The Ward). They come by the shuttle's mailbag.
	"el_ilvessa_welcome": {
		"from": "Elder Ilvessa",
		"title": "From Everlight Falls",
		"body": [
			"{name},",
			"The village has talked of nothing but you since you landed. Forgive us if we stared. It has been a long time since anyone came down out of the sky on purpose.",
			"My door is open. There is a notice board in my house; the village pins up what it needs. Take a note when you are passing.",
		],
		"sign": "Ilvessa, for Everlight Falls",
	},
	"el_corvin_wares": {
		"from": "Corvin",
		"title": "Open for business",
		"body": [
			"Dear off-worlder,",
			"My stall is the one with the good lamps. Duskwood plans, flower seeds, and one rare thing out of Nightfall every week, never the same twice.",
			"Here's a taste. Sun-lilies grow on your side of the sky too, I'm told. Plant them, then come and buy more.",
		],
		"sign": "Corvin, Everlight's only merchant (and best)",
		"gift": {"sun_lily_seeds": 3},
	},
	"el_wren_map": {
		"from": "Wren",
		"title": "You're on the map",
		"body": [
			"I drew the shuttle pad onto my map of the valley last night. It's the first new thing on it in years.",
			"If you ever want to walk the Upper Lake, take the north-west trail past the falls. Watch the third step. Everyone falls down the third step.",
		],
		"sign": "Wren",
	},
	"el_okko_timber": {
		"from": "Okko",
		"title": "Timber",
		"body": [
			"The first crate of duskwood went up on the shuttle today. Your Tobbin wrote back. He has very small handwriting and a great many questions.",
			"Here's a few lengths for yourself. Measure four times.",
		],
		"sign": "Okko",
		"gift": {"hardwood": 6},
	},
	"el_garo_hunt": {
		"from": "Old Garo",
		"title": "Quieter nights",
		"body": [
			"I slept last night. All of it. First time since the storm.",
			"You thinned them out properly. Don't let it go to your head; the gloamhound had a brother. Probably.",
			"Take this. Moss from my window box. It keeps the crawlers off, or I tell myself it does.",
		],
		"sign": "Garo",
		"gift": {"glow_moss": 4},
	},
	"el_tavrin_ward": {
		"from": "Tav'rin",
		"title": "THE LAMPS ARE LIT",
		"body": [
			"The ward lamps are lit all down the Nightfall paths. I walked the whole way to the clearing and back and nothing bit me. NOTHING.",
			"Moro says I can go in on my own now. He said it like it hurt him. I'm going on Saturday.",
		],
		"sign": "Tav'rin (hunter)",
	},
	# Everlight's friends (30 Nov, Zachary: no heart events for the other five, "maybe just letters for now"): Okko,
	# Moro, Garo, Ilvessa and Corvin each write once you reach 4 hearts with them and again at 8, with a gift.
	"el_okko_4": {
		"from": "Okko",
		"title": "Saplings",
		"body": [
			"Two duskwood saplings, from the stand behind the saw shed. Plant them somewhere the light is soft.",
			"A tree is a promise you make to someone you won't meet. That's what my mother said. She also said measure four times. She said a lot of things.",
		],
		"sign": "Okko",
		"gift": {"duskwood_sapling": 2},
	},
	"el_okko_8": {
		"from": "Okko",
		"title": "An axe of your own",
		"body": [
			"I don't lend my axes. Not to anyone. Ask Garo.",
			"So here's one that isn't mine. Steel head, duskwood haft, balanced on my own finger. It's yours. Look after it and it'll look after you.",
		],
		"sign": "Okko",
		"gift": {"steel_axe": 1},
	},
	"el_moro_4": {
		"from": "Moro",
		"title": "Bait",
		"body": [
			"You fish like you mean it. Not many do.",
			"Here's some of the good bait. Don't tell Tav'rin. He'll want some.",
		],
		"sign": "Moro",
		"gift": {"glow_bait": 10},
	},
	"el_moro_8": {
		"from": "Moro",
		"title": "A rod",
		"body": [
			"I made two of these the winter after the storm. One for me, one for the boy. The boy uses a spear.",
			"It's done thirty years of nothing. Time it caught something. Take it.",
		],
		"sign": "Moro",
		"gift": {"duskwood_rod": 1},
	},
	"el_garo_4": {
		"from": "Old Garo",
		"title": "Medicine",
		"body": [
			"You'll get hurt in Nightfall. Everyone does. I did. Twice. Three times. The third doesn't count.",
			"Keep these on you. Don't be brave. Brave is for people with spare legs.",
		],
		"sign": "Garo",
		"gift": {"medpack": 2},
	},
	"el_garo_8": {
		"from": "Old Garo",
		"title": "The crystal that listened",
		"body": [
			"I've told everyone in this village about the crystal that listened. Nobody believes me. You might.",
			"I brought one piece of it back. I've never shown anyone. It's yours now. Hold it to your ear on a quiet night.",
		],
		"sign": "Garo",
		"gift": {"void_sapphire": 1},
	},
	"el_ilvessa_4": {
		"from": "Elder Ilvessa",
		"title": "Tea",
		"body": [
			"{name},",
			"I've noticed you always take a second cup at my table. So: a tin of the house blend. The leaves are from the same bush my mother planted the year we landed.",
		],
		"sign": "Ilvessa",
		"gift": {"house_tea": 3},
	},
	"el_ilvessa_8": {
		"from": "Elder Ilvessa",
		"title": "For the beacon",
		"body": [
			"{name},",
			"For years I climbed the mast and wondered if anyone was listening. Someone was. You came.",
			"This pearl was the first thing we found in the Upper Lake. I've kept it by the beacon key ever since. It's time it went to someone who answers.",
		],
		"sign": "Ilvessa",
		"gift": {"gloam_pearl": 1},
	},
	"el_corvin_4": {
		"from": "Corvin",
		"title": "On the house",
		"body": [
			"My best customer! (You're my only customer from off-world. Still counts.)",
			"A firefly jar, on the house. Don't tell anyone I give things away. It's terrible for business.",
		],
		"sign": "Corvin",
		"gift": {"firefly_jar": 1},
	},
	"el_corvin_8": {
		"from": "Corvin",
		"title": "Not for sale",
		"body": [
			"This painting has hung in my loft for six years. Everyone's tried to buy it. I always said it wasn't for sale.",
			"It still isn't. It's a present. Hang it somewhere the sun comes up, so it can see what it's missing.",
		],
		"sign": "Corvin",
		"gift": {"everlight_painting": 1},
	},
	# The Fishing Derby (Summer 14, Everlight Falls; scripts/festival_data.gd): Moro's notice the morning before (sent
	# once you've been to Everlight), and a note the morning after you've fished it.
	"derby_invite": {
		"from": "Moro",
		"title": "Derby tomorrow",
		"body": [
			"Derby tomorrow, by my bar. From nine.",
			"Bring a rod. If you haven't got one, I'll lend you one. Bring bait. If you haven't got any, buy Corvin's. He says it's lucky. It's worms.",
		],
		"sign": "Moro",
	},
	"derby_after": {
		"from": "Moro",
		"title": "The derby",
		"body": [
			"Good fishing yesterday. Tav'rin has talked about nothing else. He's decided he's going to win next year. He decides that every year.",
			"Here's some of the good bait. For practice.",
		],
		"sign": "Moro",
		"gift": {"glow_bait": 5},
	},
	"landing_day_photo": {
		"from": "Saffi",
		"title": "The photo",
		"body": [
			"{name},",
			"S.A.R.A. printed the photo, and it's up on the board at the fountain with all the others. You blinked. Everyone blinks. Kit says it's tradition.",
			"Thank you for coming. Jasper made too many croissants again, so here are two of them, and one of the moon banners off the poles. Hang it somewhere it can be seen.",
		],
		"sign": "Saffi",
		"gift": {"croissant": 2, "landing_day_moon_banner": 1},
	},
	# The Custodian statues (10 Dec): the morning after the last of a Custodian's bundles, Tar'Besh sends its likeness,
	# a one-of-a-kind decoration (main.gd _custodian_rewards). Claude's drafts.
	"statue_sovereign": {
		"from": "Tar'Besh",
		"title": "A likeness: the Sovereign",
		"body": [
			"Friend,",
			"The Sovereign asked me, very politely, for a likeness of itself to stand among growing things. I have carved one. It approved of the moss.",
			"It is yours to set down wherever green life can see it.",
		],
		"sign": "Tar'Besh",
		"gift": {"custodian_sovereign": 1},
	},
	"statue_chancellor": {
		"from": "Tar'Besh",
		"title": "A likeness: the Chancellor",
		"body": [
			"Friend,",
			"The Chancellor wished to be remembered somewhere people gather. It inspected my carving for dust before it would let me send it.",
			"Put it by a hearth. It will be pleased, and it will say so.",
		],
		"sign": "Tar'Besh",
		"gift": {"custodian_chancellor": 1},
	},
	"statue_forgemaster": {
		"from": "Tar'Besh",
		"title": "A likeness: the Forgemaster",
		"body": [
			"Friend,",
			"The Forgemaster corrected the angle of my chisel eleven times. The likeness is better for it, and so, I think, am I.",
			"It belongs near engines. Or near you. It did not see the difference.",
		],
		"sign": "Tar'Besh",
		"gift": {"custodian_forgemaster": 1},
	},
	"statue_harbinger": {
		"from": "Tar'Besh",
		"title": "A likeness: the Harbinger",
		"body": [
			"Friend,",
			"I carved the Harbinger from a stone that came up warm out of the deep caverns. It has not cooled since.",
			"Do not set it on anything that burns.",
		],
		"sign": "Tar'Besh",
		"gift": {"custodian_harbinger": 1},
	},
	"statue_shepherd": {
		"from": "Tar'Besh",
		"title": "A likeness: the Shepherd",
		"body": [
			"Friend,",
			"The Shepherd hummed while I worked. The stone hums a little now too. S.A.R.A. says that is impossible, and has stopped saying it.",
			"Set it where it can see the sky.",
		],
		"sign": "Tar'Besh",
		"gift": {"custodian_shepherd": 1},
	},
	"statue_warden": {
		"from": "Tar'Besh",
		"title": "A likeness: the Warden",
		"body": [
			"Friend,",
			"Okko sent the wood, Garo told me how the Warden stands, and the Warden itself said nothing at all, which I took for approval.",
			"Its paths are lit. Let it keep watch over yours.",
		],
		"sign": "Tar'Besh",
		"gift": {"custodian_warden": 1},
	},
	# The hotel kitchen (29 Nov): Jasper the morning after S.A.R.A.'s hotel call (scripts/hotel.gd new_day), when
	# his French recipes go on sale; Merrow the morning after S.A.R.A. repairs the hot springs (main.gd _next_day),
	# which teaches the plankton vat and the protein synthesizer.
	"jasper_french": {
		"from": "Jasper",
		"title": "A proper kitchen",
		"body": [
			"{name},",
			"S.A.R.A. says the hotel has a real kitchen: two stoves, a cold store and a pantry. I've waited a long time for someone to say that.",
			"So the French recipes are on my counter now, croissants to boeuf bourguignon. Bram has the seeds for what they need: onions, leeks, carrots, beans, aubergines and peppers. Here's a start.",
			"The fish and the meat are harder. Ask Moro at the falls about fish. The meat, I'm still working on.",
		],
		"sign": "Jasper",
		"gift": {"void_onion_seeds": 5, "moon_leek_seeds": 5},
	},
	"merrow_plankton": {
		"from": "Merrow",
		"title": "Something in the springs",
		"body": [
			"{name},",
			"The hot springs are running again, and they brought something up from the Merrow Deep: plankton, millions of them, glowing in the warm water.",
			"Zaas says it's the best protein on the Landing. I say it's in my filters. So I built a vat to grow it in, and S.A.R.A. found an old design for a synthesizer that turns it into protein. Jasper cooked with it. He couldn't tell it from beef.",
			"The plans are on your datapad; both are made at a manufacturing hub. Here's a vat to start you off.",
		],
		"sign": "Merrow",
		"gift": {"plankton_vat": 1},
	},
	# Jasper & Evarra's 6, Wildflower Honey (10 Dec): the siblings send two hives of the garden dome's bees
	"siblings_hives": {
		"from": "Jasper & Evarra",
		"title": "Two hives",
		"body": [
			"{name},",
			"The bees took to the dome so well they've split twice already. Evarra says they need more room. Jasper says they need more customers.",
			"So here are two hives of your own. Set them down at home and leave them to it: there'll be honey every few days. The plans are on your datapad if you want more.",
			"Save us a jar. Or two.",
		],
		"sign": "Jasper & Evarra",
		"gift": {"bee_hive": 2},
	},
	# Job's Reinforced Mining Rig (10 Dec, main.gd _rig_morning): the morning after Tikka rebuilds it
	"job_rig": {
		"from": "Job",
		"title": "The rig",
		"body": [
			"{name},",
			"Went down to start my shift and the old rig was gone. In its place: a reinforced drill, new motors, steel frame, Tikka's initials scratched in the housing like a signature on a painting.",
			"She says you brought every part. I said I'd have managed. She laughed for a while.",
			"It runs all night now. Whatever it brings up lands in the ore hopper at the top of the mine. It's yours, take it every morning. Least I can do for a roof that didn't come down.",
		],
		"sign": "Job",
	},
	# Owen and the lore codexes (10 Dec, scripts/codex_data.gd): halfway, and the whole set (main.gd _codex_found)
	"owen_codex_half": {
		"from": "Owen",
		"title": "Half a story",
		"body": [
			"{name},",
			"Six codexes! I've had them on my desk all week, cross-referenced and tied with string. Pip says the desk is now mostly string.",
			"Read side by side, they start to argue with each other, which is how you know they're real. Somebody was here long before us, and somebody else came looking for them.",
			"Keep bringing them home. I want to know how it ends.",
		],
		"sign": "Owen",
	},
	"owen_codex_all": {
		"from": "Owen",
		"title": "The Compendium, complete",
		"body": [
			"{name},",
			"Twelve of twelve. I read them all again last night, in order, and then once more out of order, and then I sat in the dark for a while.",
			"The Landing's story was never just ours. Thank you for finding the rest of it. The library has put a little purse aside for you: a finder's fee, and not nearly enough.",
			"I've started a second volume. Blank, for now. I suspect you'll fill it.",
		],
		"sign": "Owen",
	},
	# The rest of the station year.
	"hotel_open_day_eve": {
		"from": "Evarra",
		"title": "Three small tests",
		"body": [
			"Tomorrow is Hotel Open Day. Everyone gets to play guest. I need somebody to try the keys, the linen and the breakfast service.",
			"Come to the lobby between ten and three. Leave the rooms as they are. I'm bringing everything else.",
		],
		"sign": "Evarra",
	},
	"hotel_open_day_after": {
		"from": "Evarra",
		"title": "The last key",
		"body": [
			"I ran into Quill on the way to the lift this morning. He wanted to know who made the beds.",
			"He slept right through a docking. I've put that on the noticeboard for housekeeping.",
		],
		"sign": "Evarra",
	},
	"midsummer_eve": {
		"from": "Tar'Besh",
		"title": "One falling star",
		"body": [
			"At six tomorrow evening the lounge lights will go down. Come before nine.",
			"Ask a neighbour to stand with you, then turn the little brass model by the telescope to choose a wish. There is plenty of sky for one, too.",
		],
		"sign": "Tar'Besh",
	},
	"midsummer_after": {
		"from": "Tar'Besh",
		"title": "In the margin",
		"body": [
			"There is a second mark beside the little star on Pip's chart now. He asked to borrow the pencil on the way out.",
			"I have put the chart back in its drawer. We shall see how many marks it has next year.",
		],
		"sign": "Tar'Besh",
	},
	"forge_tourney_eve": {
		"from": "Ix'ali",
		"title": "Copper and water",
		"body": [
			"Try the forge tomorrow in the Shuttle Bay. Ten until three for entries. The press makes a brass badge, small enough to sew on a collar.",
			"We'll supply the metal. I'll tell you the pattern when you arrive.",
		],
		"sign": "Ix'ali",
	},
	"forge_tourney_after": {
		"from": "Ix'ali",
		"title": "A clean edge",
		"body": [
			"A dozen badges on my bench this morning, all made with the same die. I could tell who had made every one.",
			"Tikka says she needs her press back. She can wait another hour.",
		],
		"sign": "Ix'ali",
	},
	"cook_off_eve": {
		"from": "Rusk",
		"title": "Three spoons",
		"body": [
			"Bring one edible entry to the Mess Hall tomorrow, eleven till three. Hold it at the tasting table and pick a finishing touch.",
			"Maren wants something fresh. Jasper wants something filling. I like a kick. We're all hungry.",
		],
		"sign": "Rusk",
	},
	"cook_off_after": {
		"from": "Maren",
		"title": "After the tasting",
		"body": [
			"The judges agreed on one thing. Whoever thought of putting little cards beside the dishes deserves a medal.",
			"Rusk is keeping his. He says the handwriting makes it look official.",
		],
		"sign": "Maren",
		"gift": {"ration": 2},
	},
	"founders_fair_eve": {
		"from": "Sesska",
		"title": "A travelling cloth",
		"body": [
			"The Founders' Fair is tomorrow in the West Terminal. Come through between nine and two.",
			"Find the five stalls beyond customs. Each will stamp a little of its story onto a strip of cloth. Come back to me to see it woven in.",
		],
		"sign": "Sesska",
	},
	"founders_fair_after": {
		"from": "Sesska",
		"title": "The selvedge",
		"body": [
			"Your strip is sewn in beside the stamp of a woman who arrived this morning. She took a picture to show the people back home.",
			"The cloth is too long for my loom now. Tikka has a plan involving two doorways.",
		],
		"sign": "Sesska",
	},
	"deep_soak_eve": {
		"from": "Job",
		"title": "Steam rising",
		"body": [
			"The deep pipes are hot again. We're borrowing the East Bathhouse tomorrow from four. Be there before eight twenty.",
			"I've got the gumbo, the bowls and three unlabeled tins. Help me finish it.",
		],
		"sign": "Job",
	},
	"deep_soak_after": {
		"from": "Job",
		"title": "Second helping",
		"body": [
			"Went back for the pot this morning. It was scrubbed clean, right down to the copper. Whoever did that is getting the first bowl next winter.",
		],
		"sign": "Job",
	},
	"aurora_watch_eve": {
		"from": "Job",
		"title": "Up to the glass",
		"body": [
			"The deep pipes are still cold so we'll have the gumbo upstairs. Meet us in the Observation Lounge tomorrow between four and eight twenty.",
			"The forecast says we'll have lights. I'm bringing three unlabeled tins. Help me finish the pot.",
		],
		"sign": "Job",
	},
	"aurora_watch_after": {
		"from": "Job",
		"title": "Green in the glass",
		"body": [
			"I thought the green would be the first thing I'd remember this morning. It was the sound of everyone putting down their spoons at exactly the same time.",
		],
		"sign": "Job",
	},
	"yule_tide_eve": {
		"from": "Owen",
		"title": "No labels",
		"body": [
			"The Terran feast starts tomorrow at four. Come to the Mess Hall before half past eight.",
			"I've lost the names for the three children's gifts. Ask each of them for a clue, then look under the tree. No shopping required.",
		],
		"sign": "Owen",
	},
	"yule_tide_after": {
		"from": "Owen",
		"title": "A thank you note",
		"body": [
			"Three small signature marks sit at the bottom of this note. One is a drawing of a boat.",
			"The children insisted that I include a biscuit. The biscuit did very well until just after breakfast.",
		],
		"sign": "Owen",
		"gift": {"croissant": 1},
	},
	"winter_lights_eve": {
		"from": "Quill",
		"title": "Last light",
		"body": [
			"Tomorrow is the last day of the year. Come to the Concourse fountain between six and ten in the evening.",
			"Look for three tall lamps in blue, gold and rose. Light the one you want to remember first. We'll send the signal together.",
		],
		"sign": "Quill",
	},
	"winter_lights_after": {
		"from": "Quill",
		"title": "Spring light",
		"body": [
			"The sun came in through the blinds this morning. I was still seeing last night's lights when I closed my eyes.",
			"There was already a line at the lift. Somebody was carrying seed trays. Happy spring, {name}.",
		],
		"sign": "Quill",
	},
}

const DATED := {"welcome": 1, "sara_storage": 3, "landing_day": 19}

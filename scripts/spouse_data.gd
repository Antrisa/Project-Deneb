extends RefCounted
# Married life (2 Dec; main.gd "married life"). What your spouse says, and what they do for you, once they've moved
# into your quarters. Claude's placeholder lines, for Zachary to replace. Keep each line under about 150 characters.
#
# Each spouse has:
#   "morning"   at home before noon (breakfast by your table)
#   "evening"   at home from noon (on your sofa)
#   "work"      at their work
#   "out"       anywhere else
#   "breakfast" when they hand you breakfast (one of BREAKFASTS)
#   "gift"      [item, count, line]: something from their own work, now and then
#   "water"     the morning after they've watered your crops
#   "anniversary", "hurt" (you're under half health), "late" (home after 23:00), "missed" (three days unspoken to)
# Lines can use the dialogue tags ([happy], [sad], [love], [angry], [surprised]) and {name}.

# What a spouse might make you for breakfast (the first talk of the morning, now and then).
const BREAKFASTS := ["station_breakfast", "moon_wheat_bread", "star_tomato_soup", "house_tea", "night_watch"]

# Out of 100, each morning: one of these, in this order, or nothing.
const WATER_CHANCE := 30       # they water every dry crop in the Agri dome (only if any need it)
const BREAKFAST_CHANCE := 20   # breakfast, handed over at the first talk of the day
const GIFT_CHANCE := 12        # something from their work, handed over at the first talk of the day
const MISSED_DAYS := 3         # days without a word from you before they say so
const SPOUSE_TALKS := 3        # married talk a day; after that a smile and a heart
const YEAR_DAYS := 121         # the calendar's four seasons (datapad_bridge.gd SEASONS)

const LINES := {
	"Freya": {
		"morning": [
			"Morning. [happy] You snore like a coolant pump with a bad bearing. I find it oddly comforting.",
			"Coffee's on. I fixed the kettle. It wasn't broken. I improved it.",
			"Pump four's dead again, I can feel it from here. Kiss for luck, then I'm off.",
			"[love] Dad said marry someone who hands you the right spanner without being asked. You do.",
		],
		"evening": [
			"[happy] Home. Boots off. Don't let me near anything with a fault in it till morning.",
			"I patched the vent in the hall. It whistled. Now it hums. You're welcome.",
			"[sad] Long day. Sit with me a minute? Don't say anything clever. Just sit.",
			"[love] Best part of my day is the door going and it being you.",
		],
		"work": [
			"You came all the way down to see me? [happy] Hold this. No, the other end.",
			"Can't stop, I've got a hull open. Tell me about your day tonight.",
			"[angry] If Tikka asks, I did NOT hit it. I adjusted it firmly.",
		],
		"out": [
			"Fancy seeing you here. [happy] People are going to say we're married.",
			"Five minutes off the clock with you beats an hour anywhere else.",
			"Walk me home later? I'll pretend I don't know the way.",
		],
		"breakfast": "[happy] Made too much breakfast. Again. Take the rest before I eat it.",
		"gift": ["hull_plate", 1, "Found a good plate in the scrap and cut it square for you. That's romance, in a shuttle bay."],
		"water": "Watered the crops on my way past the dome. The can leaks. It's on my list.",
		"anniversary": "[love] A year today. I still check you're real, twice, like a weld. Then I stop worrying.",
		"hurt": "[angry] You're hurt. Sit down. [sad] Don't make me patch you up like a hull. I will.",
		"late": "It's late. I waited up. [happy] Don't make a thing of it.",
		"missed": "[sad] I've hardly seen you for days. I don't ask for much. Just the door going, and it being you.",
	},
	"Job": {
		"morning": [
			"Mornin', sugar. Grits'd be nice. We got protein paste. I made it like grits anyhow.",
			"[happy] Mama said wake up singin' and the day can't catch you. I been hummin' since five.",
			"You eat somethin' before you go. I'll know if you don't.",
			"[love] Never thought I'd have somebody to say 'see you tonight' to. See you tonight.",
		],
		"evening": [
			"[happy] Rock dust in every crease of me. Worth it, comin' home to you.",
			"Sit down, rest them legs. I'll tell you about the seam I found. It's a good seam.",
			"[sad] Thinkin' about Mama tonight. She'd've liked you. She'd've fed you till you burst.",
			"[love] Best spot on the whole station is right here. This couch.",
		],
		"work": [
			"Careful down here, it ain't no place for visitin'. [happy] Glad you came anyhow.",
			"Found a vein this mornin'. You'll get the first of it, soon as I'm done.",
			"Hold that lamp up, would you? There. Now I can see the prettiest thing in this mine.",
		],
		"out": [
			"[happy] Well, look who it is. Folks gonna talk.",
			"Takin' a breather. Breathe with me a while.",
			"Don't you work yourself to a thread. That's my job.",
		],
		"breakfast": "Made you a plate. Don't argue, just eat.",
		"gift": ["iron_ore", 5, "Brought you ore from the good seam. Figured you'd find a use. You always do."],
		"water": "Watered them crops for you. They was lookin' thirsty. Like you, most mornin's.",
		"anniversary": "[love] One year, sugar. Mama said find somebody worth comin' up out of the dark for. I did.",
		"hurt": "[sad] Lord, look at you. Sit down. There's medpacks in the drawer. I put three in, just in case.",
		"late": "Awful late, sugar. I kept your plate warm. Then I ate half. Then I made another.",
		"missed": "[sad] Been a few days since you sat with me proper. I ain't mad. I just miss you.",
	},
	"Artie": {
		"morning": [
			"Morning! [happy] I was up early. Old troop-leader habit. Somebody always needs waking.",
			"I dreamt of Lake Superior again. You were in the canoe. You paddled terribly. It was lovely.",
			"Pack a snack before you go. Be prepared. It's a motto for a reason.",
			"[love] Centuries late and I still found the right person. Talk about a long portage.",
		],
		"evening": [
			"[happy] Pull up a chair. I'll tell you how to light a fire with one match. Again.",
			"I walked the whole Promenade today without stopping. Maren says that's a record. For me.",
			"[sad] It's about now the snow would start, back home. I'm glad I've got someone to miss it with.",
			"[love] Home's a funny word. It used to mean Minnesota. Now it means wherever you sit down.",
		],
		"work": [
			"Come to see an old man tie knots? [happy] This one's a bowline. It holds when it matters.",
			"Don't mind me, I'm only working. Mostly I'm telling stories and calling it work.",
			"The kids asked if you're coming to story night. I said you'd do the voices.",
		],
		"out": [
			"[happy] Fancy meeting you here! Out exploring? Always leave a place better than you found it.",
			"I'm stretching my legs. Maren's orders. Walk with me a bit?",
			"Every time I see you across a room I think, well, there's my reason.",
		],
		"breakfast": "[happy] Camp breakfast, station style. No beans, sadly. Eat up.",
		"gift": ["house_tea", 2, "Brewed a flask of tea for your pack. Always carry something warm. Scout's rule."],
		"water": "I watered the garden this morning. Slowly. But I got there. Plants don't rush either.",
		"anniversary": "[love] One year married. My troop would never believe it. Some of them never believed in soap.",
		"hurt": "[sad] You're hurt. Sit. I've got a first-aid badge somewhere, and a lot of practice.",
		"late": "Late night, huh? I left a lamp on for you. Like a campfire, but with fewer bears.",
		"missed": "[sad] Haven't heard much from you lately. I'm not complaining. Just keeping the fire lit.",
	},
	"Ana": {
		"morning": [
			"Morning. You talk in your sleep. Mostly about fuel prices. It's very romantic.",
			"I plotted your route to the market. Three corridors, no lifts. You're welcome.",
			"[happy] On the Chernobog nobody ate breakfast together. Everyone guarded their plate. This is better.",
			"[love] I wake up and I'm not on a ship. I'm here. With you. Still getting used to it.",
		],
		"evening": [
			"Sit. Tell me where you went today. I'll tell you where you should have gone.",
			"[sad] Thinking about Ivan. Don't fix it. Just stay.",
			"[happy] Freya says your ship pulls left. I've told her it's the pilot.",
			"[love] Nobody ever came home to me before. I like being someone people come home to.",
		],
		"work": [
			"I'm charting, don't touch the console. [happy] Fine. You can touch my hand.",
			"Bay's busy. Garrick still watches me. Now he watches me wave at you.",
			"Course plotted. Coffee cold. Day's going fine.",
		],
		"out": [
			"You found me. Not hard, I suppose. I don't really hide any more.",
			"[happy] Out and about, both of us. Look at us. Like proper station people.",
			"Walk me back? I know the way. I just prefer the company.",
		],
		"breakfast": "Made you something. It's edible. That's the highest praise I give.",
		"gift": ["lithium_cell", 1, "Spare cell from the bay. Don't ask where it came from. [happy] Legally. Mostly legally."],
		"water": "Watered your crops. Plants are simple. They want water and to be left alone. Like me.",
		"anniversary": "[love] A year. I've never stayed anywhere a year. I'm staying.",
		"hurt": "[angry] Who did that to you? [sad] Sit down. Then tell me who, so I can plot a course.",
		"late": "You're late. I wasn't worried. [sad] I was a little worried.",
		"missed": "[sad] You've been busy. I get it. I'm still here. I just want you to know that.",
	},
	"Jasper": {
		"morning": [
			"[happy] Bonjour, mon coeur! I have cooked for half the station already. You, I cook for with love.",
			"There is no butter. There is never butter. [love] But there is you, so I forgive the universe.",
			"Eat. Then go. Then come back and tell me what you ate, so I can be jealous.",
			"I have been awake since four, kneading. The dough is happy. I am happy.",
		],
		"evening": [
			"[happy] I made a sauce today so good Evarra cried. She says it was the onions. It was not the onions.",
			"Sit, sit. Feet up. Tonight, I cook for one person only. You.",
			"[sad] The mess was full of complaints today. Then I came home. Now it is full of nothing. Good.",
			"[love] When I was in the escape pod, I promised myself one day a kitchen and someone to feed. Voila.",
		],
		"work": [
			"[surprised] In my kitchen? Taste this. No, wait, not that, that is for Bram. This one.",
			"I cannot talk, I am reducing something. Possibly my patience.",
			"For you, the corner table. It is the same as the other tables. But it is yours.",
		],
		"out": [
			"[happy] Ah! You! Out here, I am not a cook. I am simply a handsome man with flour on him.",
			"I am out of my kitchen. I feel naked. Say something nice.",
			"Walk with me. I need to smell something that is not stew.",
		],
		"breakfast": "[happy] For you, before anyone else on this station. Do not tell the mess hall.",
		"gift": ["croissant", 1, "One croissant, without butter. A miracle of physics. Eat it slowly, it took me an hour."],
		"water": "I watered your vegetables. I spoke to them, also. They will grow out of fear, if not love.",
		"anniversary": "[love] One year! In France we would open a wine for this. Here, I have opened a very good ration.",
		"hurt": "[surprised] You are hurt! Sit! Soup. Soup fixes everything. [sad] Almost everything.",
		"late": "So late! Your dinner has gone from a meal to an apology. Eat it anyway.",
		"missed": "[sad] Three days and you have not tasted a single thing I made. A cook notices these things.",
	},
	"Wren": {
		"morning": [
			"Morning. I mapped our quarters last night. There's a draught by the door that isn't on any plan.",
			"[happy] Station's got no daylight, so I've started reading the corridor lights instead.",
			"Take the long way to work. I'll know. The long way's prettier.",
			"[love] I used to draw where I'd been. Now I draw where you are. Saves a lot of paper.",
		],
		"evening": [
			"[happy] Filled in another corner of the ring today. There's a cupboard nobody's opened in a century.",
			"Sit with me. I'll show you the new sheet. Yes, that little mark's you. You were in the way.",
			"[sad] I miss the falls tonight. Not enough to go. Just enough to say so.",
			"[love] Every map I make now has one more landmark on it. Here.",
		],
		"work": [
			"Don't move, you're blocking a corridor I'm drawing. [happy] Actually, stay. You improve it.",
			"Station corridors are worse than Nightfall. At least Nightfall admits it moves.",
			"Mapping. Come back in a bit and I'll have drawn you a shortcut.",
		],
		"out": [
			"[happy] There you are. I'd have found you sooner but I stopped to draw a vent.",
			"Out walking? Good. Walk with me, I'm measuring paces.",
			"Funny how I always know where you are. It's a mapmaker thing. Mostly.",
		],
		"breakfast": "Packed you something. Wrapped it in an old map. Don't throw the map out.",
		"gift": ["sun_lily", 1, "Brought a sun-lily up from home. Corvin swears they keep. Let's see."],
		"water": "Watered your crops. I've drawn them now, too. Rows look neater on paper.",
		"anniversary": "[love] A year since I left the falls for you. Best route I ever took.",
		"hurt": "[sad] You're hurt. Where did it happen? Show me on the map. I'll mark it to avoid.",
		"late": "Late. I traced your way home on the map until you got here. It works, sort of.",
		"missed": "[sad] Haven't seen you in days. Even maps get lonely if nobody reads them.",
	},
	"Evarra": {
		"morning": [
			"Morning! [happy] I've checked the dome already. Two new shoots. I named them.",
			"Take some mint, it's on the sill. It's for your breath. [love] And because I grew it.",
			"I dreamt of bees again. A whole hive of them, humming. You were wearing a hat.",
			"Jasper says I'm too cheerful in the mornings. Jasper says a lot of things before nine.",
		],
		"evening": [
			"[happy] I've got dirt under every nail and I don't care. Sit with me.",
			"The herbs in the window are doing better than the ones in the dome. They like our home, I think.",
			"[sad] Some days the dome feels like a museum of what used to grow. Then I come home and feel better.",
			"[love] A small farm and someone to share it with. I'm halfway there and the best half's done.",
		],
		"work": [
			"[happy] Come to taste the soup? It's mostly herbs. My herbs. Be honest. No, be kind.",
			"Busy, busy! Jasper's burnt something and blamed the stove again.",
			"Smell that? Basil. I'd marry it if I hadn't married you.",
		],
		"out": [
			"[happy] You! Out of the way of the kitchen, at last. Walk with me?",
			"I'm out gathering. Want to help? I'll show you which moss is the edible one.",
			"Every time I see you somewhere new I want to plant something there.",
		],
		"breakfast": "[happy] Herb omelette. Well. Herb something. Eat it before Jasper sees.",
		"gift": ["star_tomato_seeds", 3, "Saved seeds from my best plants. Plant them in your field. They'll remember me."],
		"water": "I watered your crops! And talked to them. And sang a bit. Don't tell anyone.",
		"anniversary": "[love] One year married. If we had bees, they'd be making us honey. I'll settle for you.",
		"hurt": "[sad] Oh, you're hurt. Sit. I've got a poultice. It smells awful. It works.",
		"late": "It's so late! I kept a cup of tea warm. Then I drank it. I'll make another.",
		"missed": "[sad] You haven't been round to talk in days. Even the herbs asked after you.",
	},
	"Quill": {
		"morning": [
			"Good morning. You slept seven hours and twelve minutes. [happy] Better than last week.",
			"I've labelled the breakfast things. The jar marked 'yours' is yours. I checked twice.",
			"Maren says I needn't take your pulse every morning. I take it anyway. It's quick. [love] Mostly.",
			"Remember to drink water. I've left a cup. I've left a second cup in case you forget the first.",
		],
		"evening": [
			"[happy] I catalogued the library's medical section today. Three journals mention cures for boredom. None work.",
			"Sit. Tell me about your day in order, please. From the beginning.",
			"[sad] Long shift. A miner's cut went bad. He'll be fine. I'm still thinking about it.",
			"[love] I keep a list of good things that happened. You are most of the list.",
		],
		"work": [
			"[surprised] Are you injured? No? Then this is a visit. [happy] I approve of visits.",
			"Doctor Maren says I'm smiling more at work. I've told her it's a new technique.",
			"I'm counting bandages. You can count with me. It's calming. For me.",
		],
		"out": [
			"[happy] Hello! Out of the Medbay, out of my routine. I feel very daring.",
			"I'm on my way to the library. Walk with me? I'll show you the good chair.",
			"I saw you from across the concourse and lost count of what I was counting.",
		],
		"breakfast": "Breakfast. Balanced, measured, warm. I wrote down what's in it, if you're curious.",
		"gift": ["medpack", 1, "One medpack for your pack. Please don't need it. If you do, use it properly."],
		"water": "I watered your crops. Equal measures for each. I wrote down which were thirstiest.",
		"anniversary": "[love] One year. Three hundred and sixty-five... no, one hundred and twenty-one days. I counted all of them.",
		"hurt": "[angry] You're hurt and you didn't come to the Medbay. Sit. [sad] Hold still. Please.",
		"late": "It is past eleven. Your sleep chart will be ruined. [happy] I'm glad you're home.",
		"missed": "[sad] It's been three days since we talked. I've noted it. I would rather not note it again.",
	},
	"Ix'ali": {
		"morning": [
			"Morning. I sharpened your knife while you slept. And mine. And the bread knife. Do not cut yourself.",
			"[happy] A Zaa'sh warrior greets the dawn with a war cry. I greet it with you. It is quieter.",
			"Eat. Strength before steel, my mother said. Then steel.",
			"[love] My spear has a name. You have a name too. You are both very dear to me. In that order. Joking.",
		],
		"evening": [
			"[happy] Vzz'ket knocked me down twice tonight. I knocked him down once. That is progress.",
			"Sit. Let me check your guard. Your shoulders are tight. Who have you been fighting?",
			"[sad] I polished the ceremonial blades today. They belonged to the old clans. I miss things I never saw.",
			"[love] Among my people, warriors sleep with their weapons. I sleep with you. I prefer this.",
		],
		"work": [
			"[surprised] You came to the armoury. Are you buying, or are you here for me? Both is acceptable.",
			"Freya's class was this morning. Her arms are jelly. I am pleased with her.",
			"Hold this sidearm. Feel the balance. [love] Your people made a beautiful mistake when they made these.",
		],
		"out": [
			"[happy] You. Out in the open. I approve. Stand where I can see you.",
			"Walk with me. If anything comes up out of the tunnels, I will be very romantic about it.",
			"I am off duty. It feels like holding a spear with no head.",
		],
		"breakfast": "I cooked. Do not be alarmed. It is mostly meat and it is mostly safe.",
		"gift": ["steel_bar", 1, "A good steel bar from my forge stock. Make something sharp with it. Or something useful. Same thing."],
		"water": "I watered your crops. I stood guard over them a while too. Nothing tried anything.",
		"anniversary": "[love] A year today. The Zaa'sh would carve a mark on the spear for this. I will carve it on mine.",
		"hurt": "[angry] Who drew blood? [sad] Never mind. Sit. I will be angry later. Right now I will bandage.",
		"late": "You are late. I stood at the door like a guard. Do not tell Vzz'ket. He would be proud.",
		"missed": "[sad] You have not spoken to me in days. A warrior does not complain. I am complaining a little.",
	},
	"Tav'rin": {
		"morning": [
			"[happy] Morning! I tracked you to the kitchen. Easy. You leave crumbs.",
			"Vzz'ket says a hunter eats before dawn. It's after dawn. I'm eating anyway.",
			"I'll bring you something good from the tunnels today. Not a leaf this time. Probably.",
			"[love] Moro found me in a box. You found me in a village. Both times was lucky.",
		],
		"evening": [
			"[happy] Vzz'ket only knocked me over four times today! Last week it was nine!",
			"Sit down, I'll tell you the whole hunt. It starts with me being very brave.",
			"[sad] I miss Moro's tea. Station tea tastes like pipes. Don't tell anyone I said so.",
			"[love] Real hunters don't get soppy. [happy] I'm not a real hunter yet. So.",
		],
		"work": [
			"Shh! I'm listening for crawlers. [happy] Oh, it's you. You're louder than a crawler.",
			"Vzz'ket says I hold my spear like a broom. I sweep very fiercely.",
			"I'm on watch. You can stand next to me. That's allowed. I checked.",
		],
		"out": [
			"[happy] Found you! I wasn't even trying. I'm getting good.",
			"Out walking? I'll guard you. From what? Anything. Everything.",
			"The station's got no trees, so I've started stalking the vending machine.",
		],
		"breakfast": "I caught breakfast! Well. I bought it. I caught it off a counter.",
		"gift": ["hide", 2, "Lizard hides from the tunnels! My first proper catch for you. [happy] I want it on the wall."],
		"water": "I watered the crops! I pretended they were a herd. They didn't run. Good herd.",
		"anniversary": "[love] A whole year! Moro's going to cry when I tell him. I'm going to cry. You go first.",
		"hurt": "[surprised] You've got a scar! [sad] Wait, that's a wound. That's different. Sit down.",
		"late": "You're so late! I was going to go hunting for you. With a spear. And a torch.",
		"missed": "[sad] Days and days and you didn't talk to me. I thought maybe I'd done something wrong.",
	},
	"Stu": {
		"morning": [
			"[happy] Good morning, guest! Sorry. Habit. Good morning, spouse! Your breakfast is served.",
			"I've folded your clothes. Hotel folds. With the little triangle at the end.",
			"I practise my welcome on the mirror every morning. Today I practised on you. How was it?",
			"[love] I came here in a lettuce crate. Now I've got a home and a you. The lettuce was worth it.",
		],
		"evening": [
			"[happy] Three guests today! One of them tipped me. In a button. I'm keeping it.",
			"Feet up, please. I'll take your coat. You're not wearing a coat. I'll take it anyway.",
			"[sad] A guest shouted at me about the view. It's a crater. I didn't make the crater.",
			"[love] Everyone gets a welcome at the hotel. You're the only one who gets a welcome home.",
		],
		"work": [
			"[surprised] Checking in? Oh, it's you! Best room in the house for you. It's ours, but still.",
			"I'm at the desk! I love the desk. Don't tell the desk about you. It'd be jealous.",
			"Can I take your bags? You haven't got bags. Can I take your hand?",
		],
		"out": [
			"[happy] Fancy seeing you here! I'll pretend I'm a guest and you can show me round.",
			"Off duty. I keep wanting to open doors for people. I've opened eleven today.",
			"Did you know you're the nicest thing on this station? I've done a survey.",
		],
		"breakfast": "[happy] Room service! It's not a room. It's not service. It's breakfast. Enjoy.",
		"gift": ["spacer_fizz", 1, "One spacer fizz from the minibar. The hotel minibar. I paid for it. Probably."],
		"water": "Watered your crops! I gave each one a little chocolate on its pillow. They haven't got pillows.",
		"anniversary": "[love] One year! Happy anniversary! I made you a card. It's a hotel menu with a heart drawn on.",
		"hurt": "[surprised] You're hurt! Sit, sit! I'll fetch Maren. I'll fetch everyone. Do you want everyone?",
		"late": "You're home late! I waited at the door with a towel over my arm. Very professional.",
		"missed": "[sad] It's been days. I kept your welcome ready. It's getting a bit stale.",
	},
}

# The married lines anyone might say, where theirs don't have one.
const ANY := {
	"morning": ["[happy] Morning. Sleep all right?"],
	"evening": ["[happy] You're home. Come and sit."],
	"work": ["[happy] Come to see me at work? Can't stop long."],
	"out": ["[happy] Fancy seeing you here."],
	"breakfast": "[happy] Made you breakfast.",
	"water": "I watered the crops this morning.",
	"anniversary": "[love] A year married today.",
	"hurt": "[sad] You're hurt. Sit down.",
	"late": "You're home late.",
	"missed": "[sad] I've hardly seen you for days.",
}


# ---------------------------------------------------------------- dates (2 Dec; main.gd "dates")
# Zachary, 2 Dec: "dates for married spouses where you get to do something together". Any evening (17:00 to 22:00)
# when your spouse isn't working, talk to them and ask them out; pick where. A short scene plays there, the clock
# moves on, and the date gives friendship and something of its own. One a day.
const DATE_FROM := 17 * 60
const DATE_UNTIL := 22 * 60
const DATE_HEARTS := 40         # friendship for a date
const FAVOURITE_BONUS := 30     # more for their favourite

# Each date: where (area, your spot, their spot), what it costs, how long, and what it gives ("energy", "water",
# "skill" [skill, xp], "item" [id, n]). "seen": a scene it waits for (Everlight: your first landing). "home": the
# shuttle brings you back to the station after. "say": your two answers in the scene,
# each with the reply anyone gives.
const DATES := {
	"dinner": {
		"title": "Dinner in the mess hall", "menu": "Dinner at the mess (120 scrip)", "area": "mess",
		"player": [16, 19, "r"], "spouse": [18, 19, "l"], "cost": 120, "minutes": 90, "energy": 60,
		"intro": "The mess hall, after the rush. Someone has put a candle in a jar on your table.",
		"say": [["Tell them about your day.", "[happy] I love it when you tell me the boring bits. They're my favourite bits."],
			["Just listen to them.", "[love] You're a good listener. Has anyone told you? I'm telling you."]],
		"outro": "You eat slowly, and nobody hurries you out.",
	},
	"drinks": {
		"title": "Drinks at Rusk's", "menu": "Drinks at Rusk's (60 scrip)", "area": "bar",
		"player": [12, 26, "l"], "spouse": [10, 25, "r"], "cost": 60, "minutes": 90,
		"intro": "Rusk's bar, late. Rusk sets down two glasses and, for once, says nothing at all.",
		"say": [["Raise a toast to them.", "[happy] To me? [love] Then to you, too. Clink."],
			["Challenge them at darts.", "[happy] You're on. [surprised] ...Did that one hit the wall? Let's call it a draw."]],
		"outro": "Rusk dims the lights a little earlier than usual. He pretends it's for the stock.",
	},
	"stars": {
		"title": "Stargazing in the lounge", "menu": "Stargazing in the Observation Lounge", "area": "lounge",
		"player": [36, 8, "u"], "spouse": [38, 8, "u"], "cost": 0, "minutes": 120,
		"intro": "The Observation Lounge, lights down. The whole sky turns slowly past the window.",
		"say": [["Point out a star and name it after them.", "[love] You can't just name a star. [happy] ...Which one? Show me again."],
			["Say nothing. Just watch.", "[love] This is nice. Quiet. Us and about a billion suns."]],
		"outro": "You stay until the station's night lights come on in the corridors below.",
	},
	"garden": {
		"title": "A walk in the dome", "menu": "A walk through the Agri dome", "area": "agri",
		"player": [45, 12, "l"], "spouse": [42, 12, "r"], "cost": 0, "minutes": 90, "water": true,
		"intro": "The Agri dome in the evening. The grow-lamps go amber and the air smells green.",
		"say": [["Pick them a flower.", "[surprised] For me? [love] I'm keeping it. In a jar. Forever, or until it wilts."],
			["Water the rows together.", "[happy] Look at us. Farmers. [love] Very wet farmers."]],
		"outro": "You water every row on the way back, taking turns with the can.",
	},
	"spar": {
		"title": "Sparring at the cavern gate", "menu": "Sparring at the cavern gate", "area": "mine",
		"player": [9, 29, "r"], "spouse": [11, 29, "l"], "cost": 0, "minutes": 60, "skill": ["combat", 60],
		"intro": "The cavern gate, after the crawlers have gone quiet. Two practice staves lean on the barricade.",
		"say": [["Go easy on them.", "[angry] Don't you dare. [happy] Again. Properly this time."],
			["Fight to win.", "[surprised] Oof! [happy] All right. All right! You win this one."]],
		"outro": "You're both out of breath and grinning. Vzz'ket, at his post, pretends very hard not to have watched.",
	},
	"falls": {
		"title": "A picnic at Everlight Falls", "menu": "A picnic at Everlight Falls", "area": "tidelight",
		"player": [66, 73, "u"], "spouse": [66, 71, "d"], "cost": 0, "minutes": 180, "seen": "tidelight_arrival", "home": true,
		"item": ["sun_lily", 2], "energy": 30,
		"intro": "Everlight Falls. The shuttle drops you by the water, and the light, as ever, doesn't set.",
		"say": [["Skim a stone across the pool.", "[happy] Four! Four skips! [love] I'm telling everyone. I'm telling Moro."],
			["Lie back and watch the falls.", "[love] I could stay here till the light goes. It never goes. So, forever."]],
		"outro": "You gather a couple of sun-lilies to take home, and catch the last shuttle back.",
	},
}

# Their favourite date (more friendship, and they say so).
const FAVOURITE := {
	"Freya": "drinks", "Job": "dinner", "Artie": "falls", "Ana": "stars", "Jasper": "dinner", "Wren": "falls",
	"Evarra": "garden", "Quill": "stars", "Ix'ali": "spar", "Tav'rin": "spar", "Stu": "dinner",
}

# What they say when you ask them out ("ask"), at their favourite ("favourite"), and at each date.
const DATE_LINES := {
	"Freya": {
		"ask": "A night out? [happy] Go on then. Somewhere without a spanner in it.",
		"favourite": "[love] Rusk's, with you. This is my idea of a perfect night.",
		"dinner": "Food I didn't burn and someone across the table I like. Can't ask for more.",
		"drinks": "[happy] First round's on me. Second round, you're buying, I fixed his tap for free.",
		"stars": "I used to look at the stars and think about what's broken on every ship out there. Now I just look.",
		"garden": "All this grows because the pumps work. I make the pumps work. [happy] So, technically, my garden.",
		"spar": "[angry] Ix'ali taught me three moves. I'm going to use all three. Brace.",
		"falls": "Running water that I didn't have to plumb. [surprised] It's a miracle. It's a bit annoying.",
	},
	"Job": {
		"ask": "Take me out? [happy] Sugar, I'll put on my good boots.",
		"favourite": "[love] Supper with you. Mama always said that's the whole of it, right there.",
		"dinner": "[happy] Jasper's stew ain't gumbo, but with you across from me it comes close.",
		"drinks": "One drink. Maybe two. Then you walk me home slow.",
		"stars": "Spent so long underground I forgot the sky. [love] Glad I got somebody to remember it with.",
		"garden": "Green things growin' on the Moon. Lord. Mama would've stood here and cried.",
		"spar": "[surprised] You want to fight me? [happy] I swing a pick all day, sugar. You sure?",
		"falls": "Water, trees, a breeze. Feels like the bayou, if the bayou had no bugs and better light.",
	},
	"Artie": {
		"ask": "A date! [happy] Let me find my good jacket. It's the same jacket. I'll brush it.",
		"favourite": "[love] Real water, real trees, and you. That's a camp I'd never break.",
		"dinner": "[happy] Back home we'd have had fish fry on a Friday. This'll do. You'll do. You'll more than do.",
		"drinks": "Rusk makes a decent cider. Don't tell him I said decent. Tell him 'fine'.",
		"stars": "There's no Big Dipper from here. I've been making new ones. That one's a canoe. That one's you.",
		"garden": "I taught a hundred kids to tell a weed from a seedling. I still can't. Don't tell them.",
		"spar": "[surprised] Sparring! At my age! [happy] All right. But we stop if my knee says so.",
		"falls": "Smell that? Pine and cold water. I'm eleven again, at summer camp. With you, somehow.",
	},
	"Ana": {
		"ask": "Out? Together? [happy] Plot the course. I'll follow, this once.",
		"favourite": "[love] Stars and you. Ivan would laugh. He always said I'd end up a romantic.",
		"dinner": "On the Chernobog we ate alone, guarding our plates. [happy] I'll share. A little.",
		"drinks": "Rusk pours honest. I like honest. [happy] You're honest too.",
		"stars": "That's the route to Ceres. That one's Mars. And that one, nobody's charted. Let's call it ours.",
		"garden": "Plants don't lie to you. They just grow or they don't. I like that about them.",
		"spar": "[angry] Garrick taught me to fight dirty. I won't. [happy] Probably.",
		"falls": "Gravity, sky, water. A real planet. [sad] I'd forgotten what it felt like to stand on one.",
	},
	"Jasper": {
		"ask": "[happy] A date! Wonderful. Somewhere I do not have to cook, s'il te plait.",
		"favourite": "[love] Someone else cooks, and I sit with you and complain about it. Paradise.",
		"dinner": "[happy] Evarra is cooking tonight. I will be a gracious guest. [angry] It needs salt.",
		"drinks": "Rusk's wine is a crime against France. [happy] Pour me another.",
		"stars": "In Paris the lights hid the stars. Here there is nothing hiding them. Only you, distracting me.",
		"garden": "Herbs! Real herbs! [love] You bring me to the dome like other people bring flowers.",
		"spar": "[surprised] With sticks? I am a chef! My hands are insured! [happy] By no one. Fine.",
		"falls": "A picnic! I packed it myself. There is bread. There is cheese. There is, alas, still no butter.",
	},
	"Wren": {
		"ask": "Out? [happy] I'll bring a pencil. Just in case somewhere needs drawing.",
		"favourite": "[love] Home, and you in it. I always wanted to show someone the falls properly.",
		"dinner": "I've mapped the mess hall twice. I never sat down in it with someone. This is better.",
		"drinks": "Rusk's bar is the only room on the station that's the same shape from every angle. I find that restful.",
		"stars": "Mapping stars is cheating. They stay still. [happy] Mostly.",
		"garden": "Rows. Straight rows. [love] You know how to sweet-talk a mapmaker.",
		"spar": "I don't fight. I draw. [surprised] Fine, I'll try. Don't aim for the hands.",
		"falls": "There's the path I drew the summer I was twelve. Wrong, it turns out. I never fixed it.",
	},
	"Evarra": {
		"ask": "[happy] A date! Can we go somewhere green? Please say green.",
		"favourite": "[love] The dome, at night, with you. Every row of it smells like home.",
		"dinner": "[happy] I'm off kitchen duty and I can taste every herb Jasper forgot. It's delightful.",
		"drinks": "Rusk let me put mint in his gin once. He still talks about it. Not kindly.",
		"stars": "I wonder what grows out there. [happy] Somewhere, someone's got the biggest tomatoes in the galaxy.",
		"garden": "Look, the basil's flowering! [love] Oh, and you're here. Two good things at once.",
		"spar": "[surprised] Sparring? I've got a trowel. [happy] Watch out, I'm very good at weeding.",
		"falls": "Wild flowers, everywhere! I want to bring every seed home. [happy] I'm going to try.",
	},
	"Quill": {
		"ask": "A date? [happy] I'll clear my evening. I'll write it in. In ink.",
		"favourite": "[love] I counted the stars from this window once. I stopped at four thousand. I'd rather count with you.",
		"dinner": "Balanced meal, good company, regular hours. [love] This is everything I recommend to patients.",
		"drinks": "One drink, measured. [happy] Two, if you're carrying me home.",
		"stars": "Do you know the light from that one left before the station was built? [happy] I looked it up for tonight.",
		"garden": "Doctor Maren says green spaces lower blood pressure. [love] Mine's going up. Interesting.",
		"spar": "I've stitched up enough sparring partners to know the risks. [angry] Mind your left side.",
		"falls": "Fresh air, cold water, exercise. Clinically, this is the best evening possible.",
	},
	"Ix'ali": {
		"ask": "You wish to go out? [happy] Good. I was hoping you would ask before I asked first.",
		"favourite": "[love] A fight and a sweetheart, together. Zaa'sh poets would write ten verses about this.",
		"dinner": "Jasper's food is soft. [happy] I will eat it softly, for you.",
		"drinks": "Rusk keeps a Zaa'sh brandy behind the bar. It burns. [happy] Like a good blade should.",
		"stars": "My ancestors steered by those. I have never steered anything. I have you instead.",
		"garden": "So much green. Nothing here wants to kill us. [surprised] It makes me nervous.",
		"spar": "[happy] Stance wide. Eyes on me. [love] Always eyes on me.",
		"falls": "The Zaa'sh there call me sister. Here, they will call you family. Hold your head up.",
	},
	"Tav'rin": {
		"ask": "[happy] Out? Yes! Where? Anywhere! Somewhere with something to chase!",
		"favourite": "[love] Spar with me! Properly! I want to get a scar from you. A small one.",
		"dinner": "[happy] They give you food AND you don't have to catch it. The station is amazing.",
		"drinks": "Rusk says I'm too young for the strong stuff. I'm not. [sad] I'll have the juice.",
		"stars": "Moro taught me the hunter stars. None of them are here. [happy] We'll make up new hunters.",
		"garden": "Nothing to track in here. [surprised] Wait. A beetle. I'm tracking it.",
		"spar": "Vzz'ket's watching. [happy] Let's show him I've learnt something!",
		"falls": "[happy] Home! Moro will want to feed us. Let's run past his door very quietly.",
	},
	"Stu": {
		"ask": "[happy] A date? Yes! I'll book us a table. There aren't tables to book. I'll book one anyway.",
		"favourite": "[love] Dinner out! I've watched a thousand guests do this. Now it's my turn.",
		"dinner": "[happy] Look, a candle! Like a real restaurant! I'm going to tip. In buttons.",
		"drinks": "I don't drink much. [happy] I'll have whatever you're having. Smaller.",
		"stars": "The hotel's going to have a sky lounge one day. I'm practising for it. With you.",
		"garden": "I came here in a lettuce crate, you know. [love] Look at all the lettuce. My people.",
		"spar": "[surprised] Fight? Me? [happy] I once wrestled a luggage cart. It won. Go easy.",
		"falls": "A whole planet! I'm going to write the hotel brochure about this. Five stars. Five falls.",
	},
}

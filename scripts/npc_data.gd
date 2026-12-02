extends RefCounted
# Who lives on the Landing and what they say.
# "id" picks the art files: art/npc_<id>.png and art/portrait_<id>.png
# "pitch" is how high their talking blips sound (1.0 is normal).
# "first" plays the first time you meet them; "repeat" lines rotate after that.
# Keep each line under about 150 characters so it fits the dialogue box.
# A "repeat" line that only makes sense in one place starts with a place tag (2 Dec, main.gd _next_repeat):
# "@work " for their workplace ("No one passes the barricade" at the cavern gate), or "@<area> " for an area
# ("@tidelight " for Everlight Falls). Away from it they skip that line and use their others, OFF_DUTY lines
# and AREA_TALK below.
# Start a line with [happy], [sad], [surprised], [love] or [angry] to change the speaker's portrait for that line.

const PEOPLE = {
	"Sara": {
		"id": "sara",
		"pitch": 1.3,
		"first": [
			"Easy. You have been asleep for two days. You are on Echo Landing, and you are safe.",
			"This flat belonged to the agri keeper. It stands on its own out by the farm domes, and I wanted you quarantined for a few days. No offence meant. It is yours now, for as long as you stay.",
			"I am Sara. I administer the station. Your ship is in the shuttle bay, down the south lift off the town square.",
			"Tikka, in the engineering bay, can tell you how bad your drive is. Bram, on the west wing of the square, knows who is paying for odd jobs.",
			"[happy] The spaceport is just down the walkway. One day I hope to see it finished, and full of visitors. The old barracks beside it would make a fine hotel.",
		],
		"repeat": [
			"I was built to listen. These days I am mostly asked where the spare blankets are.",
			"The old listening room is an observatory lounge now. They put couches in it. I have decided I like the couches.",
			"[sad] You keep looking toward the shuttle bay. It will still be there tomorrow.",
			"[happy] Given the choice, I would have run a small hotel in France. I have read a great deal about them.",
			"[love] A port, then visitors, then a hotel for them to stay in. In that order. I have had four hundred years to plan it.",
		],
	},
	"Tar'Besh": {
		"id": "tarbesh",
		"pitch": 0.8,
		"first": [
			"Ah. The one who fell. I am Tar'Besh. A pilgrim, or an exile. It depends who you ask, and I advise you not to ask.",
			"These relics are older than your empire and mine. Someone left them. I intend to learn who.",
			"[angry] Do not touch the middle one. It has opinions.",
		],
		"repeat": [
			"[happy] The robe? It was magnificent once. It is still magnificent. You are simply seeing it late.",
			"I used to collect secrets for the Junta. Now I collect them for myself. The pay is worse and the sleep is better.",
			"@work [surprised] If these can be woken, the Landing will never want for power again. If.",
		],
	},
	"Bram": {
		"id": "bram",
		"pitch": 0.9,
		"first": [
			"[happy] Come in, come in. Bram Ollo. I buy, I sell, I introduce people who should meet.",
			"You want off this rock, yes? Everyone does, the first week.",
			"Work is how you get credits. Credits are how you get a ship. Talk to me again when you're ready to carry something heavy.",
		],
		"repeat": [
			"[angry] People say Moogli only care about money. Untrue. I also care about lunch.",
			"@work Nobody owns this zone, so everybody wants a discount.",
			"[happy] Sara listens to everything, you know. I find it restful.",
			"Seeds, fertiliser, fittings, the odd recipe. If it grows or it bolts together, I sell it. If not, I know a Moogli who does.",
			"Your crate goes up in my cargo pod every night, to my cousins on the trade lanes. They buy anything. They complain about everything.",
		],
	},
	"Jasper": {
		"id": "jasper",
		"pitch": 1.2,
		"first": [
			"[happy] Welcome, welcome! Jasper. Today's special is ration pack number six, but I have plated it beautifully.",
			"[love] Have you ever been to Paris? No? Nor have I. But I have watched every video of it that ever reached this moon.",
			"One day people will cross the sector to eat here. You will say you knew me when it was ration packs.",
		],
		"repeat": [
			"[sad] The secret of haute cuisine is butter. We have no butter. I am working around it.",
			"Evarra says I am her brother and she is stuck with me. We arrived in the same escape pod, so she has a point.",
			"@work [happy] Bon appetit! That means it is not my fault if you don't like it.",
		],
	},
	"Evarra": {
		"id": "evarra",
		"pitch": 1.1,
		"first": [
			"You must be the new arrival. I'm Evarra. I bake, when there is something to bake with.",
			"The herbs on the counter are mine. They make the rations taste like food. A little.",
			"[happy] Jasper is my brother. Don't let him talk you into the number six.",
			"Bram asked me who the new one was. I said {they're} quiet, and {they} eat{s} what {they're} given. High praise, from me.",
		],
		"repeat": [
			"[sad] Someone brought in fresh greens last month. I still think about it.",
			"[love] A small farm. Flowers, and bees to go with them. It isn't much to ask of a galaxy.",
			"The agri dome past the east wing is mostly dust. One corner still grows, if you are gentle with it.",
		],
	},
	"Tikka": {
		"id": "tikka",
		"pitch": 1.7,
		"first": [
			"[surprised] Oh! You're the one who fell out of the sky. I'm Tikka. Arachnay. Engineer. Four hands, no waiting.",
			"I looked at your fold drive. It is in... several places. Some of them are still on the moon.",
			"Bring me credits and I will make it one drive again. Hull first, then the drive, then the nav core.",
		],
		"repeat": [
			"The fabrication shop made rifles once. Now it makes kettles. The kettles are better built.",
			"[love] If you find coil wire out there, any coil wire, I am very interested.",
			"[angry] Freya fixes things by hitting them. I disapprove. It works more often than it should.",
		],
	},
	"Freya": {
		"id": "freya",
		"pitch": 1.25,
		"first": [
			"[happy] Hey, you're the pilot! {name}, right? I'm Freya. I keep the heat running, mostly by hitting it.",
			"[sad] That bay your ship is sitting in was my dad's. He was shipwright here. Built half of what still works.",
			"One day I'm going to get the whole docking suite running again. Your wreck is good practice.",
		],
		"repeat": [
			"[angry] Heating pump four is dead again. Pump four is always dead. I think it likes the attention.",
			"[sad] Dad used to say a ship tells you what's wrong, if you shut up and listen.",
			"If Tikka says a part can't be saved, bring it to me anyway.",
		],
	},
	"Job": {
		"id": "job",
		"pitch": 0.6,
		"first": [
			"[happy] Well now. You the one fell out the sky? Name's Job. Mind your head, cher, ceilin's low.",
			"I dig what the station needs for fixin'. Don't get much done. One drill, and she's older than me.",
			"You need somethin' heavy moved, you come find me.",
		],
		"repeat": [
			"[sad] My people come from Louisiana. Never seen it. Mama kept the talk goin' so we wouldn't lose that too.",
			"Zaas keeps askin' me to dig him a tunnel to the sea. Ain't no sea. I dug him a little one anyhow.",
			"Told Freya about you. Said {they} work{s} hard and {they} don't complain. She said give {them} a week.",
			"[sad] You eatin' enough? You look like you ain't eatin' enough.",
		],
	},
	"Zaas": {
		"id": "zaas",
		"pitch": 1.5,
		"first": [
			"[happy] Ahoy! Zaas, water reclamation officer, and captain of this expedition.",
			"[love] Below us lies an ocean. Vast. Uncharted. I have no proof yet, which is how you know it is a real discovery.",
			"If you see ice, any ice, report it to me. That is technically my entire job.",
		],
		"repeat": [
			"[angry] The others say there is no sea on a moon like this. The others said that about every sea, once.",
			"I have named the ocean already. I will not tell you the name until we find it.",
			"Job says he will dig toward it when he has a second drill. I am building him one out of hope.",
		],
	},
	"Vzz'ket": {
		"id": "vzzket",
		"pitch": 0.7,
		"first": [
			"[angry] Halt. ... You are the pilot. Sara said you would wander. I am Vzz'ket. I guard this gate.",
			"Things come up from the caverns. Small. Many legs. I kill them before they reach the dormitories.",
			"[surprised] They are not hunting. They are running. Ask yourself from what.",
		],
		"repeat": [
			"@work No one passes the barricade. When you are ready, I will tell you. You are not ready.",
			"[sad] Three this week. Last month it was three in the whole month.",
			"Sleep well. That is what I am for.",
		],
	},
	"Maren": {
		"id": "maren",
		"pitch": 1.0,
		"first": [
			"So you're the one Sara had in quarantine. Sit. No? Fine, stand, but hold still. I'm Maren. I'm the doctor, which here means all of them.",
			"If the tunnels get the better of you, this is where you'll wake up. I'd rather you bought a medpack and didn't.",
			"[happy] My husband Owen keeps the library, and our grandson Pip keeps everyone else busy. You'll meet them. You won't have a choice.",
		],
		"repeat": [
			"Thirty years a ship's surgeon. I came here to retire. [angry] I have never been so busy.",
			"Quill is the best assistant I've had. He alphabetised the bandages. I didn't know bandages had an alphabet.",
			"@work [sad] Half this equipment is older than I am, and I am not telling you how old that is.",
			"[happy] Pip wants to be a miner this week. Last week it was pirate hunter. I prefer the miner.",
		],
	},
	"Quill": {
		"id": "quill",
		"pitch": 1.4,
		"first": [
			"[surprised] Oh. A patient? No. A visitor. Please stand on the mat. The mat is clean. I am Quill. I assist Doctor Maren.",
			"I am Vuultam. Yes, the glasses are necessary. No, I will not take them off so you can see.",
		],
		"repeat": [
			"I have catalogued every ache on this station. Job has eleven. He admits to none.",
			"[happy] Doctor Maren let me do the stitches yesterday. They were very even stitches.",
			"In the evenings I read in the library. Owen saves the medical journals for me. Some are only two hundred years out of date.",
			"[angry] Somebody has been taking the tongue depressors. I suspect a child. I suspect a specific child.",
		],
	},
	"Owen": {
		"id": "owen",
		"pitch": 0.85,
		"first": [
			"Mind the stack. And that one. Welcome to the library, such as it is. I'm Owen. I married the doctor and inherited the books.",
			"I teach our grandson Pip his letters in the mornings, and anyone else who wanders in. You look like you can read. That puts you ahead of the garrison who left these.",
		],
		"repeat": [
			"The Terrans left four hundred technical manuals and one novel. I have read the novel nine times. It is not good.",
			"[happy] Maren says I should charge for the books. I say nobody would pay, and then where would we be? Exactly here.",
			"If you find anything with pages out there, bring it to me. Old codexes especially. Every one fills in a little more of how we all got here.",
			"[love] Thirty years following a ship's surgeon from port to port. This is the first place the shelves have stayed put.",
		],
	},
	"Pip": {
		"id": "pip",
		"pitch": 1.9,
		"first": [
			"[surprised] You're the one who crashed! Did it hurt? Was there fire? Gran says I can't ask if there was fire.",
			"I'm Pip. I'm nine. I know where everything is. Ask me where something is.",
		],
		"repeat": [
			"[happy] Zaas says there's a sea under the station. Grandad says there isn't. I'm going with Zaas.",
			"I'm not allowed in the mine. I'm not allowed in the tunnels. I'm not allowed on the lift by myself. [angry] It's a very small station if you're me.",
			"Quill counts the tongue depressors. [happy] He's missing six. I don't know anything about that.",
			"When I grow up I'm going to have a ship like yours. Except mine will work.",
		],
	},
	"Sesska": {
		"id": "sesska",
		"pitch": 1.35,
		"first": [
			"Come in, come in, mind the warp threads. I am Sesska. I weave. Tikka is my wife, so if your ship is late, I already know why.",
			"That jacket of yours has been through a crash. I can see every seam giving up. One day soon I will have cloth to spare, and we will talk.",
		],
		"repeat": [
			"[happy] Eight hands and Tikka uses hers on engines. I use mine on a loom. Between us the station is held together twice over.",
			"I spin what Evarra grows and what the mine bugs leave behind. Bug silk is ugly. It is also the warmest thing on this moon.",
			"[love] Forty years married. She still brings me coil wire like other people bring flowers. I have made it into a very strange scarf.",
			"@work [sad] I had a shop on Arach Minor with a window onto the street. Here I have a window onto a corridor. I am told it is the nicer corridor.",
		],
	},
	"Rusk": {
		"id": "rusk",
		"pitch": 0.65,
		"first": [
			"Mind the third stool, it bites. I'm Rusk. This is my bar. Yes, all of it. No, the ceiling is meant to do that.",
			"I pour what the station can spare and a few things it can't. Come by of an evening. Half the Landing does.",
		],
		"repeat": [
			"Forty years behind bars. The good kind. [happy] Mostly the good kind.",
			"[sad] One day I'll have a proper counter, lights that stay on, and a sign. Sara says there are other priorities. Sara doesn't drink.",
			"People tell a barman things. I couldn't possibly repeat them. [happy] Not for free.",
			"Bram, Freya and Job are in most nights. Job has never once paid for the stool he broke.",
		],
	},
	"Ooma": {
		"id": "ooma",
		"pitch": 0.9,
		"first": [
			"Ahh. A new face on the little moon. I am Ooma. I sell what cannot be found, and a few things that should not be, to people who did not know they were looking.",
			"I am here when I am here. Twice in a week, perhaps. The tides decide. [happy] There are always tides, if you know where to feel for them.",
		],
		"repeat": [
			"@work This? From a market on a world with three suns and no word for 'refund'.",
			"[surprised] You have the look of someone who has been somewhere they should not. Good. Those are my best customers.",
			"I do not haggle. I simply wait until you agree.",
			"[love] One day I will bring a chair so fine that Tobbin will weep. I am saving it. Timing is everything.",
		],
	},
	"Tobbin": {
		"id": "tobbin",
		"pitch": 1.45,
		"first": [
			"Don't sit on that! It's not finished. Nothing's finished. I'm Tobbin. I make furniture, out of whatever this station will give me.",
			"Plastic and steel, plastic and steel. [sad] Do you know what I would give for one plank of real wood? I'd give the plastic. And the steel.",
		],
		"repeat": [
			"[happy] A chair is a promise that someone is staying. This station needs more chairs.",
			"My Merrow keeps the water running and the green things green. Zaas has the title. She has the wrench.",
			"Nub has started drawing on my blueprints. [happy] The additions are not structural, but I've kept them.",
			"[love] If that dome ever grows a tree, I will ask it very politely for a branch.",
		],
	},
	"Merrow": {
		"id": "merrow",
		"pitch": 1.5,
		"first": [
			"Careful, that valve's live. I'm Merrow. Hydroponics officer. If it's wet or green on this station, it's mine to worry about.",
			"Zaas is my chief. He's a fine chief. [angry] He's also been looking for an ocean for three weeks, so the fountain is me.",
		],
		"repeat": [
			"@work Every drop on the Landing has been through that fountain a hundred times. Don't think about it too hard.",
			"[happy] Evarra's herbs are coming in. One corner of one dome. Give me glass and pumps and I'll give you a garden.",
			"Tobbin wants a tree. I want a tree. [sad] The dome wants forty new panels first.",
			"Nub fell in the fountain again. [happy] At least one of us got an ocean.",
		],
	},
	"Nub": {
		"id": "nub",
		"pitch": 2.0,
		"first": [
			"[surprised] You're tall. Are you the crashed one? Pip said you were on fire. Were you on fire?",
			"I'm Nub. My dad makes chairs and my mum makes water. I make drawings.",
		],
		"repeat": [
			"[happy] Kit can jump off the fountain edge. I can nearly jump off the fountain edge.",
			"I drew you. You're the tall one with the sad ship.",
			"Dad says don't touch the saw. [angry] I only looked at the saw.",
		],
	},
	"Garrick": {
		"id": "garrick",
		"pitch": 0.75,
		"first": [
			"So you're Sara's guest. Garrick. Security chief, quartermaster, and the man who signs for anything sharp on this station.",
			"I've read what's left of your ship's log. Pirate hunter. [angry] Keep it outside the airlock and we'll get along.",
		],
		"repeat": [
			"Sara wants fewer weapons on the Landing. The tunnels want more. I split the difference and write it all down.",
			"[happy] My wife Saffi runs our home and our boy Kit runs everywhere else. I just run security.",
			"Ix'ali is the best armourer I've had. She's also the only one. [surprised] Don't tell her either of those.",
			"Rusk's is the only place I take the badge off. Don't make me put it back on in there.",
		],
	},
	"Saffi": {
		"id": "saffi",
		"pitch": 1.3,
		"first": [
			"Oh, you're the one! Garrick's been grumbling about you for days, which means he likes you. I'm Saffi.",
			"If you see a small fox going somewhere fast, that's Kit, and wherever he's going, he's not allowed.",
		],
		"repeat": [
			"[happy] Rusk isn't family. He just turned up for every birthday until nobody could tell the difference.",
			"I keep the house, the boy and the chief of security in order. [angry] Only one of them listens.",
			"The market is quiet most days. But when Ooma's stall is up, I always find something I didn't need.",
			"[love] Garrick came here to guard a station. He stayed because it turned into a town.",
		],
	},
	"Kit": {
		"id": "kit",
		"pitch": 1.95,
		"first": [
			"[surprised] You've got a real ship! Dad says it's a wreck. A real wreck!",
			"I'm Kit. I'm the fastest on the station. Pip says he is. Pip is wrong.",
		],
		"repeat": [
			"[happy] I'm going to be security chief. Or a pirate. Dad says I can't be both.",
			"Ix'ali let me hold a helmet. [happy] It went all the way down to my shoulders.",
			"Nub can't jump the fountain edge yet. I'm teaching. I'm a good teacher.",
		],
	},
	"Ix'ali": {
		"id": "ixali",
		"pitch": 1.6,
		"first": [
			"[surprised] A Terran! With Terran weapons? No? None? Not even a small one? ...I am Ix'ali. I am the armourer.",
			"Technically I assist the quartermaster. Practically, he signs the forms and I get to touch everything. It is the best job on the moon.",
		],
		"repeat": [
			"[love] Your people put a tiny explosion inside a tube and called it a sidearm. I think about this every day.",
			"Sara says there are enough weapons on the Landing. Sara has not seen what comes up out of the tunnels. Or she has, and she is being polite.",
			"In the evenings I spar with Vzz'ket by the cavern gate. [happy] He has only knocked me down nine times this week.",
			"[angry] Do not call it 'just a spear'. It has a balance point. It has a history. It has a name, which I will not tell you.",
		],
	},
	# Wave 1 and 2 arrivals (21 Nov). Their lines are Claude placeholders for Zachary to replace.
	"Artie": {
		"id": "artie",
		"pitch": 1.0,
		"first": [
			"[surprised] Whoa. Okay. You're the one who towed me in? Arthur Vance. Artie. Thank you. I think.",
			"Last thing I remember is the highway home from a troop campout in Minnesota. Then a light. Then nothing.",
			"[sad] They tell me it's been centuries. Nobody's sure how many. That's a lot of missed birthdays.",
		],
		"repeat": [
			"The stars are all in the wrong places. I keep looking for the Big Dipper anyway.",
			"[happy] Maren says I can walk as far as the lounge now. Baby steps. Literally.",
			"Do they still have canoes? Anywhere? Asking for me.",
			"[sad] I keep waking up expecting snow.",
		],
	},
	"Stu": {
		"id": "stu",
		"pitch": 1.5,
		"first": [
			"[surprised] Ah! Don't shoot! I'm not cargo! Well. I was cargo. Briefly. By choice.",
			"Stu. Stowaway Stu, people call me, which is fair. I came in on the transport, in a hydroponics crate.",
			"[happy] Is it true there's going to be a hotel here? Hotels need someone to carry the bags. I carry bags beautifully.",
		],
		"repeat": [
			"[happy] I've counted the luggage carts. There's one. We're going to need more luggage carts.",
			"Sara says I'm provisionally welcome. I'm going to frame that.",
			"The crate smelled of lettuce. I still smell of lettuce. Nobody has said so. Thank you all.",
			"[love] A lobby! With a desk! Do you know what I could do with a desk?",
		],
	},
	"Eshu": {
		"id": "tally",
		"pitch": 1.6,
		"first": [
			"[happy] Eshu, of the Post and Privateer Dispatch. Mail, cargo, and the odd bounty. Four hands, no waiting.",
			"The lanes are open again now the Chernobog have lost their head. Somebody has to carry the post.",
			"I'll be posting contracts soon. Capture jobs, mostly: bring the ship back with the hull still on.",
		],
		"repeat": [
			"@work Two sacks of letters for one small station. Somebody out there misses you lot.",
			"[angry] What's left of the Chernobog hit a mail skiff last week. Bad for business, worse for the post.",
			"Courier's rule: never ask what's in the parcel. Bounty hunter's rule: always ask. I've done both jobs.",
		],
	},
	"Ana": {
		"id": "ana",
		"pitch": 1.15,
		"first": [
			"[angry] Don't look at me like that. I know whose sister I am.",
			"Ana. I navigated for the Chernobog since I was fourteen. Ivan's crew turned my own guns on me. They always said I was soft.",
			"[sad] You pulled me out anyway. I haven't decided what that makes you yet.",
		],
		"repeat": [
			"Garrick watches me like I'm about to steal the station. Fair enough.",
			"[sad] Ivan was always going to go down with something. I just thought it would be later.",
			"Your ship pulls left on a hard burn. Tell Freya. Or don't. I'm not your navigator.",
		],
	},
	# ---- Everlight Falls (29 Nov): the villagers of the twilight planet. Claude's placeholder lines from
	# docs/echo-landing-everlight-cast, for Zachary to replace. They live on the planet, not the station.
	"Wren": {
		"id": "wren",
		"pitch": 1.25,
		"first": [
			"You came down on the old pad? Huh. I'd drawn it as \"probably collapsed\". Guess I fix that.",
			"Wren. I walk, I draw what I walk. Every path in the twilight band is in this case.",
			"[happy] If you can keep up, I'll show you the good ones. If you can't, I'll still wave.",
		],
		"repeat": [
			"@tidelight The light never quite moves here. You learn to read the shadows instead of the clock.",
			"Garo says my maps of Nightfall are wrong. Garo hasn't been past the split cedar in ten years.",
			"[happy] Sun-lilies only open on Flower Hill. Something about the angle. I've tried three theories.",
			"@tidelight East of here the map just stops. I keep a blank page for it.",
		],
	},
	"Tav'rin": {
		"id": "tavrin",
		"pitch": 0.95,
		"first": [
			"Halt, off-worlder! ...Sorry. I've been practising that. Tav'rin. Hunter. Mostly.",
			"[happy] See this spear? Made it myself. From a ship strut. Very deadly. Don't touch the head.",
			"Moro says I'm not allowed in Nightfall. Moro says a lot of things.",
		],
		"repeat": [
			"I tracked a shade crawler for an hour this morning. It was a leaf. A very sneaky leaf.",
			"Real Zaa'sh hunters can hear a stalker breathe. I'm working up to that.",
			"[sad] Moro found me in a cargo pod. An egg in a box. Not much of a hunter's story, is it.",
			"Garo got his scars in Nightfall. I want scars. Small ones. Tasteful.",
		],
	},
	"Okko": {
		"id": "okko",
		"pitch": 0.6,
		"first": [
			"Mm. A new face. Okko. I run the saw shed, east along the trail.",
			"Axes, planks, duskwood. Bring me logs and I'll pay fair. Measure four times, cut once.",
		],
		"repeat": [
			"Four arms, two axes. People ask why not four axes. Because I'm not showing off. Much.",
			"Duskwood grows slow in the half-light. You cut one, you plant two.",
			"@work [happy] Smell that? Fresh cedar. Best smell on this planet.",
			"There's one tree by the ravine I won't cut. Don't ask me why yet.",
		],
	},
	"Moro": {
		"id": "moro",
		"pitch": 0.7,
		"first": [
			"...Hm. Off-worlder. Moro. Fish, tea, bait. The bar by the water's mine.",
			"If you see a young Zaa'sh with a big spear heading east, tell me. Please.",
		],
		"repeat": [
			"@work Stream's running slow today. Fish don't mind. I don't either.",
			"@work Tea's hot. Sit if you want. Talk if you want. Either's fine.",
			"[sad] Tav'rin thinks I don't know where he goes. I know.",
		],
	},
	"Garo": {
		"id": "garo",
		"pitch": 0.75,
		"first": [
			"Stop. Stop right there. You've the look of someone who'll walk into Nightfall. Don't.",
			"Garo. First one in, only one out, back when the storm was fresh. Ask me about the crystal some time.",
			"[angry] Ha! You won't listen. They never do. Fine. Take a lamp.",
		],
		"repeat": [
			"Crawlers come at the light's edge. Stalkers wait in the hollows. The hound... the hound just waits.",
			"This eye? Clouded the night I heard it. The crystal. It listened back.",
			"Wren's maps are pretty. They're also wrong. Nightfall moves.",
			"[happy] Bring me shade silk and I'll teach you something worth knowing.",
		],
	},
	"Ilvessa": {
		"id": "ilvessa",
		"pitch": 0.9,
		"first": [
			"You followed the beacon. Then it was worth every climb.",
			"I am Ilvessa. I speak for the settlers of Everlight Falls, those of us who are left.",
			"We kept out of sight through the storm years. That ends today. Be welcome here.",
		],
		"repeat": [
			"I climbed that mast every week for nine years. My knees remember every rung.",
			"If the village needs something, it goes on the board by my door. You may help, if you like.",
			"[sad] There were more of us when we landed. I keep their names. Someday I'll tell you them.",
			"The Collective will want a report. I have been writing it for nine years.",
		],
	},
	"Corvin": {
		"id": "corvin",
		"pitch": 1.1,
		"first": [
			"[happy] A customer! An off-world customer! Corvin, at your service. Everything here is made on Everlight.",
			"Duskwood furniture, glow-moss lamps, pressed flowers. Nothing shipped in. That's the whole point.",
		],
		"repeat": [
			"The stall's open every day but Sunday. Sunday I count. Then I count again.",
			"[happy] I've a piece from Nightfall this week. Garo says it's cursed. Garo says that about everything.",
			"Okko's timber, Wren's maps, Moro's tea. I just make them look good on a shelf.",
		],
	},
}

# Things you can look at. Name must match the name in tools/build.py THINGS.
# Goodbyes (21 Nov): what each resident says the first time you talk to them after the ship is finished and
# before the first flight. Claude placeholders for Zachary to replace. Anyone not listed says FAREWELL_ANYONE.
const FAREWELLS = {
	"Sara": ["[sad] Tikka tells me your ship is whole. So this is goodbye, then.",
		"I am glad it was here you woke up. Fly carefully, and write, if anyone out there still carries mail."],
	"Tikka": ["Your drive is one drive again. I checked it twice. Then a third time, because I like you.",
		"[sad] Launch control is in the bay booth. Don't make me fix her twice."],
	"Freya": ["[sad] So you're really going? Huh. She was good practice. You were... all right company.",
		"[happy] Come to the bay when you're ready. I'll open the doors myself."],
	"Jasper": ["[sad] You are leaving before I have butter? Tragic.",
		"[happy] When you are somewhere with real butter, think of me. Then send some."],
	"Evarra": ["Leaving already? The one corner of the dome that grows was just getting used to you.",
		"Eat something green when you can. Safe travels."],
	"Job": ["[sad] Headin' out, cher? Figured. Ain't many stay.",
		"You ever come back this way, me and my drill'll still be diggin'."],
	"Maren": ["Medically, you're cleared to fly. Try to stay that way.",
		"[sad] Stitches don't travel well. Neither do pilots."],
	"Quill": ["[sad] I hope wherever you're going has a proper medbay. Ours is... ours.",
		"Take care of yourself out there."],
	"Bram": ["[happy] Leaving! The first-week feeling never wore off, I see.",
		"If you find salvage out there with no owner, you know where I am."],
	"Vzz'ket": ["You leave with the tunnels half cleared. The tunnels will wait.",
		"Fly the way you fight. Straight at it."],
	"Ix'ali": ["Your guard has improved. Keep it up, out there.", "Go well, {name}."],
	"Garrick": ["Clear skies. If you see Chernobog markings out there, run first and be brave later."],
	"Rusk": ["[happy] Off, are you? One for the road, on the house. Don't tell anyone, it'll ruin me."],
	"Zaas": ["Out to the stars, then. I'd have liked to show you the sea, if we ever find it.", "Safe travels."],
	"Sesska": ["Tikka has been humming at your drive for days. She will miss it. And you, I think.", "Safe travels."],
}
const FAREWELL_ANYONE = ["[sad] Leaving? I heard your ship was finished.", "Safe travels. The Landing will be quieter without you."]


const LOOKS = {
	# inside Everlight's houses (29 Nov, tools/dev/everlight/interiors.py). Claude's placeholder lines.
	"Wren's map table": ["Everlight Falls in pencil, every path walked and dated. The east edge of the paper is blank, and she's left it that way on purpose."],
	"Wren's shelves": ["Trail logs, a botany of the twilight band, and a jar of pencil stubs too short to hold."],
	"Okko's fireplace": ["A big stone hearth. A kettle hangs over it, and a wooden spoon carved with four tiny hands."],
	"Log pile": ["Split duskwood, stacked bark-side up the way Okko likes it. Every log the same length. Exactly."],
	"Okko's workbench": ["A vice, a half-planed board and a drift of shavings. A note in chalk: MEASURE 4X."],
	"Garo's crystals": ["Shards from Nightfall on every shelf. Some of them hum faintly if you stand still."],
	"Garo's armchair": ["A sagging armchair with the shape of one old Scyldar worn into it. Don't sit. He'll know."],
	"Garo's sea chest": ["Locked, with the Collective's star burned off the lid. Something inside rattles like teeth."],
	"Ilvessa's desk": ["Nine years of beacon logs in a neat hand. The newest page just says: THEY CAME."],
	"Village notice board": ["Requests from the village, pinned up for anyone willing to help. Most of the pins are empty for now."],
	"Moro's rods": ["Three rods, mended so often there's more twine than rod. One is very small and very new."],
	"The cargo pod": ["A Collective salvage pod, its lid propped open. There's a blanket in it, and scratches inside the lid in a child's claw: TAV."],
	"Corvin's ledger desk": ["Ledgers in three colours of ink. Every sale since the storm ended, and a few, wistfully, from before it."],
	"Corvin's mirror": ["A tall mirror. There's a smudge at exactly Corvin's height where he checks his hair."],
	# Everlight Falls (29 Nov): the village and its sectors (tools/everlight.py). Claude's placeholder lines.
	"Wren's cottage": ["Maps pinned by the door, a coil of climbing rope, boots on the porch."],
	"Okko's cabin": ["A log cabin with a woodshed and an axe rack. It smells of cut cedar."],
	"Old Garo's cottage": ["Built into a boulder. Crystals on the sill and horns over the door. A sign: GO AWAY. Under it: (come in)."],
	"Elder Ilvessa's house": ["The old colony ship's hull, with the settlers' flags strung across the porch.", "A notice board by the door, blank for now."],
	"Moro and Tav'rin's house": ["A ship's bow grown into a cabin. Nets drying, and a straw training dummy with a lot of spear holes."],
	"Moro's stream bar": ["Bait, tackle and tea, by the water. A chalk board: FISH WANTED. NO EELS. (FINE. SOME EELS.)"],
	"Corvin's stall": ["Duskwood furniture, glow lamps and pressed flowers. Everything made on Everlight.", "A ladder goes up to a loft over the stall."],
	"Okko's saw shed": ["Log stacks, a sawhorse and a bandsaw. Sawdust drifts like snow."],
	"The old Collective beacon": ["The distress mast that called for years through the storm. Its light still blinks."],
	"Campfire": ["The village fire pit, ringed with log benches. It never quite goes out."],
	"The falls": ["The falls come down off the high lake in one long white rope. The spray glows in the half-light."],
	"Flower Hill": ["Sun-lilies and ember asters, all leaning the same way: toward a sun that never quite rises."],
	# The mess hall, common room and shops rebuilt in the promenade style (tools/public_rooms.py, 24 Nov)
	"Activities board": ["This week's scores: holo-darts, chess ladder, arcade high scores. KIT is top of three of them."],
	"Altar": ["A stone altar under a violet runner, with a silver moon above it. It belongs to no one faith and every one.", "People leave small things here: a ribbon, a pebble, a folded note. Nobody reads the notes."],
	"Bookshelf": ["Well-thumbed novels, a field guide to moon fungi and a photo album of the first year on the Landing."],
	"Craft bench": ["Glue, string, offcuts of bug silk and a half-finished model starship. Tools are signed out in a little book."],
	"Fireplace": ["A real fire would use up the air, so this one is light and warmth and a recording of crackling.", "It is still the most popular seat in the station."],
	"Kids' play frame": ["A climbing frame and a slide, built from spare scaffold by Tikka. Pip and Nub have tested it thoroughly."],
	"Meeting screen": ["Notes from the last station meeting. Item one: the air reclaimer. Item two: the air reclaimer, again."],
	"Forge": ["Ix'ali's forge. It runs on station power, not coal, but she still talks to it like it's alive.", "The embers never quite go out."],
	"Arc-anvil": ["An arc-anvil, still warm where it was last struck. There is a dent in it the shape of a very determined hammer."],
	"Fitting stool": ["A low round stool with a brass rim. You stand on it, hold still, and try not to look at the pins."],
	"The archive": ["Owen's archive: the oldest books on the station, behind glass. The ship registers are on the bottom shelf.", "A brass plaque, a brass lock, and a smell of old paper that no air filter has ever beaten."],
	"Lesson board": ["Today's lesson: the alphabet, one plus one, and a ringed planet someone has given a smiley face."],
	"School desk": ["A pupil's desk with a lesson screen. Someone has scratched a tiny rocket into the corner."],
	"Reading table": ["A long reading table, an open book on it that somebody will be back for. Probably."],
	"Luminescent ferns": ["Ferns from the east domes that glow a soft teal after dark. Quill says they like being read to."],
	"Today's menu": ["TODAY: moon-wheat stew, buttered peas, mash. DESSERT: ask Jasper (he will say 'patience').", "Dinner for everyone at 6:00."],
	"Sinks and prep counter": ["Two deep sinks and a scrubbed steel counter. Jasper's knives hang in a row, sharpest on the left."],
	"Range and ovens": ["Six burners and two ovens. A note taped to the dial: 'DO NOT TOUCH THE SOUFFLÉ OVEN. - J.'"],
	"Cold store": ["Cold air and neat shelves: Ooma's greens, a wheel of something Moogli, and one tin of Terran butter, labelled HANDS OFF."],
	"Pantry shelves": ["Jars of dried beans, moon-wheat flour and spices from six different worlds, every lid labelled in French."],
	"Kitchen bot": ["A little kitchen bot with one whisk arm. It hums while it stirs, slightly off-key."],
	"Serving counter": ["Three steaming wells under a glass guard: today's stew, buttered peas and a mountain of mash.", "The heat lamps make the brass trim glow."],
	"Juice dispenser": ["Three flavours: orange, something green, and 'Jasper's Surprise'. Nobody has pressed the third button."],
	"Tray return": ["Stack your tray, then your cup, then your cutlery. The sign says it twice, in two alphabets."],
	"Water point": ["Cold, clean water, reclaimed and filtered a dozen times. It tastes faintly of nothing at all, which is the goal."],
	"Lending shelf": ["Take a book, leave a book. Someone has left eleven copies of the same Terran cookbook."],
	"Board games and puzzles": ["Boxes of board games, mostly complete. One puzzle has been half-finished on a tray for three months."],
	"Community notice board": ["Sign-up sheets, a lost glove, a drawing of a fish by Nub, and the week's activities in neat handwriting."],
	"Activities screen": ["This week: story night, a chess ladder, and 'gardening for beginners (bring gloves)'."],
	"Tea and coffee corner": ["Two kettles, a coffee machine older than the station and a jar of honey biscuits that never quite runs out."],
	"Chess table": ["A game in progress. White is winning, but someone has written 'NOT FOR LONG' on a scrap of paper beside it."],
	"Holo-game table": ["A holo-board flickering with tiny starships. The high score belongs to someone called KIT."],
	"Arcade cabinet": ["An old arcade cabinet salvaged from a freighter. It takes station tokens and gives out a lot of noise."],
	"Bram's counter": ["A long wooden counter, worn smooth. Jars of sweets, a tin of buttons and a bell you are allowed to ring."],
	"Stock shelves": ["Bram's stock: rope, tins, seed packets, spare boots and a shelf just labelled 'MISC (GOOD)'."],
	"Crates of stock": ["Crates stamped with three different trading-house marks. Bram knows what is in every one."],
	"Barrels": ["Barrels of oil, nails and dried fruit. You can tell which is which by the smell."],
	"Sundries display": ["A little striped display of whatever is new this week, arranged by colour."],
	"Sesska's counter": ["Bolts of bug silk in every colour, a pin cushion shaped like a moon and a tape measure Sesska never needs."],
	"Rack of finished clothes": ["Coats, shawls and one very small jumper. Each one is tagged with Sesska's tiny, careful writing."],
	"Armoury counter": ["A glass-topped case over blades and a blaster, laid out on felt. Everything has a tag. Everything is signed for."],
	"Lockers": ["Two steel lockers. One says GARRICK. The other says IX'ALI, with a small drawing of a sword."],
	"Ammunition crates": ["Charge packs and practice rounds, stacked exactly square."],
	"Training dummy": ["A battered training dummy. Someone has drawn a moustache on it."],
	# The flooded stair and the underground lake (tools/caves.py, 22 Nov)
	"Flooded stair": ["Rough steps cut down into the rock under the copper bay, and a chain across them.", "A tag in Job's hand: 'SEALED. Not while that thing is down there.'"],
	"The Underground Lake": ["A wide, still lake under the mine. The water is black and perfectly clear, and things glow at the bottom of it.", "Every so often a ring spreads across the surface where something has come up to look at you."],
	"Old fishing camp": ["A camp from before the flood: a stove, a bench, crates of tackle gone green, a rack of old rods.", "Someone used to come down here a lot. The bench is worn smooth."],
	"Fishing spot: deep water": ["The end of the long dock. The water drops away into the dark.", "Pale cave fish turn slowly far below, the big ones keep to the deep."],
	"Fishing spot: west dock": ["The short dock. Little silver blind fish dart round the posts."],
	"Fishing spot: the shallows": ["Clear shallows over the shingle. Glow-finned fish nose about between the stones."],
	"Glow crystals": ["Crystals the colour of violets, faintly warm. They light the water round them."],
	"Fishing crates": ["Crates of hooks, line and floats, packed in rotten straw. The hooks are still sharp."],
	"Rod rack": ["Old fishing rods, bamboo and carbon fibre, a few of them still sound."],
	"Signpost: long dock, west dock, fishing camp": ["A hand-painted signpost: LONG DOCK (straight on), WEST DOCK (left), CAMP (right).", "Someone has added, underneath: MIND THE BIG ONE."],
	# Survey Level (tools/survey.py)
	"Empty display": ["An empty case with a blank label. Tar'Besh has left a card in it: 'Waiting for something wonderful.'", "Things you find on the station and in the mine could go here."],
	"Audio guide": ["A little guide terminal. Press it and Tar'Besh's recorded voice begins, very slowly, at the beginning of time."],
	"Museum catalogue": ["Tar'Besh's catalogue: every piece numbered, described and cross-referenced in three languages."],
	"Sanctum banner": ["A violet banner sewn with the Precursor diamond. The thread shines faintly in the dark."],
	"Empty crystal cradle": ["An empty cradle on a pedestal, shaped to hold a crystal. There are more of them than crystals.", "Tar'Besh believes the rest are out there somewhere."],
	"Precursor mural": ["A carved mural: a great wing spread over a world, and figures bringing crystals up from under the ground."],
	"Crystal test rig": ["An arm of probes pointed at an empty sample cradle. The readings on its screen make no sense at all."],
	"Resonance spectrometer": ["It measures the crystals' hum. The line on the screen rises and falls, slow as breathing."],
	"Research console": ["Years of measurements. One note, in S.A.R.A.'s neat type: 'They are not decaying. They are waiting.'"],
	"Measurement log": ["A log of every test run on the crystals, every one signed by Tar'Besh and countersigned by S.A.R.A."],
	"Lounge bookshelf": ["Star atlases, travel guides and a well-thumbed copy of a Paris hotel brochure."],
	"Lounge table": ["A little table with two cups and a pot of tea, still warm."],
	"Fossil of a cave crawler": ["A fossil from the moon's own caverns: something with too many legs, a very long time ago."],
	"Zaa'sh prayer bell": ["A Zaa'sh temple bell, cast in the shape of a Sky-Weaver's wing.", "Tar'Besh rings it once a year."],
	"Precursor glass shard": ["A splinter of something that grew rather than being made.", "It is warm to the touch, through the glass."],
	"Hull plate from the first crash": ["Scorched plating from the refugee transport that crash-landed here.", "Every settler signed the back of it."],
	"Terran signal codebook": ["A listening-post codebook, every page stamped TOP SECRET.", "S.A.R.A. says most of it was guesswork."],
	"Moogli trade weights": ["Brass weights from three different Moogli trading houses. None of them agree."],
	"Star map on bone": ["An ancient star chart scratched on bone. One of the stars on it no longer exists."],
	"Pirate cutlass": ["Taken from a Chernobog raider.", "The label adds, firmly: not for sale."],
	"Hologram dais": ["S.A.R.A.'s projector. The light rings turn slowly even when she is somewhere else on the station.", "Everything in this room is part of her."],
	"Station map screen": ["The whole Landing, drawn in teal light. Little dots move along the corridors: everyone, wherever they are."],
	"Concierge desk": ["A polished desk with a brass bell and a vase of real flowers.", "There is no hotel up here. There is a concierge desk anyway."],
	"Pictures of Paris": ["Two framed pictures: a lattice tower at sunset, and a cafe with a striped awning.", "A note underneath, in neat print: ONE DAY."],
	"Signal tape archive": ["Reels from the listening-post years, every one labelled and dated.", "Most of them are static. Some of them are not."],
	"Deep-space sensor read-outs": ["Dials and read-outs from the long-range sensors. One needle keeps twitching toward the same patch of sky."],
	"Memory core": ["A tall rack of humming memory. Its lights blink in a pattern, almost like breathing."],
	"Operator console": ["An operator console facing the dais. The seat is worn: people come here to talk to her."],
	"Star chart": ["A chart of the nearby stars with trade lanes drawn in. Somebody has circled a blank patch and written 'why?'"],
	"The Weaver's Wing": ["A slab of carved stone, older than the Zaa'sh calendar. It shows a great wing spreading over a burning world.", "Tar'Besh says the Zaa'sh call them the Sky-Weavers."],
	"Tar'Besh's desk": ["Catalogue cards, a magnifying glass and three cups of cold tea."],
	"Sanctum door": ["A heavy door set with violet glass. It is locked, and something behind it hums.", "Tar'Besh keeps the key."],
	"Precursor crystal": ["A crystal the size of a forearm, glowing faintly violet. It feels like it is waiting."],
	"Tar'Besh's books": ["Histories, prayer books and a well-thumbed Terran novel about knights."],
	"Panoramic window": ["The gas giant hangs over the horizon, banded blue and white, so close it fills half the window."],
	"Shuttered workshop": ["Sealed since before the refugees came. Something inside is still ticking."],
	"Telescope": ["The gas giant fills the eyepiece, blue and enormous.", "Somewhere past it, the signal is still coming."],
	"Sealed lab": ["TERRAN SIGNALS DIRECTORATE. AUTHORISED STAFF ONLY.", "The lock is still lit."],
	"Power core": ["The station's heart. It runs at a fraction of what it was built for, and it sounds tired."],
	"The Leviathan": ["Something vast rises out of the black water, older than the station and maybe older than the moon.", "It has not noticed you. Yet."],
	"Underground ocean": ["Warm, dark water as far as the lamp reaches. Zaas would weep.", "Somewhere out there, the Leviathan is waiting."],
	"Barricade": ["Planks, hull plate and a lot of bolts. Past it the tunnel drops into the dark.", "Something down there is scratching."],
	"Villa door": ["Locked. Whoever built a private villa out here did not leave a forwarding address."],
	"Herb beds": ["Evarra's herbs, under the one small dome on the Landing that holds air, water and light. It smells green here."],
	"Fountain": ["The officers' fountain. Zaas runs the station's reclaimed water through it now, and someone has planted the centrepiece.", "It is the closest thing the Landing has to a town square."],
	"Notice board": ["WANTED: coil wire, any length. - Tikka", "LOST: one left boot, sentimental value. FOUND: one ocean (pending). - Z."],
	"Market stall": ["A stall under a striped awning. Nobody is selling today, but the crates are full."],
	"Star dome": ["An old telescope under clear glass. The gas giant takes up half the sky."],
	"Locked apartment": ["Private quarters, shuttered. Guests could stay here one day, if anyone could find the keys."],
	"Hotel desk": ["The duty officer's desk. Dust it off, add a bell, and it is a front desk."],
	"Abandoned shop": ["A shop front, shuttered. The sign has been painted over twice in two different alphabets."],
	"Fabricator": ["A print chamber laying down a gear one hair-thin layer at a time. Tikka has named it. She won't say what."],
	"Parts shelf": ["Bins of bolts, bearings and things with no name yet, every one labelled in Tikka's quick round hand."],
	"Welding cart": ["Two gas bottles chained to a cart, the torch hung on its hose, a mask on a hook. The weld bead on the test plate is perfect."],
	"Half-built maintenance bot": ["A maintenance bot in its gantry, chest open, one eye lit. It follows you with the eye. Probably a sensor test."],
	"Tikka's bench": ["A magnifier lamp, a soldering iron still warm, a circuit board and a tiny bot waiting its turn. A heart sticker on one drawer."],
	"Holo table": ["A turning picture of a ship's coupling, drawn in light. Tikka can take it apart with two fingers."],
	"Lathe": ["A little green lathe with a bar of brass in the chuck and bright curls of swarf in the tray."],
	"Scrap bin": ["Pipe ends, a gear with a tooth missing, a tangle of wire. Nothing in here is finished being useful."],
	"Half-built cabinet": ["A cabinet with one door on and one leaning against it, and a pencil note: 'IMAGINE THIS IN OAK.'"],
	"Timber rack": ["Every scrap of real wood on the Landing, and more coloured plastic than anyone needs. Tobbin knows each board by name."],
	"Tool wall": ["Saws, chisels, clamps and a mallet worn smooth. Each tool has its outline drawn on the board, and a little face drawn inside the outline."],
	"Plastic moulder": ["A hopper of coloured pellets and a press. It makes a chair leg every four minutes and a smell that lasts all day."],
	"Tobbin's bench": ["A thick old bench with a vice. A teal plastic chair waits on it for a leg, with a steel pin beside it."],
	"Bench saw": ["The bench saw. The guard is up, and there's a sign in Moogli and Standard: FINGERS ARE NOT FURNITURE."],
	"Stacked chairs": ["Three plastic chairs stacked up, teal, orange and pink. Nobody has ever bought the pink one. Tobbin likes it best."],
	"Crates of plastic pellets": ["Crates of plastic pellets, sorted by colour, for the moulder."],
	"Weapon racks": ["Spears, blades, two dented helmets and a clipboard. Everything has a tag. Everything is signed for."],
	"Airlock": ["The outer door is sealed and the light above it is red.", "Sara: The pad is in hard vacuum. When you have a suit that holds air, I will open it. Not before."],
	"Customs gate": ["A customs gate for a port that has never had a visitor. The stamp pad is still wet. Sara keeps it that way."],
	"Old drill hall": ["A parade floor the garrison never marched on. It is the biggest empty room on the Landing.", "A hotel could use a room like this."],
	"Dry ponds": ["Cracked basins under broken glass. Somebody built fish ponds here, and a path to walk around them.", "With water and a roof it would be the prettiest place on the moon."],
	"Workbench": ["A workbench, a vice, and a wall of empty hooks. Sara says the room is yours if you can find a use for it."],
	"Air reclaimer": ["Rows of scrubbers, breathing for the whole station. Half of them rattle.", "Merrow has chalked a number on each one. The low numbers are the ones she trusts."],
	"East airlock": ["A maintenance airlock. The outer door is sealed and the light above it is red.", "Past it is bare rock. You would need a suit."],
	"Medbay bed": ["Clean sheets, a mint blanket folded just so, and a chart clipped to the foot. Two of the three charts say JOB."],
	"Bedside monitor": ["A drip stand and a monitor. The little green line goes up and down. That's the good kind of line."],
	"Medicine cabinet": ["Rows of bottles behind glass, labelled in Maren's square hand and re-labelled in Quill's tiny one."],
	"Diagnostic scanner": ["The diagnostic scanner. Step onto the ring and it hums at you. Quill says it is the most honest thing on the station."],
	"Supply counter": ["Gauze, dressings, and a tray of vials sorted by colour, then by size, then by a system only Quill understands."],
	"Lab bench": ["A burner, a rack of vials and a microscope older than the station. There's a faint teal stain Quill insists isn't there."],
	"Maren's desk": ["Patient files on the screen, a stack of charts, and a mug of something strong enough to stand a spoon in."],
	"Loom": ["Sesska's loom. It has more moving parts than your ship, and all of them work."],
	"Broken agri dome": ["Cracked panels, dry soil, dead machines. It was built to feed a garrison.", "With glass and water this could feed the whole Landing."],
	"Old bunks": ["Rows of bunks for soldiers who never came. Clear out the rubble and these would be guest rooms."],
	"Library shelves": ["Field manuals, mostly. Someone has added cookbooks, a few novels and a children's atlas of Earth."],
	"Landing pad": ["Through the airlock window: painted lines on bare rock, for a spaceport that was never finished.", "One day ships will set down there."],
	# Your apartment (tools/residences.py aptPlayer) and the hotel's manager's suite, 23 Nov. Claude's placeholder lines.
	"Writing desk": ["A plain desk with a cup of pens that all still work.", "Someone scratched a row of tally marks into the corner, a long time ago, and then stopped."],
	"Old bookshelf": ["The agri keeper's books, left behind: crop manuals, two thrillers and a seed catalogue from the year the dome broke.", "Owen at the library would trade you for the thrillers."],
	"Player 2's bed": ["Made up and waiting for a second player. (Co-op comes later.)"],
	"Suite bed": ["The manager's suite, made up and waiting for a manager.", "You sleep at your own place now, out by the farm."],
	# Homes (tools/residences.py, tools/east.py, tools/caves.py), 20 Nov. Claude's placeholder lines.
	"Bram's bed": ["A short, wide Moogli bed, made with military corners. A price tag is still stuck to the headboard."],
	"Bram's ledgers": ["Every trade Bram has made since he landed, in tiny, careful handwriting.", "One page is just the word 'NO' and a date."],
	"Bram's strongbox": ["Locked, then locked again, then tied shut with wire. Bram trusts boxes more than banks."],
	"Salvage crate": ["Bits Bram hasn't priced yet. A note on top says DO NOT TOUCH (THIS MEANS JOB)."],
	"Freya's bed": ["The blanket has scorch marks. So does the pillow."],
	"Freya's bench": ["A half-stripped thruster valve, laid out part by part on a rag in the order it came apart."],
	"Ship schematics": ["Hull drawings for the fighter in the bay, scribbled over in three colours of pen."],
	"Job's bed": ["A big, plain bed, made in a hurry. His hard hat hangs on the post."],
	"Job's weights": ["Plates of scrap hull, welded onto a bar. Heavier than they look. They look very heavy."],
	"Box of geodes": ["Geodes Job hasn't cracked yet. He's saving the best-sounding ones for a special day."],
	"Zaas's bed": ["The sheets are printed with waves. There is a towel folded on the end, just in case."],
	"Zaas's telescope": ["Pointed at the gas giant. A note taped to it says: 'Clouds? Or oceans?? CHECK AGAIN.'"],
	"Zaas's ocean charts": ["Charts of every moon in the system, with blue circled wherever there might be water. There is a lot of blue."],
	"Fish tank": ["A full, bubbling tank with plants, gravel and a little castle. No fish. Zaas says it's ready for when he finds some."],
	"Jasper's bed": ["Neatly made. A folded apron lies on the pillow, ready for the morning."],
	"Jasper's cookbooks": ["Old Earth cookbooks, splattered and annotated. Every margin says 'more butter'."],
	"Jasper's pictures of Paris": ["Postcards of a city Jasper has never seen: cafés, bridges, a tower of iron lace."],
	"Jasper's range": ["Jasper's pride: a home stove tuned well past its rating. Every pan has its own hook."],
	"Spice rack": ["Jars labelled in Jasper's hand. Half the spices are Evarra's herbs, renamed."],
	"Evarra's bed": ["Pressed flowers are tucked under the pillow. The room smells of lavender."],
	"Evarra's flower box": ["Flowers in every colour the Landing has. Evarra talks to them in the mornings."],
	"Drying herbs": ["Bundles of herbs hung upside down to dry: mint, sage and something blue that hums faintly."],
	"Evarra's herb bed": ["A long planter of kitchen herbs, where Jasper can reach them without asking. He asks anyway."],
	"Family screen": ["A big screen for the evenings. Someone has left it paused on a cooking show."],
	"Maren and Owen's bed": ["A quilt sewn from thirty years of ports: a square of cloth from every place they lived."],
	"Owen's bedside books": ["A stack of codexes with bookmarks in all of them. Owen reads five at once."],
	"Pip's bed": ["Unmade. There is a torch under the pillow, and a map under the torch."],
	"Pip's map of the station": ["Pip's own map of the Landing, with secret routes marked in red. Several say 'NOT ALLOWED (YET)'."],
	"Pip's schoolbooks": ["Owen's lessons, copied out by hand. The margins are full of drawings of rockets."],
	"Pip's toy chest": ["Toys, rocks, a broken drone and a sock that may be a puppet."],
	"Pip's play set": ["A little climbing frame. Pip says it's a training rig for the mine."],
	"Pip's holo-game": ["A glowing board game. Pip has written his own rules on a card beside it. He always wins."],
	"Family bookshelf": ["Picture books for Pip, medical texts for Maren and, for Owen, everything else."],
	"Owen's desk": ["Notes on the codexes he's collecting, cross-referenced and tied with string."],
	"Owen's codex collection": ["Codexes from all over the station. Each one tells a little more of the Landing's story."],
	"Codex under glass": ["Owen's rarest codex, under glass. The label says: 'Please ask before breathing on it.'"],
	"Library overflow": ["Books that didn't fit in the library. Owen calls it 'temporary'. It has been here two years."],
	"Spare cot": ["A clean cot for patients who need watching overnight. Maren never quite stops being a doctor."],
	"Maren's medical terminal": ["Maren's records, and a long list of reminders for everyone on the station."],
	"Maren's medicine cabinet": ["Neat rows of bottles, each one labelled twice. A sticker says: PIP, NO."],
	"Garrick and Saffi's bed": ["A sturdy bed. Garrick's side is very tidy. Saffi's side has a novel and a fox-tail brush."],
	"Garrick's uniform locker": ["Three uniforms, pressed. A list of who has signed for what is taped inside the door."],
	"Saffi's plants": ["Saffi's houseplants, each with a name tag. She says they behave better than Kit."],
	"Garrick's training bag": ["A heavy bag, patched many times. Garrick says it keeps him calm. The bag disagrees."],
	"Kit's bed": ["Covered in drawings of ships. One of them has 'KIT, CAPTAIN' painted on the side."],
	"Kit's telescope": ["Kit's telescope, aimed at the dark between the stars. He watches for lights that shouldn't be there."],
	"Kit's sky chart": ["Kit's own star chart. Some of the stars are labelled 'MINE'."],
	"Kit's toy chest": ["Toy blasters, a stuffed lizard and a badge that says DEPUTY."],
	"Kit's toys": ["A climbing frame Kit uses as a lookout tower."],
	"Kit's holo-game": ["A glowing game board. The scores show Kit just ahead of Pip, by one."],
	"Tobbin and Merrow's bed": ["A low, round Moogli bed that Tobbin built himself. He wishes it were wood."],
	"Tobbin's wardrobe": ["Tobbin built this too. Steel and plastic, carved to look like wood grain. Almost."],
	"Tobbin's furniture blueprints": ["Designs for chairs, tables and cribs, all marked 'OAK' and then crossed out."],
	"Merrow's seedlings": ["Seed trays, each labelled and dated. Merrow is starting next season's crops at home."],
	"Merrow's grow bed": ["A small hydroponic bed of greens for the family table. It runs better than the fountain."],
	"Merrow's water filter": ["A home-built water filter. Merrow has tuned it so well the water tastes of nothing at all."],
	"Tobbin's home bench": ["Half a chair, a jar of screws and a pencil drawing of a tree."],
	"Nub's bed": ["A little bed shaped like a lily pad. Tobbin's work, and Nub's idea."],
	"Nub's drawing desk": ["Crayons, pencils and a stack of Tobbin's old blueprints, every one drawn on."],
	"Nub's drawings": ["Nub's drawings: Tobbin, Merrow, a very big frog-shaped ship, and you."],
	"Nub's toy chest": ["Blocks, a whistle and a toy hammer that Tobbin says is 'for later'."],
	"Nub's toys": ["A climbing frame. Nub has tied a flag to the top."],
	"Quill's bed": ["Made so tightly you could bounce a coin on it. His glasses case sits on the shelf, open and waiting."],
	"Quill's medical journals": ["Old medical journals, shelved by date. Quill reads them in the evenings and corrects them in pencil."],
	"Quill's desk": ["Pens in a row, by length. A label maker. Labels on the label maker."],
	"Pressed ferns": ["Ferns pressed flat under glass, from the Agri dome. Each has its Latin name written beneath it."],
	"Ix'ali's bed": ["A low Zaa'sh bed. A practice blade is tucked within reach of the pillow."],
	"Ix'ali's human weapons": ["Human weapons in a case: a dented sabre, a flare gun, a kitchen knife labelled 'probably a weapon'."],
	"Practice dummy": ["A training dummy, battered flat on one side. Someone has drawn a pirate's hat on it."],
	"Practice blades": ["A rack of blunted practice blades. Ix'ali keeps them sharper than she should."],
	"Tar'Besh's bed": ["A plain bed. A prayer cord hangs from the post, worn smooth."],
	"Tar'Besh's prayer garden": ["A small garden of pale moss and stones, raked into the shape of a wing."],
	"Tar'Besh's writing desk": ["Notes for the museum, written very slowly and very beautifully."],
	"Sky-Weaver banner": ["A Zaa'sh banner with the Sky-Weaver's wing stitched in silver thread."],
	"Shared bookshelf": ["Medical texts, Zaa'sh scripture, and a weapons catalogue. Nobody admits which is whose."],
	"Chess set": ["A game in progress. Someone has left a note under the board: 'Your move, Tar'Besh. - Q.'"],
	"Artie's bed": ["Made with hospital corners, the way the Scouts taught him. A neckerchief is folded on the pillow."],
	"Artie's knot board": ["A board of knots, each one labelled: reef, bowline, sheet bend. He ties them when he can't sleep."],
	"Artie's library books": ["Library books about the last few centuries, all overdue. Owen hasn't the heart to ask for them back."],
	"Stu's bed": ["A small Moogli bed. Under it is the crate he stowed away in, kept for luck."],
	"The hydroponics crate": ["The crate Stu stowed away in. It still smells of lettuce."],
	"Stu's luggage cart": ["A hotel luggage cart, polished to a shine. Stu says he's just borrowing it."],
	"Ana's bed": ["A narrow bed, made fast and neat, like a bunk on a ship."],
	"Ana's flight charts": ["Flight charts of the system, with old pirate routes marked in red and then crossed out."],
	"Ana's nav console": ["A nav console she built from spares. It's already plotting a course somewhere."],
	"Tikka and Sesska's bed": ["A wide, round Arachnay bed, hung with silk. Forty years of marriage, and still one blanket each."],
	"Sesska's home loom": ["Sesska's small loom, for the work she brings home. There is always work she brings home."],
	"Bolts of bug silk": ["Bolts of silk spun from the mine's bugs, dyed with Evarra's plants. They shimmer when you move."],
	"Thread chest": ["Spools of thread in every colour, sorted by Sesska and then re-sorted by Tikka, by gauge."],
	"Tikka's tinkering bench": ["Tikka's bench at home: a drone with its insides out and a mug of tea gone cold."],
	"Vzz'ket's bedroll": ["A thin bedroll on the bare rock, facing the cavern gate. Vzz'ket says he sleeps with one eye open. He has more than two."],
	"Vzz'ket's kit chest": ["Spare blades, a whetstone, rations and a very old photograph, face down."],
	"Camp stove": ["A little camp stove, still warm. Something is stewing in a dented pot."],
	"Vzz'ket's hunting banner": ["A Zaa'sh hunting-lodge banner, sun-faded and patched. Two names are stitched along the bottom. One has been stitched over in black."],
	"Spear rack": ["Three spears, oiled and sharp, and an empty peg where a fourth used to hang."],
	"Barrels of who-knows-what": ["Sealed barrels with Bram's labels scratched off and relabelled 'LATER'."],
	"Bram's stock shelves": ["Overflow from Bram's shop: rope, fuses, tins and a lot of single boots."],
	"Post boxes": ["Three post boxes: Quill's, labelled neatly, Ix'ali's, dented, and Tar'Besh's, which has a small bell on it."],
	"Residents' notice screen": ["QUIET HOURS AFTER 22:00. - Q.", "Underneath: Sparring is quiet. Mostly. - I."],
	"Spare bed": ["Freya's old room, made up fresh for whoever needs it next."],
	"Guest bed": ["Zaas's old room. He left a towel folded on the end of the bed, just in case."],
	"Sparring mat": ["A worn mat. The scuffs on it show exactly where Ix'ali plants her feet."],
	"Freya's tool cart": ["Freya's tool cart, every drawer labelled, none of the tools in the right drawer."],
	# Rusk's bar (tools/bar.py), 21 Nov. Claude's placeholder lines.
	"Bottle shelves": ["Bottles in six alphabets. Half are empty and kept for the look of the thing."],
	"Rusk's taps": ["Four taps, four kegs. One is labelled 'DO NOT' in Rusk's handwriting. Nobody knows what it is."],
	"Drinks board": ["Today's drinks. Something fast, something slow, something that 'puts hair on your scales'."],
	"Holo-darts": ["A dartboard made of light. Garrick holds the record. Kit says he cheats."],
	"Card table": ["A game of station poker, abandoned mid-hand. Somebody was bluffing."],
	"Open-mic board": ["FRIDAY: OPEN MIC & STORY NIGHT. Under it, in claw marks: 'Vzz'ket goes first.'"],
	"Rusk's mug sign": ["A brass mug on a bracket, polished every morning. It was over the door of his first bar, forty years ago."],
	"Rusk's bed": ["A low fox's bed, a nest of blankets more than a bed. It smells faintly of cedar and spilled ale."],
	"Rusk's tall-tale ledgers": ["Forty years of stories heard across the bar, written down and dated. Some have 'TRUE?' in the margin."],
	"Rusk's sea chest": ["An old spacer's chest with stickers from a dozen ports. Locked, of course."],
	"Kegs": ["Kegs of Rusk's brews, chalk-marked by date."],
	"Supply shelves": ["Glasses, coasters, napkins, and a box marked 'BAR FIGHT SPARES'."],
	"Crates of glasses": ["Spare glasses, packed in straw from the Agri dome."]
}


# Days off (22 Nov, Zachary): weekday numbers, 0 = Monday ... 6 = Sunday. The schedules for those days are in
# tools/build.py SCHEDULE_DAYS_RAW; the station calendar lists them. Jasper and Evarra stagger theirs, so one
# of them always keeps the mess hall.
const DAYS_OFF := {"Freya": [5, 6], "Jasper": [1, 5], "Evarra": [2, 6], "Job": [5, 6], "Quill": [0, 5], "Maren": [3, 6],
	"Ix'ali": [1, 3], "Garrick": [5, 6], "Stu": [1, 2], "Ana": [0, 3], "Tar'Besh": [0], "Zaas": [6], "Rusk": [0],
	"Bram": [3], "Tikka": [6], "Sesska": [6], "Owen": [5], "Tobbin": [6]}

# What they say the first time you talk to them on a given weekday (main.gd _day_line()): their days off, and
# the days they cover for someone who's off. One line a week, in turn. (Claude's drafts.)
const DAY_LINES := {
	"Jasper": {
		1: ["[happy] Tuesday! My day off. I am not cooking. I am only thinking about cooking, which is completely different.",
			"Evarra has the kitchen today. If the soup tastes of lavender, that is why. Be brave.",
			"Tuesdays I sketch. Little tables, striped awnings, a chalkboard. One day, mon ami."],
		5: ["[happy] Saturday! Ooma's stall, the library, and nobody asking me for ration pack number six.",
			"A day off, and I spent the morning reading about soufflés. I regret nothing.",
			"[happy] Tonight I cook at home, for Evarra and me. No tickets, no rush. Bliss."],
		2: ["[sad] Evarra is off today, so I am also the baker. Pray for the bread.",
			"No Evarra today. I keep reaching for herbs that are not there.",
			"[happy] Cooking class at three, at the community centre's tea corner! Today: the omelette. Tomorrow: the world.",
			"Stu is my best student. He eats everything before it's finished. That is also a kind of review."],
		6: ["[sad] Sunday, and Evarra is off. The bread is mine today. It is... rustic.",
			"[happy] Evarra is out in the soil somewhere, humming. The kitchen is mine. Mwahaha."],
	},
	"Evarra": {
		2: ["[happy] My day off. I'm going to put my hands in some soil and not think about bread at all.",
			"Ooma's in today. She has seed packets from worlds I can't pronounce. Dangerous.",
			"Wednesdays are mine. The herbs at home get a proper talking-to.",
			"Jasper's cooking class this afternoon. I'm his assistant, which means I stop him adding butter to everything.",
			"[happy] Saffi asked me what herbs go with eggs. I talked for forty minutes. She took notes."],
		6: ["[happy] Sunday. No ovens. Just me and whatever's growing.",
			"Jasper does the bread on Sundays, which is a kind way of saying Jasper does something.",
			"[happy] I slept past the morning bake. It felt criminal. I'd do it again."],
		1: ["Jasper's off today, so it's my soup. If it's a bit green, that's on purpose.",
			"[happy] With Jasper off, the kitchen is very quiet. Nobody is singing to the onions."],
		5: ["Saturday, so Jasper's out haunting Ooma's stall. I have the kitchen to myself.",
			"[happy] Jasper's day off. He'll come in at lunch and criticise my sauce. Lovingly."],
	},
	"Job": {
		5: ["[happy] Saturday, cher. Drill's off, boots are off. Mostly.",
			"Gonna sit on my porch a while and do nothin'. I'm real good at it on Saturdays.",
			"[happy] Bram's got a box of old bolts he swears are vintage. I'm only goin' to look."],
		6: ["[happy] Sunday. Pot of gumbo on the stove by noon. Smell it from the street by two.",
			"Mama always said Sunday's for slow food and slower talk. I keep to it.",
			"[happy] No pick, no lift, no quota. Just me and a wooden spoon."],
	},
	"Quill": {
		0: ["[happy] My day off. I am going to look at moss. On purpose. For hours.",
			"Vzz'ket has agreed to guard me in the North Cave. He says I sketch too slowly to be worth eating."],
		5: ["Saturday. Owen saved me a journal on fungal symbiosis. I may not speak to anyone until dinner.",
			"[happy] No patients today. I keep checking my hands for gloves anyway.",
			"I go to Ix'ali's class for the exercise. When the sparring starts I remember an urgent appointment with a book.",
			"Book club this afternoon. I've read it twice. Don't tell Owen, he likes to be first."],
		3: ["[surprised] Doctor Maren is off today. I am in charge. Please do not get injured. I mean that kindly.",
			"I have the clinic until tonight. I have checked the bandages twice. They are still alphabetical."],
		6: ["Doctor Maren is with her family today. The medbay is mine. It is very quiet. I do not like it.",
			"[happy] If you need a check-up, today is ideal. I have nothing to do but worry."],
	},
	"Maren": {
		3: ["[happy] My day off. Quill has the clinic. If you're bleeding, go to him. If you're dying, come and find me.",
			"Thursday. I'm going to drink a cup of tea while it's still hot. First time in thirty years."],
		6: ["Sunday's for family. Owen pretends to work, Pip pretends to behave, and I pretend not to notice either.",
			"[happy] No clinic today. I've been told to rest by my own assistant. The cheek of him.",
			"We go to Tar'Besh's service on Sundays. Pip counts the candles. I count the quiet."],
		0: ["Quill's off poking moss in some cave. I've told Vzz'ket to bring him back in one piece.",
			"[sad] No Quill today, so I did the inventory myself. The bandages are not alphabetical any more."],
		5: ["Saturday, so it's just me. If you're going to fall off something, do it before lunch.",
			"[happy] Quill's day off. I made him promise not to read medical journals. He's reading medical journals."],
	},
	"Ix'ali": {
		1: ["[happy] My day off. I am going to the museum to stare at old swords until Tar'Besh asks me to leave.",
			"No forge today. My hands do not know what to do. I keep polishing things that are not mine."],
		3: ["Thursday. Bram has a crate of salvage plating. I am going to 'just look'. I will not just look.",
			"[happy] A day off! I will still spar tonight. Vzz'ket says rest days are for people who lose."],
		5: ["[happy] The quartermaster is off. I have the whole armoury. I am being very responsible. Mostly.",
			"Garrick left me a list of rules. Rule one: do not test anything on the walls. The walls are fine.",
			"[happy] Fitness class at nine in the community centre! Exercise first. Then we fight. Politely.",
			"Quill comes for the stretching and leaves before the sparring. Very sensible. Very Vuultam."],
		6: ["Sunday. Garrick is at home with his family, so the forms are mine. I have signed them all with a flourish.",
			"[happy] Nobody to tell me to stop sharpening. Today is a very good day.",
			"Tar'Besh's service first, then the forge. I sit at the front, so he cannot see me fidget."],
		4: {"flag": "vzzket_open_mic", "lines": [
			"Friday. Vzz'ket is at the story night, so the gate is mine tonight. I have told it several stories.",
			"[happy] I hold the gate on Fridays now. Vzz'ket left me eleven instructions. I have followed four."]},
	},
	"Garrick": {
		5: ["Day off. Saffi says I'm not to patrol. I'm not. I'm walking. In a circle. Round the plaza.",
			"[happy] Saturday's for Kit. We're building a model ship. Badly. He's the captain.",
			"Saffi dances by the fire on Saturday nights. I don't dance. I... supervise the dancing.",
			"[happy] Don't tell her, but I like watching her more than I'd like dancing. Still not dancing."],
		6: ["Sunday. Saffi's cooking, Kit's 'helping', and I'm under orders to sit down and not inspect anything.",
			"[happy] No badge today. Feels like I've forgotten something. Saffi says that's the point.",
			"Tar'Besh's service, then the fire in the community centre. A man could get used to Sundays."],
		1: ["Ix'ali's off. The armoury's quiet. Too quiet. Nothing's been taken apart all morning.",
			"[happy] No Ix'ali today, so nobody's asked me to sign for a sword with a name."],
		3: ["Ix'ali's at the museum again. Tar'Besh will send her back when she starts naming the exhibits.",
			"Quiet shift. I've done the ledger twice. It balanced both times. Suspicious."],
	},
	# Stu's hotel week (23 Nov): guests Friday to Sunday, cleaning Monday, Tuesday and Wednesday off, getting
	# ready Thursday. Thursday and Saturday have no day line, so his own lines get a turn.
	"Stu": {
		0: ["Monday. The guests are gone, and they left me eleven towels, a sock, and one very confused houseplant.",
			"[happy] Cleaning day! I've named the mop. Her name is Gloria. We're very close."],
		1: ["[happy] Day off! I came down to the terminal to watch the ships. Just to watch. Old habit.",
			"Tuesday. Nobody needs their bags carried. I don't know what to do with my arms."],
		2: ["[happy] Another day off. Ooma's in. I'm going to look at her lost-and-found crate and imagine whose it all was.",
			"Wednesday. Sara says I'm to 'rest'. I've rested twice already. Is that enough?",
			"[happy] Cooking class with Jasper today! My job is tasting. I take my job very seriously."],
		4: ["[happy] Transport day! Bags, bags, bags. I carry them beautifully. Have I mentioned?",
			"Guests are in. Somebody brought a pet. I don't know what it is. Neither do they."],
		6: ["Last day of the weekend. I'll see them off at the terminal. I always wave until the ship's gone.",
			"[sad] I used to be the one on the ship. Now I'm the one waving. I think I like waving better."],
	},
	# Ana (23 Nov): Monday and Thursday off; she covers the Shuttle Bay alone on Freya's weekends.
	"Ana": {
		0: ["Monday. Day off. I'm going to sit in the lounge and redraw jump charts nobody asked me to redraw.",
			"[sad] Days off are strange. On Chernobog ships there weren't any. Just days nobody shot at you."],
		3: ["Thursday off. Rusk says if I sit at his bar one more night he'll start charging me rent.",
			"[happy] Star charts in the lounge, then Rusk's. Don't tell Garrick I have a routine. He'll think it's a plot."],
		5: {"flag": "ana_seat", "lines": ["Freya's off, so the bay's mine till Monday. If you hear swearing, that's me and the stabilizer negotiating.",
			"[happy] Saturday shift. Quiet bay, loud engines. Best kind of day.",
			"[happy] Ix'ali asked me to her fitness class. Me! I nearly forgot how to say yes.",
			"Book club at two. Owen picked something with a sad ending again. I like it."],
			"else": ["Freya's off, so the bay's mine till Monday. If you hear swearing, that's me and the stabilizer negotiating.",
			"[happy] Saturday shift. Quiet bay, loud engines. Best kind of day."]},
		6: ["Sunday. Freya left me a note: 'Don't touch my bench.' I touched her bench.",
			"Still covering the bay. Somebody has to keep your ship pointed the right way."],
	},
	"Tar'Besh": {
		6: ["Sunday. I lead a service in the community centre's chapel at ten. All are welcome. Even those who only come for the biscuits.", "[happy] The chapel belongs to no god in particular. I like to think they take turns."],
		0: ["Monday. The museum is shut. The relics need a day without being stared at. So do I.",
			"[happy] My day off. Owen owes me a rematch, and he knows it, and he is hiding in the library."],
		4: ["Friday. I pray in the Sanctum in the mornings. The crystals are excellent listeners. They rarely interrupt.",
			"The Temple would call my Friday prayers irregular. The Temple calls a great many things irregular."],
	},
	"Zaas": {
		5: ["Owen's book club this afternoon. I am on chapter one. Chapter one is very good.", "[happy] I don't read the books, but I like the arguing about them. It's like the sea, just with more words."],
		6: ["[happy] Sunday! Expedition day. Merrow has the plant, and I have a hydrophone and a packed lunch.",
			"Sundays I listen. The rock hums, the pumps knock, and under all of it, if you are patient, something answers.",
			"[happy] Day off. Which is to say, day on, for the ocean. Report any ice."],
	},
	# Ooma (23 Nov): Saturdays, once the Merrow Deep is open, she spends her evenings on its beach
	"Ooma": {
		5: {"flag": "leviathan_slain", "lines": [
			"Saturday. Tonight I put my feet in your sea. Do not tell Zaas I called it yours. [happy] He would want it in writing.",
			"Three hundred ports, and only one of them has a sea under the floor. I make a point of visiting it."]},
	},
	# Bram (Zachary, 23 Nov): Thursdays off, and a half day on Sunday
	"Bram": {
		3: ["[happy] Thursday! My day off. People ask me, why Thursday? Only a fool closes on a Wednesday. So: Thursday.",
			"No counter today. Today I am a customer. Jasper already sold me a bun I did not need. Excellent technique.",
			"Thursday. The stall is shut and the pod is quiet. Tell me what you need, and I will sell it to you tomorrow."],
		6: ["Sunday. A half day. The morning is for customers, the afternoon is for lunch and a long soak.",
			"My cousins say a Moogli who closes at noon dies poor. [happy] My cousins have never had Jasper's Sunday lunch.",
			"Half day today. If you need seed, buy it before noon. After noon I am a frog in a hot bath."],
	},
	"Rusk": {
		0: ["Monday. The bar opens at six, and until then I'm a man of leisure. [happy] A man of leisure with a bad back.",
			"Mondays I soak, I eat with Saffi and the boy, and I let Bram tell me his prices are fair. Then I open up.",
			"[happy] No pouring till six. If you see Job at my door at noon, send him to the bath house."],
	},
	# Tikka & Sesska (Zachary, 24 Nov): Sundays off together. Until her 8 Tikka slips into Engineering on Sunday
	# mornings ("else": the lines before the flag); on Saturdays she covers launch control while Freya's off.
	# Sesska buys fibre from Evarra on Wednesday afternoons, and takes linens to the hotel on Thursdays once it's open.
	"Tikka": {
		4: ["[happy] Friday! Dancing by the community centre's fire tonight. Sesska leads. I pretend I'm leading.", "Eight legs and I still step on her feet. She says it's tradition now."],
		5: ["Saturday. Freya's off, so I have launch control. Nobody is launching. I am controlling it anyway.",
			"[happy] Saturdays I sit in the launch booth and listen to the bay. The bay says very little. I like that in a bay."],
		6: {"flag": "tikka_sundays_off", "lines": [
			"[happy] Sunday. My day off. Freya has the core, S.A.R.A. has Freya, and Sesska has me.",
			"Sunday. I have not been to Engineering. I have thought about Engineering. Thinking is allowed. Sesska checked."],
			"else": [
			"Sunday. My day off. [happy] I am only going to look at the core. Looking isn't working.",
			"[sad] Don't tell Sesska you saw me in Engineering. It's Sunday. I was checking a valve. It's a very important valve."]},
	},
	"Sesska": {
		4: ["[happy] Fridays we dance by the fire, Tikka and I. Twenty years married and she still counts the steps out loud.", "Come to the community centre tonight. We dance badly, but we dance a lot."],
		6: ["[happy] Sunday. The shop is shut and the loom is at home. I weave there too. It isn't work if nobody pays.",
			"Sunday is ours. Tikka's and mine. One day a week I have her all to myself, if I can keep her out of Engineering."],
		2: ["Wednesday. After lunch I go to Evarra for fibre. She grows it, I spin it, and we argue about the colour green.",
			"Back at four on Wednesdays. Evarra and I have fibre to haggle over. We haggle very politely, for hours."],
		3: {"flag": "ivan_defeated", "lines": [
			"Thursday: linens for the hotel. Every pillowcase counted twice, by me, and then once more by Tikka.",
			"[happy] The hotel takes my linens on Thursdays. Real guests, on my sheets. On Arach Minor I'd have called that a good street."]},
	},
	# Owen and Pip (Zachary, 24 Nov): no lessons on Saturdays, so the library's shut and Owen takes Pip out: the
	# West Terminal's star dome to watch the ships come in, then the fountain. Once Maren has let Pip go up the lift
	# on his own (her 6, maren_lets_go), his Saturday afternoons are his: the launch booth, where Tikka lets him watch.
	"Owen": {
		6: ["Sunday. The library shuts for an hour for Tar'Besh's service. I go. He goes easy on me at chess afterwards. Out of mercy, he says."],
		5: ["[happy] Saturday. No lessons, the library is shut, and Pip and I are going to watch ships we can't afford.",
			"Saturdays I teach Pip the constellations from the star dome. He teaches me the ships. He's winning.",
			"[happy] Book club at two, in the reading corner. Zaas hasn't finished last week's yet. He never does.",
			"I pick the books. Quill reads them twice. Zaas reads the first chapter and has very strong opinions."],
	},
	"Pip": {
		0: ["[happy] Story night with Artie tonight! He does a pirate voice. Gran says don't copy it at dinner. I will."],
		5: {"flag": "maren_lets_go", "lines": [
			"[happy] Saturday! I'm allowed to go to the bay BY MYSELF. Tikka lets me sit in the launch booth if I don't touch.",
			"Grandad watches ships in the morning and I watch them all afternoon. Mine are better ships."],
			"else": [
			"[happy] No lessons! Grandad's taking me to see the ships. I'm going to count them. Last time it was four.",
			"Saturday's the best day. Grandad says that's because nobody's ill on Saturdays. Gran says that's not true."]},
	},
	# Tobbin, Merrow and Nub (Zachary, 24 Nov): Tobbin's shop is shut on Sundays (his bench at home, then the garden);
	# Merrow works every day until her 8, then takes weekends off (merrow_weekends). Nub draws on Sundays, and is the
	# museum's Junior Curator on Friday afternoons after his 6.
	"Tobbin": {
		6: ["[happy] Sunday. The shop's shut. Even chairs need a day off. Especially chairs.",
			"Sundays I make things nobody ordered. Those always turn out the best.",
			"[happy] No customers, no plastic. Just me, Nub, and whatever's on the bench at home."],
	},
	"Merrow": {
		5: {"flag": "merrow_weekends", "lines": [
			"[happy] Saturday. My day off. I've only checked the fountain once. From a distance. With my eyes half shut.",
			"Saturdays I sit at the lounge glass and do nothing. I'm getting quite good at it."],
			"else": [
			"Saturday. The water doesn't know it's the weekend, so neither do I.",
			"[sad] Tobbin says I should take a day off. The fountain says otherwise. The fountain is louder."]},
		6: {"flag": "merrow_weekends", "lines": [
			"[happy] Sunday. My own grow bed, my own boy, and nobody else's leaks.",
			"Sunday. If you see Zaas with a clipboard, you haven't seen me."],
			"else": [
			"Sunday. Every drop on the Landing still needs me on Sundays. Mostly the drops Nub splashes."]},
	},
	"Nub": {
		0: ["Story night tonight. I'm going to draw the island while Artie reads. And the parrot. Mostly the parrot."],
		6: ["[happy] Sunday is drawing day! And pancakes. Dad makes them shaped like chairs.",
			"Dad's shop is shut on Sundays. He still goes and looks at it through the window.",
			"[happy] I drew you again. You're even taller this time. You've been growing."],
		4: {"flag": "nub_junior_curator", "lines": [
			"[happy] Friday! Curator day! I've got pins. You're not allowed to touch the pins.",
			"Mr Tar'Besh says a curator looks first and draws second. I draw first. He says that's allowed on Fridays."]},
	},
	# Garrick, Saffi and Kit (Zachary, 24 Nov): Saffi has Rusk at the fountain for Monday lunch and her potluck on
	# Sundays after her 8 (saffi_potluck); Kit's Saturdays are the model ship with Garrick, then the West Terminal's
	# seals once he's a junior security officer (his 6, kit_security).
	"Saffi": {
		2: ["[happy] Cooking class with Jasper this afternoon. Garrick says if I learn one more soup he'll move out. He won't."],
		5: ["[happy] Saturday night I dance by the fire in the community centre. Garrick comes. Garrick watches. One day, Garrick.", "He tapped his foot last week! Just once. I saw it. Progress!"],
		0: ["[happy] Monday. Rusk comes up to the fountain for lunch. He says he's not family. He brings dessert.",
			"Rusk was at Kit's first birthday, and his second, and every one since. Nobody invited him. Nobody had to."],
		6: {"flag": "saffi_potluck", "lines": [
			"[happy] Sunday! Potluck at the fountain. Bring a plate. Any plate. Even an empty one, if you bring yourself.",
			"Sunday. Jasper's sulking at the potluck table because nobody will let him cook. He's never been happier."],
			"else": [
			"Sunday. I cook too much on Sundays. It's a habit from the transport: there was never enough, so now there's always extra.",
			"[happy] Sunday dinner at ours. Garrick is under orders not to inspect anything. Kit is under orders to help. Neither is obeying."]},
	},
	"Kit": {
		0: ["[happy] Artie's story night later! Last time the pirates found the treasure and it was just more maps."],
		5: {"flag": "kit_security", "lines": [
			"[happy] Saturday! Seal day! Dad lets me hold the lamp. I check them twice. He checks them three times. I'm catching up.",
			"Junior Security Officer Kit, on duty. [happy] Mostly on duty. I'm also eating a biscuit."],
			"else": [
			"[happy] Saturday! Dad and me are building your ship. A model one. It's got more fire than yours.",
			"Dad says the model ship is 'nearly' done. He's said that for three Saturdays."]},
	},
	# Vzz'ket's nights off only start once he's earned them (the side arc's 8, his own 8): {"flag", "lines"} waits for
	# the flag
	"Vzz'ket": {
		4: {"flag": "vzzket_open_mic", "lines": [
			"Friday. The armourer holds my gate tonight. I am to sit in the barman's chairs and listen to lies.",
			"[happy] Story night. The small fox tells the same one every week. It is a good one. Do not tell him I said so."]},
		6: {"flag": "vzzket_sensors", "lines": [
			"Sunday. The machine's box watches the gate. I am... resting. I do not know what to do with my hands.",
			"The cleric is teaching me the old Zaa'sh hymns. I knew them as a hatchling. I had forgotten I knew them.",
			"I stand at the back of the cleric's service, by the door. Every way in. Every way out. He says that still counts."]},
	},
	"Freya": {
		5: ["Ix'ali's class this morning. My arms are jelly. Worth it. Ask me again tomorrow.", "[happy] I nearly got a hit on Ix'ali in sparring today! Nearly. She was laughing, so it counts."],
	},
	"Artie": {
		0: ["[happy] Story night tonight in the reading corner. I'm reading them Treasure Island. Pip wants to be the parrot.", "The kids made me do all the voices last week. I'm still hoarse. Worth it."],
	},
}


# What they say away from work (2 Dec, main.gd _next_repeat): rotated in with their untagged "repeat" lines when
# they're off duty. Only for people whose usual lines are mostly about where they work.
const OFF_DUTY := {
	"Vzz'ket": [
		"[sad] My back is to no wall here. I do not like it. I am told this is called relaxing.",
		"The gate is a short walk away. I can hear it from here. I can hear everything from here.",
		"Eat. Rest. Return. A guard's day has three words in it. Lately I have been learning a fourth.",
	],
	"Jasper": [
		"[happy] Somebody else is cooking tonight! I will only criticise it a little. Out loud.",
		"Away from the stove my hands do not know what to do. They keep seasoning the air.",
	],
	"Ooma": [
		"The stall is packed away. Do not ask me for prices. [happy] Ask me tomorrow, when they are higher.",
	],
	"Moro": [
		"Away from the stream, I keep reaching for a kettle that isn't there.",
		"Tav'rin says I should get out more. [happy] This is out.",
	],
	"Eshu": [
		"Day's post is done. Don't ask me where anything is. Ask me tomorrow.",
	],
	"Merrow": [
		"[happy] Off the clock. I still listen for the pumps. Old habit. Good habit.",
	],
	"Maren": [
		"I'm not at the Medbay, so I'm not a doctor right now. [angry] Unless you're bleeding. Are you bleeding?",
	],
	"Tar'Besh": [
		"I am away from my relics. [surprised] I find I keep wondering what they are doing without me.",
	],
	"Sesska": [
		"Away from the loom my hands keep knotting things. Napkins. Sleeves. Once, Tikka's hair.",
	],
}

# What anyone says off duty in a place (2 Dec, main.gd _next_repeat), every other talk. AREA_SKIP: whose place it
# is (they'd be at work there, or it's their home, so the newcomer's lines don't fit).
const AREA_TALK := {
	"mess": [
		"Grab a tray. The good seats go fast.",
		"[happy] Best part of any shift: sitting down to something hot.",
		"I always say I'll eat light. Then Jasper puts the bread out.",
	],
	"bar": [
		"Off the clock. Ask me anything except work.",
		"[happy] Rusk poured me the usual. I don't remember ever choosing a usual.",
		"One drink, then home. That's the plan every night.",
	],
	"lounge": [
		"You can see the whole crater from this window. I come up here to feel small in a good way.",
		"Quiet up here. [happy] Sara says the couches are her favourite part of the station.",
	],
	"library": [
		"Owen let me borrow two books. I'm hiding the second one from myself.",
		"Shh. [happy] Sorry. Habit. It's the library.",
	],
	"common": [
		"The common room's the nearest thing we have to a living room. Somebody always leaves a cup.",
		"Pull up a chair. Everybody does, eventually.",
	],
	"museum": [
		"Tar'Besh's relics give me the shivers. I keep coming back anyway.",
		"Every case in here has a story. Tar'Besh will tell you all of them, if you stand still.",
	],
	"bathhouse": [
		"[happy] Hot water. Real hot water. Don't tell me where it's been.",
	],
	"west": [
		"The spaceport's quiet. One day it won't be.",
	],
	"tidelight": [
		"The light out here never sets. I keep waiting for evening and it never comes.",
		"[happy] Real trees! I keep touching them to check.",
		"Everlight smells of cedar and rain. The station smells of station.",
	],
}
const AREA_SKIP := {
	"mess": ["Jasper", "Evarra"], "bar": ["Rusk"], "lounge": ["Sara"], "library": ["Owen"], "museum": ["Tar'Besh"],
	"tidelight": ["Wren", "Tav'rin", "Okko", "Moro", "Garo", "Ilvessa", "Corvin"],
}

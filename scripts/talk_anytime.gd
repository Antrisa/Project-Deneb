extends RefCounted
# Lines anyone might hear from the first day on, hearts or not, in the format of talk_station_a.gd.

const LINES := {
	"Sara": [
		["", "I say good morning to every door as it opens. The third one on the west side always says it back. It needs oil."],
		["", "[happy] I have two hundred and twelve lamps, and I know which of them is your favourite. You slow down under it."],
		["", "If you ever feel that someone is watching over you, that is me. If you feel that someone is judging you, that is Maren."],
	],
	"Tar'Besh": [
		["", "I have dusted this station's oldest stone for thirty years. This morning I sneezed on it. We are both recovering."],
		["", "A visitor asked me if the museum has a gift shop. I said, the museum IS the gift. He left. I thought it was rather good."],
		["", "Please walk slowly past the glass cases. It is not a rule. It simply suits them."],
	],
	"Bram": [
		["", "What is it worth? Whatever you will pay. What will you pay? Whatever it is worth. There. That is all of economics."],
		["", "[happy] I had a man in today who wanted 'nothing, just looking'. He went home with a ladder."],
		["", "I never forget a face or a debt. I do forget birthdays. Nobody has ever paid me interest on a birthday."],
	],
	"Jasper": [
		["", "Smell that? No? Good. That means it hasn't caught yet."],
		["", "I've got one rule in my kitchen: nobody leaves hungry. And don't touch the copper pan. Two rules."],
		["", "Somebody sent back a plate this morning. It was empty. They only wanted to say so. [love] I nearly wept in the soup."],
	],
	"Evarra": [
		["", "Mind where you tread. That's not a weed, that's a volunteer."],
		["", "I've got soil under my nails, in my hair and in my sandwich. It's a good day."],
		["", "People ask how I keep them all alive. I don't. I just turn up, and they do the rest."],
	],
	"Tikka": [
		["", "Four arms, and I still cannot find my gloves. All four of them. I would settle for two."],
		["", "If it is bent, I can straighten it. If it is broken, I can mend it. If it is Freya's, I can hide it."],
		["", "[happy] Hear that? No, exactly. That fan used to rattle. I have been listening to it not rattle all morning."],
	],
	"Freya": [
		["", "Don't lean on that. Or that. You can lean on that. No, that's wet."],
		["", "There's a tool for every job. I can never find it, so I use this. This is the tool for every job."],
		["", "I've been under that hauler since breakfast. I think it was breakfast. There was toast."],
	],
	"Job": [
		["", "Mind your head. Ceilin's low, floor's high, and the middle ain't much to speak of."],
		["", "You hear it creak, that's just the mine talkin'. You hear it stop creakin', that's when you walk quick."],
		["", "[happy] Bread, cheese, onion, and nobody hollerin'. That's a lunch, that is."],
	],
	"Zaas": [
		["", "Do not mind the bucket. It is not for a leak. It is a scale model."],
		["", "[happy] I tasted a new puddle this morning. Mostly soap. But for a moment, my friend, for one moment, there was salt."],
		["", "People ask me what a water officer does all day. I tell them, 'I wait.' Merrow tells them, 'I do it.'"],
	],
	"Vzz'ket": [
		["", "I have been standing here for six hours. Nothing has happened. I consider that to be my work."],
		["", "You walk loudly. That is not an insult. I would sooner know it is you."],
		["", "There is a cushion on my post. I did not put it there. I have not removed it, either."],
	],
	"Maren": [
		["", "Drink some water, dear. That's my entire opinion of most people."],
		["", "I had four patients this morning. Two were ill, one was bored, and one was Pip."],
		["", "Don't tell a doctor 'it's nothing'. I've got a whole drawer of things that were nothing. Some of them are still in the jar."],
	],
	"Quill": [
		["", "Forgive me. Were you there long? I was counting spores. They are good company, but they do not warn me about people."],
		["", "I label everything. It began with the samples, and then the shelves. This morning I labelled my lunch 'lunch'."],
		["", "[happy] This mould has grown into the shape of a small rabbit. I cannot publish that. I wanted somebody to know."],
	],
	"Owen": [
		["", "There's a biscuit in the returns slot again. Somebody thinks it's a very small oven."],
		["", "[happy] You can tell a lot about a person by what they use as a bookmark. Job uses a flat rock. It's a lovely rock."],
		["", "I love how quiet it is just before the children come in. I love it a bit more when they do."],
	],
	"Pip": [
		["", "Did you know there's a room with nothing in it but a chair? I know where it is. I'm not telling you. I'll tell you later."],
		["", "I bet I could climb that. I've already climbed that. I bet I could do it again."],
		["", "Gran says I've to be home when the lamps go orange. They're not orange. They're yellow. It's different."],
	],
	"Sesska": [
		["", "There's a loose thread on your cuff. No, don't pull it. Never pull it, love. That's how you lose a sleeve."],
		["", "Everybody comes in for one button. Nobody's ever only lost one button."],
		["", "[happy] Eight legs, and I still trip over the cat door. We haven't got a cat. Tikka's an optimist."],
	],
	"Rusk": [
		["", "I've polished this glass for ten minutes. It was clean when I started. It's how I listen."],
		["", "There are three kinds of quiet in a bar. This one's the good one."],
		["", "Folk tell me they'll have 'just the one'. I admire hope. It's good for business."],
	],
	"Ooma": [
		["", "Look with your eyes first, then your hands, then your purse. In that order, please. People do it backwards."],
		["", "I have slept on nine moons this year. This one has the softest noise at night. I do not know what it is. Do not tell me."],
		["", "[happy] Everything on my table is one of a kind. If you see two, one of them is lying."],
	],
	"Tobbin": [
		["", "Give that table a shake. Go on. See? Nothing. I could stand here and shake that table all day. I have done."],
		["", "People buy the wrong chair because they're in a hurry. If you're in a hurry, what do you want a chair for?"],
		["", "I drew up plans for a cupboard last night. This morning I found out they're plans for a door. I'm going to build it anyway."],
	],
	"Merrow": [
		["", "If a tap drips, tell me. Don't tell Zaas. He'll sit down next to it with a notebook."],
		["", "Somebody put a spoon down the east drain. I'm not cross. I'd just like to meet the spoon's family."],
		["", "[happy] Drip, drip, pause, drip. That's a washer. Drip, pause, drip, drip. That's Tobbin doing the washing-up."],
	],
	"Nub": [
		["", "I can count to a hundred! One. Two. A hundred."],
		["", "I found a really good stick. It isn't here. I'm just telling you it's somewhere."],
		["", "[happy] You're tall! Are you allowed to be?"],
	],
	"Garrick": [
		["", "All quiet. I don't like to say it out loud. It hears you."],
		["", "If you see something, say something. If you see Kit, say he's to be home by six."],
		["", "I walk nine miles a day, and I've never left the building. Think about that. I try not to."],
	],
	"Saffi": [
		["", "Hello, love! You've the look of someone who hasn't been asked how they are. So. How are you?"],
		["", "If you're ever stuck for a cup of anything, knock. If you're not stuck, knock anyway."],
		["", "I know nearly everybody's name, and I've a good guess for the rest. Nobody's ever corrected me. That's manners."],
	],
	"Kit": [
		["", "Time me to the fountain and back! Go! ...Did you time me? You've got to say 'go' and then TIME me."],
		["", "I've got a badge. It says 'visitor'. But I live here, so it's a disguise."],
		["", "I'm on patrol. I've found one sock, one suspicious pigeon, and you. It wasn't a pigeon. It was a hat."],
	],
	"Ix'ali": [
		["", "You stand like a person who has never been hit from the left. We could arrange that. For learning."],
		["", "In the books, a knight always has a good horse. I have a trolley. It has one bad wheel. I have named it."],
		["", "[happy] Someone called my shoulder plates 'pretty' today. They are built to stop a cannon. But they ARE pretty."],
	],
	"Artie": [
		["", "I went to push a door today, and it just slid open and said good morning. I said 'morning' back. You've gotta."],
		["", "[happy] So the bathroom sings to you now. Nobody warned me. I thought I was having a stroke. It's a good song, though."],
		["", "Everyone here's so nice about explaining things. I nodded for ten minutes yesterday. I still don't know what a 'bort' is."],
	],
	"Stu": [
		["", "Can I carry that? It's only a hat? I'll carry the hat."],
		["", "[happy] I know everybody's floor! Go on, test me. You're the ground one! I mean... that's most people. But I'm right!"],
		["", "I've never been early for anything in my life, and now I'm early for work every day. I just stand there. It's great."],
	],
	"Eshu": [
		["", "Sign here. And here. That one's not for a parcel, I just like your signature."],
		["", "Ninety stops, two moons, one dog. I don't know whose dog it is. It gets off at Tessaly."],
		["", "'Fragile' means they've packed it badly. 'Very fragile' means they've packed it badly and they know it."],
	],
	"Ana": [
		["", "You left your left side open walking in here. It's fine. Nobody's going to do anything about it. That's what I can't get over."],
		["", "Coffee's better here. It hasn't been stolen. I didn't think you'd be able to taste that."],
		["", "Give me a chart and a sharp pencil, and I'm no trouble to anyone. It's when I run out of chart you want to watch me."],
	],
	"Wren": [
		["", "Have you ever walked somewhere backwards? It's a whole different path. The trees are much more surprised."],
		["", "I've worn out four pairs of boots on this planet. I buried them. They'd earned it."],
	],
	"Tav'rin": [
		["", "Shh. Something's in that bush. ...It's the wind. I've got the wind surrounded."],
		["", "[happy] I can throw this spear fifty paces! I can't always choose which way. But fifty paces!"],
	],
	"Okko": [
		["", "Two hands on the saw, one on the plank, one on the tea. Folk say you can't do four things at once. Depends on the folk."],
		["", "That's a good straight one. Doesn't happen often. In planks or in people."],
	],
	"Moro": [
		["", "Fish were talking this morning. Didn't catch what about. Didn't catch them, either."],
		["", "Hm. Rain? No. Just the stream clearing its throat."],
	],
	"Garo": [
		["", "Stand where I can see you. No. The other side. That's the eye that works."],
		["", "In my day we'd one lamp between nine of us, and we were glad of it. We weren't. It was dreadful."],
	],
	"Ilvessa": [
		["", "Good day to you. I say 'day'. We have only the one, but it is a good one."],
		["", "I have been asked to settle a dispute about a goat. We do not have a goat. This has not helped."],
	],
	"Corvin": [
		["", "Touch the velvet. Go on. It isn't velvet, it's moss. But you'd never have known, would you?"],
		["", "I put the price on the bottom so people have to pick things up. By the time they've read it, they're holding hands with it."],
	],
}

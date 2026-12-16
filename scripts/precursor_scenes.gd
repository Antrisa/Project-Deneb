extends RefCounted
# Optional investigations. The Archivist translates the Custodians.
# Until the vision, even the people in the same room hear only the effects.

const SCENES := {
	"sounding_first": {
		"who": "Job",
		"hearts": 0,
		"title": "Taking Soundings",
		"area": "mine",
		"player": [10, 44, "l"],
		"cast": [["Job", 6, 43, "r"], ["Vzz'ket", 13, 41, "l"]],
		"music": "crystal_seam",
		"steps": [
			["sfx", "dial_hit", 0.72],
			["wait", 0.55],
			["say", "", ["A pen drags a thin blue line across a roll of cream paper. The line climbs a little every time you breathe."]],
			["face", "Job", "player"],
			["pose", "Job", "talk"],
			["say", "Job", ["Hold your breath a second, cher."]],
			["pose", "Job", ""],
			["wait", 0.65],
			["sfx", "dial_hit", 0.72],
			["sfx", "rock_crack", 0.53],
			["emote", "player", "surprise"],
			["say", "", ["The pen goes right on climbing."]],
			["walk", "Vzz'ket", 11, 41],
			["face", "Vzz'ket", "d"],
			["say", "Vzz'ket", ["That rules out the farmer."]],
			["face", "player", "Vzz'ket"],
			["emote", "Job", "joy"],
			["say", "Job", ["[happy] All right, smart mouth. What do you reckon it is?"]],
			["choose", [
				{
					"text": "\"Someone knocking to get out.\"",
					"steps": [["flag", "field_knock"], ["face", "Job", "u"], ["wait", 0.4], ["say", "Job", ["Funny. First thing I did was knock back."]]]
				},
				{
					"text": "\"Water. A long way below us.\"",
					"steps": [["flag", "field_water"], ["face", "Vzz'ket", "player"], ["say", "Vzz'ket", ["I tasted salt on a handrail yesterday. I would like a second opinion."]]]
				}
			]],
			["face", "player", "l"],
			["walk", "Job", 7, 43],
			["face", "Job", "d"],
			["pose", "Job", "mine d"],
			["sfx", "dial_hit"],
			["wait", 0.4],
			["pose", "Job", ""],
			["say", "Job", [
				"These little brass recorders used to tell the old crews which headings would flood. There's one beside each Navy chest.",
				"Ride the lift to ten, twenty and thirty. Swap the plates till the numbers touch end to end, then hit Record. Come back here with all three traces."
			]],
			["face", "Vzz'ket", "player"],
			["emote", "Vzz'ket", "ready"],
			["say", "Vzz'ket", ["I will fetch the reader. You may keep its three fire opals when we are done."]],
			["face", "Job", "player"],
			["say", "Job", ["And don't lick any handrails."]],
			["met", "Job"],
			["met", "Vzz'ket"],
			["sfx", "quest"],
			["toast", "Taking soundings added to the journal."]
		]
	},
	"sounding_chart": {
		"who": "Job",
		"hearts": 0,
		"title": "High Water",
		"area": "mine",
		"player": [10, 44, "l"],
		"cast": [["Job", 7, 43, "r"], ["Vzz'ket", 12, 40, "l"]],
		"music": "crystal_seam",
		"steps": [
			["pose", "Job", "talk"],
			["say", "Job", ["Lay the strips across the glass. Bottom one first."]],
			["pose", "Job", ""],
			["sfx", "page_turn"],
			["wait", 0.45],
			["say", "", ["Together the three lines make a picture. A narrow shaft. A vein of salt. A tiny room with a bench built into the rock."]],
			["walk", "Vzz'ket", 11, 42],
			["face", "Vzz'ket", "d"],
			["emote", "Vzz'ket", "question"],
			["say", "Vzz'ket", ["I know that bench. The night crew leave their cups there."]],
			["sfx", "dial_hit", 0.73],
			["wait", 0.29],
			["sfx", "dial_hit", 0.78],
			["wait", 0.3],
			["sfx", "dial_hit", 0.73],
			["say", "", ["A wet blue line runs straight through the little room."]],
			["if", {"flag": "field_knock"}, [
					["face", "Job", "Vzz'ket"],
					["say", "Job", ["Three knocks. That's what we used to give the last man in a heading before we pulled the ladder."]],
					["face", "Vzz'ket", "Job"],
					["say", "Vzz'ket", ["Then let us give him a better warning."]]
				],
				[["face", "Vzz'ket", "Job"], ["say", "Vzz'ket", ["I have my second opinion. The tide comes as high as the handrail."]]]],
			["if", {"flag": "blast"}, [["say", "Job", ["We opened the sea. Should've thought to ask where it'd go at high tide."]]],
				[["say", "Job", ["Soon as that sea's free, there's gonna be a very wet tea break."]]]],
			["face", "Job", "player"],
			["emote", "Job", "ready"],
			["say", "Job", ["Where shall we put the new mark?"]],
			["choose", [
				{
					"text": "Paint the high water line all the way up the shaft.",
					"steps": [
						["flag", "field_blue_line"],
						["pose", "Job", "talk"],
						["say", "Job", ["I'll get my brush. Zaas has a tin of that blue paint you can see in the dark."]],
						["pose", "Job", ""]
					]
				},
				{
					"text": "Hang a bell just above the rising water.",
					"steps": [["flag", "field_bell"], ["emote", "Vzz'ket", "joy"], ["say", "Vzz'ket", ["A float on a wire. Good. You will hear it even when your lamp has failed."]]]
				}
			]],
			["walk", "Vzz'ket", 11, 43],
			["face", "Vzz'ket", "player"],
			["sfx", "geode_crack"],
			["wait", 0.3],
			["say", "Vzz'ket", ["Three lenses, as promised. Hold them up to the light when you have a moment. The stone has kept a picture of the tide."]],
			["give", "fire_opal", 3, ""],
			["sfx", "quest"],
			["say", "", ["You wrap three fire opals in a scrap of chart paper. A fourth pen, on a reel of its own, hangs just clear of the glass."]],
			["face", "Job", "r"],
			["say", "Job", ["That one's wired to the antenna on the rim. Hasn't moved in the whole time I've worked here."]]
		]
	},
	"sounding_reply": {
		"who": "Zaas",
		"hearts": 0,
		"title": "The Fourth Pen",
		"area": "mine",
		"player": [10, 44, "l"],
		"cast": [["Job", 7, 43, "r"], ["Zaas", 13, 40, "l"]],
		"music": "crystal_seam",
		"steps": [
			["sfx", "dial_hit", 0.66],
			["wait", 0.6],
			["sfx", "dial_hit", 1.3],
			["say", "", ["The fourth pen twitches twice. Job flattens the paper with his palm."]],
			["if", {"flag": "field_bell"}, [["say", "Job", ["That's higher than the new bell. Hear the second note?"]]],
				[["say", "Job", ["Here. I'll trace the big one with the same blue we used in the shaft."]]]],
			["walk", "Zaas", 11, 42],
			["face", "Zaas", "d"],
			["pose", "Zaas", "check_sonar_crate"],
			["wait", 0.4],
			["say", "Zaas", ["The old line is the sound of the moon settling under its own weight. I know that line. I could sing it to you."]],
			["pose", "Zaas", ""],
			["face", "player", "Zaas"],
			["say", "Zaas", ["So why does this smaller one take a breath?"]],
			["wait", 0.4],
			["sfx", "relic_place", 0.8],
			["if", {"flag": "vision_seen"}, [["say", "", ["You recognise the little pause. The young Starborn is listening for its turn."]]],
				[["say", "", ["A familiar warmth touches the mark at the corner of your eye. The two lines have the same shape. One had to try twice."]]]],
			["face", "Job", "player"],
			["say", "Job", ["There's a copy on the roller. What shall we do with it?"]],
			["choose", [
				{
					"text": "Keep it in my field book.",
					"steps": [["flag", "field_pocket_copy"], ["sfx", "page_turn"], ["say", "Zaas", ["In between two dry pages, please. The ink runs if it gets damp."]]]
				},
				{
					"text": "Pin it by the night crew's mugs.",
					"steps": [
						["flag", "field_night_copy"],
						["face", "Job", "Zaas"],
						["emote", "Job", "joy"],
						["say", "Job", ["[happy] First thing they'll do is try to whistle it. Should be a fine noisy breakfast."]]
					]
				}
			]],
			["face", "Zaas", "player"],
			["say", "Zaas", ["I owe you for the recording. These two dark lenses have little flaws in the middle. They're no use in my instruments."]],
			["give", "void_sapphire", 2, ""],
			["sfx", "quest"],
			["say", "", ["Two void sapphires, each holding a tiny bubble of air. When you hold them side by side, one bubble sits a little higher than the other."]]
		]
	},
	"translation_sovereign": {
		"who": "Tar'Besh",
		"hearts": 0,
		"title": "The paper garden",
		"area": "agri",
		"player": [52, 39, "l"],
		"cast": [["Tar'Besh", 55, 39, "l"]],
		"music": "crystal_seam",
		"steps": [
			["sfx", "page_turn"],
			["say", "", ["A seed packet has fallen down behind the rack. A little white root pokes through the price."]],
			["walk", "Tar'Besh", 53, 39],
			["face", "Tar'Besh", "u"],
			["emote", "Tar'Besh", "question"],
			["say", "Tar'Besh", ["It's written on the paper. Just there, next to the eight."]],
			["face", "player", "u"],
			["sfx", "relic_place", 0.78],
			["wait", 0.35],
			["say", "Sovereign", ["[surprised] She's put her head through a very small hole, Archivist. Could you lend her a thumb?"], "The Sovereign of Hydro-Flora"],
			["face", "Tar'Besh", "player"],
			["say", "Tar'Besh", ["I have my pencil ready. What did she call this?"]],
			["say", "", ["You show him the shape the root makes as it pushes against the seam."]],
			["choose", [
				{
					"text": "Tear the seam a little. Give her room.",
					"steps": [
						["flag", "field_sovereign_0"],
						["face", "player", "l"],
						["sfx", "page_turn"],
						["wait", 0.5],
						["emote", "Tar'Besh", "surprise"],
						["say", "Sovereign", ["[happy] Oh, look. She's wearing half an eight on each cheek."], "The Sovereign of Hydro-Flora"],
						["say", "Tar'Besh", ["[happy] Make room. I can fit that on one line."]],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 0.75, -6]
					]
				},
				{
					"text": "Let her find the way through.",
					"steps": [
						["flag", "field_sovereign_1"],
						["wait", 0.85],
						["sfx", "relic_place", 0.94],
						["emote", "player", "ready"],
						["face", "Tar'Besh", "u"],
						["say", "Sovereign", ["There she goes. The paper was folded over at the corner."], "The Sovereign of Hydro-Flora"],
						["say", "Tar'Besh", ["Wait. A very small word for how long that felt."]],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 0.84, -6]
					]
				}
			]],
			["pose", "Tar'Besh", "talk"],
			["say", "Tar'Besh", ["I'll copy the sign. You keep the packet. Press it between the pages and we'll have both sides."]],
			["pose", "Tar'Besh", ""],
			["say", "", ["There is a second, much smaller eight in the damp paper. Whoever drew it went round three times."]],
			["flag", "field_translated"],
			["toast", "Field book updated  ·  The paper garden"]
		]
	},
	"translation_chancellor": {
		"who": "Saffi",
		"hearts": 0,
		"title": "One seat left",
		"area": "west",
		"player": [29, 23, "u"],
		"cast": [["Saffi", 32, 23, "u"], ["Kit", 25, 24, "r"]],
		"setup": [["hide", "Kit"]],
		"steps": [
			["sfx", "dial_hit"],
			["wait", 0.24],
			["sfx", "dial_hit", 1.3],
			["pose", "Saffi", "talk"],
			["say", "Saffi", ["One seat left. That last shuttle went out full. I counted."]],
			["pose", "Saffi", ""],
			["sfx", "relic_place", 0.83],
			["say", "Chancellor", ["[happy] Oh, excellent, a grown-up. Ask her if she's counted her children."], "The Chancellor of Hearths"],
			["face", "player", "Saffi"],
			["emote", "Saffi", "surprise"],
			["face", "Saffi", "l"],
			["say", "Saffi", ["Kit? ...He was right here. Oh, the little menace. Look under the seats."]],
			["say", "", ["Two ears bob up at the end of the row. The lights go out one at a time, all the way down the board."]],
			["choose", [
				{
					"text": "Ask the board to hold the door.",
					"steps": [
						["flag", "field_chancellor_0"],
						["face", "player", "u"],
						["sfx", "dial_hit", 0.78],
						["wait", 0.5],
						["face", "Saffi", "u"],
						["say", "Chancellor", ["[love] A whole minute, then. For a person with very short legs."], "The Chancellor of Hearths"],
						["show", "Kit"],
						["walk", "Kit", 28, 24],
						["emote", "Kit", "joy"],
						["say", "Kit", ["[happy] I beat the clock! Did you see?"]],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 0.84, -6]
					]
				},
				{
					"text": "Go back for Kit.",
					"steps": [
						["flag", "field_chancellor_1"],
						["walk", "player", 27, 23],
						["face", "player", "d"],
						["show", "Kit"],
						["walk", "Kit", 27, 24],
						["face", "Kit", "u"],
						["say", "Kit", ["You can take my hand. If YOU'RE worried."]],
						["walk", "player", 29, 23],
						["walk", "Kit", 29, 24],
						["face", "Kit", "r"],
						["say", "Chancellor", ["[happy] Two passengers. I can always squeeze another one in."], "The Chancellor of Hearths"],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 0.94, -6]
					]
				}
			]],
			["walk", "Saffi", 31, 23],
			["face", "Saffi", "Kit"],
			["emote", "Saffi", "joy"],
			["say", "Saffi", ["We aren't even going anywhere. He likes to get here in time to wave."]],
			["sfx", "dial_hit", 1.2],
			["say", "", ["On the board, a row of little green hands waves back."]],
			["met", "Saffi"],
			["met", "Kit"],
			["flag", "field_translated"],
			["toast", "Field book updated  ·  One seat left"]
		]
	},
	"translation_forgemaster": {
		"who": "Tikka",
		"hearts": 0,
		"title": "The missing tooth",
		"area": "bay",
		"player": [7, 16, "l"],
		"cast": [["Tikka", 9, 16, "l"]],
		"steps": [
			["walk", "Tikka", 8, 16],
			["face", "Tikka", "u"],
			["sfx", "dial_hit", 1.2],
			["wait", 0.18],
			["sfx", "dial_hit", 1.1],
			["wait", 0.4],
			["sfx", "dial_hit", 0.89],
			["say", "Tikka", ["Hear the gap? Tooth missing from my good comb. It fits right into the crack."]],
			["face", "player", "u"],
			["fx", "steam", 6, 15, 0.45],
			["sfx", "relic_place", 0.72],
			["say", "Forgemaster", ["[happy] That girl's taken a comb to my weld. Good ear on her."], "The Forgemaster of Keels"],
			["face", "Tikka", "player"],
			["emote", "Tikka", "question"],
			["say", "Tikka", ["A hairline split straight across the test piece. What do we do about it?"]],
			["choose", [
				{
					"text": "Leave it room to expand.",
					"steps": [
						["flag", "field_forgemaster_0"],
						["fx", "steam", "off"],
						["wait", 0.4],
						["say", "Forgemaster", ["Aye. Watch the two edges as she cools."], "The Forgemaster of Keels"],
						["face", "Tikka", "u"],
						["sfx", "dial_hit", 1.16],
						["wait", 0.3],
						["sfx", "dial_hit", 1.2],
						["say", "Tikka", ["It opened up again. [happy] A hot joint needs a bit of give."]],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 0.94, -6]
					]
				},
				{
					"text": "Put a little brace on either side.",
					"steps": [
						["flag", "field_forgemaster_1"],
						["fx", "steam", "off"],
						["face", "Tikka", "u"],
						["sfx", "dial_hit", 0.9],
						["wait", 0.28],
						["sfx", "dial_hit", 1.12],
						["say", "Forgemaster", ["[happy] Two ribs. Neither has to carry the whole weight. I like your thinking."], "The Forgemaster of Keels"],
						["emote", "Tikka", "joy"],
						["say", "Tikka", ["One for each side. Handy having a spare pair of hands."]],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.06, -6]
					]
				}
			]],
			["face", "Tikka", "player"],
			["say", "Tikka", ["Can I borrow your pencil? Look at the print the clamp left underneath."]],
			["say", "", ["There are two neat rows of teeth. The shorter row has a gap too. Whoever copied the comb copied the broken bit."]],
			["met", "Tikka"],
			["flag", "field_translated"],
			["toast", "Field book updated  ·  The missing tooth"]
		]
	},
	"translation_harbinger": {
		"who": "Tar'Besh",
		"hearts": 0,
		"title": "A place for the pot",
		"area": "lake",
		"player": [48, 13, "l"],
		"cast": [["Tar'Besh", 50, 13, "l"]],
		"music": "crystal_seam",
		"steps": [
			["fx", "steam", 47, 12, 0.34],
			["sfx", "dial_hit", 0.5],
			["wait", 0.42],
			["say", "", ["A metal lid rattles on the stove. The fire is out."]],
			["say", "Harbinger", ["[surprised] Oh, dear. Is the bottom of the pot wet again?"], "The Harbinger"],
			["walk", "Tar'Besh", 49, 13],
			["face", "Tar'Besh", "u"],
			["if", {"flag": "field_bell"}, [["sfx", "relic_place", 1.3], ["say", "Tar'Besh", ["There's Job's bell, up the stair. Which means the water's rising."]]],
				[
					["if", {"flag": "field_blue_line"}, [["say", "Tar'Besh", ["That blue mark you and Job made is just level with the feet of the stove."]]],
						[["say", "Tar'Besh", ["I made a pencil mark on the leg last night. The water has come up another inch."]]]]
				]],
			["fx", "steam", "off"],
			["sfx", "dial_hit", 0.75],
			["say", "", ["You move the stove up one step. A perfect circle of dry dust stays behind."]],
			["say", "Harbinger", ["[sad] I did promise nobody would be hurt. I left out the kettle. How does one put this sort of thing right?"], "The Harbinger"],
			["choose", [
				{
					"text": "\"Start with sorry. I'll say it with you.\"",
					"steps": [
						["flag", "field_harbinger_0"],
						["face", "player", "d"],
						["wait", 0.35],
						["say", "Harbinger", ["[sad] I am sorry, kettle."], "The Harbinger"],
						["wait", 0.5],
						["sfx", "dial_hit", 0.62],
						["face", "Tar'Besh", "player"],
						["emote", "Tar'Besh", "surprise"],
						["say", "Tar'Besh", ["What a remarkable echo. I thought for a second the lake had answered you."]],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.12, -6]
					]
				},
				{
					"text": "\"Come back with me tomorrow and check.\"",
					"steps": [
						["flag", "field_harbinger_1"],
						["face", "player", "u"],
						["say", "Harbinger", ["Would that be all right? I could watch the water at night. I've got rather used to watching the water."], "The Harbinger"],
						["face", "Tar'Besh", "player"],
						["pose", "Tar'Besh", "talk"],
						["say", "Tar'Besh", ["I'll leave my pencil. Here. Try not to drop this one in."]],
						["pose", "Tar'Besh", ""],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.26, -6]
					]
				}
			]],
			["say", "", ["Beside the circle in the dust, a smaller circle begins to dry. It is just the size of a cup."]],
			["flag", "field_translated"],
			["toast", "Field book updated  ·  A place for the pot"]
		]
	},
	"translation_shepherd": {
		"who": "Tar'Besh",
		"hearts": 0,
		"title": "Between verses",
		"area": "lounge",
		"player": [29, 17, "l"],
		"cast": [["Tar'Besh", 25, 17, "r"]],
		"music": "stary_night",
		"steps": [
			["sky", "aurora"],
			["sfx", "page_turn"],
			["say", "Tar'Besh", ["I drew that circle in my first year here. I thought there ought to be a star in it."]],
			["face", "Tar'Besh", "u"],
			["wait", 0.32],
			["say", "Tar'Besh", ["I was twenty-seven. I wrote WHY in ink. I thought I would have the answer by the end of the week."]],
			["sfx", "relic_place", 1.12],
			["wait", 0.42],
			["sfx", "relic_place", 0.94],
			["wait", 0.38],
			["face", "player", "u"],
			["say", "Shepherd", ["A world with a little strip of summer on it. She kept it safe such a long time."], "The Shepherd of Storms"],
			["if", {"seen": "sounding_reply"}, [
					["if", {"flag": "field_night_copy"}, [["say", "", ["For a moment you can see the two lines pinned above the mugs. The second pen stopped here, too."]]],
						[["say", "", ["Under your thumb, a little ridge of ink on the fourth trace. The second pen stopped here, too."]]]]
				]],
			["say", "Shepherd", ["[sad] My song has an end now. I didn't think to make plans for after."], "The Shepherd of Storms"],
			["choose", [
				{
					"text": "Leave a rest at the end of the line.",
					"steps": [
						["flag", "field_shepherd_0"],
						["wait", 1.6],
						["face", "Tar'Besh", "player"],
						["say", "Tar'Besh", ["Someone just put a cup down. I'd forgotten how far that sound carries."]],
						["say", "Shepherd", ["[happy] I think I'll stay and listen a little longer."], "The Shepherd of Storms"],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.26, -6]
					]
				},
				{
					"text": "Hum the first note of something new.",
					"steps": [
						["flag", "field_shepherd_1"],
						["sfx", "relic_place", 1.12],
						["wait", 0.5],
						["sfx", "relic_place", 0.94],
						["emote", "player", "joy"],
						["say", "Shepherd", ["You have your own way of coming in. Go on. I'll find you."], "The Shepherd of Storms"],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.41, -6]
					]
				}
			]],
			["walk", "Tar'Besh", 26, 17],
			["face", "Tar'Besh", "player"],
			["say", "Tar'Besh", ["I shall leave the question there. There'll be another twenty-seven-year-old along in a minute."]],
			["flag", "field_translated"],
			["toast", "Field book updated  ·  Between verses"]
		]
	},
	"translation_warden": {
		"who": "Tar'Besh",
		"hearts": 0,
		"title": "Sunset in a pail",
		"area": "tidelight",
		"player": [81, 31, "r"],
		"cast": [],
		"music": "stary_night",
		"steps": [
			["sfx", "dial_hit", 0.65],
			["wait", 0.33],
			["fx", "fireflies", 83, 30, 1.1],
			["say", "", ["The evening sun lies flat in a bucket of water. There is a ring of wet earth around the well."]],
			["say", "Warden", ["I asked them for flowers once. They would bring whole armfuls into the forest. Killed every one of those poor flowers."], "The Warden of Solsetra"],
			["face", "player", "d"],
			["wait", 0.36],
			["say", "Warden", ["One day a child brought me seeds. Now everyone who draws water here spills a little."], "The Warden of Solsetra"],
			["say", "", ["Two pails on a hook. One for you, one for the next person."]],
			["choose", [
				{
					"text": "Pour the last mouthful over the roots.",
					"steps": [
						["flag", "field_warden_0"],
						["face", "player", "r"],
						["fx", "spray", 82, 31, 0.26],
						["wait", 0.6],
						["fx", "spray", "off"],
						["emote", "player", "joy"],
						["say", "Warden", ["[happy] A little wasteful, aren't they, my people?"], "The Warden of Solsetra"],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.5, -6]
					]
				},
				{
					"text": "Fill the other pail and leave it ready.",
					"steps": [
						["flag", "field_warden_1"],
						["face", "player", "r"],
						["sfx", "dial_hit", 0.72],
						["wait", 0.4],
						["sfx", "dial_hit", 0.76],
						["say", "Warden", ["[love] Look in the other one now. Two little suns. Enough for everybody."], "The Warden of Solsetra"],
						["sfx", "page_turn"],
						["wait", 0.25],
						["sfx", "relic_place", 1.68, -6]
					]
				}
			]],
			["say", "", ["Beside the handle a child's hand has drawn the Warden's sign. Underneath, in a smaller hand still, the sign for home."]],
			["say", "Warden", ["[sad] Take a good picture for me. I shall want to see them growing."], "The Warden of Solsetra"],
			["flag", "field_translated"],
			["toast", "Field book updated  ·  Sunset in a pail"]
		]
	},
	"translation_window": {
		"who": "Tar'Besh",
		"hearts": 0,
		"title": "One more light",
		"area": "main",
		"player": [32, 75, "u"],
		"cast": [["Tar'Besh", 35, 76, "l"]],
		"music": "stary_night",
		"steps": [
			["sfx", "page_turn"],
			["walk", "Tar'Besh", 35, 75],
			["face", "Tar'Besh", "u"],
			["say", "Tar'Besh", ["One, two, three, four, five, six. That's all the pages. The last one is stuck to the cover."]],
			["sfx", "page_turn"],
			["wait", 0.35],
			["say", "", ["You ease it loose with a fingernail. Six pinpricks of light shine through the paper. A seventh has hardly broken the surface."]],
			["sara", "place", 30, 75],
			["wait", 0.62],
			["sara", "nod"],
			["say", "Sara", ["I have an audience of one at the far end of my survey lamp."], "S.A.R.A."],
			["if", {"flag": "field_public"}, [["say", "Tar'Besh", ["Kit has been telling everyone there's a baby in the sky. He's going to be unbearable when he hears about this."]]],
				[
					["if", {"flag": "field_private"}, [["say", "Tar'Besh", ["I've kept your secret. This page will stay between the three of us. Well. Four."]]],
						[["say", "Tar'Besh", ["A private audience with a Sky-Weaver. I should have dressed up."]]]]
				]],
			["if", {"flag": "field_name"}, [["say", "", ["It spells your name in short and long pulses. It did keep that little sound."]]]],
			["if", {"flag": "field_truth"}, [["say", "", ["The light dims for a moment. You remember telling the young one how its mother fell."]]]],
			["if", {"flag": "field_find"}, [["say", "", ["You came, it said, the first time you met. The lamp has stayed lit for you ever since."]]]],
			["face", "Tar'Besh", "player"],
			["say", "Tar'Besh", ["If you could send just one thing back, what would you tell the little one?"]],
			["choose", [
				{
					"text": "Leave a light on for anyone coming home.",
					"steps": [["flag", "field_porch"], ["face", "player", "u"], ["say", "Sara", ["There's a porch light outside your flat. I'll borrow that colour."], "S.A.R.A."]]
				},
				{
					"text": "Show it how to take turns.",
					"steps": [
						["flag", "field_turns"],
						["emote", "player", "ready"],
						["say", "Sara", ["One flash from me. One space for an answer. Let's see if it likes the game."], "S.A.R.A."]
					]
				}
			]],
			["face", "Tar'Besh", "u"],
			["sara", "clasp_hands"],
			["signal", "send"],
			["say", "", ["The six notes you collected travel down the glass. The survey lamp holds on the last one."]],
			["signal", "reply"],
			["wait", 0.3],
			["emote", "Tar'Besh", "surprise"],
			["if", {"flag": "field_porch"}, [
					["say", "", ["A patch of green brightens just above the ridge. In the middle is a little square, the colour of your porch."]],
					["say", "Tar'Besh", ["[happy] A window. It's made a window of its own."]]
				],
				[
					["say", "", ["The sky sends your notes back. A little late on the second one. Right on time for the rest."]],
					["say", "Tar'Besh", ["[happy] It's left the next one for you."]]
				]],
			["sara", "greeting"],
			["say", "Sara", ["I'll keep the lamp on this circuit. Come to the window whenever you want to say hello."], "S.A.R.A."],
			["walk", "Tar'Besh", 34, 75],
			["face", "Tar'Besh", "player"],
			["pose", "Tar'Besh", "talk"],
			["say", "Tar'Besh", ["You know, I've spent half my life trying to read what they left us. I never thought to look for a page they hadn't written yet."]],
			["pose", "Tar'Besh", ""],
			["sfx", "page_turn"],
			["say", "", ["You hold the last page to the glass. Through the seventh hole you can see the light on the other side."]],
			["toast", "Field book complete  ·  The survey lamp is yours."]
		]
	}
}

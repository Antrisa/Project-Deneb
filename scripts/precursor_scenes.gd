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
	}
}

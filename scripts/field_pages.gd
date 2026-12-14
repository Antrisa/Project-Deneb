extends RefCounted
# The six field entries as read on the datapad, and where the signs appear.

const PAGES := {
	"sovereign": {
		"area": "agri",
		"object": "Seed rack",
		"tile": [51, 38],
		"anchor": [-16, -28],
		"place": "Agri Complex",
		"find": "Look on the seed rack at the south end of your field, west of the water spigot.",
		"title": "The paper garden",
		"entry": "The seed went through the price label first. It left both halves of the number eight on its leaves.",
		"postscript": "The word has two strokes. One bends. The other leaves a gap just wide enough for a root.",
		"versions": [
			{
				"word": "Make room",
				"answer": "I tore the packet open. In the margin I drew the spread of the first two leaves.",
				"flag": "field_sovereign_0",
				"echo": "A folded piece of paper opens. Something pale finds room to stretch."
			},
			{
				"word": "Wait",
				"answer": "We waited. The tip found the fold in the paper and came out by itself.",
				"flag": "field_sovereign_1",
				"echo": "A little root follows the crease of a paper packet, feeling for a way out."
			}
		]
	},
	"chancellor": {
		"area": "west",
		"object": "Departures board",
		"tile": [30, 21],
		"anchor": [42, -50],
		"place": "West Terminal",
		"find": "Read the big departures board on the north wall of the terminal, just west of the kiosks.",
		"title": "One seat left",
		"entry": "The board kept a place for someone who hadn't arrived. Kit's little bootprints went all the way under the seats.",
		"postscript": "The old script counted passengers. This hand keeps count of empty seats too.",
		"versions": [
			{
				"word": "Hold the door",
				"answer": "We gave him another minute. I drew the mark the doors make as they part.",
				"flag": "field_chancellor_0",
				"echo": "Two narrow doors part for the sound of little feet."
			},
			{
				"word": "Go together",
				"answer": "I went back for him. He took my hand with two fingers so I wouldn't get lost.",
				"flag": "field_chancellor_1",
				"echo": "Two sets of footprints cross the floor. The long stride has slowed to match the short one."
			}
		]
	},
	"forgemaster": {
		"area": "bay",
		"object": "Welding rig",
		"tile": [6, 15],
		"anchor": [6, -33],
		"place": "Shuttle Bay",
		"find": "Check the welding rig below Freya's bench, on the west side of the Shuttle Bay.",
		"title": "The missing tooth",
		"entry": "Tikka tapped her little brass comb along the weld. I could feel the ringing against my teeth.",
		"postscript": "The same notch appears in a drawing of the bay before anyone built it. I used to think the paper had torn.",
		"versions": [
			{
				"word": "Give",
				"answer": "We left the narrow gap. The joint needs somewhere to go when the engine gets hot.",
				"flag": "field_forgemaster_0",
				"echo": "A seam opens by the width of a hair to let hot metal stretch."
			},
			{
				"word": "Share the weight",
				"answer": "We made two short braces. Neither could carry the engine alone.",
				"flag": "field_forgemaster_1",
				"echo": "Two thin ribs bow together beneath the weight of a ship."
			}
		]
	},
	"harbinger": {
		"area": "lake",
		"object": "Camp stove",
		"tile": [47, 12],
		"anchor": [-12, -27],
		"place": "Underground Lake",
		"find": "Take the flooded stair under the copper bay. Look by the stove in the fishing camp on the right.",
		"title": "A place for the pot",
		"entry": "The water reached the feet of the stove. We moved it up one step. The Harbinger had been watching the kettle for three nights.",
		"postscript": "A notch for the high water line. Written twice, it means somebody came back to check.",
		"versions": [
			{
				"word": "Say sorry",
				"answer": "We tried the words out loud. The lake gave both of them back.",
				"flag": "field_harbinger_0",
				"echo": "The shore of a lake repeats two quiet words in a very large voice."
			},
			{
				"word": "Come back",
				"answer": "I promised to check tomorrow. There was already a dry place for the pot.",
				"flag": "field_harbinger_1",
				"echo": "A small circle of dry ground waits above the high water line. Here is a place for the pot."
			}
		]
	},
	"shepherd": {
		"area": "lounge",
		"object": "Star chart",
		"tile": [28, 16],
		"anchor": [13, -45],
		"place": "Observation Lounge",
		"find": "In the lounge, find the star chart just left of the bookcase, on the window side of the room.",
		"title": "Between verses",
		"entry": "Someone had written WHY in a gap on the chart. I listened to the silence at the end of a song that lasted a hundred years.",
		"postscript": "I left this line blank on purpose. Please do not let the catalogue correct it.",
		"versions": [
			{
				"word": "Keep the rest",
				"answer": "We waited four beats. I could hear somebody in the next room put down a cup.",
				"flag": "field_shepherd_0",
				"echo": "Four blank spaces go by. Somewhere beyond the glass a cup touches a saucer."
			},
			{
				"word": "Begin again",
				"answer": "I hummed the first note of a new tune. The Shepherd came in a little below me.",
				"flag": "field_shepherd_1",
				"echo": "A singer takes a breath. A second voice comes in just below the first."
			}
		]
	},
	"warden": {
		"area": "tidelight",
		"object": "The village well",
		"tile": [83, 31],
		"anchor": [18, -51],
		"place": "Everlight Falls",
		"find": "Go to the well on the east side of the village square, just past the fire.",
		"title": "Sunset in a pail",
		"entry": "There is a little bed of flowers growing wild round the well. Everyone who draws water leaves a last mouthful for them.",
		"postscript": "The Warden always says 'my people'. I know which part of that sign I have been reading upside down.",
		"versions": [
			{
				"word": "Leave a little",
				"answer": "I tipped the last mouthful out for the flowers. The petal in my hand was cool.",
				"flag": "field_warden_0",
				"echo": "A little water runs from a bucket into the roots of a bed of flowers."
			},
			{
				"word": "Pass it on",
				"answer": "I filled the spare pail for whoever came next. One flower fell onto the water.",
				"flag": "field_warden_1",
				"echo": "Someone leaves a pail full to the brim, one flower floating on it."
			}
		]
	}
}

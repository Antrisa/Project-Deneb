extends RefCounted
# Space events (21 Nov 2026): what happens at beacons and distress signals. Written in the same shape as the
# event template Zachary writes in (claude/echo-landing-space-events-template.md), so his events go in as they are.
#
# An event: title, text, and 2-4 choices. A choice may need something ("needs") and has one or more outcomes,
# each with a chance (percent; leave it out for a single outcome) and effects written like the template:
#   "+40 Scrip", "-20 Scrip", "+2 fuel", "-1 fuel", "+3 hull", "-2 hull", "+1 missiles", "+2 drone parts",
#   "item: hull_plate x2", "relic: <name>", "fight: rabble_cutter", "reveal: <special sector>", "nothing"
# Needs: "drone", "40 Scrip", "item: medpack", "missiles", "drone parts" (more kinds come with crew and ship parts).
# "item: medpack x-1" takes one away (for a choice that needs it).
# main.gd applies the effects (apply_space_effects); scripts/ship_event.gd shows the window.

# kind: beacon | distress. zones: any, Terran, Zaa'sh, Collective, Reach. rings: [from, to].
# story: true for the first flight's set events, which never turn up at random.
const EVENTS := {
	"ice_field": {
		"kind": "beacon", "zones": ["any"], "rings": [1, 1], "story": true,
		"title": "Ice field",
		"text": "Wreckage, frozen into a drift of ice. Most of it is scrap, but one old cargo pod is still sealed, its markings worn off.",
		"choices": [
			{"text": "Cut the cargo pod free.", "outcomes": [
				{"text": "The drone cuts through the ice and hauls the pod aboard. Inside: hull plating, still in its wrapping, and a forgotten credit chit.",
					"effects": ["item: hull_plate x1", "+15 Scrip"]}]},
			{"text": "Leave it.", "outcomes": [
				{"text": "You leave the ice field as you found it.", "effects": ["nothing"]}]},
		],
	},
	"patient_wren": {
		"kind": "distress", "zones": ["any"], "rings": [2, 2], "story": true,
		"title": "Distress signal: freighter Patient Wren",
		"text": "\"Collective freighter Patient Wren, drive dead, three aboard. Chernobog pirates shot us up on their way past. They were heading for some moon station. Can you spare anything? A spark for the drive would do it.\"",
		"choices": [
			{"text": "Send the drone across to fix their drive.", "needs": "drone", "outcomes": [
				{"text": "The drone crawls into their engine bay and comes back singed but pleased. The Wren's drive turns over. The captain sends across fuel cells and a thank-you.",
					"effects": ["+2 fuel", "+30 Scrip"]}]},
			{"text": "Leave them.", "outcomes": [
				{"text": "You log their position for the next ship along and jump away.", "effects": ["nothing"]}]},
		],
	},
	# The two examples from the template, for normal runs (slice 2).
	"ninth_bell": {
		"kind": "distress", "zones": ["Zaa'sh", "Reach"], "rings": [2, 4],
		"title": "Distress signal: pilgrim skiff Ninth Bell",
		"text": "A Zaa'sh pilgrim skiff drifts with its hull split open. Two pilgrims in suits wave from the airlock. A third shape, half hidden behind the shrine-mast, holds something that might be a rifle.",
		"choices": [
			{"text": "Pull alongside and take them aboard.", "outcomes": [
				{"chance": 60, "text": "They are what they look like. The elder presses a bell into your hands.", "effects": ["relic: Pilgrim's bell", "+1 fuel"]},
				{"chance": 40, "text": "The third one is Chernobog. The \"pilgrims\" draw too.", "effects": ["fight: rabble_cutter"]}]},
			{"text": "Send the drone to patch their hull from outside.", "needs": "drone", "outcomes": [
				{"text": "The drone seals the split. They limp off toward the shrines, singing.", "effects": ["+30 Scrip"]}]},
			{"text": "Hail the third one first.", "outcomes": [
				{"chance": 50, "text": "A young pilgrim with a broken prayer-staff. Embarrassed. Grateful.", "effects": ["+2 fuel"]},
				{"chance": 50, "text": "No answer. The rifle comes up. You pull away under fire.", "effects": ["-2 hull"]}]},
			{"text": "Leave them.", "outcomes": [
				{"text": "You log their position for the next ship along.", "effects": ["nothing"]}]},
		],
	},
	# The Precursor derelict (11 Dec): where the space Lexicon shard is. Comes up until you take it (main.gd
	# _run_event skips it then, as it skips a quest's lead). Effect "lexicon: <source>" gives the shard once.
	"lexicon_derelict": {
		"kind": "beacon", "zones": ["any"], "rings": [3, 5], "lead": "lexicon_derelict",
		"title": "A drone that isn't yours",
		"text": "Drifting in the dark, a Precursor drone: crystal and something like bone, older than any star chart. It is dead, but a violet light still pulses in its core, and the Lexicon in your head pulses with it.",
		"choices": [
			{"text": "Send the drone to cut the core free.", "needs": "drone", "outcomes": [
				{"text": "The drone works slowly, almost reverently. The core comes away as a single humming shard.",
					"effects": ["lexicon: space", "+1 drone parts"]}]},
			{"text": "Suit up and reach in yourself.", "outcomes": [
				{"chance": 70, "text": "The crystal is warm through your glove. It lets go of the drone as if it had been waiting for you.",
					"effects": ["lexicon: space"]},
				{"chance": 30, "text": "The old drone twitches as you near it. A pulse of light throws you back against your hull, but the shard comes with you.",
					"effects": ["lexicon: space", "-2 hull"]}]},
			{"text": "Leave it be.", "outcomes": [
				{"text": "You mark the place and jump away. It will keep.", "effects": ["nothing"]}]},
		],
	},
	"customs_stop": {
		"kind": "beacon", "zones": ["Terran"], "rings": [1, 3],
		"title": "Terran patrol",
		"text": "A Terran patrol cutter hails you: routine inspection, hold position.",
		"choices": [
			{"text": "Hold position and let them scan you.", "outcomes": [
				{"chance": 70, "text": "Clean. The officer waves you on with a bored salute.", "effects": ["nothing"]},
				{"chance": 30, "text": "They find \"irregular salvage\" and fine you for it.", "effects": ["-25 Scrip"]}]},
			{"text": "Offer a \"processing fee\".", "needs": "15 Scrip", "outcomes": [
				{"text": "The officer pockets it and marks you cleared. He also mentions a wreck nearby.", "effects": ["-15 Scrip", "reveal: wreck field"]}]},
			{"text": "Run for it.", "outcomes": [
				{"text": "They don't chase. They do take a few shots.", "effects": ["-2 hull"]}]},
		],
	},
	# Normal-run events (Claude, 22 Nov; polished 10 Dec), in the template's shape; Zachary's own events replace or join
	# them. Readable copy: claude/echo-landing-space-events.md in the Project.
	"tumbling_cache": {
		"kind": "beacon", "zones": ["any"], "rings": [1, 2],
		"title": "Tumbling supply cache",
		"text": "A supply crate tumbles end over end, its beacon still blinking patiently. The seal is Terran Navy. The scorch marks around the lock are not.",
		"choices": [
			{"text": "Grab it with the docking clamp.", "outcomes": [
				{"chance": 70, "text": "It comes aboard clean. Inside, packed in foam like eggs: fuel cells and a missile.", "effects": ["+1 fuel", "+1 missiles"]},
				{"chance": 30, "text": "Someone rigged the lock before they gave up on it. It goes off against your hull.", "effects": ["-2 hull"]},
			]},
			{"text": "Send the drone to open it out there.", "needs": "drone", "outcomes": [
				{"text": "The drone finds the tripwire, snips it with great care, and tows the contents home.", "effects": ["+1 fuel", "+1 missiles", "+1 drone parts"]},
			]},
			{"text": "Leave it spinning.", "outcomes": [
				{"text": "It tumbles on, blinking. Somebody else's problem.", "effects": ["nothing"]},
			]},
		],
	},
	"looping_beacon": {
		"kind": "beacon", "zones": ["any"], "rings": [1, 5],
		"title": "Old navigation beacon",
		"text": "A pre-war Terran nav beacon, its paint long gone, still reading out the docking schedule for a station that hasn't existed in forty years. Berth 6 is running late. Berth 6 has been running late for a very long time.",
		"choices": [
			{"text": "Pull its power cell.", "outcomes": [
				{"chance": 75, "text": "The cell is old, but it was built to outlast its station, and it has.", "effects": ["+1 fuel"]},
				{"chance": 25, "text": "The beacon dies mid-sentence, and a dead-man's alarm goes out on every channel. A Chernobog cutter was closer than you thought.", "effects": ["+1 fuel", "fight: rabble_cutter"]},
			]},
			{"text": "Copy its archive before you go.", "outcomes": [
				{"chance": 50, "text": "Schedules, mostly. Buried under them, a survey of a sector nobody charts any more.", "effects": ["reveal: old survey site"]},
				{"chance": 50, "text": "Schedules, mostly. But the casing has the old station's crest stamped in it, and Tar'Besh will want that.", "effects": ["relic: Station crest plate"]},
			]},
			{"text": "Leave it singing.", "outcomes": [
				{"text": "Somebody, somewhere, might still be waiting on berth 6. You let it keep the schedule.", "effects": ["nothing"]},
			]},
		],
	},
	"escort_job": {
		"kind": "beacon", "zones": ["Terran"], "rings": [1, 3],
		"title": "A freighter wants an escort",
		"text": "A Terran ore hauler hails you, her captain chewing something. \"Pirates have been picking haulers off this lane. Ride with us to the next beacon and the company pays. Eventually.\"",
		"choices": [
			{"text": "Take the job.", "outcomes": [
				{"chance": 60, "text": "A quiet run. The company pays on arrival, to everyone's surprise, and the captain throws in a crate of plating.", "effects": ["+45 Scrip", "item: hull_plate x1"]},
				{"chance": 40, "text": "Halfway there, a Chernobog cutter drops out of fold right on top of you. The hauler accelerates away with impressive speed.", "effects": ["+20 Scrip", "fight: rabble_cutter"]},
			]},
			{"text": "Ask for the pay up front.", "outcomes": [
				{"text": "The captain laughs, then pays half. You fly the lane. Nothing happens. You feel slightly cheated by that.", "effects": ["+25 Scrip"]},
			]},
			{"text": "Turn it down.", "outcomes": [
				{"text": "They grumble something about kids these days and carry on alone.", "effects": ["nothing"]},
			]},
		],
	},
	"stolen_fighter": {
		"kind": "beacon", "zones": ["Terran"], "rings": [2, 4],
		"title": "A patrol with questions",
		"text": "\"Pilot, your ship matches one reported scrapped twenty years ago. Explain that.\" The Terran patrol's guns are already warm.",
		"choices": [
			{"text": "Send them the Landing's repair records.", "outcomes": [
				{"chance": 70, "text": "S.A.R.A.'s paperwork is immaculate, cross-referenced and very slightly smug. They apologise, stiffly.", "effects": ["nothing"]},
				{"chance": 30, "text": "The records are too good. Nobody's paperwork is that good. They open fire.", "effects": ["fight: terran_patrol"]},
			]},
			{"text": "Pay the \"re-registration fee\".", "needs": "30 Scrip", "outcomes": [
				{"text": "It is not a real fee. It works anyway. It usually does.", "effects": ["-30 Scrip"]},
			]},
			{"text": "Run.", "outcomes": [
				{"text": "They fire twice, mostly for the report, and don't follow.", "effects": ["-2 hull"]},
			]},
		],
	},
	"duel_challenge": {
		"kind": "beacon", "zones": ["Zaa'sh"], "rings": [2, 4],
		"title": "A duellist's challenge",
		"text": "A Zaa'sh skiff turns broadside and rings its bell three times: a formal challenge. On your screen, its pilot bows and waits, perfectly still.",
		"choices": [
			{"text": "Accept the duel.", "outcomes": [
				{"text": "The pilot bows again, lower, and opens fire. It is the politest anyone has ever tried to kill you.", "effects": ["fight: zaash_skiff"]},
			]},
			{"text": "Bow and decline.", "outcomes": [
				{"chance": 70, "text": "A long look. Then a nod. An honest refusal is no shame among the Zaa'sh.", "effects": ["nothing"]},
				{"chance": 30, "text": "They take it as an insult, and an insult has a price: a tithe for their shrine.", "effects": ["-15 Scrip"]},
			]},
			{"text": "Offer quartz as a gift instead.", "needs": "item: quartz", "outcomes": [
				{"text": "The pilot accepts it in both claws, then unhooks a bell from their own mast and sends it across.", "effects": ["item: quartz x-1", "relic: Duellist's bell"]},
			]},
		],
	},
	"prayer_buoy": {
		"kind": "beacon", "zones": ["Zaa'sh"], "rings": [1, 3],
		"title": "A prayer buoy",
		"text": "A Zaa'sh prayer buoy hangs in the dark, strung with bells and small offerings: coins, bright wire, a carved tooth. The bells move, though there is nothing out here to move them.",
		"choices": [
			{"text": "Leave an offering.", "needs": "10 Scrip", "outcomes": [
				{"text": "Nothing happens. Then your crew finds a hull breach they missed, and patches it. Coincidence, probably.", "effects": ["-10 Scrip", "+2 hull"]},
			]},
			{"text": "Take the coins.", "outcomes": [
				{"chance": 50, "text": "Nobody sees. The bells keep ringing anyway.", "effects": ["+30 Scrip"]},
				{"chance": 50, "text": "A pilgrim skiff was waiting behind the moon. The pilgrim is not in a forgiving mood.", "effects": ["+30 Scrip", "fight: zaash_skiff"]},
			]},
			{"text": "Ring the bell and go.", "outcomes": [
				{"text": "It rings for a long time after you leave. Longer than it should.", "effects": ["nothing"]},
			]},
		],
	},
	"refugee_convoy": {
		"kind": "distress", "zones": ["Collective"], "rings": [1, 3],
		"title": "Distress signal: refugee convoy",
		"text": "Six mismatched Collective hulls, lashed together with cable. \"Our air scrubbers are failing. Anything you can spare.\" Children's drawings are taped inside the viewports, facing out.",
		"choices": [
			{"text": "Send the drone over to fix their scrubbers.", "needs": "drone", "outcomes": [
				{"text": "The drone rebuilds two scrubbers out of a third. The convoy's engineer sends back what they can spare, which isn't much, and a drawing of your ship.", "effects": ["+2 drone parts", "+10 Scrip"]},
			]},
			{"text": "Give them a fuel cell.", "outcomes": [
				{"text": "They'll make the next station now. An old woman sends a carved charm across and won't take it back.", "effects": ["-1 fuel", "relic: Convoy charm"]},
			]},
			{"text": "Sell them a fuel cell.", "outcomes": [
				{"text": "They pay. They don't look at you while they do it.", "effects": ["-1 fuel", "+35 Scrip"]},
			]},
			{"text": "Leave.", "outcomes": [
				{"text": "You log their position for the next Terran patrol, and try not to look at the drawings.", "effects": ["nothing"]},
			]},
		],
	},
	"smugglers": {
		"kind": "beacon", "zones": ["Collective"], "rings": [2, 4],
		"title": "Smugglers' offer",
		"text": "A Collective freighter with its transponder off and its cargo doors open. \"Missiles, cheap, no questions. Military surplus. Very surplus.\"",
		"choices": [
			{"text": "Buy a rack of missiles.", "needs": "30 Scrip", "outcomes": [
				{"chance": 80, "text": "Real missiles. Almost certainly stolen. Definitely real.", "effects": ["-30 Scrip", "+3 missiles"]},
				{"chance": 20, "text": "Painted pipes, with fins glued on. By the time you check, they're already gone.", "effects": ["-30 Scrip"]},
			]},
			{"text": "Report them to the Terran patrol.", "outcomes": [
				{"chance": 60, "text": "The patrol picks them up an hour later and sends you the bounty, with a form to fill in.", "effects": ["+25 Scrip"]},
				{"chance": 40, "text": "They were listening on the patrol band. They hear you make the call.", "effects": ["fight: collective_freighter"]},
			]},
			{"text": "Ignore them.", "outcomes": [
				{"text": "Not your business. Not your missiles either.", "effects": ["nothing"]},
			]},
		],
	},
	"toll_gate": {
		"kind": "beacon", "zones": ["Reach"], "rings": [2, 5],
		"title": "Chernobog toll",
		"text": "Two Chernobog cutters block the lane, guns out. \"Ivan's dead, but the toll isn't. Forty. Or we take it off your hull.\"",
		"choices": [
			{"text": "Pay the toll.", "needs": "40 Scrip", "outcomes": [
				{"text": "They wave you through, laughing, and argue over the split before you've jumped.", "effects": ["-40 Scrip"]},
			]},
			{"text": "Bluff: claim you're with the Nest.", "outcomes": [
				{"chance": 50, "text": "They believe you. One of them even apologises, then asks you not to tell anyone he apologised.", "effects": ["nothing"]},
				{"chance": 50, "text": "\"The Nest doesn't fly Terran junk.\"", "effects": ["fight: rabble_cutter"]},
			]},
			{"text": "Refuse.", "outcomes": [
				{"text": "They take it off your hull. Or try to.", "effects": ["fight: zaash_skiff_rabble"]},
			]},
		],
	},
	"captive_tow": {
		"kind": "distress", "zones": ["Reach"], "rings": [3, 5],
		"title": "A cargo pod on a tow line",
		"text": "A Chernobog ship tows a sealed cargo pod on a long line. Something inside is knocking on the hull in a pattern: three short, three long, three short.",
		"choices": [
			{"text": "Attack the Chernobog ship.", "outcomes": [
				{"text": "They cut the pod loose and come about to fight.", "effects": ["fight: arachnay_weaver_rabble"]},
			]},
			{"text": "Have the drone cut the tow line quietly.", "needs": "drone", "outcomes": [
				{"chance": 50, "text": "The pod drifts free and they never notice. The people inside pay you with everything they have left, and won't hear otherwise.", "effects": ["+40 Scrip", "+1 fuel"]},
				{"chance": 50, "text": "The line sparks as it parts. Bright, in the dark. They notice.", "effects": ["fight: arachnay_weaver_rabble"]},
			]},
			{"text": "Leave it.", "outcomes": [
				{"text": "The knocking stops before you jump. You tell yourself it stopped because they gave up.", "effects": ["nothing"]},
			]},
		],
	},
	"pirate_market": {
		"kind": "beacon", "zones": ["Reach"], "rings": [2, 5],
		"title": "A pirate market",
		"text": "A hollowed asteroid strung with lights. Chernobog pirates, Ervani couriers and a Moogli or two haggle under a sign that reads NO SHOOTING INSIDE. It has been shot several times.",
		"choices": [
			{"text": "Buy hull plating.", "needs": "25 Scrip", "outcomes": [
				{"text": "Stolen, but it's good plating. Someone has scratched the old owner's name off, mostly.", "effects": ["-25 Scrip", "item: hull_plate x2"]},
			]},
			{"text": "Sell a spare drone part.", "needs": "drone parts", "outcomes": [
				{"text": "A Moogli tinkerer buys it for more than it's worth, then tells you so, delighted.", "effects": ["-1 drone parts", "+30 Scrip"]},
			]},
			{"text": "Ask about the Nest.", "needs": "15 Scrip", "outcomes": [
				{"text": "An Ervani courier takes the money, checks it twice, and tells you where the Chernobog keep a stronghold.", "effects": ["-15 Scrip", "reveal: pirate stronghold"]},
			]},
			{"text": "Leave before anyone remembers your face.", "outcomes": [
				{"text": "Probably wise. Someone at the back was already looking.", "effects": ["nothing"]},
			]},
		],
	},
	"moogli_spill": {
		"kind": "distress", "zones": ["any"], "rings": [1, 3],
		"title": "Distress signal: Moogli trader",
		"text": "\"Help! Help, help! The cargo racks came open and everything is floating away!\" A cloud of crates, fruit and very small hats drifts around a round Moogli ship.",
		"choices": [
			{"text": "Send the drone to round it all up.", "needs": "drone", "outcomes": [
				{"text": "The drone herds the crates home like a sheepdog. The Moogli insist on paying, and on giving the drone a hat.", "effects": ["+40 Scrip"]},
			]},
			{"text": "Nudge crates back with your hull.", "outcomes": [
				{"chance": 70, "text": "Slow, careful work, but they're grateful. Very grateful. They tell you so for some time.", "effects": ["+20 Scrip"]},
				{"chance": 30, "text": "One crate held fireworks. It is a beautiful show. Your hull disagrees.", "effects": ["+20 Scrip", "-1 hull"]},
			]},
			{"text": "Leave them to it.", "outcomes": [
				{"text": "They wave sadly as you go. One of them waves a small hat.", "effects": ["nothing"]},
			]},
		],
	},
	"garden_ship": {
		"kind": "beacon", "zones": ["any"], "rings": [2, 4],
		"title": "A Vuultam garden ship",
		"text": "A Vuultam garden ship drifts by, its petal-vanes open to the starlight. Its gardener, all moss and long hair, invites you aboard for tea.",
		"choices": [
			{"text": "Accept the tea.", "outcomes": [
				{"text": "The tea is green and very strong. While you drink it, the gardener's people quietly patch your hull.", "effects": ["+3 hull"]},
			]},
			{"text": "Trade a medpack for seeds.", "needs": "item: medpack", "outcomes": [
				{"text": "A pouch of strange seeds, warm to the touch. Someone at the Landing will know what they are.", "effects": ["item: medpack x-1", "relic: Garden-ship seeds"]},
			]},
			{"text": "Ask the way.", "outcomes": [
				{"text": "The gardener thinks for a long time, then points you toward somewhere nobody else goes.", "effects": ["reveal: quiet sector"]},
			]},
		],
	},
	"derelict": {
		"kind": "beacon", "zones": ["any"], "rings": [3, 5],
		"title": "A derelict on emergency power",
		"text": "A Scyldar hull, dark except for a single blinking light. No answer on any channel. The airlock is open.",
		"choices": [
			{"text": "Send the drone inside.", "needs": "drone", "outcomes": [
				{"chance": 60, "text": "Nobody aboard, and nobody for a long time. The drone strips what it can carry.", "effects": ["+2 drone parts", "+1 fuel"]},
				{"chance": 40, "text": "Somebody was aboard. Chernobog, waiting in the dark for exactly this.", "effects": ["fight: scyldar_lantern_rabble"]},
			]},
			{"text": "Scan it from a distance.", "outcomes": [
				{"text": "The blinking light is a salvage tag. Its owners will pay to know where their ship ended up.", "effects": ["+20 Scrip"]},
			]},
			{"text": "Leave it be.", "outcomes": [
				{"text": "Some wrecks are better left alone. You let this one keep blinking.", "effects": ["nothing"]},
			]},
		],
	},
	"solar_flare": {
		"kind": "beacon", "zones": ["any"], "rings": [2, 5],
		"title": "Solar flare",
		"text": "The star here is restless, mottled and boiling. Your sensors scream a warning: a flare, seconds out.",
		"choices": [
			{"text": "Burn hard for the edge of the system.", "outcomes": [
				{"text": "You clear it with the engines howling, and a lot less fuel than you had.", "effects": ["-1 fuel"]},
			]},
			{"text": "Shelter behind the nearest moon.", "outcomes": [
				{"chance": 50, "text": "The moon takes most of it. The moon has taken a lot of these.", "effects": ["nothing"]},
				{"chance": 50, "text": "Not quite far enough behind it. Your hull feels it.", "effects": ["-2 hull"]},
			]},
			{"text": "Ride it out on shields.", "outcomes": [
				{"text": "The shields hold. Mostly. The lights flicker for an hour afterwards.", "effects": ["-1 hull"]},
			]},
		],
	},
	"burning_courier": {
		"kind": "distress", "zones": ["any"], "rings": [2, 4],
		"title": "Distress signal: Ervani courier",
		"text": "An Ervani courier ship trails smoke from every seam. \"Fire in the hold! We can't vent, the airlock's jammed!\"",
		"choices": [
			{"text": "Send the drone to force their airlock.", "needs": "drone", "outcomes": [
				{"text": "The airlock pops, the air goes, and the fire goes with it. They pay well, through coughing.", "effects": ["+35 Scrip", "+1 fuel"]},
			]},
			{"text": "Take their package and deliver it for them.", "outcomes": [
				{"text": "A small sealed box, paid for in advance. The address is a pirate market. Of course it is.", "effects": ["+40 Scrip", "reveal: pirate market"]},
			]},
			{"text": "Leave.", "outcomes": [
				{"text": "The smoke thins as you jump. You hope that's good news.", "effects": ["nothing"]},
			]},
		],
	},
	# Leads (2 Dec): the first step of a space quest chain (scripts/space_quests.gd). "lead": the quest it starts;
	# ShipRuns.pick_event skips it while that quest is under way or done.
	"lead_gutter_vos": {
		"kind": "beacon", "zones": ["Reach", "Collective"], "rings": [2, 4], "lead": "gutter_vos",
		"title": "A burned-out hauler",
		"text": "A Moogli hauler drifts with its hull scorched black from end to end. Two of the crew are alive in the airlock, suits patched with tape. \"Gutter Vos did this. He didn't even rob us. He just likes the fire.\"",
		"choices": [
			{"text": "Promise to find him.", "outcomes": [
				{"text": "They give you the last heading they saw him take. Eshu has a price on his head too, they say.", "effects": ["quest: start gutter_vos", "+1 fuel"]}]},
			{"text": "Patch their life support and go.", "needs": "drone", "outcomes": [
				{"text": "The drone gets their air going again. They press a credit chit on you.", "effects": ["+25 Scrip"]}]},
			{"text": "Leave them.", "outcomes": [
				{"text": "You log their position for the next ship along.", "effects": ["nothing"]}]},
		],
	},
	"lead_pike_runner": {
		"kind": "beacon", "zones": ["Zaa'sh", "Terran", "Collective"], "rings": [2, 4], "lead": "pike_runner",
		"title": "A Collective arms tender",
		"text": "A Collective arms tender, her cargo doors hanging open. \"Pike beams. Six of them. A Chernobog-painted skiff hit us and was gone before we could shoot. He'll be selling them to every pirate in the zone.\"",
		"choices": [
			{"text": "Say you'll catch him.", "outcomes": [
				{"text": "They give you his drive signature. \"He runs the Zaa'sh lanes.\"", "effects": ["quest: start pike_runner"]}]},
			{"text": "Wish them luck.", "outcomes": [
				{"text": "They don't look like they believe in luck.", "effects": ["nothing"]}]},
		],
	},
	"lead_drifting_medic": {
		"kind": "distress", "zones": ["any"], "rings": [1, 3], "lead": "drifting_medic",
		"title": "Distress signal: a looping call",
		"text": "A weak call, the same words over and over in a calm Scyldar voice: \"Medic Maru, of the Saltglass. Ship lost. Pod drifting. Air for two days.\" The timestamp is a day and a half old. The signal is bouncing off a relay; the pod is somewhere in Collective space.",
		"choices": [
			{"text": "Go and find her.", "outcomes": [
				{"text": "Sara triangulates the call as best she can and marks it on your map.", "effects": ["quest: start drifting_medic"]}]},
			{"text": "Pass it on to the Collective.", "outcomes": [
				{"text": "You forward the call. Somebody might hear it.", "effects": ["nothing"]}]},
		],
	},
	"lead_missing_courier": {
		"kind": "distress", "zones": ["Collective", "Terran", "Zaa'sh"], "rings": [1, 3], "lead": "missing_courier",
		"title": "Distress signal: an Ervani courier",
		"text": "An Ervani courier hails you, ears flat. \"Rhee Swiftbrush. My sister Ione flies the Long Wren. She's missed three relays. She never misses a relay. Her last ping came from Collective space. Please.\"",
		"choices": [
			{"text": "Offer to look for her.", "outcomes": [
				{"text": "Rhee sends you the Wren's transponder code and the relay it last pinged.", "effects": ["quest: start missing_courier"]}]},
			{"text": "Tell her to try the patrols.", "outcomes": [
				{"text": "\"The patrols,\" she says, \"don't come out here.\" She cuts the line.", "effects": ["nothing"]}]},
		],
	},
	"lead_boarding_yard": {
		"kind": "beacon", "zones": ["Terran"], "rings": [1, 4], "lead": "boarding_yard",
		"title": "Terran customs, off the record",
		"text": "A Terran customs officer waves you through, then opens a private channel. \"Hunter. There's a boarding yard out in the zone the Admiralty decommissioned and forgot. Boarding yard 7. There's a cutter in dock three. Nobody's coming for it. Salvagers will, though.\"",
		"choices": [
			{"text": "Take the coordinates.", "outcomes": [
				{"text": "\"You didn't get them from me.\"", "effects": ["quest: start boarding_yard"]}]},
			{"text": "Report it by the book.", "outcomes": [
				{"text": "The officer sighs, logs it, and pays the finder's fee the regulations allow.", "effects": ["+30 Scrip"]}]},
		],
	},
	"lead_fallen_duelist": {
		"kind": "distress", "zones": ["Zaa'sh"], "rings": [1, 4], "lead": "fallen_duelist",
		"title": "Distress signal: a wounded duellist",
		"text": "A Zaa'sh duellist floats in a borrowed lifeboat, one arm bound to her chest. \"Ruu'tha. Champion Vorr'ka took my skiff, the Fang, in a duel he won with a hidden gun. I can't fly to answer him. Will you carry my challenge to the Shrine of the Ninth Bell?\"",
		"choices": [
			{"text": "Carry her challenge.", "outcomes": [
				{"text": "She presses a bronze challenge-token into your hand. \"Ring it for me.\"", "effects": ["quest: start fallen_duelist"]}]},
			{"text": "Patch her lifeboat instead.", "needs": "drone", "outcomes": [
				{"text": "The drone fixes her drive. She bows, and heads for the shrines alone.", "effects": ["+20 Scrip"]}]},
		],
	},
	"lead_convoy_home": {
		"kind": "distress", "zones": ["Collective"], "rings": [1, 4], "lead": "convoy_home",
		"title": "Distress signal: the Hearthbarge",
		"text": "\"This is Captain Mabe Orlov of the Hearthbarge. Forty aboard, bound for the Collective way station. There's a smugglers' gate on the way that charges a toll we can't pay, and our coupling won't last. We'd be grateful for an escort.\"",
		"choices": [
			{"text": "Agree to escort them.", "outcomes": [
				{"text": "Orlov sends you the rendezvous. \"We'll be the slow one.\"", "effects": ["quest: start convoy_home"]}]},
			{"text": "Send them some fuel.", "outcomes": [
				{"text": "It won't get them past the gate, but it'll get them further.", "effects": ["-1 fuel"]}]},
		],
	},
}


# Picks one outcome of a choice by its chances (equal chances if none are given).
static func roll(choice: Dictionary) -> Dictionary:
	var outcomes: Array = choice["outcomes"]
	if outcomes.size() == 1:
		return outcomes[0]
	var total := 0
	for o in outcomes:
		total += int(o.get("chance", 100 / outcomes.size()))
	var pick: int = randi() % maxi(1, total)
	for o in outcomes:
		pick -= int(o.get("chance", 100 / outcomes.size()))
		if pick < 0:
			return o
	return outcomes[outcomes.size() - 1]

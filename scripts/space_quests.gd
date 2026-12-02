extends RefCounted
# Space quest chains (2 Dec 2026). Zachary: "there should be other mini space quests to unlock ships like in FTL
# multiverse ... mini space quests to find people, or kill people, maybe some bit bigger ones like go to this jump
# talk to this person sends you to another jump have to kill this ship and you unlock somthing", and "i also want
# some random quests chains to also unlock new ships ... Maybe a final mystery ship unlock is a refitted custodian
# ship with some exotic alien tech weapons". The people, places and lines are Claude's.
#
# How a chain runs:
# - It starts at a "lead": an ordinary event in SpaceEvents.EVENTS with "lead": <quest id>, drawn at random like any
#   other (never while that quest is under way or done). Taking it is the effect "quest: start <id>".
# - Each step then waits at a marked stop on your runs (ShipRuns.place_quests), in the step's zone, as near its ring
#   as is open, every run until it's done: "QUEST" on the map. Arriving opens the step's event.
# - An event step moves on with "quest: next <id>" in an outcome (or ends the chain with "quest: done <id>").
#   A fight step's event starts the fight ("fight: <enemy>"); winning it applies the step's "win" effects. Losing,
#   running or letting them go leaves the step where it is, for the next run.
# - Rewards are effects too: "ship: <id>" (ShipData.PLAYER_SHIPS), "weapon: <id>" (into a free slot, else the hold),
#   "crew: <kind> <Name>" (joins your crew for free), Scrip, items, notes.
# - The mystery chain ("silver_hum") has no lead: it starts by itself at the start of a run once the Forgemaster's
#   dry dock is built and three of the ship chains are done (main.gd _seed_quest_due).
# State (main.gd): space_quests {id: step}, space_quests_done [ids]. Shared like Eshu's contracts in co-op.

const QUESTS := {
	"gutter_vos": {
		"title": "Wanted: Gutter Vos", "giver": "Eshu", "kind": "kill",
		"about": "A Chernobog raider who burns ships for the fun of it. A Moogli crew he left for dead asked you to stop him.",
		"steps": [
			{"zone": "Reach", "ring": 3, "name": "Vos's hideout", "hint": "Find Gutter Vos's hideout in the Rabble's Reach.",
				"event": {"title": "Vos's hideout",
					"text": "A Chernobog cutter painted with flames sits in the shadow of a rock, fuel lines strung out to a stolen tanker. The hail comes before you can speak. \"Come to burn, little hunter? Gutter Vos burns first.\"",
					"choices": [
						{"text": "Open fire.", "outcomes": [{"text": "His guns come alive, spitting fire.", "effects": ["fight: vos_firebrand"]}]},
						{"text": "Leave him for another day.", "outcomes": [{"text": "You slip away. He'll still be here.", "effects": ["nothing"]}]},
					]},
				"win": ["quest: done gutter_vos", "weapon: incendiary_laser", "+120 Scrip",
					"note: Gutter Vos won't burn anyone else. His incendiary laser is yours, and Eshu pays the bounty."]},
		],
	},
	"pike_runner": {
		"title": "The Pike Runner", "giver": "Eshu", "kind": "kill",
		"about": "A smuggler is running stolen Collective pike beams through the zone and selling them to pirates.",
		"steps": [
			{"zone": "Zaa'sh", "ring": 3, "name": "The Pike Runner's lane", "hint": "Catch the Pike Runner in Zaa'sh space.",
				"event": {"title": "The Pike Runner",
					"text": "A Chernobog-painted skiff with crates lashed to every strut, and the long barrel of a pike beam bolted to its nose. It turns to run, then thinks better of it.",
					"choices": [
						{"text": "Take it.", "outcomes": [{"text": "The pike beam swings toward you.", "effects": ["fight: pike_runner"]}]},
						{"text": "Let it go for now.", "outcomes": [{"text": "It vanishes into the lane's traffic.", "effects": ["nothing"]}]},
					]},
				"win": ["quest: done pike_runner", "weapon: pike_beam", "+80 Scrip",
					"note: One stolen pike beam was still in its crate. Nobody's going to ask for it back."]},
		],
	},
	"drifting_medic": {
		"title": "Adrift", "giver": "Sara", "kind": "find",
		"about": "A looping call from an escape pod: a Scyldar ship's medic, alone, her ship gone.",
		"steps": [
			{"zone": "Collective", "ring": 2, "name": "The pod's last fix", "hint": "Follow the pod's call into Collective space.",
				"event": {"title": "An escape pod",
					"text": "The pod tumbles slowly, frosted over, its call still looping. Inside, a Scyldar in a medic's coat is asleep on her last few hours of air. She's strapped herself to a Terran munitions crate to stay warm.",
					"choices": [
						{"text": "Bring her aboard.", "outcomes": [{"text": "She wakes in your airlock and asks, before anything else, whether anyone else made it. Then she asks if you need a medic.",
							"effects": ["quest: done drifting_medic", "crew: scyldar Maru", "weapon: hull_missile",
								"note: Maru joins your crew. The crate held a hull-buster missile launcher: \"Take it. I owe you more than that.\""]}]},
					]}},
		],
	},
	"missing_courier": {
		"title": "The Missing Courier", "giver": "Rhee", "kind": "find",
		"about": "Rhee Swiftbrush's sister Ione flies the Long Wren, an Ervani scout. She missed three relays in a row.",
		"steps": [
			{"zone": "Collective", "ring": 2, "name": "The Wren's last relay", "hint": "Find the relay the Long Wren last pinged, in Collective space.",
				"event": {"title": "A courier relay",
					"text": "The relay buoy still logs the Long Wren's transponder, three days old. Its antenna cable has been cut clean, and the frost on its hull is scored with the marks of a tow beam.",
					"choices": [
						{"text": "Pull the relay's log.", "outcomes": [{"text": "The last entry is a burst from the Wren: \"Chernobog snatcher. Being towed. Reach, ring three.\"",
							"effects": ["quest: next missing_courier", "note: The trail leads into the Rabble's Reach."]}]},
						{"text": "Send the drone to read the tow marks.", "needs": "drone", "outcomes": [{"text": "The drone maps the scoring. A pirate tug, heading for the Reach.",
							"effects": ["quest: next missing_courier", "+1 fuel", "note: The trail leads into the Rabble's Reach."]}]},
					]}},
			{"zone": "Reach", "ring": 3, "name": "The snatchers' camp", "hint": "Get the Long Wren back from the snatchers in the Reach.",
				"event": {"title": "The snatchers' camp",
					"text": "The Long Wren hangs on a tether behind a Chernobog snatcher, her running lights still blinking a distress code. Someone aboard her is alive.",
					"choices": [
						{"text": "Cut her loose.", "outcomes": [{"text": "The snatcher turns its guns on you.", "effects": ["fight: rabble_snatcher"]}]},
						{"text": "Buy her back.", "needs": "150 Scrip", "outcomes": [{"text": "They take the Scrip and cut the tether, laughing. Ione is thin and furious and alive.",
							"effects": ["-150 Scrip", "quest: done missing_courier", "ship: long_wren", "crew: ervani Ione",
								"note: Ione won't fly the Wren again for a while. She signs on with you, and the Wren is yours to fly."]}]},
					]},
				"win": ["quest: done missing_courier", "ship: long_wren", "crew: ervani Ione",
					"note: Ione won't fly the Wren again for a while. She signs on with you, and the Wren is yours to fly."]},
		],
	},
	"boarding_yard": {
		"title": "The Old Boarding Yard", "giver": "Sara", "kind": "chain",
		"about": "A Terran customs officer, off the record: a decommissioned boarding yard the Admiralty forgot, with a cutter still in dock three.",
		"steps": [
			{"zone": "Terran", "ring": 3, "name": "Boarding yard 7", "hint": "Find Boarding yard 7 in Terran space.",
				"event": {"title": "Boarding yard 7",
					"text": "The yard is dark, its gantries furred with frost. In dock three, a stubby boarding cutter waits under a tarp. The dock doors want an access code you don't have.",
					"choices": [
						{"text": "Send the drone to hack the doors.", "needs": "drone", "outcomes": [
							{"chance": 70, "text": "The doors grind open. Something big moves on your scope behind you.", "effects": ["quest: next boarding_yard"]},
							{"chance": 30, "text": "The yard's old defences wake for a moment before the doors give.", "effects": ["-2 hull", "quest: next boarding_yard"]}]},
						{"text": "Cut your way in.", "outcomes": [{"text": "It takes an hour and some of your hull. Then the doors open, and something big moves on your scope behind you.",
							"effects": ["-3 hull", "quest: next boarding_yard"]}]},
					]}},
			{"zone": "Terran", "ring": 3, "name": "Boarding yard 7: dock three", "hint": "Hold dock three against the salvagers.",
				"event": {"title": "Salvagers",
					"text": "A salvager rig, all cutting arms and grapples, comes in to strip the yard. Its captain hails: \"Finders keepers. Back off, or you're scrap too.\"",
					"choices": [
						{"text": "Defend the dock.", "outcomes": [{"text": "The rig's flak guns turn your way.", "effects": ["fight: yard_salvager"]}]},
						{"text": "Back off for now.", "outcomes": [{"text": "You pull away. The rig is slow; the cutter will keep a while.", "effects": ["nothing"]}]},
					]},
				"win": ["quest: done boarding_yard", "ship: yard_breacher", "weapon: breach_laser",
					"note: The Yard Breacher is yours, and in its locker a breaching laser still in its grease."]},
		],
	},
	"fallen_duelist": {
		"title": "The Fallen Duelist", "giver": "Ruu'tha", "kind": "chain",
		"about": "Ruu'tha, a Zaa'sh duellist, lost her skiff the Fang to Champion Vorr'ka, who cheated. She can't fly to answer it.",
		"steps": [
			{"zone": "Zaa'sh", "ring": 2, "name": "Shrine of the Ninth Bell", "hint": "Carry Ruu'tha's challenge to the Shrine of the Ninth Bell.",
				"event": {"title": "Shrine of the Ninth Bell",
					"text": "A shrine-station hung with bells. The keepers listen to Ruu'tha's challenge without a word, then point you to the great bell. A challenge must be rung.",
					"choices": [
						{"text": "Ring the bell.", "outcomes": [{"text": "The note goes on and on. When it fades, the keepers give you Vorr'ka's duelling ground.",
							"effects": ["quest: next fallen_duelist"]}]},
						{"text": "Leave an offering first.", "needs": "20 Scrip", "outcomes": [{"text": "The keepers bow, ring the bell for you, and fill your tank for the road.",
							"effects": ["-20 Scrip", "+1 fuel", "quest: next fallen_duelist"]}]},
					]}},
			{"zone": "Zaa'sh", "ring": 3, "name": "Vorr'ka's duelling ground", "hint": "Answer the challenge: beat Champion Vorr'ka.",
				"event": {"title": "The duelling ground",
					"text": "Champion Vorr'ka waits in a ring of marker buoys, the Fang moored behind him. \"The bell rang for a crippled duellist? She sends a stranger. So be it.\"",
					"choices": [
						{"text": "Accept the duel.", "outcomes": [{"text": "The buoys light. The duel begins.", "effects": ["fight: zaash_champion"]}]},
						{"text": "Not today.", "outcomes": [{"text": "Vorr'ka laughs you out of the ring. The challenge stands.", "effects": ["nothing"]}]},
					]},
				"win": ["quest: done fallen_duelist", "ship: duelist_fang",
					"note: Ruu'tha is still mending. She sends word: \"A ship should fly. Fly her for me.\" The Duelist's Fang is yours."]},
		],
	},
	"convoy_home": {
		"title": "Convoy Home", "giver": "Captain Orlov", "kind": "chain",
		"about": "Captain Mabe Orlov's refugee ark, the Hearthbarge, needs an escort past smugglers who charge a toll on the way to a Collective way station.",
		"steps": [
			{"zone": "Collective", "ring": 2, "name": "Convoy rendezvous", "hint": "Meet the Hearthbarge at the rendezvous in Collective space.",
				"event": {"title": "The Hearthbarge",
					"text": "The ark limps into the rendezvous on one engine. Forty people wave from her windows. Captain Orlov: \"The coupling's going again. If we can fix it, we can make the gate.\"",
					"choices": [
						{"text": "Send the drone to help.", "needs": "drone", "outcomes": [{"text": "The drone and Orlov's engineer have the coupling bolted in an hour.",
							"effects": ["quest: next convoy_home"]}]},
						{"text": "Give them a hull plate for a patch.", "needs": "item: hull_plate", "outcomes": [{"text": "It holds. Orlov shakes your hand for a long time.",
							"effects": ["item: hull_plate x-1", "quest: next convoy_home", "+1 fuel"]}]},
					]}},
			{"zone": "Collective", "ring": 3, "name": "The smugglers' gate", "hint": "Get the Hearthbarge through the smugglers' gate.",
				"event": {"title": "The smugglers' gate",
					"text": "A gunship sits across the lane to the way station. \"Toll's a hundred a head. Forty heads. Or we take the barge.\"",
					"choices": [
						{"text": "Clear the gate.", "outcomes": [{"text": "The gunship opens up.", "effects": ["fight: smuggler_gunship"]}]},
						{"text": "Turn back for now.", "outcomes": [{"text": "The convoy waits for you at the rendezvous.", "effects": ["nothing"]}]},
					]},
				"win": ["quest: done convoy_home", "ship: hearthbarge",
					"note: At the way station Orlov's people find berths on a Collective liner. \"She's carried forty souls,\" Orlov says of the barge. \"Let her carry yours.\""]},
		],
	},
	# The mystery chain: no lead, see the top. The Forgemaster of Keels is the voice; the keel is a Precursor seed-ship.
	"silver_hum": {
		"title": "A Silver Hum", "giver": "Forgemaster", "kind": "chain",
		"about": "Something on the long-range scope hums like struck glass. The Forgemaster of Keels has gone very quiet.",
		"steps": [
			{"zone": "Collective", "ring": 5, "name": "A silver hum", "hint": "Follow the hum to the edge of Collective space.",
				"event": {"title": "A silver hum",
					"text": "Silver lights hang in the dark, humming like struck glass. Your comms crackle, and the voice is the Forgemaster's, from far away: \"A keel of ours sleeps out here. Long unsung. Its warden still keeps watch. Go gently, or go well armed.\"",
					"choices": [
						{"text": "Follow the lights.", "outcomes": [{"text": "They drift away toward Zaa'sh space, and you mark where.",
							"effects": ["quest: next silver_hum", "note: The lights lead into Zaa'sh space."]}]},
					]}},
			{"zone": "Zaa'sh", "ring": 4, "name": "The glass graveyard", "hint": "Pass the keel's warden in the glass graveyard.",
				"event": {"title": "The glass graveyard",
					"text": "Shards of silver glass the size of ships turn slowly round a cage of light. The warden wakes as you come near, and sings one long note that rattles your hull.",
					"choices": [
						{"text": "Face the warden.", "outcomes": [{"text": "It sings again, and the note is a weapon.", "effects": ["fight: glass_warden"]}]},
						{"text": "Withdraw.", "outcomes": [{"text": "The warden lets you go. It isn't going anywhere.", "effects": ["nothing"]}]},
					]},
				"win": ["quest: next silver_hum", "note: The warden's song stops. Beyond it, the scope shows a shape in Terran space."]},
			{"zone": "Terran", "ring": 5, "name": "The sleeping keel", "hint": "Find the sleeping keel in Terran space and bring it home.",
				"event": {"title": "The sleeping keel",
					"text": "A seed-pod of silver glass longer than the Landing's bay, ribs of light under its skin, dark for longer than the zone has had a name. The Forgemaster: \"There she is. Bring her home. I will wake her.\"",
					"choices": [
						{"text": "Tether her and fold home with her.", "outcomes": [{"text": "She follows on the tether as if she knows the way.",
							"effects": ["quest: done silver_hum", "ship: seedship_hymn",
								"note: The Forgemaster refits her in the Shuttle Bay overnight. The Seedship Hymn is yours, with guns no store sells."]}]},
					]}},
		],
	},
}

# The ship chains that count toward the mystery chain.
const SHIP_CHAINS := ["missing_courier", "boarding_yard", "fallen_duelist", "convoy_home"]


static func title_of(id: String) -> String:
	return str(QUESTS.get(id, {}).get("title", id))


# The step a quest is on, or {} if it isn't under way (or has run out of steps).
static func step_of(id: String, active: Dictionary) -> Dictionary:
	if not active.has(id) or not QUESTS.has(id):
		return {}
	var steps: Array = QUESTS[id]["steps"]
	var n: int = int(active[id])
	return steps[n] if n >= 0 and n < steps.size() else {}


# A quest's step by number, or {} if there's no such step.
static func step_at(id: String, n: int) -> Dictionary:
	if not QUESTS.has(id):
		return {}
	var steps: Array = QUESTS[id]["steps"]
	return steps[n] if n >= 0 and n < steps.size() else {}


# Who the Journal names for a quest's title (scripts/datapad_bridge.gd), or [] if the title isn't a space quest.
static func giver_of(title: String) -> Array:
	for id in QUESTS:
		if str(QUESTS[id]["title"]) == title:
			return [str(QUESTS[id]["giver"]), "Spaceport"]
	return []

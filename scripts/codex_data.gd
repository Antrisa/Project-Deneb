extends RefCounted
# Lore codexes (10 Dec 2026, Zachary: "we need codexs for lore"), for Owen's Library Lore Compendium (his 8).
# Pages and logs that turn up while you work: breaking rock in the caverns and the Glare, inside caches, in fishing
# treasure, among Everlight's forage, and in the salvage of ships you beat. Each comes from one kind of place ("from"),
# a missing one at a time (main.gd _codex_chance). You keep them from the first find; the datapad's Lore page shows
# them once Owen has given you the Compendium. Owen writes at HALF and at all of them (main.gd _codex_found).
#
# Every title and line here is Claude's (polished 10 Dec), for Zachary to change as he likes. Datapad text: ASCII only.

const ORDER := ["weaver_hymn", "starborn_paper", "custodian_shard", "mother_drone", "navy_survey", "chitin_exodus",
	"rabble_ledger", "sea_below", "colony_log", "ward_lamps", "glare_warning", "storm_shepherd"]
const HALF := 6

const CODEXES := {
	"weaver_hymn": {"title": "A Hymn to the Sky-Weavers", "from": "space",
		"where": "In the salvage of a ship you beat",
		"text": "A Zaa'sh temple hymn, etched into a chip of hull plating: \"They wove the stars and did not stay. They left their thread in stone and light, that the faithful might follow it home.\" Beside the last line, someone has scratched a small, careful question mark."},
	"starborn_paper": {"title": "On the Starborn (a lecture, unfinished)", "from": "fishing",
		"where": "In a fishing treasure chest",
		"text": "A Terran scholar's notes, water-stained and much crossed out: \"The Zaa'sh say Sky-Weavers. We say Precursors. I have started saying Starborn. Every name assumes they were like us. But what if a mind could be the size of a nebula, and as patient as one? It could look straight at us, and we would never know.\""},
	"custodian_shard": {"title": "Survey Note: Singing Crystals", "from": "cavern",
		"where": "Breaking rock in the caverns",
		"text": "A Terran Navy surveyor's field note, in pencil: \"Third formation this week that hums when you stand close. Not piezoelectric; I checked twice. It goes quiet when you hold your breath, like it's waiting to hear what you'll say. Logging it as 'mineral anomaly'. I am not going to be the man who reported singing rocks.\""},
	"mother_drone": {"title": "Fragment: Tend the Small Worlds", "from": "glare",
		"where": "In a cache in the Glare",
		"text": "Light, trapped in a sliver of glass. When you hold it, words arrive that aren't really words: TEND THE SMALL WORLDS. A drone's last order, or a mother's. It feels familiar, the way a voice does from the next room."},
	"navy_survey": {"title": "Terran Navy Survey, Log 20", "from": "cavern",
		"where": "In a cache in the caverns",
		"text": "\"Day 41. The lower caverns run warmer than they should. Water somewhere below us, a lot of it. Lieutenant Achebe swears the walls moved between shifts; I've stopped arguing. We're leaving a cache every tenth level for whoever comes next. If anyone comes next.\""},
	"chitin_exodus": {"title": "The Crawlers Climb", "from": "cavern",
		"where": "Breaking rock in the caverns",
		"text": "A miner's scrawl on the back of a shift log: \"The bugs are all going up. Thousands of them, straight past the lamps, not even stopping to bite. Job says animals run from what they can feel coming. I asked him what they can feel. He didn't answer. He just went and checked his drill.\""},
	"rabble_ledger": {"title": "The Rabble's Ledger", "from": "space",
		"where": "In the salvage of a ship you beat",
		"text": "A page torn from a Chernobog quartermaster's book: columns of ships taken and crews ransomed, neat as a shop's accounts. In the margin, in a rougher hand: \"Ivan wants the moon. Says there's something under that station worth more than every hull we've ever stripped.\""},
	"sea_below": {"title": "Echoes from the Deep", "from": "fishing",
		"where": "In a fishing treasure chest",
		"text": "A waterproof sonar log, still sealed: \"Contact at four hundred metres, moving against the current. Big. Bigger than the sub. It circled us twice, slow, like it was taking a good look. Then it went down, and the readings went with it. Zaas, if you ever find this: you were right.\""},
	"colony_log": {"title": "The Settlers' First Night", "from": "everlight",
		"where": "Among Everlight's forage",
		"text": "A page from the colony ship's log: \"We came down where the light never moves. Ilvessa says we'll stop counting days and start counting lamps. The children aren't afraid of the forest. The adults are. Tomorrow we strip the hull to build the village, and call this home.\""},
	"ward_lamps": {"title": "Why the Ward-Lamps Burn", "from": "everlight",
		"where": "Among Everlight's forage",
		"text": "Carved into a strip of bark, in a child's careful letters: \"Keep the lamps lit along the paths and the dark keeps to the trees. The old one in the forest taught us. It is a stone that talks. It is sad, and it is kind.\""},
	"glare_warning": {"title": "A Warning, Scratched in Glass", "from": "glare",
		"where": "Breaking rock in the Glare",
		"text": "Words burned into sun-crystal, as if by a hand that could make light: \"I was made to keep a small world alive. I failed it. Now I make, and make, and everything I make is angry. Do not come further. Or come, and end it kindly.\""},
	"storm_shepherd": {"title": "The Shepherd's Watch", "from": "space",
		"where": "In the salvage of a ship you beat",
		"text": "A Collective weather buoy's last report, still looping: \"Storm persists. Storm persists. Anomaly at the eye: not moving with the wind. Anomaly is singing. Storm persists. Storm persists.\""},
}

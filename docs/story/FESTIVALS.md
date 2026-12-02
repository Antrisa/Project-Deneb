# Festivals

**Decided with Zachary, 29 Nov:** "do we need to do holidays" ... "yah like stardew where you cant enter whatever
sector they are taking part in before the festival starts." Landing Day is the first one built; the others in
[STORY_ARCS.md section 6](STORY_ARCS.md) are outlines that will use the same system. Each holiday is a gathering
scene plus one small activity.

Code: `scripts/festival_data.gd` (the data), `scripts/main.gd` (the festivals section), the scenes in
`scripts/story_scenes.gd`. Checked by `tests/check_heart_events.py` (spots, props, lines, scenes) and
`tests/check_mail.py` (the letters). None of this has been run in Godot yet.

## How a festival day works (Stardew's rules)

1. **The day before**, a letter comes (first year only; letters come once). On the day, the morning toast says
   what's on, and the station calendar shows it instead of the community dinner.
2. **Before it opens**, the festival's sector is shut. Everyone on the station is there setting up, out of
   sight, so shops elsewhere are unattended too. Every way in turns you back with a toast ("Landing Day: the
   Concourse is being decorated. It opens at 9:00 am."): the walkways from the Spaceport and the East Complex,
   the lifts up from Engineering and down from the Survey Level, and S.A.R.A.'s pad. Heart events and story
   scenes wait until the festival is done or missed.
3. **Walk in between opening and last entry** and it starts: the set dressing goes up, everyone is at their
   spot, and the arrival scene plays. **The clock stands still** while you're there.
4. **At the festival**, everyone has a line for the day (the first talk still counts for friendship). The
   shops off the sector are shut ("Everyone's out here"). There's one activity. Everyone stays at their spot
   until the main event, so right-click each of them to talk. **They are solid** (30 Nov, `0f12dfd`): you walk
   round them. Before that you could walk straight through the whole crowd (Zachary's playtest), because a
   resident placed for a scene didn't block their tile the way one in their daily routine does.
5. **Talk to the host** (or use the bell) and say you're ready: the main event plays. When it ends, the
   festival is over, the clock jumps to its end time and everyone goes home.
6. **Walking out early** (a walkway, a lift, S.A.R.A.) asks first: leaving ends the festival, and you arrive
   at its end time, as in Stardew.
7. **Not there by last entry**: it goes on without you and everyone goes back to their usual day.

## With two players (30 Nov, `0f12dfd`; 2 Dec, `0973301` and `8431e22`; not run in Godot)

From Zachary and Loki's playtest of Landing Day: "i rang the bell and did the soup, but loki did not get the
cutscene and had to ring the bell himself." And on 2 Dec: both players appeared in each other's scenes and
walked through each other, and the pot "wasn't really co-op".

- **The main event is one event for both players.** Whoever asks the host to start it (or uses the bell)
  starts it on both games. Each game plays its own copy of the scene as soon as any talk or menu open on that
  game is closed. The fishing derby starts for both the same way.
- **A scene is each player's own, as in Stardew** (2 Dec). Both players get the scene, each on their own game
  with only themselves in it: while a scene plays on your game you don't see your partner's figure, and they
  don't see yours. When it ends, both walk around the event.
- **The question tells you.** With your partner in the sector it adds "(This starts it for both of you.)".
  With your partner somewhere else: "(Your partner isn't here yet. Start now and it goes ahead without them.)"
- **A player who hasn't walked in when it starts has missed it**, as if last entry had passed: a toast says who
  started it, and on their game everyone goes back to their day.
- **Landing Day's pot is one pot** (2 Dec), by Stardew's luau rule. Every player at the festival has to put
  something in; if one hasn't, the pot comes out as if nothing was added. It's judged on the plainest thing
  anyone put in, and both players get the same result.
- **The Fishing Derby has one board** (2 Dec). The plate shows your partner's points under yours. When your
  time is up it says RODS UP, and your game waits up to 25 seconds for your partner's last fish. The results
  list both players and the four rivals, the same on both games. Each player is placed and paid on their own.
- **Still each player's own:** walking in and the arrival scene, and the talks.
- **The clock** is the host's, as on any day: it stands still for both while the host is at the festival, and
  jumps to the end time for both when the host's festival ends.
- Code: `main.gd _festival_main`, `festival_main_from`, `person_in_way`; `net.gd _fest_main`.

## Landing Day (Spring 20)

The anniversary of the day the refugee transport came down in the crater with its drive shot out, and S.A.R.A.
talked it in. About forty people, Saffi, Garrick and baby Kit among them. The first night Saffi made soup for
forty in Garrick's helmet (from [SAFFI.md](characters/SAFFI.md)).

- **Where and when:** the Concourse plaza round the fountain. Shut until 9:00 am; last entry 2:00 pm; ends at
  10:00 pm. Music: Echo Landing. Host: Saffi.
- **Set dressing:** the potluck table (the mess table), Saffi's helmet pot on a camp burner, the transport's
  bell on its stand (Garrick carries it down from Reception every year), and four moon banners at the plaza's
  corners. All block their tiles.
- **Everyone's spot:** Saffi and Jasper behind the table, Evarra at its end; Garrick and Kit by the bell; Pip
  and Nub by the fountain; Rusk with the drinks, Bram beside him; Tikka and Sesska under the banners Sesska wove;
  Maren, Owen and Quill on the west benches; Tobbin and Merrow by the table Tobbin built; Freya and Job, Zaas,
  Tar'Besh; Vzz'ket "not guarding" by the exits, Ix'ali beside him; Ooma by her shut kiosk on her market days;
  Artie, Stu, Eshu and Ana once they've arrived. S.A.R.A. talks from her plaza pad.
- **The activity: the pot.** Hold something to eat and use the pot to put it in (one thing each). How filling
  it is (its energy) decides how the pot comes out, and everyone who came gets friendship for it:

  | What you put in | The pot | Friendship with everyone |
  |---|---|---|
  | 140+ energy (cassoulet, bouillabaisse, boeuf bourguignon) | the best in years | +80 |
  | 80+ (stew, station breakfast, French onion soup, quiche...) | a great one | +50 |
  | 40+ (bread, mash, star-tomato soup, croissants...) | a good one | +30 |
  | anything else (a crop, a ration pack, a drink) | plain and honest | +10 |
  | nothing | Saffi: "Next year." | none |

  With two players it's one pot, judged on the plainest thing put in, and "nothing" if either of you at the
  festival hasn't added (see "With two players" above).

- **Arrival scene** (`landing_day_arrive`): Saffi meets you, tells the story of the helmet ("My good helmet,"
  says Garrick), and explains the pot and the bell. From your second year, a shorter hello.
- **Main event** (`landing_day_main`): the newest neighbour rings the bell three times (you; "you rang it last
  year" after that), Saffi's speech and S.A.R.A.'s "I opened the doors. I have not closed them since.", the
  tasting (one of five reactions), then the photo: everyone in three rows on the south side of the fountain, a
  maintenance drone, "Everybody say... Landing!" and a flash. Then it's ten at night.
- **Letters:** `landing_day` from Saffi on Spring 19 of the first year (the Concourse is shut until nine; bring
  one thing for the pot), and `landing_day_photo` the morning after (the photo is up on the board; two of
  Jasper's croissants).
- **Art:** the helmet pot (with steam) and the bell are Claude's stand-ins (`tools/dev/festival_art.py`); bunting
  and the framed photo are wanted. All on the Art Fix List.

## Adding the next festival

Add an entry to `FESTIVALS` in `scripts/festival_data.gd` (day, sector, hours, host, props, spots, lines) and its
two scenes to `scripts/story_scenes.gd`, then run `python3 tests/check_heart_events.py`. Main.gd needs nothing
new unless the activity is new (Landing Day's pot is the "pot" use; a new kind of prop needs a branch in
`_festival_use`).

## Testing

Ctrl+F2 (debug builds, 30 Nov; Zachary: "control f2 to reach next holiday"): sleeps through to the morning of the
next festival (`main.gd _debug_next_festival`); its letter turns up that morning, and its sector is shut as usual. Ctrl+F3 plays Refugee
Night now, and Ctrl+F5 repairs the hot springs (Merrow's plankton letter); plain F2 is still the hotel test kit.

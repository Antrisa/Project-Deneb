# Festivals

Players can attend ten dates a year. Winter 21 has two possible venues. Hotel Open Day
starts once S.A.R.A. has put the player in charge. The Merrow Line's Grand
Inspection still follows the hotel's first year of business. Only the official
weekend inspection can change accreditation or pay.

## What to bring

The middle column gives the opening and the **last entry**. Get inside before
the second time. The final column gives the time on the station clock when you
leave or finish. A talk with the host starts the closing scene only if you agree.

| Day and place | Entry window | Host and activity | End |
|---|---|---|---|
| Spring 20 · Concourse | 09:00–14:00 | Saffi. Hold one edible item for the helmet pot. | 22:00 |
| Spring 24 · Hotel | 10:00–15:00 | Evarra. Match a key, bedding and breakfast to three guest requests. | 18:00 |
| Summer 14 · Everlight Falls | 09:00–15:00 | Moro. Join the Fishing Derby by the stream bar. | 21:00 |
| Summer 22 · Observation Lounge | 18:00–21:00 | Tar'Besh. Invite someone to watch the shower with you and set a wish at the orrery. A partner or spouse has a different scene. | 23:00 |
| Summer 29 · Shuttle Bay | 10:00–15:00 | Ix'ali. Make a badge at the furnace, press and cooling bath. The pattern rotates every three years. | 19:00 |
| Autumn 21 · Mess Hall | 11:00–15:00 | Rusk. Enter a single portion of food and choose a garnish. Three judges have different tastes. | 19:00 |
| Autumn 25 · West Terminal | 09:00–14:00 | Sesska. Collect five stamps on a strip of cloth in any order. | 18:00 |
| Winter 21 · East Bathhouse or Observation Lounge | 16:00–20:20 | Job. Pick a seasoning for the gumbo. Repair the hot springs to meet at the bathhouse. Until then, watch the aurora upstairs. | 22:30 |
| Winter 26 · Mess Hall | 16:00–20:30 | Owen. Talk to the children and work out which name belongs on each parcel. | 22:50 |
| Winter 31 · Concourse | 18:00–22:00 | Quill. Light the three lamps in your own order and watch the fountain answer. | 23:50 |

The eight new dates allow spectators. Check the journal for your progress or
ask the host. Guests remember the activity through friendship. A full score
earns 30 points with the people attending, or 25 for making a wish plus 40
with your invited companion. A full score turns the event pennant gold on your calendar. At midsummer,
invite someone and set a wish to earn it. The pennant and wish belong to
your character and take no inventory space. Leaving before the closing scene gives no
activity bonus. Food that has already been served stays on the table.

## A festival day

1. The calendar and the morning announcement give the location. Invitations and follow-up mail arrive once per event. Activities and conversations can be repeated each year.
2. A morning venue closes for setup at dawn. Evening venues close 90 minutes before opening so daytime trips can continue. The people helping set up leave their usual posts. Other story scenes wait.
3. Walk inside during the entry window to join. The station clock stops. Walk around the guests and use the interact key or right-click a guest or activity. The first conversation of the day still earns the usual friendship.
4. Talk to the host to finish. The two original festivals also have a bell. To leave early, take a normal exit and confirm. If you miss last entry, the residents resume their schedules.

## With two players (30 Nov, `0f12dfd`; 2 Dec, `0973301` and `8431e22`)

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

The newer activities keep separate entries, choices and friendship for each
player. Ringing in a close waits for the other player's open dialogue to finish.
A player who stays away misses it. The first cook-off and Winter Lights were
tested on two Godot clients connected over loopback.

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

## Data and checks

The calendar, guest marks and props live in `scripts/festival_data.gd`.
`scripts/main.gd` runs the doors, clock, mail and shared start. The eight new
dates use `scripts/holiday_scenes.gd` for the script and `scripts/holiday_play.gd`
for the activities. `tools/dev/holiday_art.py` rebuilds their pixel props.

Run `python tests/check_heart_events.py` and `python tests/check_mail.py` for
the script and letter checks. After a Godot import, run
`godot --headless --script res://tests/holiday_test.gd`. It uses a disposable
save and checks two years of arrivals and closings, both winter venues,
keyboard and mouse access, repeat rewards, locked doors, retries and exits.

Ctrl+F2 (debug builds, 30 Nov; Zachary: "control f2 to reach next holiday"): sleeps through to the morning of the
next festival (`main.gd _debug_next_festival`); its letter turns up that morning, and its sector is shut as usual. Ctrl+F3 plays Refugee
Night now, and Ctrl+F5 repairs the hot springs (Merrow's plankton letter); plain F2 is still the hotel test kit.

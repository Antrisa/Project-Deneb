# Station residents' days out at Everlight Falls

Added 11 Dec. Z asked for days off at Everlight in the style of Ginger Island. Before this, only Artie (Fridays) and Zaas (Sundays) ever went, on fixed trips.

## What happens

- **When:** once the Warden has gone home (story flag `warden_home`), the same point at which Artie's and Zaas's trips and the villagers' shuttle days begin.
- **Who:** each day, every resident who has that day off (`NpcData.DAYS_OFF`) has a 50% chance to go. At most 3 go on one day. The roll is seeded by the day number, so a reload or a co-op partner sees the same people.
- **Never:** on a festival day; before a newcomer has settled in; once married (a spouse keeps their own married days); Ooma; anyone already away that day (Artie's Fridays, Zaas's Sundays).
- **Their day:**
  - They start walking to Gate 2 at 07:30. Residents with an early morning stop fit it in before the walk.
  - At 09:00 they are on Everlight's apron. They spend the morning at a favourite spot and have lunch at Moro's stream bar at 12:30.
  - The afternoon and late afternoon go to two more favourite spots.
  - Supper at 18:30 is at the campfire's two spare seats, or on the green when those are taken.
  - They head for the apron at 20:30. They land at Gate 2 at 21:00 and walk home at 21:05. The longest walk takes about 80 game minutes, so visitors with an early bedtime can stay up until 22:30.
- **Favourites** (`TidelightVisits.FAVOURITES`): Tobbin and Job go to Okko's saw shed, Rusk to someone else's bar, and Evarra to the allotments. Tar'Besh, Tikka, Freya and Garrick go to the old beacon, Sesska to Flower Hill, and so on.
- **Talk:** while they're at Everlight on a day out, each has two lines of their own (`TidelightVisits.TALK`), mixed with the existing Everlight area talk.

## Where the code is

- `scripts/tidelight_visits.gd` holds who goes, what their day is, the favourites and the lines. It names spots, never tiles.
- `scripts/main.gd` `_day_schedule` → `tidelight_visitors()` / `_can_visit_tidelight()` / `_base_day()`. The talk hook is in `_next_repeat`.
- `tools/everlight.py` `VISIT_SPOTS` holds the only tile coordinates. The build snaps each spot to the nearest open tile after the villagers have taken their own stops. It writes them to `MapData.TIDELIGHT["visits"]` through `tools/build.py`.
- `tests/tidelight_visits_test.gd` checks every spot, then walks the busiest day of four weeks.

## For the Everlight map redo: names to keep

The redo only has to keep these spot names in `tools/everlight.py` `VISIT_SPOTS` and move their tiles. Each spot needs one place per visitor who might share it.

| Spot | Area | What it is | Places |
|---|---|---|---|
| `apron` | tidelight | the shuttle apron, where they wait (required: with no apron, nobody visits) | 4 |
| `stream_bar` | tidelight | in front of Moro's stream bar (lunch) | 4 |
| `stream_bank` | tidelight | the stream's banks, away from Moro's and Tav'rin's fishing spots | 4 |
| `green` | tidelight | the village green (supper when the fire is full) | 4 |
| `fire` | tidelight | the campfire's seats that no villager uses (from `FIRE_SEATS`) | 2 |
| `stall` | tidelight | browsing at Corvin's stall | 3 |
| `saw_shed` | tidelight | watching at Okko's saw shed | 2 |
| `allotments` | tidelight | the community gardens | 3 |
| `cedar_rise` | tidelight | up on Cedar Rise | 3 |
| `beacon` | tidelight | the old Collective beacon (distress mast) | 2 |
| `meadow` | tidelight | the meadows south of the village | 4 |
| `lake_shore` | upperlake | the Upper Lake shore | 3 |
| `flower_hill` | upperlake | Flower Hill | 3 |

Also keep for this feature:

- The area keys `tidelight` and `upperlake`.
- `FIRE_SEATS` with two seats spare after the seven villagers (Artie uses the north log's middle seat on Fridays).

If a spot is dropped or its tile turns solid, the game copes. A place within 4 tiles moves to the nearest open tile. A spot that has gone is skipped for the next favourite or the fallback list. But `tests/tidelight_visits_test.gd` fails and names it, so rerun the build and the test after the redo.

The station side (Gate 2 places, `TidelightVisits.GATE`, in the Spaceport District) is in the script, since the station map isn't part of the redo.

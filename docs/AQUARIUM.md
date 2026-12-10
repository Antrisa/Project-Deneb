# The aquarium wall (10 Dec 2026)

Zachary: "an aquarium somewhere to donate fish and see em swimming like in a wall". He chose the museum's north wall.

- **Where:** two long tanks set into the museum's north wall, either side of the flower bed (tiles 12-29 and 36-53,
  rows 4-5), with an **Aquarium panel** at the inner end of each (tiles 30 and 35). `tools/survey.py`, mirrored by
  hand in `scripts/map_data.gd` (the map wasn't rebuilt).
- **Which tank:** the west tank holds the station's fish (ponds, the underground lake), the east tank Everlight's
  (streams, the Upper Lake): the first water a fish bites in (`main.gd aquarium_tank_of`). 20 kinds: 12 west, 8 east.
- **Giving fish:** look at a panel or the glass. The camera pulls back to both tanks and a datapad tray shows the
  fish in your bag that aren't in yet; click one and it's let go (`scripts/aquarium_donate.gd`). One of each kind,
  and a fish given stays in the tank.
- **Swimming** (`scripts/aquarium.gd`): each fish swims back and forth at its own depth and speed, bobs, pauses and
  turns at the glass. Crayfish, king crab and sculpin crawl on the sand; the eel wiggles; ghost koi, duskfin,
  lantern-eel and glow tetra glow at night (20:00-06:00). Bubbles rise and the glass has a glint.
- **Thanks** (`main.gd _aquarium_thanks`, letters in `mail_data.gd`): 5 kinds 250 Scrip and 10 glow bait; 10 kinds
  500 Scrip and a Fish tank for your rooms; 15 kinds 750 Scrip and 20 glow bait; all 20, 2500 Scrip.
- **Hotel:** the museum's "station fun" line now counts fish as well as relics (0.01 each, still up to 0.15).
- **Saved** under `[museum] aquarium` and `aquarium_thanked`; shared in co-op like the museum (`net.gd VALUES`).
- **Art:** placeholders. The tank is `art/lunar/aquarium_tank.png` (432 x 96, as tall as the wall), drawn by
  `tools/dev/aquarium/tank_art.py`; the fish are their item icons, turned level. To redraw in the ChatGPT art pass:
  the tank (housing, water, sand and weed, no fish) and, if wanted, side-on swimming sprites for each fish.
- **Test:** `tests/aquarium_test.gd`.

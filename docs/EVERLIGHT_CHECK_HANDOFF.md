# Echo Landing: check and fix Everlight Falls (handoff, 13 Dec 2026)

For a new Codex chat working on `antrisa/project-deneb`. Push straight to the `art24` branch: no pull requests and no new branches. Before every push, fetch `art24` and merge it in.

Everlight Falls is the green world past the storm. Its map key is still `tidelight`. Its sectors, from west to east, are:

**the Glare** (dungeon, `tools/sunward.py`) ← **Sunward Road** (`sunward`) ← **the village** (`tidelight`) → **Timber Reach** → **Nightfall** (+ deep sectors, the Warden)

**Upper Lake** sits above the falls.

The map was redrawn on 11 Dec. Zachary picked layout option B, "Where the Waters Meet": the falls' stream and an east stream meet below the square, and the joined river runs **south**. After that came the village dressing, Moro's tiki bar and the Sunward Road. Treat this pass as: walk every sector, then find and fix what's broken, misplaced or unfinished.

## How Everlight is made

- The sector pictures are painted by Python, deterministically, in `tools/dev/everlight/`.
  - `sec_village_b.py` paints the village. It reads `tools/dev/everlight_redo/village_b.py` through `plan_kit.Plan.hires`.
  - The other sectors are `sec_sunward.py`, `sec_timber.py`, `sec_nightfall.py`, `sec_nightdeep.py`, `sec_upperlake.py` and `sec_warden.py`.
  - `tiki_bar.py` paints Moro's bar, and `sun_ground.py` recolours the scorched, glass and sun-rock ground.
  - These write `out/everlight_*` files.
- Rebuild flow:
  1. Run `sec_*.py`.
  2. Run `install.py`. It skips sectors that aren't in `out/`.
  3. Run `interiors.py` to place the door spots.
  4. Run `install.py` again.
  5. `git checkout art/lunar/floor_el_*`, `walls_el_*_top` and `bed_cabin*`, because interiors.py repaints those with small pixel drift.

  Map changes also reshuffle tree spots in other sectors (they share one random generator). Check the whole world after a change, not just the sector you touched.
- Game data comes from `tools/everlight.py` and `tools/sunward.py`, through `python3 tools/build.py .`, which writes `scripts/map_data.gd`.
  - build.py takes about 7 to 9 minutes and needs scipy.
  - It also rewrites hundreds of art PNGs and adds audio files. Run it in a scratch copy (`git archive`) and copy back only your `map_data.gd` hunks.
- Logic lives in `scripts/main.gd` (EVERLIGHT_OUTDOORS, lamp_hop, _open_spots), `scripts/tidelight_visits.gd` and `scripts/roadblock.gd`.

## Must keep

- The residents' visit spot **names** (`tools/everlight.py` VISIT_SPOTS → `MapData.TIDELIGHT["visits"]`; docs/TIDELIGHT_VISITS.md).
- FIRE_SEATS round the campfire, with 2 spare.
- The Nightfall roadblocks (clearable thickets and boulder piles) and the ward-lamp watch (Tav'rin and Garo).
- The Glare waystone in the Sunward Road (`MapData.SUNWARD` gate_area).
- The landing spot LANDING (71, 66).
- The derby on the bar deck.
- Moro behind his tiki bar at BAR (52, 47).
- Bridges as wide as the roads (3 tiles).
- Zachary's taste:
  - natural layouts, no grid-like straight edges;
  - dense village dressing like Pelican Town: a kerbed square with lamps, an octagon centrepiece (no circles), flower beds, hedges, benches, crates, path edging and trees round homes;
  - never trace Stardew art.

## What to check (walk it in game, and with scripts)

1. **Paths:** `python3 tests/check_everlight_paths.py`. It passes on art24 as of 13 Dec. Also walk it yourself: check that nothing blocks a road, that you can't walk onto water or roofs, and that no spot leaves you stuck.
2. **Placement:**
   - Props, trees and NPC stops must not stand on the hidden tile just north of a wall (walls draw a tile taller; see main.gd `_open_spots`).
   - Nothing may float over water or sit half inside a building.
   - Bushes and boulders in Everlight **don't block** you yet (an open item from the 11 Dec audit): decide whether they should.
3. **Schedules:**
   - Villagers' and visiting station residents' stops must be walkable on the **new** map.
   - Some station-resident Everlight stops in `tools/build.py` (around the "Station residents who visit Everlight Falls" block) are raw coordinates written before the 11 Dec redo. Check each one, or move it onto VISIT_SPOTS names.
   - Run `tests/tidelight_visits_test.gd` and `tests/everlight_evening_test.gd`.
4. **Doors and interiors:** every building door leads in and back out to its doorstep, and the door spots line up with the painted doors.
5. **Unfinished:**
   - The **Falls farm**, above the falls next to Upper Lake, was never built: the trail at (10-11, 0) dead-ends.
   - Zachary also wanted a Tidelight farm (all-season and twilight crops, the waterfall).
   - Ask him before you build either.
6. **Other tests:**
   - `tests/roadblock_test.gd` and `tests/glare_blaster_spots_test.gd`, and any other `tests/*_test.gd` that touches Everlight.
   - Always run Godot with a timeout. Run `godot --headless --import` first after art changes.
   - `tests/heart_events_test.gd` takes about 20 minutes.
7. **Art:** the round-2 art redo replaced many textures. `art/lunar/tidelight/*.png` isn't used by the painted maps. Check that the painted sectors still look right next to the new props and icons, and tell Zachary about anything that clashes.

Report what you found and fixed to Zachary, with in-game screenshots. Use xvfb-run with `--rendering-driver opengl3`, and hide `scene.title` and `scene.creator` in the screenshot script. Never commit Godot's generated `.import` and `.uid` files.

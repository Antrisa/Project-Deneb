# Echo Station deck

## Drawing and rebuilding

The concourse spans a stepped pressure shell around the fountain. Keep changes to the profile, shoulders and door landings in `tools/station_layout.py`. The mirror of a quadrant describes the outer hull in whole tiles. The two lift approaches and two transfer corridors interrupt the rail. Leave the full width of these openings clear.

* `tools/concourse.py` uses these blocks to lay out the collision grid, district connections, places of interest and walkable lanes. The visitor side of each entrance needs a clear landing. Fourteen main doors face south. The two recessed side doors belong to Rusk and Bram.
* `tools/bake_floor.py` uses the same layout for the deck and walls. `tools/station_edges.py` paints the tile boundaries, spring banks and shadows. The visible rail is part of the walls. The ground behind it comes from `scripts/lunar_surface.gd`.
* Export all 46 entrance strips and the 16 concourse roof overlays with the [Aseprite workflow](../artwork/README.md#station) before rebuilding their walls. `python tools/dev/station_blocks.py` then composes each building on its rectangle in `tools/station_layout.py` (`PLANS`: the body first, then an optional one-storey annex). Change a building's size there, not in the picture. Use `python tools/dev/station_fronts.py` from the project root for the floor symbols. Both baths use the same atlas. The strip beside each facade holds the moving leaves used by `scripts/lunar_portal.gd`. Keep the threshold, pointer target and sliding panels aligned.
* If you change the layout, regenerate the map and baked floors with `python tools/build.py .` in a disposable checkout. This tool rebuilds other parts of the game as well. Review the output and bring over the relevant floor, walls, masks and map data together. Import the changed assets in Godot before running tests.

## Public decks

`tools/station_districts.py` draws the stepped pressure shells, walls, windows, service bays, decking and water masks. `tools/station_rooms.py` moves the matching fixtures, interaction points, warp targets and resident stops. `tools/build.py` assembles these after the room definitions and before writing the schedules and map. Regenerate from the root of a disposable copy with the following commands. The game loads the checked-in pictures directly.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_station.lua
aseprite --batch --noinapp --script tools/dev/aseprite/export_surfaces.lua
python tools/dev/station_blocks.py
python tools/dev/station_fronts.py
python tools/build.py .
```

The 13 inset decks are Agri, East, Spaceport, Survey, Engineering, the hotel, shuttle bay, observation lounge, museum, Sanctum, bathhouse, common room and mess hall. Their wall caps sit within their structural footprint. The mine head uses an extension of the rock bake for rails and girders. Keep its original collision rules. On the concourse leave a spare row for the projecting roof edges.

* On Agri the field walk runs between the two porches. Storage opens from the workshop or the west edge of the field. Keep the bulkhead between the workshop and Home 2 closed. Storage and the spring pools each have two repair locks.
* On Survey the projector stays on the chart. The two viewing windows flank the lounge. The museum opens west of the projector. The lab shutter stays closed.
* In East the eight residence doors open south. Each bathhouse door has its own return point. Keep the two exits in the same order as their outside entrances.
* The restored shipwright’s suite contains a workbench, logbooks and hull plans. Its lock follows the Forgemaster’s gantry repair. The hotel keeps its two guest building zones and its original east wing unlock.

## Pressure walls

Keep the façade and both wall layers together when rebuilding. On the concourse, `fit_returns` follows the sill to the next corner and `reserve_fronts` clears the entrance silhouette from the overhead layer. Pass the current entrance table to `bake_walls` as `tools/build.py` does. A change to the origin or scale in `LunarPortal` also needs a matching change in the bake.

On the other decks, `Deck.return_wall` fits a solid panel to a run of roof tiles. The base is the first row below the panel. Use one tile for a light post, two for an intake and three or more for windows. The optional `view` is the starting horizontal pixel in the lunar panorama. The surface test checks the full closed shutter and frame against the overhead layer at every entrance.

Export the [wall drawings](../artwork/README.md#pressure-walls) before rebuilding. Both the concourse and the other public decks use `tools/dev/wall_panels.py` to fit courses between the returns. `Deck.finish` picks the materials for the room. Skylights and air units find the nearest open stretch of roof through `Deck.seat`, and are left out if there is none. Large hatches need two complete roof rows clear of the bulkhead, rail and moving door. For a new deck, reserve that space in `Deck.repack` before letting the renderer choose a hatch.

The walk grid supplies the wall edges. Keep it connected when joining floors at different levels. A small island of wall behind a chair or an equipment cabinet will still catch a player. The surface test checks the whole set of public decks for these stubs.

## Paving

Export the [surface drawings](../artwork/README.md#moon-base-surfaces) before rebuilding. Each new floor material repeats at a pitch of 192 native pixels. `tools/bake_floor.py` registers the fields to the same origin, including where the bake splits a large deck into strips. The borders follow the neighbouring tiles. Carpeting, grates and the main walking surfaces each have a distinct seam.

Use `Deck.cover` in `tools/station_districts.py` to continue an existing material across adjacent tiles without changing their gameplay codes. List the old kinds it may cover. The same plan drives `FLOOR_CONTACTS` for footsteps. The hotel pool at (60, 21.5) and its water in `scripts/area.gd` share a centre. Keep this aligned with the shallow water cells.

`station_edges.flagstones` cuts the marble texture into staggered courses for both walks and crossings. Pick the colour by district and keep joints aligned across the two kinds. The carpet fields use the plain weave between embroidered threads. Keep decorative paint off the floor and the wall layer over it. Run `tests/check_station_surfaces.py` and `footstep_test` after a bake to check the finished walks, door landings, water and sound changes.

## Lunar ground

Export the [surface drawings](../artwork/README.md#moon-base-surfaces) whenever you change the rock, dust or crater art. Leave the area outside the hull transparent in the floor bake. `scripts/lunar_ground.gd` places one ground layer under the chunks of each habitat. `scripts/lunar_surface.gd` uses the deck name to scatter craters and keep both players' views in sync without consuming the gameplay random stream. The pressure rim casts a shadow using the visible wall texture. The observation windows keep their own changing skies. Caves and the Everlight maps keep their local backgrounds.

## Doors and saves

South-facing fronts carry their names on the building. Side entrances and north-facing exits use a floor emblem two tiles into the room. `scripts/lunar_marker.gd` selects one of the twelve symbols in `art/lunar/course_inlays.png`. Step onto the emblem or its landing to see the destination and any lock in the location readout. Stepping away restores the district name. Right-click the opening or emblem, or stand on the emblem and press Enter. Leave both the symbol and its approach clear when placing furniture. Forty-eight public doorways use 46 image strips, with one pair of shared strips at the baths.

`scripts/station_refit.gd` reads the previous lock addresses and migrates saved placements once, before spawning furnishings. Version 2 closes the footprint of the transfer posts and two recessed side doors. Version 3 moves the public fixtures that obscured shop windows, controls and furniture. Version 4 clears the mess hall shortcut. Two versions of the deck used version 5. One changed the concourse buildings and street props. The other moved furniture in the public decks and the interiors listed in `REFURNISHED`. Version 6 checks placements from either layout against the combined deck and runs once. Version 7 moves the community sofas and a signpost by the Armoury. Version 8 sets the East homes' furniture against their walls and moves fixtures in the washrooms, Sesska's shop, bar, common room and lounge. Keep both sets of old saves in regression tests.

Earlier saves keep furniture wherever the entire footprint still fits. For a displaced item the game checks reachable space in the same area, avoiding protected landings, planted ground and sealed rooms. Chest contents and active jobs move with their owner. If there is no room anywhere on the deck the item, contents and any paid batch return to the bag. The first load displays a notice for changed placements. The next normal save records the layout version.

## Room interiors

The [room sources](../artwork/README.md#room-interiors) cover 35 interiors, including all ten layouts of the two player apartments. `tools/dev/interiors.py` chooses the wall finish and floor for each room. Timber continues under the seats so players can choose their own rugs. The positions of permanent fixtures keep wall lamps and art clear of furniture, doorways and corners. Reserve the exterior face for the pressure frame. Both posts must stay clear of the moving shutter. The paper mask ends at the interior walls. After moving a cabinet, picture or lamp, bring over the matching wallmap PNGs for all affected layouts. The interior check rebuilds all ten wallpaper masks and compares each pixel to the checked-in version.

Export the changed plates, then run `python tools/build.py .` in a disposable checkout. Review the matching `floor_`, `walls_`, `walls_*_top` and `wallmap_` images. Updated Gloak strips and floor tiles load directly. Run `python tests/check_interiors.py` and `python tests/check_wallpaper.py` in the game checkout. After the Godot import, test swapping wallpaper with a partner and check both players' inventories.

## Furniture

For a tile move, change the room layout or use `align_fixtures` in `tools/station_rooms.py` so collision and interactions follow the new base. Add any interior that gains a blocked tile to the next save migration. For a small adjustment to the artwork, `fit_art` sets the sprite offset in 24-pixel tile coordinates before the floor shadows and wall fittings are baked. `flush_kitchen` in `tools/residences.py` handles adjoining counters, ranges and refrigerators, including mirrored kitchens.

## Routes

The station is a four-direction grid. `scripts/deck_walk.gd` builds a candidate for a resident trip on the concourse or a public deck listed in `INSET_DECKS`. It favors the middle of a street, then checks for pairs of clear straight runs. The game rechecks each proposed footstep against the live room. A festival, placed object or other obstruction can cause the regular path search to take over. Scripted trips with a zero walker ID use the regular search. Residents go round fixed chairs and benches (`_seat_tiles` in `main.gd`) and only step on the one they are heading for. Changes to a locked threshold also need a migration in the save loader.

## Checks

Run `python tests/check_station_surfaces.py` and `python tests/check_terrain_tiles.py`. The station check compares the visible parts of doors and fixtures across animation frames. It covers foreground walls, the approaches to sliding doors, all 35 interiors and each spouse's room. Under Godot, run each of the following with `godot --headless --script res://tests/NAME.gd` in a test profile.

* `python tests/coop/run_pair.py station --godot godot` takes both players through each public entrance with the other watching. It checks for the lunar surface on both sides of the door, the eight frames in the hotel water loop and the status lights, including the second apartment. Seeing another player leave moves the sliding panels without changing the observer's collision. Both players also cross the aisles at Survey, the laundry, the East garden and Engineering stores in opposite directions. Both players read and close the nine directory signs.
* `python tests/coop/run_pair.py seats --godot godot` sits both players down together at all thirteen tall tables. Each player tries both seats. The player and the remote avatar should face the table, then step back onto the floor.
* `python tests/coop/run_pair.py wallpaper --godot godot` hangs, swaps and removes paper in both flats at once. The players then share a home, update separate rooms, try to take the same roll and go to bed with a reply on the way. Check the saved rooms and both inventories the following morning.
* `station_porch_test` walks the shortcuts and East pools. It checks moving shutters, mouse targets, keyboard prompts, locks and return points for all 48 public doors.
* `station_refit_test` loads an older layout with stocked storage, a running furnace and a hive. It checks the old locks, protects multi-tile transfers and reloads the result. It also checks old placements behind a side door, on the mess hall terrace and under relocated furniture in the lounge, both apartments, fabrication shop and Agri workshop. The workshop aisle must stay clear and the bench must open Crafting.
* `deck_access_test` checks closed rooms, applies repairs and walks the connected floor using the player footprint. It checks interactions and sits down and stands up at each seat on the public decks and in the 35 interiors. The private rooms use the normal friendship unlock and all apartment layouts share their original porch.
* `hotel_capacity_test` builds and operates both guest wings. `holiday_test` covers the seasonal gatherings.
* `station_routes_test` checks all ordered pairs of the 20 concourse stops, blocked paths and older locks.
* `concourse_test` and `resident_routes_test` exercise the wider schedule and room connections.

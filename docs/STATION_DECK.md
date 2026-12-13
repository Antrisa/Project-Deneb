# Echo Station deck

## Drawing and rebuilding

The concourse spans a stepped pressure shell around the fountain. Keep changes to the profile, shoulders and door landings in `tools/station_layout.py`. The mirror of a quadrant describes the outer hull in whole tiles. The two lift approaches and two transfer corridors interrupt the rail. Leave the full width of these openings clear.

* `tools/concourse.py` uses these blocks to lay out the collision grid, district connections, places of interest and walkable lanes. The visitor side of each entrance needs a clear landing. Fourteen main doors face south. The two recessed side doors belong to Rusk and Bram.
* `tools/bake_floor.py` uses the same layout for the deck and walls. `tools/station_edges.py` paints the tile boundaries, spring banks and shadows. The visible rail is part of the walls. Space behind it comes from `scripts/lunar_ground.gd`.
* Run `python tools/dev/station_fronts.py` from the project root to rebuild the sliding doors and their frame artwork. Both baths use the same atlas. The strip beside each facade holds the moving leaves used by `scripts/lunar_portal.gd`. Keep the threshold, pointer target and sliding panels aligned.
* If you change the layout, regenerate the map and baked floors with `python tools/build.py` in a disposable checkout. This tool rebuilds other parts of the game as well. Review the output and bring over the relevant floor, walls, masks and map data together. Import the changed assets in Godot before running tests.

## Routes

The station is a four-direction grid. `scripts/deck_walk.gd` builds a candidate for a resident trip on the main deck. It favors the middle of a street, then checks for pairs of clear straight runs. The game rechecks each proposed footstep against the live room. A festival, placed object or other obstruction can cause the regular path search to take over. Scripted trips with a zero walker ID use the regular search. Changes to a locked threshold also need a migration in the save loader.

## Checks

Run `python tests/check_station_surfaces.py` and `python tests/check_terrain_tiles.py`. Under Godot, run each of the following with `godot --headless --script res://tests/NAME.gd` in a test profile.

* `station_porch_test` walks the short passages, checks the East pools and exercises the station doors.
* `station_routes_test` checks all ordered pairs of the 20 concourse stops, blocked paths and older locks.
* `concourse_test` and `resident_routes_test` exercise the wider schedule and room connections.

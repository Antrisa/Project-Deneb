# Echo Landing fleet

Open the ship ID in `artwork/ships` with Aseprite. The first two frames are the hull and the cutaway. The eight culture ships also have two Chernobog frames. Their deck geometry matches the normal ship. The Seedship Hymn sets the style for the angled plates, beveled edges and inset glass. Its wing contours have been cleaned up. The starter uses the prologue colors from `art/ships/needle/needle_intact.png`.

Keep the top rim layer separate. Godot paints it over the weapon sprites and draws working doors in the gaps. Edit matching cels on each frame if the hull changes. The Shuttle Bay uses a separate four-frame document named `shuttle_bay.aseprite` to keep the station footprint fixed. Update it when the starter changes.

The room rectangles, doors, airlocks and weapon mounts live in `scripts/ship_data.gd`. Each 24-unit cell takes 48 pixels in the artwork. Four 24-pixel floor tiles fit inside. `ShipData.console_mount()` chooses the wall and operator tile. The `fixture` and `desk` coordinates are floor tile indices. Multiply them by 24 to get the upper-left corner in Aseprite. Draw the back of the console flush against the wall on `side`, with its keys facing the `desk`. In a four-way room the compact controls fit on the upper left jamb. Keep the hatch opening clear. `ShipBattle._station_spot()` offsets the operator toward the controls. Artwork faces right and the enemy view mirrors it. The covered fighter uses a 480 × 336 canvas. Its nine-room layout is centered one cell lower to leave space for the main wings and separate stabilizers.

The Pirate Stronghold and the Nest have single-frame cutaway documents. Their lower layer includes the asteroid and floor. The upper layer holds the four wall controls. Their export writes only `interior.png`, preserving the rock, gun covers and breakup pieces.

## Export and check

Run these commands from the project root. Use Aseprite 1.3 and Godot 4.6.1 or 4.8. Supply the paths to the executables if needed.

```sh
aseprite -b --script tools/dev/ship_art/export_fleet.lua
godot --headless --editor --import --quit
godot --headless --script res://tests/ship_decks_test.gd
python tests/coop/run_pair.py fleet --godot godot
```

For one ship, put `--script-param id=starter` before `--script`. Use `id=shuttle_bay` to export the repair strip. The exporter rebuilds deck frames, breakup pieces and emergency-jump damage. The older Python generators in this directory describe the earlier hull shapes and will overwrite current exports.

The deck test checks that hull pixels join along shared edges. It also checks room occupancy, both directions of every room route, ordinary doors, airlocks, mounts and a pilot walking the playable decks. It sends friendly and enemy NPCs to the controls, checks their work poses and tests crew handovers. The co-op test starts two local games with temporary profiles. Host and guest swap the fighter and check pilot movement, the partner gunner’s console position, door state and repair of the shields against a captured Terran patrol.

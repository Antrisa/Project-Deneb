# Resident animation

The walking cast uses 16 × 32 pixel designs. Each 24 × 40 cell has a transparent four-pixel margin on all sides so a reaching hand, raised tool or swinging boot can cross the original design boundary. The renderer draws one texture pixel per world pixel. It uses each controller’s current walk texture to choose the corresponding character or outfit.

## Editing the source

Each file under `rig/` holds an independent palette and four directional sets of four walk poses. An art layer starts with its top row number, followed by rows of swatch IDs. A dot is transparent. Change the ink and masks here to adjust an individual look. `eyes.json` records the eye line and eye columns for the front and right-facing rigs. Left-facing poses mirror the right view.

People share one base face. Seen from the front it is eight pixels wide on columns 4 to 11: a lash row, two rows of eyes on columns 5, 6, 9 and 10, one full cheek row, a jaw that comes in by one pixel and a short neck. From the side it is flat, with no nose: the eye is on columns 10 and 11, one pixel of skin is in front of it and the outline is on column 13. Adults have their eyes on rows 12 and 13, children on 15 and 16. Hair, ears, caps, glasses, beards and scars go on top of that base. The lizard folk add a two-pixel muzzle and nostrils. The fox folk, the tentacle-bearded folk and the player's pilot keep their own drawing around the same eye size and jaw line. The frog folk are drawn in true profile, with one raised eye and a blunt snout. Start a new resident from this base.

- `gait.cjs` plays the four drawn poses in each rig: contact, stand, contact, stand. Boots stay on the ground line and the free foot lifts one pixel. To change a stride, edit the leg layers in `rig/`. Stu has an extra luggage pass.
- `body.cjs` contains seat registrations, breathing, eyelids, sleeves and grip placement.
- `gestures.cjs` handles resting gestures, waving, conversations and meals.
- `work.cjs`, `shifts.cjs` and `props.cjs` draw actions and tools.
- `motions.cjs` lists daily activities, aliases for existing controller clips, and the duration of each pose in milliseconds.
- `scene_catalog.cjs` assigns each story gesture and carried object to the appropriate residents. `scene_poses.cjs` poses their regular rigs. The extra props are in `scene_props.cjs`. Reuse a daily activity by its name when the pose already exists.
- `scene_bake.cjs` packs the extra poses, carrying cycles and paper lantern hand positions. The story sheet loads when the resident first needs it.
- `scripts/station_motion.gd` handles playback, clothing changes and the final approach to a work surface. `WORK_OFFSETS` registers poses behind existing counters and awnings. The schedule, collision tile and sort pivot stay with the resident.

## Rebuilding and checking

Run these commands from the project root with Node.js 18 or later. The generator needs no third-party packages.

```sh
node tools/station_motion/qc.cjs
node tools/station_motion/motion-check.cjs
node tools/station_motion/scene-check.cjs
node tools/station_motion/bake.cjs
godot --headless --import
godot --headless --script res://tests/station_motion_test.gd
godot --headless --script res://tests/scene_motion_test.gd
godot --headless --script res://tests/resident_roster_integration.gd
godot --headless --script res://tests/paper_lanterns_test.gd
godot --headless --fixed-fps 30 --script res://tests/heart_events_test.gd
godot --headless --script res://tests/station_traffic_test.gd
godot --headless --script res://tests/resident_routes_test.gd
```

The bake writes 60 daily sheets under `art/station_motion/`, 50 story sheets under `art/scene_motion/` and the generated lookup table `scripts/station_motion_data.gd`. To compare a candidate against the current game, pass an output directory and an optional manifest path as arguments to `bake.cjs`. Direct edits to the baked PNGs or lookup table will be replaced on the next bake.

## Atlas layout

Coordinates are zero-based. Each sheet has 24 columns. Directions 0–3 are front, back, left and right, matching the game. Rows 0–3 contain one walk cycle per direction. Stu’s additional rows 4–7 carry luggage. Unused cells to the right are empty.

In the generated lookup, `cells` counts the drawn samples per step and `step` gives the distance in world pixels per step. Both arrays use vertical then horizontal order. Each cycle is four drawings, one per quarter of the distance. Pip and the adults cover 32 pixels in one cycle, matching the player's six pose changes per second. Kit, Nub and the Arachnay cover 24 pixels. A turn keeps the current beat. Everyone walks at 48 pixels per second.

At a shared exit, residents finish their previous activity until they can walk through with space between them. A short pause at a merge uses a standing pose and advances no walk frames. The player can still walk through an aisle.

For other actions the row is `first + 2 × action_index + seated`. The column is `6 × direction + pose`. The standing foot reference is (12, 36). A seated drawing registers (12, 4 + hip) against the actual chair slot. Breathing and blinking reuse the six idle poses in a timed sequence.

## Scenes and conversations

The same renderer stays visible during dialogue, scripted walks, special gestures, sleep and festivals. The game still uses each resident’s scene controller for timing, outfits, routes and seats. A scripted speaker keeps the director’s facing. A standing resident in a normal chat turns to the player. A seated speaker keeps the seat’s facing.

`SCENES[outfit].poses` stores the standing row for each cue. The following row is seated. Both use the same six columns per facing as the daily activities. Each entry in `walking` uses four columns per facing on a single row. A walk with a prop uses the same distance counter as an empty-handed walk. If a pose plays once, the controller’s duration determines how long to perform it.

The paired scene uses the current outfit and the player’s own native sheet. Both actors return to their original coordinates when the visual approach ends. The family lanterns read their grip coordinates from the current pose until release. Portraits, S.A.R.A.’s hologram and the illustrated story panels remain separate.

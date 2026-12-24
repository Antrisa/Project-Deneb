# Player art and animation

The pilot uses the same 16 × 32 design grid as the station residents. The active sprite draws one art pixel per world pixel. The foot anchor is (8, 30). All four directions share the same ground line.

The character creator and apartment wardrobe have Stand, Walk and Run previews. Use Tab to change the preview after finishing the name. The clothing IDs, custom colours, pronouns and saved look format stay the same.

## Edit the drawings

- [Flight jacket](../../artwork/crew/pilot/flight_jacket.aseprite) and [Striped sweater](../../artwork/crew/pilot/striped_sweater.aseprite) are editable 16 × 32 starter timelines. Select a tag to play one movement and direction. The five layers separate legs, face, clothing, hair and the near arm. Props, tool rotation and contact effects belong to the game.
- Changes to a starter timeline are local studies. To carry an edit through every outfit, edit the swatches and pose drawings in this folder and rebuild. A dot leaves a pixel transparent in a drawing. A dash clears a pixel when stamping over another layer.
- `ink.cjs` defines the colour ramps and the two presets. `head.cjs` and `cuts.cjs` draw the face, eyelids and 14 hairstyles. Keep the eyes on design rows 11 and 12 before adding the head offset.
- `coats.cjs`, `arms.cjs`, `legs.cjs` and `gear.cjs` define the ten tops, ten bottoms, running strides and wearable pieces. A coat hangs from row 16 to its hem on row 23 and the hands end on row 24, level with the residents. The face follows the shared base described in `tools/station_motion/README.md`. Keep numeric indices in sync with `scripts/player_maker.gd`. The five dye groups are hair, shirt, trousers, skin and eyes.
- `action.cjs` draws working poses and a foreground stencil. For grip edits, check the corresponding hand and head offsets in `scripts/player_poses.gd`. Those coordinates use the 24 × 48 compatibility grid. `rest.cjs` supplies seated legs, action stances, wrist gestures, meals, expressions and running layers.

## Rebuild

Run at the project root with Node.js and Godot 4.6.1. The PNG writer comes from `tools/station_motion/pixel.cjs` and uses Node's built-in modules. The first import makes the layers available to Godot. The second refreshes five fallback textures and the datapad image.

```sh
node tools/pilot_motion/check.cjs
node tools/pilot_motion/bake.cjs
godot --headless --import
godot --headless --script res://tools/dev/crew/bake.gd
godot --headless --import
godot --headless --script res://tests/pilot_motion_test.gd
godot --headless --script res://tests/player_art_test.gd
godot --headless --script res://tests/player_motion_test.gd
godot --headless --script res://tests/player_model_test.gd
godot --headless --script res://tests/walk_cycle_test.gd
```

To preview just the layer PNGs, supply an output directory as the last argument to `bake.cjs`. Use lossless texture import with mipmaps off. Keep **Process → Fix Alpha Border** off for `art/player/tops_mask.png`. Edge expansion can copy colour into transparent cells and confuse checks of the raw skin channel. The game uses the alpha channel to decide which pixels take a dye.

## Sheet layout

Columns always face front, back, left and right. The four walk rows play in order 1, 3, 2, 4. Every pass is a stand with both feet down. From the side a stride lands on the front heel and pushes off the back toe. The run shares the walk's arms and stand. Its strides reach further and lift the back foot. Both gaits move eight world pixels per drawing. At the default speeds that gives six drawings per second for a Shift walk and 8.75 for a run. Movement, impacts and footfalls stay under the game controller.

| Native motion rows | Drawings |
| --- | --- |
| 0–4 | Stand, two walk contacts, two passes |
| 5–8 | Half blink, closed eyes, breath and blink during a breath |
| 9–11 | Glance, read the wrist display and tap |
| 12–14 | Sit, blink and breathe with fixed hips |
| 15–19 | Release food, bite, chew, swallow and smile, facing the camera |
| 20–23 | Two running contacts and two passes |

`art/player/pilot.png` is indexed source data, so its colours look unusual in an image viewer. The maker composites the selected layers and gear when the look changes. The renderer switches frames without recolouring them. The existing 24 × 48 walk, action, aim and arm sheets remain available to older callers. Their native counterparts are sampled with nearest-neighbour filtering. Tool bodies keep all 20 action rows in `scripts/player_poses.gd` order.

The earlier Aseprite player exporter and the sketches in `tools/dev/crew/` target the old wardrobe. Running either in place would replace the current layer set.

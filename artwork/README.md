# Echo Landing source art

Open these files in Aseprite at 100% or an integer zoom. Godot imports the PNGs in `art/`. The `.gdignore` here keeps the editable source outside the resource scan.

## Residents

The [resident documents](crew/residents/) are named for their in-game sheet. Each has one tag per action and direction. The canvas is 36 × 48 so there is room for a tool or a carried parcel. Walking keys occupy the centre 24 pixels. Check the hands against the foreground layer and keep moving figures grounded at y = 45. The game uses different layer and sprite arrangements for walking, story scenes and work.

* Scrub a tag in Aseprite to check a single gesture. Keep its frame count and duration in sync with the corresponding `art/<resident>/clips.json`.
* Run the exporter for just the edited names or omit the name parameter to export all documents. It regenerates the actor's action clips, the packed movement and event sheets, and any extra strips referenced by the game. Commit the source and exported PNGs together.
* Finish the Godot import before starting tests. The co-op test runs two local clients with temporary saves. The full roster check exercises both schedule and story playback.

```sh
aseprite --batch --noinapp --script-param name=job,maren,maren_weekend,maren_winter --script tools/dev/aseprite/export_residents.lua
godot --headless --import
godot --headless --script res://tests/roster_with_zaas.gd -- --require-all
godot --headless --script res://tests/resident_roster_integration.gd
python tests/coop/run_pair.py residents --godot godot
```

## S.A.R.A. and the hotel

* [S.A.R.A.](crew/sara.aseprite) is the figure at the dais, in portable story scenes and on pads around the station. Each of the 33 tags holds 24 keys. Keep the figure within the centre 40 pixels of the Projection layer. Her other layer, Summoned, can use the full 64 pixels for a map, cup or other projected object. The exporter doubles each native pixel for the projector's existing scale. Set both layers visible to preview them together.
* [Her travel sheet](crew/sara_solid.aseprite) holds the four-direction solid model, the three-pose fallback projection and the matching gesture rows. Keep the label order in `art/npc_sara_solid_act_rows.txt`.
* [Travellers](crew/travellers.aseprite) has all ten guest looks. Each tag has a single stationary pose followed by four walking keys. The first two digits are the guest's existing save ID. The final letter is the direction.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_sara.lua
aseprite --batch --noinapp --script tools/dev/aseprite/export_travellers.lua
godot --headless --import
godot --headless --script res://sara/test_animations.gd
godot --headless --script res://tests/walk_cycle_test.gd
python tests/coop/run_pair.py travellers --godot godot
```

## Player

* In [player.aseprite](crew/player.aseprite), each facing has one standing pose and four walking drawings. Loop the tagged walk to see two contacts and two passing steps. The sole of the planted boot sits at y = 45 on a 24 × 48 canvas.
* Show one layer per group to try a different outfit. Accessories and boots are optional. The layer numbers are save IDs plus one. Keep the number when renaming a layer. The exporter reads every choice, including hidden ones.
* In [player_actions.aseprite](crew/player_actions.aseprite), switch **both** the Outfit and Forearm to the same number. Forearm pixels go in front of the hair. They also form the separate watering-can stencil. A north-facing arm stays behind the head. The guide layers show the default face, legs and hair. Godot supplies those layers from the chosen look.
* The default palette contains the dye swatches defined in [inks.lua](../tools/dev/aseprite/inks.lua). Use the eyedropper on that garment to preserve its colour controls. Other colours stay fixed. Use opaque pixels at native resolution and keep cels inside the canvas.

### Export

Run from the project root, substituting the full paths of your Aseprite and Godot executables as needed. Keep the editor closed during the two imports.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_player.lua
godot --headless --import
godot --headless --script res://tools/dev/crew/bake.gd
godot --headless --import
godot --headless --script res://tests/player_art_test.gd
godot --headless --script res://tests/player_model_test.gd
godot --headless --script res://tests/player_motion_test.gd
godot --headless --script res://tests/gear_and_shipping_test.gd
python tests/coop/run_pair.py wardrobe --godot godot
```

The action tags play in chronological order for each facing. The exporter converts these to the row numbers in [player_poses.gd](../scripts/player_poses.gd). If the grip changes, check the corresponding palm and head offsets in that file. The game creates the moving aim sheet by drawing the brace pose over the selected legs. Keep the [two starter references](../docs/player_turnaround_24x48.png) independent of the exported fallback sheets.

## Inventory

Open a file in [inventory](inventory) in Aseprite. Each frame is an independent 24 × 24 icon. Its tag gives the numeric atlas slot and the item ID. Keep both parts intact when rearranging frames. Stack the background, shape, trim, details and lighting and keep the final pixels fully opaque or fully transparent. The game adds silver and gold stars in the lower left. Check the silhouette there as well as on a light background and a dark one.

From the repository root the following exports three collections, rebuilds the Godot import cache and checks both inventories.

```sh
aseprite --batch --noinapp --script-param name=harvest,cellar,catch --script tools/dev/aseprite/export_inventory.lua
godot --headless --import
python tests/coop/run_pair.py inventory --godot godot
```

Omit the name parameter to rebuild all 448 slots from the Aseprite files alone. The 70 quality variants use their base slot and get a star in game. A partial export preserves the other slots in `art/items.png`. Commit the source documents, the atlas, and the changed individual PNGs in `art/items/`. Keep new entries in sync with `scripts/item_data.gd` and `art/hand_edited.txt`. The decor generator checks slots 236–333 against the exported images before rebuilding its tables. The aquarium also uses the fish icons, facing down and left, with the exception of the two front-facing crustaceans.

## Station

The [concourse blocks](station/blocks) fit their roofs, stepped wings, doors and windows together in one Aseprite document per address. Work at 24 pixels per tile. The door tile is centred on (384, 444). Retain the direction and map keys in the frame tag.

* **Structure** lies on the occupied tiles. Its transparent silhouette follows the block specified by `tools/station_layout.py`. The bake checks the solid footprint and the one permitted row of rear overhang.
* **Entrance** covers the frame and any projecting glass or trim. Hide the sliding panels to see inside.
* **Sliding panels** must fill the aperture exactly. Godot separates the left and right halves or raises the side shutter, then draws the access light. Keep that socket clear.

The other 30 doorways use 432 × 228 frames. [Homes](station/homes.aseprite) contains the two Agri apartments. [Terraces](station/terraces.aseprite) holds the eight East homes in street order. [Transfers](station/transfers.aseprite) contains the other five south-facing entrances. The [side hatches](station/side.aseprite) and [north exits](station/north.aseprite) use inlaid floor symbols in the game. Keep one tag per frame and use the same Entrance and Sliding panels groups as the blocks. Their rear walls come from the deck bake.

Export from the repository root. A partial export accepts comma-separated document names without extensions.

```sh
aseprite --batch --noinapp --script-param name=blocks/library,blocks/weaver --script tools/dev/aseprite/export_station.lua
```

Omit the name parameter to export all station documents. The script writes the game strips in `art/lunar/entrances` and the roof overlays in [decks](station/decks). Rebuild the wall layers after changing Structure. See [station assembly and playtests](../docs/STATION_DECK.md) for the full process.

## Moon Base surfaces

Work in the [surface sources](station/surfaces) at 24 pixels per tile. The basalt field wraps on both axes. The impact atlas has five columns and four rows, largest to smallest. Leave a transparent gutter around each 240 × 192 frame. The middle of every frame is the middle of the basin.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_surfaces.lua
```

Use `--script-param name=impacts` before `--script` to export just one drawing. The exporter writes to `art/lunar/surfaces`. These are the floor sources for the public decks.

* [Paving](station/surfaces/paving.aseprite), [industrial](station/surfaces/industrial.aseprite) and [linings](station/surfaces/linings.aseprite) hold 28 repeating fields. A frame spans eight tiles in each direction. Keep every pixel opaque and test the wrap on both axes. The frame tag supplies its filename.
* [Wayfinding](station/surfaces/wayfinding.aseprite) holds six motifs in individual frames. Leave their backgrounds clear. The [brass course](station/surfaces/precinct.aseprite) fits beneath the concourse fountain.
* In the hotel, the [lounge rug](station/surfaces/tapestry.aseprite) and [crescent pool](station/surfaces/basin.aseprite) are static. The [water](station/surfaces/jet.aseprite) has eight 100 ms frames. Keep the spillways registered to the pool's centre. Godot plays the horizontal strip over the floor.

Rebuild the [station decks](../docs/STATION_DECK.md#drawing-and-rebuilding) to see changes to the static drawings in the game. During the bake they receive the same colour treatment as the walls. The animated water loads directly.

## Pressure walls

Open [casing](station/walls/casing.aseprite) in Aseprite. Its ten tagged frames share three wall heights (72, 48 and 24 pixels) above a pair of 24-pixel roof courses. The 12-pixel pieces close the two ends of each run. Keep the base of each course aligned across all columns. The wall bake draws at native size from the PNGs beside the source file.

The eleven tagged frames in [fittings](station/walls/fittings.aseprite) share a top left origin. Use the original crop for each part. Keep a skylight within 48 × 48 pixels, including reflections and mounting feet.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_walls.lua
```

Rebuild the [pressure walls](../docs/STATION_DECK.md#pressure-walls) after changing the casing. Godot loads the individual fittings directly.

## Shop fittings

The same exporter handles [nine directories](station/walls/directory.aseprite) and [eight shop displays](station/walls/display.aseprite). Add `--script-param name=display` before `--script` to export just the displays. Each display tag spans eight 72 × 48 frames. Godot uses the first frame for the still and the full strip for the loop. Keep the goods below the shop windows. The small cloth on the loom starts at (11, 19) in its frame. If you move it, update `scripts/sesska_silk.gd` and check Sesska's story scene.

The directory base occupies the lower of two stacked tiles. Leave space above its light for the building name. An inset side door uses a floor inlay instead of an overhead name.

## Room interiors

Open [cabins](station/rooms/cabins.aseprite) to edit a room finish. Each frame contains two courses of 24 px boards and a set of wall panels. Leave clear space around the small paintings and windows so the baker can place them between doorways. The matching [fittings](station/rooms/fittings.aseprite) frame has six small wall fixtures across the top and weatherproof plates along the bottom. Keep the two ends of each door support aligned.

[The rugs](station/rooms/looms.aseprite) are each 7 by 5 tiles. [Gloak](station/rooms/gloak.aseprite) holds four wallpaper repeats at 48 by 48 px and four floor tiles at 24 by 24 px. Keep the tiles in the top left of their frames. The frame names select the wallpaper and floor IDs.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_interiors.lua
```

Use `--script-param name=gloak` before `--script` for just the papers and floors. The other three sources supply the [room bake](../docs/STATION_DECK.md#room-interiors). Aseprite saves their plates alongside the editable files.

## Dialogue portraits

Open a [resident's source](portraits) in Aseprite. Each tagged outfit contains seven 96 × 96 frames. They appear in the order neutral, happy, sad, surprised, bashful, angry and shocked. The fifth frame responds to both `[love]` and `[bashful]`. The resident faces the speaker on the right. Keep the head on the same registration and let the bottom of the coat meet the canvas edge. In the timeline, unlink a cel before changing it for just one expression.

```sh
aseprite --batch --noinapp --script-param name=ana,job --script tools/dev/aseprite/export_portraits.lua
```

Omit the name parameter to rebuild the full set of Aseprite portraits. The exporter checks for room around the face, missing outfits, repeated expressions and overlapping tags. It exports one row per outfit to the corresponding game PNG. The name `base` covers spring and autumn. Summer applies year round on Everlight's twilight side. Ana can wear flight gear in conversation and Maren can wear her weekend clothes. A change of clothes during a scene leaves the seasonal picture on the datapad alone.

Import in Godot, then run `python tests/coop/run_pair.py portraits --godot godot`. The two players visit the station and Everlight in opposite orders. The test checks the Crew list, the region and scale of each expression, a question with choices and the first conversation after arrival.

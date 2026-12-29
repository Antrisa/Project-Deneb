# Echo Landing source art

Open these files in Aseprite at 100% or an integer zoom. Godot imports the PNGs in `art/`. The `.gdignore` here keeps the editable source outside the resource scan.

## Dialogue portraits

The [36 resident documents](portraits/) and [11 visitor documents](portraits/visitors/) have transparent 128 × 128 canvases. Edit with a 1 px pencil at 100% or an integer zoom. Keep the top and sides clear, shoulders on the bottom edge and pixels fully opaque or fully transparent. Use the existing swatches and check the eyes and mouth at actual size. File names use the game IDs, including `tally` for Eshu.

Each outfit tag contains eight poses, in order **Neutral, Happy, Sad, Surprised, Love, Angry, Shocked, Thinking**. Use `[bashful]` or `[love]` for the fifth and `[thinking]` for the eighth. The exporter makes a 1024 × 128 strip per look. Keep the sprite user data `Echo Landing | 128 Dialogue` so the exporter can distinguish these documents from earlier seven-pose art.

**Wardrobe** holds the outfit and **Head** holds the shared silhouette where it can be separated. **Expression** contains the eyes and brows, and **Mouth** holds the lower face. Matching cels are linked. Unlink an individual cel before changing only that frame. Sara uses her **Spring** AI image all year. The exporter also writes two identical files to her seasonal paths. Her **Solid** tag remains a story form.

| Aseprite tag | Export destination | Use |
| --- | --- | --- |
| Spring | `art/portrait_<id>.png` | Spring and autumn |
| Summer | `art/summer/portrait_<id>.png` | Summer and Everlight's summer areas |
| Winter | `art/winter/portrait_<id>.png` | Winter |
| Chernog | `art/portrait_ana_chernog.png` | Ana in flight gear |
| Weekend | `art/portrait_maren_weekend.png` | Maren off duty |
| Solid | `art/portrait_sara_solid.png` | Sara's alternate form |

Run from the project root. Omit the name parameter to rebuild every portrait. Add `--script-param out=path/to/preview` to write the strips to a separate folder for review.

```sh
aseprite --batch --noinapp --script-param name=ana,wren --script tools/dev/aseprite/export_portraits.lua
godot --headless --import
godot --script res://tests/portrait_grid_test.gd
python tests/coop/run_pair.py portraits --godot godot
```

The exporter validates all selected documents before writing the strips. The grid test checks placement at four sizes and compares rendered pixels when running with graphics enabled. Commit the edited documents and their exported PNGs together. The legacy 192-pixel installer and the automatic hole filler predate these sources. Transparent openings in spectacles, hair and appendages are intentional.

### Portraits from a painted picture

The separate [painted portrait tool](../tools/dev/portrait_from_picture.py) converts square 1024 px pictures to 256 px frames. It keeps the painted colors, handles transparent or plain backgrounds and doubles pixels on a 128 px grid for block art. Its `--strip` option joins seven frames for older builds. Save these studies outside `art/` so they cannot replace the eight-expression exports. The wooden dialogue frame comes from [talk_portrait_frame.py](../tools/dev/talk_portrait_frame.py).

### Cutscene portraits

The [visitors](portraits/visitors/) include the three envoys, the Grand Inspector, Captain Venn, Pell, Tam, the pirate lieutenant, the loyalist and two travellers. Each has one **Story** tag with all eight expressions. Run the same exporter with `--script-param name=hale,keshval,dacre,inspector`. The first argument after `say` selects the portrait. The optional last label stays on screen, so `Hale` can speak as `Commodore Hale`. Use the final `face_of` argument of `_say` for a call outside a cutscene.

The freighter pilot on Bram’s comm is Venn. Keep the pilot’s label until she introduces herself. Two spare portraits are ready for new scenes. Use `["say", "Wayfarer", ["..."], "Guest"]` for the purple traveler or `["say", "Traveller", ["..."], "Courier"]` for the traveler in the red headband. Change the label to suit the scene. Neither has a role in an existing event.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/check_portrait_eyes.lua
python tests/coop/run_pair.py story_portraits --godot godot
```

### Animated signals

Open the [signals](portraits/signals/) in Aseprite. The six Custodians and the Kindler use light and floating shards for emotion. The other four signals appear in story scenes.

| Speaker ID | Portrait | Where it appears |
| --- | --- | --- |
| `MotherDrone` | Silver shell with a pulsing core | Prologue after the crash |
| `Elder` | Fading light in the ion storm | The Shepherd’s lullaby |
| `YoungOne` | Green storm | The vision, including the first two unnamed lines |
| `Temple` | High Temple seal | Tar’Besh’s six-heart transmission |

Keep the `???` label on unnamed voices. Each speaker ID selects a different animation. The prologue art script no longer writes a portrait. Export `motherdrone` here when editing that scene.

The seven tags are **Neutral, Happy, Sad, Surprised, Love, Angry, Shocked**. Each holds eight frames. Keep the timing in sync with `SIGNAL_SECONDS` in `scripts/dialogue_box.gd`. Keep each signal on an opaque 256 × 256 canvas with a 2 × 2 grid brush. A [thinking] line on a signal falls back to neutral.

The exporter places expressions across the sheet and time down it, producing one 1792 × 2048 PNG per signal. The journal takes the first neutral frame. For the six Custodians, Relics uses only **Crystal** and **Core** from that frame. Keep those layers inside the central 184 px of the canvas. The six transparent emblems live in `art/lunar/custodians/mark_<id>.png`. A speaking crystal keeps its existing on-map pedestal.

```sh
aseprite --batch --noinapp --script-param name=sovereign,kindler --script tools/dev/aseprite/export_portraits.lua
godot --headless --import
python tests/coop/run_pair.py crystal_portraits --godot godot
```

### Checking the eyes

Run this optional check from the project root. Omit `--script-param name=ana,kit` to check the full cast.

```sh
aseprite --batch --noinapp --script-param name=ana,kit --script tools/dev/aseprite/check_portrait_eyes.lua
```

Keep the lids, brows, pupils and catchlights on **Expression**. Where the pose calls for catchlights, place one 1 px dot of `#fffcf1` in each iris. Check the pair at normal size. Eyes should remain readable against the lid and sclera without relying on highlights.

The checker compares the visible composite to the expression cel, looks for paired catchlights and checks expression changes across each outfit. Sara’s solid form has its own colors. The checker also recognizes the previous 256 px source format.

### The look to keep

Match the current 128 px document for each character. Keep the outline and palette consistent across outfits, with the eyes, brows and mouth free to move between expressions. For the earlier side glances, plum outlines and grouped hair tones, see the [December 15 set restored on December 24](https://github.com/Antrisa/Project-Deneb/tree/9708e904/artwork/portraits). Those documents have seven poses.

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

The [player art guide](../tools/pilot_motion/README.md) covers the current 16 × 32 designs, clothing layers, gear, animation timing and Godot export. For an editable timeline, open [Flight jacket](crew/pilot/flight_jacket.aseprite) or [Striped sweater](crew/pilot/striped_sweater.aseprite). Each contains the five body layers for that starter look. The game attaches held items separately.

### Earlier 24 × 48 source documents

The following files preserve the earlier player. The older Lua exporter overwrites the current wardrobe PNGs. Use the player art guide above when refreshing the game.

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

Omit the name parameter to export all station documents. The script writes the game strips in `art/lunar/entrances` and the roof drawings in [roofs](station/roofs). Then run `python tools/dev/station_blocks.py` from the project root. It lifts the roof units off those drawings and lays them out on each building's plan (`PLANS` in `tools/station_layout.py`), and writes the finished blocks to [decks](station/decks). Don't edit `decks` by hand. Rebuild the wall layers after changing Structure. See [station assembly and playtests](../docs/STATION_DECK.md) for the full process.

## Moon Base surfaces

Work in the [surface sources](station/surfaces) at 24 pixels per tile. The basalt field wraps on both axes. The impact atlas has five columns and four rows, largest to smallest. Leave a transparent gutter around each 240 × 192 frame. The middle of every frame is the middle of the basin.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_surfaces.lua
```

Use `--script-param name=impacts` before `--script` to export just one drawing. The exporter writes to `art/lunar/surfaces`. These are the floor sources for the public decks.

* [Paving](station/surfaces/paving.aseprite), [industrial](station/surfaces/industrial.aseprite) and [linings](station/surfaces/linings.aseprite) hold 28 repeating fields. A frame spans eight tiles in each direction. Keep every pixel opaque and test the wrap on both axes. The frame tag supplies its filename.
* The station walks and crossings use the marble field cut into staggered slabs in `tools/station_edges.py`. The [brass course](station/surfaces/precinct.aseprite) fits beneath the concourse fountain. The [wayfinding motifs](station/surfaces/wayfinding.aseprite) and [lounge rug](station/surfaces/tapestry.aseprite) remain available as source art. The floor bake skips both.
* In the hotel, the [crescent pool](station/surfaces/basin.aseprite) is static. The [water](station/surfaces/jet.aseprite) has eight 100 ms frames. Keep the spillways registered to the pool's centre. Godot plays the horizontal strip over the floor.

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

[The rugs](station/rooms/looms.aseprite) are each 7 by 5 tiles. The room bake leaves the boards under seating clear for player furnishings. [Gloak](station/rooms/gloak.aseprite) holds four wallpaper repeats at 48 by 48 px and four floor tiles at 24 by 24 px. Keep the tiles in the top left of their frames. The frame names select the wallpaper and floor IDs.

```sh
aseprite --batch --noinapp --script tools/dev/aseprite/export_interiors.lua
```

Use `--script-param name=gloak` before `--script` for just the papers and floors. The other three sources supply the [room bake](../docs/STATION_DECK.md#room-interiors). Aseprite saves their plates alongside the editable files.

## A Table for the Whole Sector

The [banquet](story/family_table.aseprite) and [star-flower cake](story/starflower_cake.aseprite) each have four 200 ms frames. Export the full canvases as horizontal strips. The empty margin above the cloth gives the candle flames room to move, and the bottom edge sets the table's depth among the guests. Evarra brings the cake in separately.

```sh
aseprite --batch --noinapp artwork/story/family_table.aseprite --sheet-type horizontal --sheet art/story/family_table.png
aseprite --batch --noinapp artwork/story/starflower_cake.aseprite --sheet-type horizontal --sheet art/story/starflower_cake.png
godot --headless --import
python tests/coop/run_pair.py banquet --godot godot
```

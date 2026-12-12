# Echo Landing: art redo handoff, updated 11 Dec 2026

Zachary (11 Dec): "weve changed alot so we need a new handoff from where we left off last time for chatgpt". Before that (8 Dec): "back to art redo batch one i lost the chat working on this so can you make a new handoff and let chatgpt which art files still need to be redone".

**Round 1 is done.** ChatGPT redrew 180 pictures in batches 01-18, and they're in the game (commit 0df1223): crops, farm and kitchen props, workshop, garden, furniture, woodland, and 61 item icons. The story art pack and the space art pack redrew 53 more. All 233 are listed in `DONE.md`: **leave them alone**. They're not in `PROMPTS.md`.

**Update, 12 Dec: batches 19-29 are done** (all 103 floors, walls and roofs, ChatGPT, installed in the game). This pack now starts at **batch 30**; every batch keeps the number it had on 11 Dec. The 8 Dec pack's numbers don't match: throw it away.

**1,123 pictures are left, in batches 19-137,** ten to a batch, grouped by kind. That's the 982 from 8 Dec plus **141 added to the game since**:
- the Glare and the Sunward Road: 9 creatures, the Kindler, sun lamps, the waystone, glass spires, dead trees, the Precursor cache, the Anchor's pillar, new cavern rocks and boulders, sun-glass and sun-sand ground, the Anchor's and the sun-rock's walls and roofs, two new effects;
- Precursor ore, and the Precursor sword and spear in the hand;
- 21 museum minerals;
- the aquarium tank;
- the tiki counter;
- 74 new item icons: the Lexicon shard, gem rings, Glare loot, armour, the fermenting barrel and preserve jars and what they make, the dehydrator and dried fruit, Jasper's bistro dishes, honey and the bee hive, fish dishes.

What the pack covers, as before:
- the station's floors, walls and roofs;
- the map tiles and set dressing;
- the props in every room and area;
- the store fronts and the museum;
- the inventory icons and every perk icon;
- tools and weapons;
- rocks, ores and effects;
- the cave creatures and story figures;
- the UI pieces;
- the skies, the title picture and the cutscene boards;
- the animated machines.

ChatGPT draws; a script fixes what ChatGPT gets wrong (size, background, colours) and puts the pictures in the game.

**Not in this pack (they have their own handoffs):**
- the 98 decorations (`DECOR_ART_HANDOFF.md`);
- Glimmerjack, the Fae card table (its own handoff in the project files);
- ships, guns, crew and everything in space (the ship art handoff);
- the Leviathan;
- portraits, seasonal ones included;
- character and player sprites (the sprite rules handoff).

**Not in this pack because the build makes them:**
- the baked floor, wall and water maps of each area: they're re-baked from the floor, wall and roof textures in batches 19-29;
- the `_a`/`_b` texture variants: the import remakes them;
- glows;
- the copies of the set dressing and store-front pieces inside `tiles.png`.

The prologue's effect strips stay as they are.

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste, in batches 19–123. Each heading is the file name to save it as, what kind of picture it is, its size and where it goes. |
| `INDEX.csv` | Every picture left, one row each: batch, name, kind, size, where it goes, the file name to return, and whether it's the artist's own art. The same layout as round 1's `Art_Index.csv`. |
| `DONE.md` | The 233 pictures already redrawn. Leave them alone. |
| `style/` | Ten finished round-1 pictures (props, a crop, soil, icons) on transparent backgrounds: attach one or two as a **style reference** in tools that take one (Ludo.ai, Gemini). |
| `refs/` | Each picture as it is in the game now, enlarged on magenta. For sheets, cyan lines show the grid of frames. Floors, walls and roofs are shown as the 3 x 3 grid the prompt asks for. |
| `palette/` | The master palette: `echo_landing_palette.png` (swatches with hex codes, attach to ChatGPT), `.hex` and `.gpl` (for a pixel editor). |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. **Start a new ChatGPT chat for each batch,** and a fresh one when it starts to drift. The big batches are long, so split them over several chats.
2. **Attach two pictures:**
   - `palette/echo_landing_palette.png`;
   - the picture's reference from `refs/` (named in the prompt).

   For skies, the title and cutscene pictures, attach only the reference.
3. **Paste the prompt** from `PROMPTS.md` (the whole grey block).
4. **Check what comes back** (below). If it's wrong, say what's wrong in one line and ask again, for example "the top of the counter isn't visible, the camera should look down at it" or "the frames aren't the same crop".
5. **Download it** and save it in `returns/` with the exact file name from the heading, for example `lunar__bench.png`, `icon__iron_ore.png`, `tile__010.png`.
6. **When a batch is done,** zip `returns/` and send it to Claude, or run the import yourself (below).

**(artist's own art)** in a heading marks a picture the artist painted by hand (320 of the 1,123). Most sit in their own batches at the end of each group, marked "artist's own art: optional". Redo those only if you want to; skipping them leaves the artist's version in the game.

## What to check before saving

- **The camera looks down** (props): you see tops (counters, tables, beds, crates, machines) and round things from above.
- **Depth:**
  - light tops and clearly darker fronts;
  - near-black undersides and gaps;
  - back parts darker than front ones.

  Not flat.
- **Texture on every surface;** sci-fi machines, not 1980s; **no circles** (round shapes are faceted).
- **Only the palette's colours,** roughly: the script snaps them exactly, so close is fine.
- **One thing on flat magenta,** with nothing else: no floor, no wall behind it, no ground shadow, no text, no signature.
- **The same layout as the reference:** the same facing, proportions and position.
- **Size doesn't matter.** ChatGPT never gets the size right: the script fits each picture where the old one sits.

## Floors, walls and roofs (batches 19-29)

Image AIs can't draw one small seamless tile: asked for one, they draw a whole scene (that's what happened with Gemini on 8 Dec). So the prompt asks for **the same tile three times across and three times down**, at the game's pixel size. The import keeps the middle one, so the style survives and nothing is blurred.

- If it draws a scene, a border round the edge or different squares, say: "The nine squares must be the same tile, joined with no seams, no border, no scenery. Just the material."
- Ask for **PNG**, never JPEG.
- One texture per message, the whole prompt pasted, with its reference attached. "Do the next one" or "re-read the instructions" lets it drift.

## Using Gemini or Ludo.ai instead of ChatGPT

The prompts work in any image AI, and the import doesn't care who drew a picture, only its file name.

- **Gemini:** same as ChatGPT. Attach the palette and the reference, paste the whole prompt, one picture per message.
- **Ludo.ai** (pixel-art sprite generator):
  - pick the **16-Bit** pixel style and keep **Use Pixel Grid** on;
  - attach one or two pictures from `style/` as the style reference, plus the picture's reference from `refs/`;
  - paste the prompt, but leave out the "Canvas:" line (Ludo sets its own size; the import fits it anyway);
  - Ludo gives transparent backgrounds instead of magenta: that's fine.
  - It has no palette upload, so colours drift a little. The import snaps them to the palette.
  - Its animation tool could do the creatures' walk sheets (batches 122-125) later, but try still pictures first.

## The kinds of picture

| Kind | What ChatGPT draws | What the import does |
|---|---|---|
| **prop** | One object or piece, like the reference. | Fits it where the old one sits. |
| **tile** | A floor, wall face, roof or soil as a **3 x 3 grid of the same repeat**, filling the picture (no magenta). The nine squares must match and join with no seams. | Takes the middle repeat at its own pixel size (nothing gets blurred away); remakes the `_a`/`_b` variants (mirrored, shifted half a tile) so they still tile. The area maps are re-baked from it by the build. |
| **sheet** | A grid of frames, the same layout as the reference's cyan grid: crop growth stages, a mined rock whole then cracked, an effect's loop, a creature's walk, a row of set dressing. Every frame the same thing, same size and place. | Cuts the grid evenly and fits each frame where the old frame sat. |
| **icon** | A 24 × 24 inventory or perk icon. | Writes it into its slot of `items.png` (and `art/items/<id>.png`) or `perks.png`. |
| **atlas** | A map tile, 24 × 48: the tile in the lower half, a tall object reaching into the upper half. | Writes it into its slot of `tiles.png`. |
| **scene** | A full picture: a sky outside the windows, the title, a cutscene backdrop. Fills the picture. | Resizes it to fill the canvas. Keeps its smooth shading (no palette snap). |
| **still** | One resting frame of an animated machine or fixture (consoles, scrubbers, fireplaces, the Custodian crystals...). | Parks it in `art/_stills/` for Claude to animate, because ChatGPT can't keep frames consistent. The game keeps the old animation until then. |

## The batches

Batches 01–18 were round 1 and 19–29 (floors, walls and roofs) round 2: done. The table below is the 11 Dec plan, numbers unchanged:

| Batches | Pictures | Artist's own | What |
|---|---|---|---|
| 19-29 | 103 | 45 | Floors, walls and roofs (textures, as 3 x 3 grids) |
| 30-42 | 124 | 11 | Map tiles (`tiles.png`), the set dressing row, the store-front porch pieces |
| 43-55 | 125 | 76 | Station props, a-l (now with the Glare's and the Sunward Road's props) |
| 56-65 | 99 | 60 | Station props, m-z |
| 66-69 | 40 | 0 | Props in the areas (agri dome, arrivals, east complex, homes, hotel, residential, promenade, lake, Tidelight...) |
| 70-76 | 66 | 24 | Store fronts, the mess hall, museum relics and the 21 minerals |
| 77-105 | 268 | 65 | Item icons |
| 106-110 | 48 | 0 | Perk icons |
| 111-116 | 59 | 3 | Tools in the hand (each in four directions), weapons, the slash, the blaster bolt, the Glare's effects |
| 117-121 | 48 | 13 | Mine rocks and ores (Precursor ore, the Glare's rocks), boulders, effects |
| 122-125 | 32 | 7 | Cave creatures (walk sheets, the Glare's 9 included), story figures |
| 126 | 9 | 6 | UI: panels, slots, tabs, the portrait frame, hearts, the station map |
| 127-128 | 14 | 0 | Skies outside the windows, the title picture, the prologue's approach, the young Starborn's two cutscene boards |
| 129-137 | 88 | 10 | Animated machines and fixtures, and the Custodian crystals: stills for Claude to animate |

Crops are all done. A good order: floors and walls first (19-29), because they change how every room looks, then the props.

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it yourself from the project folder:

```
python3 tools/dev/art_handoff/all_import.py returns/
```

It does the above for every picture it finds, counts what's still to redraw and the animated stills waiting for Claude, and adds every file it wrote to `art/hand_edited.txt`, so the build's generators never paint over the new art. After floors, walls or roofs, run the build so the area maps are re-baked. Then look round the game.

## Rules this follows

The art style guide v3 (project doc `echo-landing-art-style-guide.md`):
- section 7, "Props: depth, shading and effort", for props;
- section 4 for floors;
- section 9 for item icons.

## Remaking this pack

`python3 tools/dev/art_handoff/all_handoff.py [out.zip]` rebuilds the zip from the current `art/`, so after an import the references show the new pictures.

`tools/dev/art_handoff/done.txt` lists the pictures already redrawn; the pack leaves them out. After a round comes back, add its pictures there (one path or `icon:items:<id>` per line) and rebuild, and the batch numbers carry on (set `FIRST_BATCH` in `all_handoff.py`).

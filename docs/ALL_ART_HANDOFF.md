# Echo Landing: ChatGPT handoff for the remaining art, round 2 (8 Dec 2026)

Zachary: "back to art redo batch one i lost the chat working on this so can you make a new handoff and let chatgpt which art files still need to be redone".

**Round 1 is done.** ChatGPT redrew 180 pictures in batches 01–18, and they're in the game (commit 0df1223): crops, farm and kitchen props, workshop, garden, furniture, woodland, and 61 item icons. The story art pack and the space art pack redrew 53 more. All 233 are listed in `DONE.md`: **leave them alone**. They're not in `PROMPTS.md`.

**982 pictures are left, in batches 19–123,** ten to a batch like round 1, grouped by kind. The pipeline is proven, so there's no test batch this time. Carry on from **batch 19**.

The first handoff (5 Dec) covered every picture in the game that no other handoff covers. What's left of that:
- the station's floors, walls and roofs;
- the map tiles and set dressing;
- the props in every room and area;
- the store fronts and the museum;
- most of the inventory icons, and every perk icon;
- tools and weapons;
- rocks, ores and effects;
- the cave creatures and story figures;
- the UI pieces;
- the skies, the title picture and the cutscene boards (the young Starborn's two boards are new);
- the animated machines.

ChatGPT draws; a script fixes what ChatGPT gets wrong (size, background, colours) and puts the pictures in the game.

**Not in this pack (they have their own handoffs):**
- the 98 decorations (`DECOR_ART_HANDOFF.md`);
- ships, guns, crew and everything in space (the ship art handoff);
- the Leviathan;
- portraits, seasonal ones included;
- character and player sprites (the sprite rules handoff).

**Not in this pack because the build makes them:**
- the baked floor, wall and water maps of each area: they're re-baked from the floor, wall and roof textures in batches 19–28;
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
| `refs/` | Each picture as it is in the game now, enlarged on magenta. For sheets, cyan lines show the grid of frames. |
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

**(artist's own art)** in a heading marks a picture the artist painted by hand (303 of the 982). Most sit in their own batches at the end of each group, marked "artist's own art: optional". Redo those only if you want to; skipping them leaves the artist's version in the game.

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

## The kinds of picture

| Kind | What ChatGPT draws | What the import does |
|---|---|---|
| **prop** | One object or piece, like the reference. | Fits it where the old one sits. |
| **tile** | A **seamless** square texture that fills the picture (no magenta): a floor, wall face, roof or soil. Check it by putting four copies side by side. | Shrinks it to the square; remakes the `_a`/`_b` variants (mirrored, shifted half a tile) so they still tile. The area maps are re-baked from it by the build. |
| **sheet** | A grid of frames, the same layout as the reference's cyan grid: crop growth stages, a mined rock whole then cracked, an effect's loop, a creature's walk, a row of set dressing. Every frame the same thing, same size and place. | Cuts the grid evenly and fits each frame where the old frame sat. |
| **icon** | A 24 × 24 inventory or perk icon. | Writes it into its slot of `items.png` (and `art/items/<id>.png`) or `perks.png`. |
| **atlas** | A map tile, 24 × 48: the tile in the lower half, a tall object reaching into the upper half. | Writes it into its slot of `tiles.png`. |
| **scene** | A full picture: a sky outside the windows, the title, a cutscene backdrop. Fills the picture. | Resizes it to fill the canvas. Keeps its smooth shading (no palette snap). |
| **still** | One resting frame of an animated machine or fixture (consoles, scrubbers, fireplaces, the Custodian crystals...). | Parks it in `art/_stills/` for Claude to animate, because ChatGPT can't keep frames consistent. The game keeps the old animation until then. |

## The batches

Batches 01–18 were round 1 (done). The rest:

| Batches | Pictures | Artist's own | What |
|---|---|---|---|
| 19–28 | 96 | 45 | Floors, walls and roofs (textures) |
| 29–41 | 124 | 11 | Map tiles (`tiles.png`), the set dressing row, the store-front porch pieces |
| 42–53 | 118 | 76 | Station props, a–l |
| 54–63 | 94 | 60 | Station props, m–z |
| 64–67 | 40 | 0 | Props in the areas (agri dome, arrivals, east complex, homes, hotel, residential, promenade, lake, Tidelight...) |
| 68–72 | 45 | 24 | Store fronts, the mess hall, museum relics |
| 73–93 | 194 | 48 | Item icons |
| 94–98 | 48 | 0 | Perk icons |
| 99–104 | 55 | 3 | Tools in the hand (each in four directions), weapons, the slash, the blaster bolt |
| 105–108 | 34 | 13 | Mine rocks and ores, boulders, effects |
| 109–111 | 23 | 7 | Cave creatures (walk sheets), story figures (envoys, refugees, the marching bugs, crystals) |
| 112 | 9 | 6 | UI: panels, slots, tabs, the portrait frame, hearts, the station map |
| 113–114 | 14 | 0 | Skies outside the windows, the title picture, the prologue's approach, the young Starborn's two cutscene boards |
| 115–123 | 88 | 10 | Animated machines and fixtures, and the Custodian crystals: stills for Claude to animate |

Crops are all done. A good order: floors and walls first (19–28), because they change how every room looks, then the props.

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

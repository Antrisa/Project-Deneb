# Echo Landing decorations: ChatGPT art handoff (30 Nov 2026)

Zachary: "I want chatgpt run on the art make a handoff for it".

The 98 decorations you can set down around the station (benches, lamps, plants, fences, floors, statues and the rest) are in the game with stand-in art drawn by Claude's code. This pack is for redrawing them in ChatGPT, one picture at a time, so they look finished and hand-made. ChatGPT draws; a script fixes what ChatGPT gets wrong (size, background, colours) and puts the pictures into the game.

**115 pictures** in 8 batches. **Do batch A first** (15 pictures, one of each kind of piece) and check it in the game before doing the rest.

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste, grouped in batches. Each heading is the file name to save it as. |
| `refs/` | Each picture's current stand-in, enlarged 8x on magenta. ChatGPT should match its shape, size and layout. |
| `palette/` | The master palette: `echo_landing_palette.png` (swatches with hex codes, attach to ChatGPT), `.hex` and `.gpl` (for a pixel editor). |
| `look/` | The stand-ins together in a scene and by category, so you can see how the set fits. |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. **Start a new ChatGPT chat for each batch.** A long chat drifts in style; a fresh one per batch keeps it steady.
2. **Attach two pictures:** `palette/echo_landing_palette.png` and the picture's reference from `refs/` (named in the prompt).
3. **Paste the prompt** from `PROMPTS.md` (the whole grey block).
4. **Check what comes back** against the list below. If it's wrong, say what's wrong in one line and ask again, for example "the top of the table isn't visible, the camera should look down at it" or "remove the shadow under it".
5. **Download it** and save it in `returns/` with the exact file name from the heading, for example `park_bench.png`, `park_bench_up.png`, `park_bench_left.png`, `guard_rail_row.png`.
6. **When a batch is done**, zip `returns/` and send it to Claude, or run the import yourself (below).

## What to check before saving

- **The camera looks down.** You can see the top of the table, the seat of the chair, the lid of the crate, the top of a pot with soil in it. Round things (mushroom caps, pots, barrels, the fountain) show their top, not their underside.
- **It has depth:** light tops, darker fronts, very dark undersides and gaps, back legs darker than front ones. Not flat.
- **Textured:** wood grain, chipped stone, metal glints, leaves in clusters. Not smooth or plastic.
- **No circles.** Round shapes are faceted (straight and 45-degree edges). This is a house rule for the whole game.
- **Only the palette's colours,** roughly. The script snaps colours exactly, so close is fine, but a colour far from the palette will come out odd.
- **One object, on flat magenta,** with nothing else: no floor, no wall behind it, no ground shadow, no text, no signature.
- **The same layout as the reference:** a bench as long as the reference, a lamp as tall, the same facing.
- **Size doesn't matter.** ChatGPT never gets the size right. The script shrinks it to fit exactly where the stand-in sits.

## The special pictures

- **Seats** (chairs, benches, the lounger): three views each: facing you (`<id>.png`), facing away (`<id>_up.png`) and facing left (`<id>_left.png`). The right-facing view is made by mirroring the left one, so don't draw it. The lounger also has a turned-sideways view (`deck_lounger_side.png`).
- **Fences:** one picture each (`<id>_row.png`): three joined sections in a row, a gap, then one lone post. The script cuts it into the pieces the game joins together.
- **Gates:** two pictures each, shut (`<id>.png`) and swung open (`<id>_open.png`).
- **Floors:** one square tile each. It has to tile seamlessly: check it by putting four copies side by side in any image viewer or editor. The script makes the second variant by mirroring.
- **Wall pieces** (wall lamp, string lights, sconce, neon sign, hanging basket, flower box, banner, posters, water wall): drawn flat on the wall, with nothing behind them.
- **The rug and the poster:** three patterns each (`rug.png`, `rug_b.png`, `rug_c.png`; `poster.png`, `poster_b.png`, `poster_c.png`).

## What ChatGPT doesn't draw

These come from Claude's tools, so leave them out:
- **Glows** round lights (kept from the stand-ins; they line up because the script puts each picture where the stand-in was).
- **Animation frames** (fountain, aquarium, kelp tank, hologram, arcade, jukebox, chimes, firefly jar, hydro tower, glow-strip path, string lights, beacon, neon sign, terrarium, water wall). ChatGPT draws the still; Claude redraws the frames from it afterwards, because ChatGPT can't keep frames consistent.
- **The right-facing seats, fence join frames, floor variants and inventory icons.**

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it yourself from the project folder:

```
python3 tools/dev/decor/decor_import.py returns/
```

For each picture it:
1. removes the magenta;
2. shrinks it to fit exactly where the stand-in sits (same canvas, bottom-aligned), so placing, shadows and glows still line up;
3. snaps every pixel to the master palette;
4. writes it into `art/decor/`;
5. does the mirroring, fence cutting and gate strips;
6. rebuilds the inventory icons and item data (`decor_godot.py`).

It lists anything not returned yet, and any animated piece whose frames still need redrawing. Then try them in the game: **Shift+F2** in a debug build gives one of every decoration.

## The batches

| Batch | Pictures | What |
|---|---|---|
| A | 15 | Test set: park bench (3 views), patio chair (3 views), patio table, tree in a tub, lumen fungus, floor lamp, crate stack, Harbinger statue, potted sunflower, Duskwood fence, brick path |
| B | 13 | Floors |
| C | 10 | Fences and gates |
| D | 11 | Lights |
| E | 18 | Seats and tables |
| F | 12 | Plants |
| G | 15 | Big pieces and statues |
| H | 21 | Animated pieces, clutter, festival pieces |

## Rules this follows

The art style guide v3 (project doc `echo-landing-art-style-guide.md`), section 7 "Props: depth, shading and effort": top-down 3/4 view, big lit tops, darker fronts, near-black undersides, round forms shaded as volumes, textured surfaces, selective outlines, no circles, no ground shadows. Tables and chairs are separate pictures; every seat comes in four facings. The decorations design is the project doc `echo-landing-decorations.md`.

## Remaking this pack

`python3 tools/dev/decor/decor_handoff.py` rebuilds the zip from the current `art/decor/` (the references are whatever is in the game now, so after an import they show the new art).

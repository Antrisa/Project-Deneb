# Echo Landing: the Leviathan fight and the treasure floors, ChatGPT art handoff (2 Dec 2026)

Zachary, 2 Dec: "make placeholders then make a handoff".

The Leviathan boss fight on cavern floor 45 and the mine's treasure floors (10, 20, 30, 40) are in the game with stand-in art drawn by Claude's code (`tools/dev/mine_boss_art.py`). This pack is for redrawing that art in ChatGPT, one picture at a time. ChatGPT draws, and a script fixes what ChatGPT gets wrong (size, background, colours), builds the sheets the game reads and puts them in the game. No code changes are needed: the game scales each file to a set size on screen.

The item icons for the blaster, its upgrades, the power pack, the survey boots and the survey armour are already the artist's own (`art/items/`), so they're not in this pack. Only the Leech ring's icon is a stand-in.

**13 pictures.** Do `leviathan_idle.png` first: the other three Leviathan poses are drawn from it.

## The fight, in short

The Leviathan never leaves the water. It rises far out from the shore and throws rocks at you (a shadow grows where each will land), and only the blaster reaches it out there. Then it dives, and tentacles burst from four tide pools on the shore: each rears back, slams down along a red line, then lies stunned so you can hit it with your melee weapon. From half health it also beats the cavern roof with its flippers, and rocks fall all over the shore, each with a growing shadow. The design doc is the Project doc `echo-landing-leviathan-fight.md`.

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste. Each heading is the file name to save it as. |
| `refs/` | Each picture's current stand-in, enlarged on magenta. ChatGPT should keep its subject, layout and proportions, and draw it far better. |
| `palette/` | The master palette: `echo_landing_palette.png` (swatches with hex codes, attach it to ChatGPT), `.hex` and `.gpl` (for a pixel editor). |
| `look/` | `arena_at_game_size.png`: the stand-ins at the size the game shows them, beside a player, on the shore by the sea (3x). `leviathan_frames.png`: the eight frames of the Leviathan sheet and which ones are made from which picture. |
| `returns/` | Put ChatGPT's pictures here. |

## The pictures

| Save as | What | Becomes |
|---|---|---|
| `leviathan_idle.png` | The Leviathan risen from the water, facing you | frames 0, 1, 5, 6 and 7 of `art/boss/leviathan_boss.png` |
| `leviathan_rear.png` | Rearing back, a boulder raised behind its head | frame 2 |
| `leviathan_throw.png` | Lunging forward, the boulder just thrown | frame 3 |
| `leviathan_roar.png` | Head thrown back, roaring, both flippers raised to beat the roof | frame 4 |
| `tentacle_segment.png` | One round section of a tentacle, from above | `art/boss/tentacle_segment.png` |
| `tentacle_tip.png` | The tip of a tentacle, pointing right | `art/boss/tentacle_tip.png` |
| `boss_rock.png` | A thrown boulder of wet sea rock | `art/boss/boss_rock.png`, frame 0 |
| `boss_rock_falling.png` | A chunk of cave roof | `art/boss/boss_rock.png`, frame 1 |
| `tide_pool.png` | A tide pool in the shingle | `art/boss/tide_pool.png`, all three frames |
| `treasure_chest.png` | A Navy survey cache, shut | `art/lunar/treasure_chest.png`, frame 0 |
| `treasure_chest_open.png` | The same cache, open, light spilling out | `art/lunar/treasure_chest.png`, frame 1 |
| `blaster_bolt.png` | A blaster bolt, pointing right | `art/fx/blaster_bolt.png` |
| `leech_ring.png` | The Leech ring's inventory icon | `art/items/leech_ring.png`, icon 340 in `art/items.png` |

## How to make each picture

1. **Start a new ChatGPT chat** for the four Leviathan pictures, and another for the rest. A long chat drifts in style.
2. **Attach** `palette/echo_landing_palette.png` and the picture's reference from `refs/` (named in the prompt).
3. **For the rear, throw and roar poses, also attach your finished `leviathan_idle.png`,** and for the open cache your finished `treasure_chest.png`. The prompt asks ChatGPT to match it exactly.
4. **Paste the prompt** from `PROMPTS.md` (the whole grey block).
5. **Check what comes back** against the list below. If something's wrong, say so in one line and ask again, for example "cut the body off flat at the bottom, no water" or "the tip should point right".
6. **Download it** and save it in `returns/` under the exact file name from the heading.
7. **When you're done**, zip `returns/` and send it to Claude, or run the import yourself (below).

## What to check before saving

- **Only the palette's colours,** roughly. The script snaps every pixel to the palette, so close is fine, but a colour far from it will come out odd.
- **Light from the top left:** lit tops and left sides, darker fronts and right sides, near-black undersides.
- **No circles.** Round things (the tide pool, the tentacle section, the ring, the rocks) are faceted, with straight and 45-degree edges. This is a house rule for the whole game.
- **One subject on flat magenta** (#FF00FF), with nothing else: no floor, no water, no ground shadow, no glow, no text, no signature.
- **The same layout as the reference.**
- **Size doesn't matter.** ChatGPT never gets it right. The script shrinks each picture to the size the game expects.

### The Leviathan

- **Cut off flat at the waterline.** Draw only what's above the water and end the body in a straight edge along the bottom of the picture. No water, splash or ripples: the game draws the water round it, the foam where it meets the water, and the rings that spread out.
- **The same creature in all four:** same colours, markings and size. Make the idle first and attach it to the other three.
- **Centred, head in the upper middle.** The game reads the idle's outline: a bolt that hits any part of it above the water counts (less a little at each side, so a flipper's tip doesn't), and rocks fly from a point a third of the way down from its top, where its mouth should be.
- **Big and readable.** It's shown 8 tiles wide; a player is 1 tile wide and 2 tall.
- ChatGPT draws only the four poses. The script makes the rest from the idle: a second idle frame a breath lower, the hurt frame (one shade lighter all over), and the two sinking frames (cut lower and lower at the water).

### The others

- **Tentacle section:** round, not long. The game draws a tentacle as a chain of these, overlapping, getting smaller towards the tip, so it must look right overlapping copies of itself.
- **Tentacle tip and blaster bolt:** pointing straight to the **right**. The game turns them.
- **Tide pool:** the rim and the water only. The beach round it is the game's floor. ChatGPT draws the still pool; the script draws the bubbles for the bubbling and churning frames, because ChatGPT can't keep frames the same.
- **The cache:** the open one must match the shut one in size and angle, with its lid standing up behind it.
- **The ring:** an inventory icon, so a straight-on view like the other icons, filling about 20 of its 24 px.

## What ChatGPT doesn't draw

These are drawn by the game's code, so leave them out:

- the water round the Leviathan, its foam and ripples;
- the shadows that grow where rocks will land, and the red line where a tentacle will strike;
- the health bar, the red flash when it's hit and the white flash on a stunned tentacle;
- the camera shake;
- the Leviathan's frames 1, 5, 6 and 7, and the tide pool's bubbles (made by the import script).

## Exact file layouts

For anyone drawing by hand instead of with ChatGPT. Everything is at the game's 24 px a tile, on a transparent background, palette only.

| File | Size | Frames | Notes |
|---|---|---|---|
| `art/boss/leviathan_boss.png` | 1536 × 192 | 8 of 192 × 192: idle, idle (a breath lower), rear, throw, roar, hurt, half under, all but under | The waterline is y 168 in every frame: nothing below it. Centred left to right, the head in the upper middle, the mouth about a third of the way down from the top of the idle. The idle frame's outline is where bolts hit. The stand-in is coarser (1024 × 128); the game scales either to 8 tiles. |
| `art/boss/tentacle_segment.png` | 24 × 24 | 1 | Round. Drawn from about 22 px wide at the pool down to 12 px at the tip. |
| `art/boss/tentacle_tip.png` | 24 × 24 | 1 | Points right; the thick end at the middle of the left edge. |
| `art/boss/boss_rock.png` | 48 × 24 | 2 of 24 × 24: thrown, falling | |
| `art/boss/tide_pool.png` | 144 × 48 | 3 of 48 × 48: still, bubbling, churning | Fills 2 × 2 tiles; the game blocks those four tiles. |
| `art/lunar/treasure_chest.png` | 48 × 24 | 2 of 24 × 24: shut, open | Standing on the bottom row; one tile. |
| `art/fx/blaster_bolt.png` | 18 × 9 | 1 | Points right. |
| `art/items/leech_ring.png` | 24 × 24 | 1 | Inventory icon; copied into `art/items.png` slot 340 by `tools/dev/mine_boss_art.py`. |

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it yourself from the project folder:

```
python3 -I tools/dev/boss_art/boss_import.py returns/
```

It:
1. removes the magenta, and the pink edge ChatGPT leaves round things, and trims each picture;
2. shrinks it to the size above (the four Leviathan poses all by the same amount, set by the idle, so it doesn't change size between poses);
3. snaps every pixel to the master palette;
4. builds the sheets: the Leviathan's eight frames, the rocks, the pool's three frames, the cache's two;
5. writes them into `art/` and lists them in `art/hand_edited.txt`, so the stand-in script never overwrites them;
6. puts the ring into the icon atlas.

It says what's still to come. Then try it in a debug build: **Shift+F5** goes straight to the fight (with a blaster, power packs and a sword), and **Shift+F4** goes to the next treasure floor with its cache shut again.

## Rules this follows

The art style guide (Project doc `echo-landing-art-style-guide.md`): top-down 3/4 view, light from the top left, the 68-colour master palette, lit tops and darker fronts, faceted shapes with no circles, selective outlines on props, a warm dark-brown outline on creatures, no ground shadows (the game draws them).

## Remaking this pack

`python3 -I tools/dev/boss_art/boss_handoff.py` rebuilds the zip from what's in `art/` now (after an import, the references show the new art).

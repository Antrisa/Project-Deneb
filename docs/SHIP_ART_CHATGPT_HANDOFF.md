# Echo Landing ships, weapons and battle animations: ChatGPT art handoff (30 Nov 2026, updated 2 Dec)

Zachary, 30 Nov: "i want to redo ships and weapons and animations make a handoff and html of what we have so far for chatgpt to update art".

**Updated 2 Dec** with what has no picture yet:
- the six ships that are only floor plans so far (batch F): the four quest ships, the Seedship Hymn and the Glass warden;
- the eight new guns (batch G);
- the glass mote, the Glass warden's crew.

The new ships are designed from their floor plans (Zachary: "we will design the ship around the hull").

**And everything else in space** (Zachary: "i want to redo old art aswell" ... "add all"):
- the Chernobog repaints (batch H);
- the crew (batch I);
- the event pictures (batch J), which had their own pack;
- the backdrops and their planets (batch K).

The Shuttle Bay's picture of your ship is remade by the import from the new fighter hull, so it has no prompt.

Everything in space battles was drawn by Claude's code (`tools/dev/ship_art/`). This pack is for redrawing it in ChatGPT so it looks like FTL: hand-made, high-resolution pixel art with real depth. ChatGPT draws the pictures, and a script fixes what ChatGPT gets wrong (size, background, the pink edge, frame spacing) and puts them in the game. Claude's tools then rebuild everything that has to match the new art exactly: the cut-away interiors and the pieces ships break into.

**Start with `catalog/index.html`.** It shows everything in the game now: every ship (hull, Chernobog repaint, cut-away, break-up pieces), every gun's 6-frame animation playing, the effects and shots animating, the crew sheets, the event pictures and the backdrops.

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `catalog/` | `index.html`: the art in the game now, animations playing. Open it in a browser. |
| `PROMPTS.md` | One prompt per picture, ready to paste, in batches. Each heading is the file name to save it as. |
| `refs/` | The current version of each picture, enlarged on magenta. For ships, the cyan boxes are the rooms: the new hull must cover them. For guns and effects, the frames are laid out as ChatGPT should draw them. A new ship's reference is its floor plan: cyan rooms on a grey footprint (`<ship>_ref.png`, attach this one), with the full blueprint beside it for you (`<ship>_plan.png`: doors, airlocks, gun mounts, which rooms are empty). A new gun's reference is the gun it borrows for now. |
| `returns/` | Put ChatGPT's pictures here. |

## The batches

| Batch | What | Pictures |
|---|---|---|
| A | **Test set, do first:** your fighter, the Chernobog cutter, the burst laser (gun and store icon), the hit effect | 5 |
| B | The story and Chernobog ships: Ivan's flagship, Ana's corsair, the loyalist gunship, the covered fighter, the stronghold, the Nest | 6 |
| C | The culture ships: Terran patrol, Zaa'sh skiff, Collective freighter, Moogli trader, Scyldar lantern, Vuultam garden, Ervani courier, Arachnay weaver | 8 |
| D | The other 12 guns, each with its store icon | 24 |
| E | Fire, smoke, the missile and the two boarding pods | 5 |
| F | **New ships, designed from their floor plans:** Duelist's Fang (Zaa'sh), Hearthbarge (Collective, a hollow ring round a cargo well), Yard Breacher (Terran, a cross), Long Wren (Ervani, an arrowhead), Seedship Hymn (the Custodian mystery ship) and the Glass warden (the Custodian guardian, an enemy) | 6 |
| G | **New guns**, each with its store icon: Burst laser II, Breaching laser, Incendiary laser, Hull-buster missile, Pike beam, and the three Custodian guns (Prism lance, Choir emitter, Seed shard). Then the glass mote. | 17 |
| H | **Chernobog repaints** of the 8 culture ships. Do these after batch C: attach your new hull from C, and ChatGPT repaints it as a pirate-captured ship. | 8 |
| I | **Crew:** you, Freya, Ana, hired humans, Chernobog pirates, Terran marines and the six alien peoples. Each is one sheet of 20 frames in a 5 &times; 4 grid. | 12 |
| J | **Event pictures:** the supply cache, the nav beacon, the prayer buoy, the pirate market, the solar flare. Attach `refs/style_ships.png` with each. | 5 |
| K | **Backdrops:** the 12 scenes fights are fought in front of. Then the 3 planets the story's space scenes use. | 15 |

**Do batch A first** and check it in the game before the rest. If ChatGPT can't hold the style across a batch, start a new chat.

## How to make each picture

1. **Start a new ChatGPT chat for each batch.** A long chat drifts in style.
2. **Attach the picture's reference** from `refs/` (named in the prompt). You can also attach an FTL screenshot of your own for the look.
3. **Paste the prompt** from `PROMPTS.md` (the whole grey block).
4. **Check what comes back** against the list below. If it's wrong, say what's wrong in one line and ask again, for example "the nose should point right" or "the frames aren't the same gun".
5. **Download it** and save it in `returns/` with the exact file name from the heading: `starter_hull.png`, `burst_laser_weapon.png`, `burst_laser_store.png`, `hit_fx.png`, `missile_shot.png`.
6. **When a batch is done**, zip `returns/` and send it to Claude, or run the import yourself (below).

## The new ships (batch F)

These have never had a picture, so ChatGPT designs them rather than redrawing them. Each one is a floor plan: rooms in a shape that matters (the Hearthbarge is a hollow ring round an open cargo well, the Yard Breacher a cross, the Fang has stepped blade fins).

- **Attach `<ship>_ref.png`**, the cyan rooms on a grey footprint. The hull must cover every cyan box and follow the grey's outline: its steps, fins, pods and crosses.
  - It can add engines at the left, a nose at the right and armour round the edges, but not stretch into a different shape.
  - **Hollows stay open:** where the plan has magenta inside it (the Hearthbarge's cargo well, the warden's cage), the hull leaves it open to space.
- **Size and position don't matter.** The import finds the size and place that covers the rooms. It also has two cells of room each end for engines and a nose that run past the plan.
- **ChatGPT draws only the hull:** the outside, the rooms covered.
  - The import draws the cut-away (rooms, walls, consoles, airlocks) from the plan with the same tool that drew all the others.
  - It also makes the break-up pieces.
- **The glass mote** is the warden's crew: a small floating glass seed, 4 frames bobbing. The import uses those 4 frames for every row of a crew sheet, since it floats rather than walks.

## Crew (batch I)

The game's crew sheet has 12 animations, too many to ask for. ChatGPT draws 20 frames instead, in a grid of 5 rows of 4:

| Row | Frames |
|---|---|
| 1 | Walking toward you |
| 2 | Walking away |
| 3 | Walking right |
| 4 | Standing; at a console from behind; at a console from the side; kneeling to repair |
| 5 | Knocked out; punching; fire extinguisher; pistol |

The reference shows the character as they are now, in that grid. The import cuts the grid and shrinks everyone to the height crew stand at now, with their feet in the same place. It then spreads the frames over the game's 12 rows: idle and working bob a pixel, and fighting and shooting alternate with the side-on stance.

## Backdrops (batch K)

These fill the whole picture, with no magenta. Big things stay at the edges and in the corners, as now, because the two ships are drawn over the middle of each half. The import crops each to 640 &times; 360, then remakes the faded copies the fights use.

## What to check before saving

- **Ships face right:** nose on the right, engines on the left, seen straight from above. No engine flames (the game adds them).
- **The hull covers the rooms:** compare with the reference's cyan boxes; there should be armour all the way round them. New ships keep their plan's shape, hollows included.
- **Guns: six frames of the same gun** in a row: idle, two charging (more lights lit), ready (glowing), firing (muzzle flash, kicked back), recoil. The barrel points right.
- **Effects: the right number of frames** in a row (fire 4, smoke 4, hit 6), the same size. Fire and smoke loop.
- **Depth and detail,** like FTL: lit from the top left, bevelled plates, seams, rivets, vents, grime. Not flat.
- **Flat magenta (#FF00FF) background,** with nothing else: no stars, no frame, no text, no signature, no glow spreading onto the magenta.
- **Size doesn't matter.** The script fits everything.

## What ChatGPT doesn't draw

These come from Claude's tools, so leave them out:
- **The cut-aways** (`interior.png`: rooms, walls, consoles) and the dark frame round the rooms. The import lays the existing rooms over the new hull.
- **The break-up pieces** (`gib_N.png`) and your fighter's chips: re-cut from the new hulls automatically.
- **Engine flames, shields, doors, crew, room icons, laser bolts and beams:** the game draws them.
- **The faded backdrops** (`backdrops/far/`), the copies the fights use so the ships stand out: the import remakes them from the new backdrops.
- **The Shuttle Bay's picture of your ship** (`art/lunar/player_ship.png`): the import shrinks the new fighter hull to the bay's size and makes its four repair stages from it (wrecked, two half-repaired with grey primer on new parts, whole).

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it yourself from the project folder:

```
python3 tools/dev/ship_art/chatgpt/ship_import.py returns/ --mounts
```

For each picture it:
1. **Ships:** removes the magenta, fits the new hull onto the old one's footprint (so it covers the same rooms), lays the existing rooms, walls and consoles over it as the new cut-away, and warns if any room was left uncovered.
   - **A new ship (batch F):** fits the hull to its floor plan instead: the smallest size and the place that cover every room with some armour. Then it draws the cut-away from the plan and its dark frame. It warns if the hull couldn't cover the rooms, or if part of the picture ran past the ship's canvas.
   - **The glass mote** (`glass_mote_crew.png`): fits its 4 frames to 48 &times; 48 and makes its crew sheet.
2. **Guns:** cuts the strip into its 6 frames, scales them all the same, puts the mount at the left middle (64 &times; 24 a frame, Ivan's cannon 96 &times; 32). If ChatGPT drew only one gun, it makes the other five frames from it.
3. **Store icons:** fits them to 48 &times; 48.
4. **Effects:** cuts the strip into frames and fits them (fire and smoke 24 &times; 24, sitting on the floor of the cell; the hit 48 &times; 48).
5. **Shots:** the missile to 3 frames of 16 &times; 8 with a flickering flame added; the pods to 116 &times; 22.
6. **Crew** (`<kind>_crew.png`): cut from the 5 &times; 4 grid and made into the 12-row crew sheet.
7. **Event pictures** (`<name>_event.png`): fitted to their place on the event screen, as the event pack's import did, with the lamp found again for the ones that blink.
8. **Backdrops** (`<name>_backdrop.png`): cropped to 640 &times; 360, and the faded copies remade. **Planets** (`<name>_prop.png`): fitted to the old size.
9. **Your fighter** (`starter_hull.png`): also remakes the Shuttle Bay's picture of your ship.

After any ship, it re-cuts every ship's break-up pieces. `--mounts` also moves the gun mounts onto the new hull edges (it edits `scripts/ship_data.gd`; leave it off to keep the old mounts). Then try them in the game: **F4** starts a free flight, **F7** puts you at launch control for the first flight, and **F6** starts a boarding fight. **Shift+F7** unlocks every ship and flies the next one each time you press it, to see the new ships in a fight.

## Not covered yet

- **The prologue's ship** (the *Wandering Star*, `art/ships/needle/`) is the artist's own art and stays.

## Remaking this pack

`python3 tools/dev/ship_art/chatgpt/ship_handoff.py [out.zip] [catalog folder]` rebuilds the zip (and the catalog page) from the current art, so after an import the references and catalog show the new pictures.

# Echo Landing space art: fix round 2 (6 Dec 2026)

The second space art pack went into the game on 6 Dec (art24, `66d851d`). Everything from the first fix round came back right: the five plated hulls, the Terran patrol, your fighter's cockpit, the eight Chernobog repaints, the five event pictures and the Mother-Drone. So did the code patches. This round is small.

Zachary, 6 Dec, on the Zaa'sh ships: "the bells n shit from the zaa'sh looked bad not spacey, so they gone, im not 100 on they super bulbus one but they better."

## What to do

| What | Files |
|---|---|
| **Four plates still showing behind a hull:** Ana's corsair, Ivan's flagship, the Long Wren and the Arachnay weaver. | 4 |
| **The Arachnay weaver's Chernobog repaint**, on its fixed outline. Do it after the weaver. | 1 |
| **Optional: a slimmer Zaa'sh skiff**, and its repaint to match. | 2 |

Each picture has a prompt in `PROMPTS.md`, under a heading that names the file. The references are in `refs/`.

### The plates

The same problem as the five hulls in round 1. A flat plate in the shape of the ship's rooms is drawn behind the hull and shows round it wherever the armour is narrower than the rooms. It shows on Freya's bench, in event windows and on the break-up pieces.

| Ship | Where it shows | Canvas |
|---|---|---|
| Ana's corsair | between and behind the engines, and under the nose | 336 &times; 240 |
| Ivan's flagship | under the hazard-striped nose, at the lower right | 432 &times; 288 |
| Long Wren | behind both wing roots | 528 &times; 336 |
| Arachnay weaver | a flat purple rectangle sticking out past its head (milder: it's shaded) | 288 &times; 192 |

- **Remove the plate.** The ship's own armour must cover every room (the cyan boxes) with some armour round it. Where the hull is too narrow or too short, it gets wider or longer.
- **Keep everything else:** the design, colours and details. Keep the same canvas size and the rooms where they are.
- **References for each ship:**
  - `<ship>_fix.png`: the hull as it is in the game, with the rooms in cyan and the plate outlined in red;
  - `<ship>_hull_now.png`: the hull on magenta, to attach;
  - `<ship>_rooms.png`: the rooms at the hull's exact size, on the grey footprint the hull must cover at least. It lines up 1:1 with `hull.png`.
- **The weaver's repaint** (`hull_rabble.png`) has the same slab. Redo it on the fixed outline with the same pirate details (`arachnay_weaver_rabble_now.png`).

### Optional: a slimmer skiff

Zachary isn't sure about the skiff's round gourd shape. If you try it again:
- keep its style, colours, bone-white plates, bronze bands, rivets, two engines and the cockpit glass at the nose, and no bells or banners;
- make it slimmer and longer; a gentle waist is fine;
- it must still cover every room, on the same 288 &times; 192 canvas (`zaash_skiff_fix.png`);
- redo its Chernobog repaint to match, keeping its pirate details.

## Sending it back

- **Like last time:** a zip with `project/art/` in the game's folders. Put in only the changed ships, each with its `hull.png`, `interior.png`, `frame.png` and break-up pieces (and the `_rabble` set for a repaint), at the game's sizes, on transparent backgrounds. If a gun now sits somewhere new, include the mount patch as before.
- **Or from a ChatGPT image chat:** save each picture in `returns/` on flat magenta, under its heading's name from `PROMPTS.md`, and zip `returns/`. Claude's import fits them to their rooms.

## Checks before sending

- **Ships** face right, seen from above, with no engine flames.
- **Nothing flat behind any ship:** every room is covered by the ship's own armour.
- **Canvas size and room positions unchanged;** `<ship>_rooms.png` lines up 1:1 with `hull.png`.
- **Clean shading:** no blotches or noise, and no colour washes or see-through bands laid over a picture.

## Remaking this pack

`python3 -I tools/dev/ship_art/chatgpt/fix_handoff.py --round2 art [out.zip]` rebuilds the zip from the game's art.

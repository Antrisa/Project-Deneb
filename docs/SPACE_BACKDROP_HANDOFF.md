# Echo Landing: space backgrounds, ChatGPT art handoff (8 Dec 2026)

Zachary, 8 Dec: "space background i dont think is as exciting and colorful as FTLs art, give a new handoff to update space backgrounds".

Every ship fight is fought in front of one of 12 space scenes. They're the Space Backgrounds pack (640 × 360 pixel art), and the game also darkens them a lot so the ships stand out. Next to FTL's painted backgrounds they look flat and dull. This pack is for painting all 12 again in ChatGPT, FTL-style:

- **painted and colourful**, at full resolution;
- glowing nebulae and crisp stars;
- big detailed planets.

Each scene keeps its layout, because the game's new light animation is placed by it.

| File | Where it's used |
|---|---|
| `home.png` | Home orbit: every fight on the first ring |
| `empty.png` | Deep space: any zone |
| `asteroids.png` | Stops with the asteroids hazard |
| `comet.png` | Zaa'sh zone; Ana's fight |
| `eclipse.png` | Stops with solar flares; Ivan's fight |
| `ion_storm.png` | Stops with an ion storm; story scenes |
| `nebula.png` | Stops in a nebula; a story scene |
| `ice_field.png` | Reach and Collective zones |
| `ice_moon.png` | Collective zone |
| `moons.png` | Terran and Zaa'sh zones; the loyalists' fight |
| `ocean_planet.png` | Terran zone |
| `ringed_planet.png` | Reach zone; the picket and the Nest |

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per scene, ready to paste. Each heading is the file name to save it as. |
| `refs/` | Each scene as it is now, at 1920 × 1080. ChatGPT keeps its layout: where each thing sits and how big it is. |
| `check/` | For you, not for ChatGPT. Each scene with the parts a battle hides shaded, the two areas where ships sit outlined, and the spots the animation uses marked. Check what comes back against these. |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. **Start a new ChatGPT image chat,** and a fresh one when it starts to drift. About four scenes a chat works well.
2. **Attach that scene's reference** from `refs/` (named in the prompt). If you like, also attach an FTL screenshot of your own for the look; say "match this mood and colour, not its layout".
3. **Paste the prompt** from `PROMPTS.md` (the whole grey block). Ask for the widest picture it can make.
4. **Check what comes back** (below). If it's wrong, say what's wrong in one line and ask again, for example "the comet's head should be a third of the way across, not in the middle" or "no spaceships".
5. **Download it** and save it in `returns/` with the exact file name from the heading, for example `comet.png`.
6. **When you're done,** zip `returns/` and send it to Claude, or run the import yourself (below).

## What to check before saving

- **Colour and glow, like FTL:**
  - deep indigo, navy and violet sky, never flat black;
  - glowing nebulae with bright knots;
  - lots of crisp stars in different sizes and colours;
  - planets with a lit side, a thin bright rim of atmosphere and a soft edge into night.
- **Painted, not pixel art.** Sharp detail, no blur, no film grain, no chunky pixels.
- **Just space.** No spaceships, stations, satellites, people, text, logos, frame, border, lens-flare streaks or signature.
- **A calm middle.** Ships fight in front of it. The big bright things sit toward the edges and corners, as the prompt says.
- **Nothing important in the top or bottom eighth.** The battle screen is wider than the picture, so it cuts those off. The shading in `check/` shows how much.
- **The same layout as the reference.** In particular these need to stay where they are, because the animation is placed on them:
  - the **comet's** head;
  - the **eclipse's** dark disc;
  - the **ion storm's** clouds;
  - the **nebula's** cloud;
  - the **ice field's** rocks;
  - the **ice moon**.
- **A still picture.** No motion blur or streaks. The game does the moving.
- **Size:** any wide picture is fine. The import crops it to 16:9 about its middle and scales it to 1920 × 1080.

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it yourself from the project folder:

```
python3 -I tools/dev/space_art/backdrop_import.py returns.zip
```

For each picture it:
1. keeps the picture it replaces in `art/ships/backdrops/old/`, so the pixel-art pack isn't lost;
2. crops it to 16:9 about its middle and scales it to 1920 × 1080;
3. writes it to `art/ships/backdrops/`;
4. writes the copy the battles and the story's space scenes draw, `art/ships/backdrops/far/`. That copy is darkened only a little and keeps most of the colour. The old pack's copy lost almost half its colour and a third of its contrast.

It also writes a contact sheet of what came in, as the battle shows it. Add `--dry` to see only the contact sheet, without changing the game. Then try a fight: **F4** in a debug build starts a free flight. At 1080p the game draws the 1920-wide pictures at their own size, not in whole screen pixels like the old pack.

## How the game animates them

`scripts/space_life.gd` draws small moving things over every scene; ChatGPT draws only the still picture. On every scene:
- about 34 stars twinkle, picked from the picture's dark sky, never on a planet or a cloud;
- a shooting star goes by now and then;
- faint dust drifts past.

Each scene also has its own:

| Scene | Animation |
|---|---|
| ion storm | forked lightning flickers in the clouds |
| comet | sparks come off the head and drift down the tail |
| eclipse | sparks lift off the corona |
| nebula, ice moon | bright glints flash |
| ice field | glints flash; ice debris drifts past |
| asteroids, ringed planet | rock debris drifts past |
| home, ocean planet | a far-off ship's lights cross the sky |

The spots are kept in the picture's own terms (`LIFE` in that file). If a scene comes back with its comet or storm somewhere else, move that entry to match.

## Remaking this pack

`python3 -I tools/dev/space_art/backdrop_handoff.py [out.zip]` rebuilds the zip from the scenes in `art/ships/backdrops/` now.

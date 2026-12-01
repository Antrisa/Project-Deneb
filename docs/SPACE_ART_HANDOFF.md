# Echo Landing space events: ChatGPT art handoff (30 Nov 2026)

Zachary, 30 Nov: "lets have chatgpt do it write a handoff for space art".

When your ship drops out of a jump onto an event, the event screen shows what's out there. Most events show a ship, drawn from the battle hulls. Five events have no ship, so they have pictures of their own:

| File | Event | What it is |
|---|---|---|
| `cache.png` | Tumbling supply cache | A Terran supply crate, its lock burnt open |
| `nav_beacon.png` | Old navigation beacon | A pre-war Terran beacon still looping a dead schedule |
| `prayer_buoy.png` | A prayer buoy | A Zaa'sh shrine hung with bells and offerings |
| `pirate_market.png` | A pirate market | A hollowed asteroid strung with lights |
| `solar_flare.png` | Solar flare | The edge of a restless star, a flare lifting off it |

Claude drew stand-ins in code (`tools/dev/event_art.py`). They have shading, but Zachary wants them to look like FTL's ships: hand-made, high-resolution pixel art with real depth. This pack is for redrawing them in ChatGPT, one picture each. ChatGPT draws them, and a script fixes what ChatGPT gets wrong (size, background, the pink fringe) and puts the pictures in the game.

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste. Each heading is the file name to save it as. |
| `refs/` | Each picture's current stand-in, enlarged 2x on magenta. ChatGPT should keep its subject, layout and proportions, and draw it far better. |
| `style/` | The game's battle ships (`style_ships.png`), so the new pictures sit beside them. Attach it to every prompt. |
| `look/` | Each stand-in on the event screen as it looks in the game, so you can see the size it's shown at. |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. **Start a new ChatGPT chat** for these five, and a fresh one if it starts to drift.
2. **Attach two pictures:** `style/style_ships.png` and the picture's reference from `refs/` (named in the prompt). You can also attach an FTL screenshot of your own for the look.
3. **Paste the prompt** from `PROMPTS.md`.
4. **Check what comes back** against the list below. If something's wrong, say so in one line and ask again, for example "the lamp on top should be lit red" or "remove the glow around it".
5. **Download it** and save it in `returns/` with the exact file name from the heading, for example `cache.png`.
6. **When you're done**, zip `returns/` and send it to Claude, or run the import yourself (below).

## What to check before saving

- **Straight top-down, like FTL's ships,** lit from the top left: bright upper edges, darker lower edges, a shadow under every raised part.
- **Real depth and detail:** armour plates with seams, rivets, vents, hatches, cables, scuffs and grime. Not flat or smooth.
- **High-resolution pixel art:** crisp pixels with no blur and no painterly brush strokes.
- **Lamps lit but crisp:** no soft glow or haze spreading onto the background. The game adds the blinking.
- **One object on flat magenta (#FF00FF),** with nothing else: no stars, no planets, no frame, no text, no signature. The solar flare is the one exception (see its prompt).
- **The same subject and layout as the reference:** the beacon's wings to the sides, the buoy's yoke across, the market's mouth in the middle.
- **Size doesn't matter.** The script shrinks each picture to fit.

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it yourself from the project folder:

```
python3 tools/dev/space_art/space_import.py returns/
```

For each picture it:
1. removes the magenta, and the pink edge ChatGPT leaves round things;
2. trims it and shrinks it to the size the game expects, keeping its shape (the solar flare sits on the right edge);
3. finds the red beacon on the cache and the yellow lamp on the nav beacon, and records where they are in `art/ships/events/lamps.json`, so the game's blink lands on them;
4. writes it into `art/ships/events/`.

It doesn't snap colours to a palette: space art keeps its smooth shading, as FTL's does. Then try them in the game with **F4** in a debug build (a free flight). Jump to beacons until each event turns up.

## How the game moves them

`scripts/ship_event.gd` (`EVENT_ART`): the cache tumbles slowly and its beacon blinks, the nav beacon blinks and sends out a widening square, the buoy sways, the market bobs, and the flare pulses and flashes. ChatGPT draws only the still picture.

## Remaking this pack

`python3 tools/dev/space_art/space_handoff.py` rebuilds the zip from whatever is in `art/ships/events/` now.

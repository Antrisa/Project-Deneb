# Echo Landing battle drones: ChatGPT art handoff (7 Dec 2026)

Zachary, 7 Dec: "drones need updated art to reflect art style, and animation, for the attack drones since they fly around, FTL has most of them be a ball with a gun/turrent keeping aimed at the ship. idk about a ball but we need it to be somewhat round to have that same effect".

The game has four drones: the repair drone, which works inside your ship, and three you launch at the enemy:

- the **laser** and **ion** drones circle their ship and fire at its rooms;
- the **boarding** drone flies drill-first into a room and fights the crew there.

The three launched drones are Claude's stand-ins for now. This pack is for drawing them properly in ChatGPT, in the style of the battle ships. The repair drone is in too, as an optional redraw so the four match.

**The boarding drone aboard.** Once it breaks into their ship, it stands up as a **humanoid robot boarder**. You pick it in the crew panel and send it from room to room like any of your crew. Aboard, it's drawn from a crew sheet like the crew, so it walks, shoots and punches consoles. For now that sheet is Claude's stand-in, the Terran marine repainted as a robot. `boarding_drone_crew.png` is the last prompt, for the real one.

## Why round

The game turns the **whole drone** so that its gun stays aimed at the room it's going for, as it circles the enemy. That's how FTL's combat drones work. A round body turning in place looks like a turret tracking its target. A long one would look like it was spinning. So:

- each drone is **one still picture**, seen from above;
- the gun, the drill or the tool points **right**;
- the body is round: a disc, a ball, or a squat octagon.

## What ChatGPT draws, and what the game does

| ChatGPT draws | The game adds |
|---|---|
| One still per drone, gun (drill, tool) pointing right | The turning: always aimed at its target room; the boarding drone faces where it's flying or walking |
| Its lamp lit (crisp, no glow) | The lamp pulsing, and a thruster flicker at the back |
| Nothing at the muzzle | The shot: a flash at each muzzle, then the gun kicking back a pixel. Then the bolt |
| Nothing at the drill | Drilling: a shake and sparks at the point while it fights or wrecks a system |
| Nothing at the tool | Mending sparks, as the old repair drone has |

The import makes all of that from the one picture. It builds a sheet of 4 frames × 2 rows (`art/ships/drones/<name>.png`), the layout the repair drone always had: idle frames, then the shot (or the drilling, or the mending).

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per drone, ready to paste. Each heading is the file name to save it as. |
| `refs/style_ships.png` | The battle art the drones sit beside: the fighter, the burst laser, the ion blast gun, the old repair drone and a crew member. Attach it to every prompt. |
| `refs/<drone>_ref.png` | Each drone's stand-in (or, for the repair drone, the old one), enlarged on magenta. ChatGPT keeps the layout and draws it far better. |
| `refs/boarding_drone_crew_ref.png` | The robot boarder's stand-in crew sheet, laid out in the 5 × 4 grid ChatGPT draws. |
| `look/drones_turning.gif` | For you: the stand-ins circling an enemy ship, turning to keep their guns on it and firing, with the boarding drone flying in drill-first. |
| `look/size_in_game.png` | For you: how small the drones are next to a ship in a fight. |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. **Start a new ChatGPT chat** for the drones.
2. **Do the laser drone first.** The others attach it, so the set matches.
3. **Attach the pictures** listed under the prompt's heading, then **paste the prompt** from `PROMPTS.md`.
4. **Check what comes back** against the list below. If something's wrong, say so in one line and ask again, for example "make the body round, not long" or "point the gun right".
5. **Save it** in `returns/` with the exact name from the heading: `laser_drone.png`, `ion_drone.png`, `boarding_drone.png`, `boarding_drone_crew.png`, and `repair_drone.png` if you redo that one.
6. **Zip `returns/`** and send it to Claude, or run the import yourself (below).

## What to check before saving

- **Round body,** seen straight from above, with nothing that only works one way up (no writing).
- **The gun, drill or tool points right,** sticks out past the rim, and is narrower than the body.
- **Chunky and readable:** the drones are about 30 pixels across in a fight (see `look/size_in_game.png`). Big shapes, a dark outline, a lit lamp. Fine detail disappears.
- **The battle style:** the same high-resolution pixel art as the ships, lit from the top left, crisp pixels, no blur or painterly strokes.
- **No effects:** no muzzle flash, sparks, glow, haze or thruster flames. The game adds them.
- **One drone on flat magenta (#FF00FF),** with nothing else: no stars, frame, text or signature.
- **The ion and boarding drones look like the laser drone's family:** the same plates and colours, a different weapon.
- **The robot boarder** (`boarding_drone_crew.png`) is the same machine as the boarding drone, standing up: gunmetal plates with the drone's orange (cream would vanish on the ships' cream floors), a dark visor with an amber eye slit, clearly a robot. It has the crew sheet's 20 frames in a 5 × 4 grid, the same as the crew prompts in the big ship pack.

## Bringing the pictures in

Send the zipped `returns/` folder to Claude, or run this from the project folder:

```
python3 tools/dev/ship_art/chatgpt/ship_import.py returns/
```

For each `<name>_drone.png` it:

1. removes the magenta, and the pink edge ChatGPT leaves round things;
2. trims it and shrinks it onto its frame: 32 px, or 20 px for the repair drone. The middle of the round body goes on the frame's middle, where the game turns it;
3. makes the 4 × 2 sheet: the lamps pulsing, then the shot, the drilling or the mending;
4. writes it into `art/ships/drones/`.

`boarding_drone_crew.png` goes in like any crew sheet: it's cut, scaled to the crew's height and spread over the 12 rows the game uses (`art/ships/crew/boarding_drone.png`).

The game picks the new pictures up by themselves. To see them in a fight, use a debug build:

1. **Ctrl+Shift+F5** gives the flying ship a drone bay with the laser, ion and boarding drones, and 10 drone parts.
2. **F4** starts a free flight. Jump until a fight, then launch them from the strip under your ship.

The store cards and Freya's bench show the first frame.

## Remaking this pack

`python3 -I tools/dev/ship_art/chatgpt/drone_handoff.py` rebuilds the zip.

The stand-ins and the moving preview come from `python3 -I tools/dev/ship_art/drones2x.py --previews`. It only writes the stand-in sheets that aren't there yet, so it won't paint over ChatGPT's pictures. `--force` rewrites them.

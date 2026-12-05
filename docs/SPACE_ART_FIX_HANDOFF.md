# Echo Landing space art: fix round (5 Dec 2026)

The space combat art pack came back on 5 Dec (`Echo_Landing_Space_Combat_Art.zip`, made from art24 at `fef3154`). Most of it is ready for the game. This pack lists what's still missing and what needs redrawing, with a marked-up reference for each.

Zachary, 5 Dec: "new space art, anythiung missing check if it follows art rules, see if we need anything else", then "write a new handoff".

## What came back well: don't redo

- **Ships:** 16 of them are ready, with their hulls, cut-aways, frames and break-up pieces:
  - your fighter (apart from the optional cockpit touch below) and the covered fighter;
  - Ivan's flagship, Ana's corsair, the stronghold and the Nest;
  - the Collective freighter, Moogli trader, Scyldar lantern, Vuultam garden and Arachnay weaver;
  - the new Hearthbarge, Yard Breacher, Long Wren, Seedship Hymn and Glass warden.
- **Guns:** all 21, with their store icons.
- **Effects and shots:** fire, smoke, the hit, the missile and the two boarding pods.
- **Crew:** all 13 sheets, the glass mote included.
- **Backdrops:** the 12 scenes, their faded copies and the 3 planets.
- **The Shuttle Bay:** the four repair stages of your ship.
- **Drones:** the repair drone and its patch go in. The survey drone and the nine interior pieces are kept for later.

## What to do

| Batch | What | Files |
|---|---|---|
| A | **Six hulls:** five with a flat plate behind the ship, and the Terran patrol, which is covered in blotches. Optional: your fighter's cockpit corners. | 6 (+1) |
| B | **The 8 Chernobog repaints**, redone. Do these after A. | 8 |
| C | **The 5 event pictures.** They weren't in the pack. | 5 |
| D | **Optional: the Mother-Drone**, only if Zachary wants her redrawn. | 3 |

Each picture has a prompt in `PROMPTS.md`, under a heading that names the file. The references are in `refs/`.

### A. Six hulls

**A flat plate behind the ship (5 hulls).** The Duelist's Fang, the Ervani courier, the Zaa'sh skiff, the Chernobog cutter and the loyalist gunship each have a flat tan or brown rectangle drawn behind the ship. It is the size of the rooms and has a dark edge. It shows round the ship wherever the hull is narrower than the rooms: on Freya's bench, in event windows and on the break-up pieces. In a fight the cut-away mostly hides it.
- **Remove the plate.** The ship's own armour must cover every room (the cyan boxes) with some armour round it. Where the hull is too narrow or too short, it gets wider or longer.
  - For example, the Fang's spear has to stay thick until it is past the cockpit, and only then taper to its point.
- **Keep everything else:** the design, colours, details, fins, bells and banners.
- **References for each ship:**
  - `<ship>_fix.png`: the hull as it came back, with the rooms in cyan and the plate outlined in red;
  - `<ship>_hull_now.png`: the hull as it came back, on magenta, to attach;
  - `<ship>_rooms.png`: the rooms at the hull's exact size, on the grey footprint the hull must cover at least. It lines up 1:1 with `hull.png`.

| Ship | Canvas |
|---|---|
| Duelist's Fang | 720 &times; 384 |
| Ervani courier, Zaa'sh skiff, Chernobog cutter | 288 &times; 192 |
| Loyalist gunship | 240 &times; 192 |

**The Terran patrol: blotches.** Its white plates are covered in mottled pink, lilac and grey patches, like a compressed photo (zoomed in `terran_patrol_fix.png`), and its trim is lavender where Terran ships are white with blue trim.
- Redraw it with the clean, flat shading of the other ships: a few tones per plate, deliberate panel lines, rivets and vents.
- Make the lavender bands Terran blue, and keep the orange chevrons.
- Keep the design. Canvas 336 &times; 192.

**Your fighter (optional, small).** The cockpit's front corners run a few pixels past the nose (red in `starter_fix.png`). Broaden the nose just enough to cover them, but only if it keeps the look Zachary approved. Otherwise leave it.

### B. The Chernobog repaints

The 8 repaints came back as the same hull with a colour wash and a see-through red stripe laid over it. The brief asked for the ship the pirates captured and made their own. Each `<ship>_repaint_fix.png` shows three pictures: the hull, what came back, and the game's old repaint for the kind of change wanted.
- **Change the ship itself, not only its colours:**
  - rust and gunmetal patches;
  - welded plates over battle damage;
  - crude red stripes and hazard paint, painted onto the plates and following their shapes, not a band laid over everything;
  - spikes and trophies bolted on;
  - a skull plate;
  - scorch marks;
  - mismatched replacement panels.
- **Keep the outline:** the same rooms, size and layout. Spikes and trophies may stick out past the edge a little.
- **Same quality as the new hulls.**
- **The Ervani courier, Zaa'sh skiff and Terran patrol:** start from the fixed hull from batch A.
- **Each repaint keeps its own cut-away, frame and break-up pieces** (`interior_rabble.png`, `frame_rabble.png`, `gib_rabble_N.png`), as before.

### C. The event pictures

The five space-event pictures weren't in the pack:
- the supply cache;
- the old nav beacon;
- the Zaa'sh prayer buoy;
- the pirate market;
- the solar flare.

Each is one object shown in the event window; the flare is the edge of a star.
- **References:**
  - `<name>_event_ref.png`: the current picture;
  - `style_ships.png`: six hulls from the new pack, to match.
- **Sizes in the game**, on a transparent background:

| Picture | Size |
|---|---|
| Cache | 300 &times; 176 |
| Nav beacon | 300 &times; 300 |
| Pirate market | 520 &times; 330 |
| Prayer buoy | 280 &times; 320 |
| Solar flare | 400 &times; 330 |

- **Lamps:** the cache's red beacon and the nav beacon's yellow lamp blink in the game. Keep each lamp lit, near the top, in red and yellow. The import finds them again.

### D. The Mother-Drone (optional)

**The drone on the map doesn't fit the story.** The prologue says she lies "half sunk in the basalt", a sleeping seed of silver with violet crystal grown up through the cracks in her shell. The pack's drone is close to the game's, but the heap of rock round her has become feet on legs, so she stands up off the floor.

**Her two prologue strips are the wrong kind of picture.** In the game they hold only the light: the veins lighting up, the lens opening, the crystals catching the light. They are laid exactly over the drone on the map, and everything else in them is empty. The pack's strips have a whole drone in each frame, so the prologue would draw a second drone over the first.

The current drone already lines up with its light, its beam and the music, so this batch is only if Zachary wants her redrawn. If so, there are three files:
1. **`art/lunar/mother_drone.png`**, 312 &times; 192: 13 &times; 8 map tiles of 24 px, drawn 1:1 on the cavern map.
   - **Her pose:** half sunk in dark basalt, with no legs or feet, a crown of crystal where her tail broke open, and her ribs, glyphs, veins and cracks.
   - **Her lens:** on the blunt left end, facing left toward your ship, shut and dark. It is centred at (58, 84) and 34 px across. Keep it there: the beam to your canopy starts at it.
2. **`art/prologue/mother_drone_wake.png`**: 8 frames of 312 &times; 192 in a row (2496 &times; 192), played once at 5 fps when she wakes.
   - Light only, lined up pixel for pixel with the drone, and empty everywhere else.
   - Gold light runs out along her veins from the lens.
   - The lens blades turn and the iris opens by frame 6.
   - The crystals catch the light in frames 6 to 8.
3. **`art/prologue/mother_drone_pulse.png`**: 6 frames (1872 &times; 192), looping at 8 fps while she speaks.
   - A brighter band runs along her veins.
   - The crystals shimmer one after another.
   - The blades turn.

**References:**
- `mother_drone_fix.png`: the current drone, the pose to keep, beside the pack's;
- `mother_drone_wake_ref.png` and `mother_drone_pulse_ref.png`: the current strips, laid over the drone and then alone, as the files hold them.

Claude's tools remake the violet glow on the floor round her (`drone_glow.png`) from the new drone.

## Sending it back

- **Like last time:** a zip with `project/art/` in the game's folders. Put in only the files above, at the game's sizes, on transparent backgrounds. If you can, re-cut the break-up pieces for the changed hulls; Claude's tools can cut them otherwise.
- **Or from a ChatGPT image chat:** save each picture in `returns/` on flat magenta, under its heading's name from `PROMPTS.md`, and zip `returns/`. Claude's import fits them: hulls to their rooms, events to their places, and the lamps found again. The drone files go in as they are.

## Checks before sending

- **Ships** face right, seen from above, with no engine flames.
- **Nothing flat behind any ship:** every room is covered by the ship's own armour.
- **Clean shading:** no blotches or noise, and no colour washes or see-through bands laid over a picture.
- **Hulls and repaints** keep their canvas size and room positions; `<ship>_rooms.png` lines up 1:1 with `hull.png`.
- **Event pictures:** one object each, on a transparent background, with the lamps lit.
- **Drone strips** (if made): light only, lined up with the drone.

## Remaking this pack

`python3 -I tools/dev/ship_art/chatgpt/fix_handoff.py <pack>/project/art [out.zip]` rebuilds the zip from the returned pack and the game's art.

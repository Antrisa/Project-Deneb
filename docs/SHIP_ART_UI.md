# Echo Landing: ship art, ship UI and ship design (21 Nov 2026)

The instructions from `Echo_Landing_Ship_Art_UI.zip` (Drive), all in one doc. The templates and reference pictures are only in the zip.

This pack covers everything for the space side of the game: ships, crew, weapons, effects, the battle screen and the other ship windows. It also includes templates for **designing** ships, weapons, systems and crew, so Claude can turn your designs straight into game data.

Nothing here is final until you say so. Anything marked **(Claude)** is a suggestion.

## What's in the pack
| File | What it covers |
|---|---|
| `1_SHIP_ART.md` | How to draw a ship: the cell grid, the hull and the cut-away interior, and which ships are needed |
| `2_CREW_ART.md` | Crew in battle (small top-down sprites), the repair drone, and the crew species |
| `3_WEAPONS_AND_EFFECTS.md` | Weapons on the hull, shots, hits, fire, breaches, explosions, space drones, store pictures |
| `4_SHIP_UI.md` | The battle screen, the event window, the store, the ship screen, the jump map, backdrops |
| `5_DESIGN_SHIPS.md` | A fill-in template for designing a ship, with two filled-in examples |
| `6_DESIGN_WEAPONS_SYSTEMS_CREW.md` | Templates and rules for weapons, systems, drones, augments and crew, and how ships work in a fight |
| `7_MORE_LIKE_FTL.md` | Everything that would make the space side play more like FTL: what's built, what's planned, and suggestions |
| `templates/` | Blank grids and sheets at the exact sizes, plus `_guide` versions with labels |
| `reference/` | What the game looks like now, the existing ship art, and the map mock-ups |

## Three decisions to check first (Claude)
1. **One room cell is 24 × 24, the same as one station tile and one character wide.**
   - Ships are drawn at the station's pixel size. **In battle each ship has a window of its own, and the game fits the ship to it** (Zachary, 21 Nov): as big as fits, at a whole number of screen pixels per art pixel so it stays crisp. A small ship is shown bigger; only a ship too big for its window is shrunk.
   - The same picture works in the Shuttle Bay and in battle. The starter fighter is exactly 7 × 4 cells (168 × 96) and shows at 2× in battle.
   - How big each size shows: section 1.1. The battle screen: section 4.3.
2. **Every ship is drawn facing right, nose pointing right.** When a ship is an enemy, the game mirrors it so it faces left.
   - One picture serves as both an enemy and a captured ship you fly.
   - Avoid writing or numbers on hulls, because they would read backwards when mirrored.
3. **The game draws all words and numbers, and fills the bars.** You draw the frames, buttons, icons and bar segments; the game puts text and values in them. That keeps the text crisp and easy to change.

## Order of work (Claude's suggestion)
1. The starter fighter's cut-away interior, and the repair drone (`1_SHIP_ART.md` section 3, `2_CREW_ART.md` section 3).
2. The four story ships: the Chernobog Cutter, Ivan's flagship, Ana's corsair and the loyalist gunship. Each needs a hull and an interior.
3. ~~The battle UI kit~~: not needed now; the ship screens use the datapad's parts (section 4).
4. Weapons, shots, hits, fire and explosions (`3_WEAPONS_AND_EFFECTS.md`).
5. Crew sprites: a human crew member and a Chernobog pirate first.
6. ~~The event window and the store window~~: built in the datapad style; only store pictures (section 3.5) are wanted.
7. Backdrops for the four zones.
8. Your new ship, weapon and system designs, written with the templates in files 5 and 6.

## Rules for every picture
- **Crisp pixel art:** each pixel fully solid or fully see-through. No soft edges, no anti-aliasing, no blur, no resizing after drawing.
- **Exact sizes,** with no margins or padding unless a template has them.
- **PNG files,** with exactly the names and folders given.
- **Lit from the top left,** matching the station art.
- The station palette and the existing ship are in `reference/`.

## Sending it back
- Zip the pictures in their folders as named (`art/ships/...`, `art/ui/ship/...`).
- Put your design sheets (files 5 and 6, filled in) at the top of the zip.
- Partial sets are fine. Anything the game finds, it uses, and the rest stays drawn in code.

---

## 1. Ship art

### 1.1 The cell grid
- A ship is built on a grid of **cells, each 24 × 24 pixels** (one station tile). Rooms are made of whole cells, and walls run along cell edges.
- **Common room sizes:** 1 × 1, 2 × 1, 1 × 2 and 2 × 2 cells. Long bays like the starter fighter's weapon pod (4 × 1) are fine.
- **One cell holds one crew member** standing still. A 2 × 2 room holds four.
- **How big a ship shows in battle** (21 Nov; on a 1920 × 1080 screen, where the battle page is 768 × 432 at 2 screen pixels per page pixel). The ship has 364 × 194 page pixels in your window and 244 × 150 in the enemy window, after room for its shield bubble:

  | Ship size | In your window | In the enemy window |
  |---|---|---|
  | up to 5 × 3 cells (120 × 72) | 2× | 2× |
  | up to 6 × 4 cells (144 × 96) | 2× | 1.5× |
  | up to 7 × 4 cells (168 × 96), the starter | 2× | 1× |
  | up to 10 × 5 cells (240 × 120) | 1.5× | 1× |
  | up to 10 × 6 cells (240 × 144) | 1× | 1× |
  | up to 15 × 8 cells (360 × 192) | 1× | 0.5× |
  | bigger | 0.5× | 0.5× |

- **Largest sizes, to stay at 1× or more:**
  - Player ships: **15 × 8 cells (360 × 192).** (This replaces 12 × 9: a ship 9 cells tall would be shown at half size.)
  - Enemy ships: **10 × 6 cells (240 × 144).** The Nest and other stations can be bigger; they will be shown at half size, or get a bigger window later.
- A ship's crew, drone and room markings are scaled with it. Small ships are enlarged to 2× at most.
- The picture's size is the grid's size: width = cells across × 24, height = cells down × 24. The hull can include cells with no room in them (noses, fins, engine pods).
- Templates (made before the two windows, so a row or two bigger than the new largest sizes):
  - `templates/ship_grid_player_max_12x9.png`: use at most 8 rows;
  - `templates/ship_grid_enemy_max_10x8.png`: use at most 6 rows;
  - the `_guide_x4` versions, which number every cell

### 1.2 The files for one ship: `art/ships/<ship id>/`
| File | What it is |
|---|---|
| `hull.png` | The ship from outside, rooms covered. Used in the Shuttle Bay, on enemies before your sensors see inside, and on the jump map. |
| `interior.png` | **Same size.** The cut-away: the hull outline and edge plates, then every room's floor, inner walls (2 px on the cell edges), and a console or machine where the room's system sits. Leave door gaps in the walls; the game draws the doors. |
| `gib_1.png` … `gib_5.png` | **Same size.** The pieces the ship breaks into when destroyed, each picture showing only its piece. Three to five pieces. |
| `thruster.png` (optional) | The engine flame: 4 frames of 24 × 24 side by side, pointing left (out of the back). The game places it at the engine points in the design. If missing, a shared flame is used. |

**What the game draws on top:** doors, system icons, damage tint, fire, breaches, low-oxygen tint, crew, weapons on their mounts, shields and targeting.

**Weapon mounts:** the design (file 5) says which cell and which edge each weapon sits on. Draw a small hardpoint there in `hull.png` and `interior.png`; the weapon picture goes on top.

### 1.3 The starter fighter (done, 21 Nov)
Redrawn by Claude after the intro movie and approved by Zachary: plane wings with an orange band, twin engine pods
out behind, a teal canopy, crisp pixel art with shading and depth. Drawn by `tools/dev/ship_art/starter.py`
(`pixkit.py` does the shading), which writes `art/ships/starter/hull.png`, `interior.png` and the Shuttle Bay's
four repair stages in `art/lunar/player_ship.png`.

```
. E W S C C .      E  Engines (feeding the pods)       S  Shields
. E D O C C .      W  Weapons (the gun breech)         O  Oxygen
                   D  Drone bay (the drone's pad)      C  Cockpit, 2 x 2 under the long canopy
```

- A single-seat fighter (Zachary): behind the cockpit are sealed machinery bays the player can't enter; the repair
  drone gets into them through small hatches. Other ships are walkable all through.
- Guns sit near the wing tips; the thrusters glow at the back of the pods.

### 1.4 Ships needed
Sizes are Claude suggestions. Design each one with the template in file 5.

| Ship id | Who | Size (cells) | Notes |
|---|---|---|---|
| `starter` | you | 7 × 4 | Interior only (section 1.3) |
| `rabble_cutter` | Chernobog raider | 5 × 4 | Small, patched, spiky. The first fight. |
| `ivan_flagship` | Ivan (boss) | 9 × 6 | Big and ugly. A heavy gun mount for his overcharged cannon. (Was 9 × 7; 6 rows keeps it at 1×.) |
| `ana_corsair` | Ana (boss) | 7 × 5 | Sleek and fast, a navigator's ship: big engines, small guns. |
| `loyalist_gunship` | Ivan's loyalists | 5 × 4 | A Chernobog cutter variant with more guns |
| `covered_fighter` | you (Freya's quest) | 9 × 5 | The tarp-covered fighter in the bay (`reference/tarp_fighter_x3.png`). Your first bigger ship, with a crew deck and walkable rooms. |
| `terran_patrol` | Terran patrol | 7 × 5 | Clean white and blue, by the book |
| `zaash_skiff` | Zaa'sh pilgrims / duellists | 6 × 4 | Bone and bronze, ribbed, a shrine mast |
| `collective_freighter` | Collective convoy / distress | 8 × 5 | Patched cargo modules, green-grey, mismatched |
| `moogli_trader` | stores | 6 × 5 | Round, cargo pods, bright colours |
| `ooma_ship` | Ooma (special merchant) | 7 × 5 | Scyldar: sea-creature shapes, teal and coral |
| `pirate_stronghold` | special sector | 8 × 6 | A small asteroid base with turrets. The smaller strongholds after the Nest. |
| `rabble_nest` | the Nest (one-time raid) | 10 × 6, or bigger | The Rabble's main asteroid base, filling the enemy window. Bigger than 10 × 6 shows at half size unless it gets a bigger window. |

### 1.6 Double resolution: every ship at 48 px per cell (21 Nov, drafts)
Zachary: "lets double the pixels", then "lets do all the ships before we add to game". Every ship is now drawn at
**48 art pixels per cell** (twice the detail; rooms are still counted in cells). Mock-ups, not in the game yet.

| Script (`tools/dev/ship_art/`) | Ships |
|---|---|
| `kit2x.py` | Shared helpers: plates, nozzles, turrets, windows, stencils, wear, the lineup sheet |
| `rabble_cutter_2x.py` | Chernobog cutter, 6 × 4 (approved) |
| `fleet2x.py` | Terran patrol 7 × 4, Zaa'sh skiff 6 × 4, Vuultam garden ship 7 × 4, Moogli trader 6 × 4, Ervani courier 6 × 4, Scyldar lantern ship (Ooma) 7 × 4, Arachnay weaver 6 × 4, Collective freighter 8 × 5 |
| `story2x.py` | Starter fighter 7 × 4 (same approved shape), Ivan's flagship 9 × 6, Ana's corsair 7 × 5, loyalist gunship 5 × 4, covered fighter 9 × 5 |
| `bases2x.py` | Pirate stronghold 8 × 6, the Rabble's Nest 10 × 6, and `piratize2x()`: a Chernobog repaint of every culture ship |

Run any of them from the repo root: `python3 -I tools/dev/ship_art/fleet2x.py <out dir>`.

**In the game (21 Nov):** the battle screen takes a per-ship `"art_scale"` (2 for these) and `"art"`/`"interior"`
paths; ships with art are mirrored to face you. The **Chernobog cutter** is the first one in: 6 × 4 cells with six rooms
(engines, crew, shields, weapons, oxygen, a 1 × 2 cockpit) and eight doors, cut away by `kit2x.interior()`; its
`ROOMS` and `DOORS` in `rabble_cutter_2x.py` must match `ShipData.ENEMIES["rabble_cutter"]`.
Rooms hold **consoles, not furniture** (Zachary, 21 Nov): one console in each shields, weapons, engines and cockpit
room, where crew stand on station and boost the system (shields recharge faster, weapons arm faster, engines and
the cockpit add evasion). Oxygen and crew rooms are bare deck. A console never sits where a door is: the cockpit's goes on its front wall,
the others on a top wall, else bottom, left or right, in the first cell with a door-free outside wall there; crew stand
in the middle of that cell (`kit2x.console_at()` and `ShipBattle._console_at()` keep in step).
**Special weapon rooms** (Zachary, 21 Nov, like FTL): a ship with a special weapon has a room and console for it.
Ivan's flagship has a Cannon room (above the crew deck): crewed, the overcharged cannon charges faster; damaged, it
can't charge, and a hit there drains it.

**System icons** (Zachary, 21 Nov: room markings "like FTL", then "i like FTLs better ... make it closer to that"):
`art/ui/ship/icons_systems.png`, chunky solid icons pixelled on a 16-px grid with a dark outline and doubled to
32 × 32, drawn by `tools/dev/ship_art/icons2x.py` (each icon is a little text grid there, easy to edit) in this
order: shields, engines, weapons, oxygen, cockpit, drones, cannon, medbay, crew, doors, sensors. White, so the game
tints them. They mark each system's room (16 × 16 cell pixels, in the middle; grey working, red damaged; rooms with
no system get a name tag instead) and sit under each power column on the system bar (green powered, grey off, red
damaged), like FTL. To redraw them by hand, keep the sheet's order and size.

**Doors: only as many as the layout needs** (Zachary, 21 Nov: "you dont need to have so many doors"). Every room
must be reachable, but most rooms don't need a door on every shared wall. The cutter is a compact block, so its eight
doors are fine; bigger ships should use fewer, more like FTL's corridors and chokepoints.
**Guns attach to the hull's sides, FTL-style** (Zachary, 21 Nov: "in ftl the stick the weapons equiped on the side
like attached"). The ship art doesn't change: a ship's `"mounts"` are points just outside its hull edge, near the
front, in the order guns fill them (top front, bottom front, top back, bottom back). Whatever guns a ship spawns with
go on the first mounts; the game draws each gun there (mirrored with the ship, pointing at you), and its shots leave
from it. Every ship gets enough mounts for the most guns it can carry.

**All the ships are in (21 Nov):** the four story enemies (`ENEMIES` and `ANA_SHIPS`, rooms in `story2x.py`
INSIDES) and the eight culture ships (`ShipData.CULTURE_SHIPS`, generated from `fleet2x.py` INSIDES, with first-guess
stats). Every culture ship also comes Chernobog-repainted (`hull_rabble.png`, `interior_rabble.png`, same rooms):
`ShipData.enemy("<id>_rabble")` flies it as a pirate with Chernobog lasers.
Your fighter's battle art is double resolution too (sealed dark bays, the cockpit; `starter.py` now only makes the
Shuttle Bay's 1x repair stages). The covered fighter has walkable rooms (`ShipData.COVERED_FIGHTER`, not wired in
until crews come). The pirate stronghold and the Nest are in `ENEMIES` (rooms inside the fortress walls, guns on the
turret rings, no engines so no evasion; `bases2x.py --install .`). Install art with
`python3 -I tools/dev/ship_art/fleet2x.py --install .` or `story2x.py --install . <ids>`.

**Breaking up** (Zachary, 21 Nov: "add animation for ship destruction like FTL it breaks into pieces, with some ship
innards attached, for player destruction an emergency jump back to the station with some bits breaking off"):
`tools/dev/ship_art/gibs2x.py` cuts every installed ship into 3 to 5 pieces (`gib_N.png`, `gib_rabble_N.png` for
repaints; each the hull's size, holding only its piece). Along each torn edge the piece shows the cut-away's deck
and walls, a charred rim, sparks, and pipes and cables hanging out. An enemy blown apart flashes with blasts, then
splits; the pieces drift out from the middle, turn and fade (a ship won by downing its crew stays whole). When
you're beaten, three bits break off your fighter (`chip_N.png`, leaving `interior_broken.png`), the fold drive
glows as it charges, and the ship stretches into a streak and is gone in a flash: "Emergency jump: heading home".
The fold jump streaks away the same way. Re-run `gibs2x.py .` after changing any ship's art.

**Shield bubble** (Zachary, 21 Nov: "instead of a blue line an actual bubble"): drawn by the game over each ship
while its shields are up, FTL-style: see-through blue, a faint hex pattern that shows more toward the edge, and a
bright rim (an extra outer ring with two or more layers). A blocked shot sends a ripple out from where it met the
bubble and makes it flare for a moment. Made once per bubble size; no art needed.

**How the art is fitted:** the battle screen uses each ship's
`art_scale` (2 for these): the picture is fitted on its art pixels, while rooms, crew and the drone stay in 24-px cell
units. At 1080p a 2x ship shows at 1 screen pixel per art pixel, so it looks the same size as a 1x ship did at 2x.

### 1.5 Style by faction (Claude)
- **Terran:** white hull, orange or blue trim, 45-degree plates, like your fighter.
- **The Chernobog:** rust and gunmetal, welded patches, red stripes, spikes and trophies.
  (Zachary, 23 Nov: the pirates are the **Chernobog**; Ivan himself is "the Rabble", so the Rabble's Reach and the Rabble's Nest keep their names. Ids and files stay `rabble_*`.)
- **Zaa'sh:** bone-white and bronze, ribbed like a carapace, small bells and banners.
- **Collective:** green-grey, utilitarian, bolted-together modules that don't quite match.
- **Moogli:** rounded, cheerful colours, lots of cargo racks and hanging goods.
- **Scyldar (Ooma):** smooth, finned, teal and coral, like something from the sea.

---

## 2. Crew art (in battle)

**Done (22 Nov, Claude):** `tools/dev/ship_art/crew2x.py` draws twelve crew sheets in `art/ships/crew/<kind>.png`,
FTL-style mini people drawn on a 24-px grid at the ships' own pixel size (Zachary, 22 Nov: they were too big, so
they're no longer doubled; about half a room cell tall, standing a little toward their console): 48 × 48 frames
with the 24 × 24 figure in the middle and its waist at (24, 28), 4 across, 11 rows (walk down, up, right;
idle; typing at a console facing up, right, down, 4 frames with the hands taking turns on the keys; repairing with a
wrench and sparks; knocked out; fighting, fists up with a jab and a hook (used for boarders smashing a system); putting out a fire with an extinguisher; shooting a little blaster, row 11, for crew fights, with laser bolts drawn by the game). Crew stand in the middle of room cells, one to a cell, and walk cell to cell through the doors (22 Nov); the console's cell is kept for whoever mans it. Kinds: `player` (you,
in a dark grey and orange space suit with a teal visor and a backpack, so no customisation is needed), `human`,
`freya` (as her NPC: long blonde ponytail, goggles up, dark tank top with brown overall straps, boots), `ana` (as
her NPC: dark hair with a red streak, black jacket over a white shirt), `rabble_pirate` (red bandanas),
`terran_marine` (white armour, blue visor), `zaash` (green, bone crest), `arachnay` (four arms, red eyes, a
person's top half on spider legs), `moogli` (green, round, frog eyes), `ervani` (fox ears, muzzle and tail),
`vuultam` (dark green hair with leaves), `scyldar` (a fin). In battle each crew member walks facing the way they go, works their
console facing its wall, repairs with the wrench, sprays a burning room with the extinguisher, and lies down when
knocked out; you stand at your cockpit console. The fighting row is ready for boarding, which isn't in the game yet. Chernobog ships and Chernobog repaints are crewed by `rabble_pirate`, Terran patrols by
`terran_marine`, each culture ship by its own people, and the Collective freighter by a mix. The plan below is the
original brief.


Inside ships, crew are small **top-down** sprites, one per cell, like FTL's. They are separate from the 24 × 48 station sprites.

### 2.1 A crew sheet: `art/ships/crew/<id>.png` (96 × 216)
Frames of **24 × 24**, 4 across, 9 rows. Keep the body inside the middle 18 × 18, so two crew in neighbouring cells don't touch. `templates/crew_sheet_template.png` is the blank; `templates/crew_sheet_guide_x4.png` labels it.

| Row | Animation | Frames |
|---|---|---|
| 1 | walk down | 4 |
| 2 | walk up | 4 |
| 3 | walk right (mirrored for left) | 4 |
| 4 | at a station, facing up (working a console) | 2 |
| 5 | repair, facing up (tools, sparks) | 4 |
| 6 | fight, facing right | 4 |
| 7 | put out a fire, facing up | 4 |
| 8 | knocked out (lying down) | 1 |
| 9 | idle, facing down | 2 |

### 2.2 Who needs a sheet
- **Hired crew, one sheet per species** (Claude). The game tints the uniform, so leave uniforms a plain mid grey.
  - human
  - zaash
  - arachnay (four arms)
  - moogli
  - ervani
  - vuultam
  - scyldar
- **Enemies:**
  - `rabble_pirate`: human, rust and red, bandana or mask;
  - `rabble_zaash`: a Zaa'sh pirate;
  - `terran_marine`: white armour.
- **Residents who can crew** (at 6 hearts):
  - `freya`: work overalls and goggles;
  - `ana`: pilot's jacket with the torn-off insignia.
- **You:** `player`. One neutral sheet in your colours for now. A version layered like the character creator can come later.

### 2.3 The repair drone: `art/ships/crew/repair_drone.png` (96 × 48)
- **Row 1:** moving, 4 frames: a small hovering bot with a little bob.
- **Row 2:** repairing, 4 frames: arms or welder out, with sparks.
- It is your first crew member: you select it and send it bay to bay. Make it readable at a glance and a little cute. Yellow and white matches the current stand-in.
- Templates: `templates/drone_sheet_template.png` and `templates/drone_sheet_guide_x4.png`.

### 2.4 The crew list
The crew list cards on the left of the battle screen show each crew member's **idle frame** (row 9, frame 1). No separate faces are needed.

---

## 3. Weapons and effects

Everything faces or flies **right**. The game mirrors pictures for enemies.

### 3.1 Weapons on the hull: `art/ships/weapons/<weapon id>.png`
- **Small weapons:** 6 frames of **24 × 24** side by side (144 × 24). **Large weapons** (beams, heavy guns): 6 frames of **48 × 24** (288 × 24).
- **The frames:**
  1. idle
  2. charging 1
  3. charging 2
  4. ready (a glow)
  5. firing 1 (muzzle flash)
  6. firing 2 (recoil)
- The barrel points right, and the mount sits at the left middle of the frame.
- Templates: `templates/weapon_small_strip.png` and `templates/weapon_large_strip.png`, with `_guide` versions.
- **Weapons in the game now:**
  - `burst_laser` (yours, small, two shots);
  - `rabble_laser` (small);
  - `heavy_laser` (small, bigger barrel);
  - `ivan_cannon` (large, Ivan's overcharged gun).

### 3.2 Shots: `art/ships/shots/<type>.png`
3 frames of **16 × 8**, flying right (`templates/projectile_strip.png`). One per kind of shot:

| Type | Look (Claude) |
|---|---|
| `laser` | A short bright bolt; colour per faction: yours orange-red, Chernobog green |
| `heavy_laser` | A thicker, longer bolt |
| `ion` | A blue crackling orb |
| `missile` | A small missile with a flame trail |
| `flak` | Three small shards (the game scatters them) |
| `cannon` | Ivan's: a big gold slug |

**Beams** are drawn as a repeating segment. `beam_<id>.png` is 8 × 6 with 2 frames, plus `beam_<id>_end.png` (8 × 8, 2 frames) for where it hits.

### 3.3 Effects: `art/ships/fx/<name>.png`
6 frames of **24 × 24** unless noted (`templates/impact_strip.png`).

| Name | What |
|---|---|
| `hit` | A shot hitting the hull: flash, debris |
| `ion_hit` | Blue static crawling over a room |
| `shield_hit` | A ripple on the shield. The game places it on the shield's edge, facing the shot. |
| `fire` | One cell on fire. **4 frames, looping.** |
| `breach` | A hole in the floor, air rushing out. 4 frames, looping. |
| `smoke` | Light smoke for damaged rooms. 4 frames, looping. |
| `sparks` | Repair sparks. 4 frames. |
| `teleport` | Crew beaming in or out (later: boarding) |
| `ship_explosion` | **8 frames of 64 × 64** (`templates/explosion_strip.png`). The game plays several over a dying ship while the gibs drift apart. |

The jump effect (stars stretching into streaks) is drawn by the game.

### 3.4 Drones outside the ship (later): `art/ships/drones/<id>.png`
4 frames of **16 × 16** each.
- `combat_drone`: flies round the enemy and shoots;
- `defence_drone`: shoots down incoming missiles;
- `boarding_drone`: punches into an enemy room.

### 3.5 Store pictures: `art/ships/store/<id>.png`
**48 × 48**, one per thing you can buy: each weapon, drone, augment and system. They're shown in the store and on the ship screen. Draw them like item icons: the object on its own, a little angled, with a dark outline.

---

## 4. Ship UI

**Decided (Zachary, 21 Nov): the ship screens use the Terran field datapad's look**, from the Space UI pack. Its parts (the housing, panel liner, icons and fonts) are the datapad's own, already in `datapad/art`, so **no new UI art is needed** for the ship screens. The pack's ships were not used; ships and interiors will be redrawn.

All four screens (battle, jump map, event window, store) are drawn on one **768 × 432 page**, the same page the datapad uses, fitted to the window with whole-pixel steps (`ui/ship_screen.gd`). **The game draws all text and numbers.** Mock-ups: `datapad_map_x2.png`, `datapad_event_x2.png`, `datapad_store_x2.png` and `battle_two_windows_x2.png` in the Drive folder.

### 4.1 Look
The datapad's case with its TERRAN | FIELD DATAPAD title row; cream panels with an icon and a heading; dark green-grey scope windows (warmer grey for the enemy) with a grid, ticks and corner marks; orange accents.

### 4.2 Optional later: a ship kit, `art/ui/ship/`
Not needed now: the datapad parts cover every screen. These would only replace shapes the game draws itself (power bars, pips, icons).
| File | Size | Notes |
|---|---|---|
| `panel.png` | 24 × 24, **nine-slice** | Every window and box. 8-px corners. See `templates/nine_slice_guide_x8.png`. |
| `panel_dark.png` | 24 × 24, nine-slice | Inset areas inside panels (text boxes, slots) |
| `button.png` | 4 frames of 24 × 24, nine-slice | Normal, hover, pressed, disabled |
| `button_blue.png` | 24 × 24, nine-slice | A choice that needs something you have (an event choice, as in FTL) |
| `tab.png` | 2 frames of 24 × 24, nine-slice | Tab, and tab selected |
| `power_bar.png` | 4 frames of **16 × 5** | One power bar segment: powered (green), unpowered (dark), damaged (red), ion-locked (blue) |
| `hull_pip.png` | 3 frames of **6 × 10** | One hull point: full (green), low (red, when hull is a third or less), empty |
| `shield_pip.png` | 2 frames of **12 × 12** | Shield layer up, and down |
| `charge_bar.png` | 3 frames of 8 × 4, three-slice | Weapon and fold drive charge: left end, middle (repeats), right end |
| `icons_systems_16.png` | 16 × 16 each | **White on clear**; the game tints them green, red, grey or blue. Order in `templates/icons_systems_16_guide.png`. |
| `icons_resources_12.png` | 12 × 12 each, in colour | Hull, fuel, missiles, drone parts, Scrip, crew, shield, evasion, oxygen, power. Order in `templates/icons_resources_12_guide.png`. |
| `icons_map_12.png` | 12 × 12 each | Beacon, distress, store, special, stronghold, the Landing, your ship, visited. Order in `templates/icons_map_12_guide.png`. |
| `cursor_target.png` | 2 frames of 16 × 16 | Aiming a weapon |
| `cursor_move.png` | 16 × 16 | Ordering crew or the drone to a room |
| `door.png` | 4 frames of 24 × 4 | A door, closed to open, lying along a cell edge. The game turns it for vertical walls. |
| `select_ring.png` | 24 × 24 | Drawn round a selected crew member or the drone |

### 4.3 The battle screen
Mock-up: `battle_two_windows_x2.png` (Zachary, 21 Nov: "seperate each ship in the combat screen into like two screen so we can resize the ship"). Page positions, on the 768 × 432 page:
- **Top strip (y 55 to 71):** your hull pips, shields, evasion and oxygen; the fold drive bar; Jump and Auto(fire).
- **Your window (53, 75, 388 × 218):** your ship, fitted to the window (section 1.1), with its shield bubble.
- **The enemy window (447, 75, 268 × 218):** a band along the top with their name, hull, shields, evasion and crew; their ship below it, fitted the same way.
- **Shots** leave one window and come in from the near edge of the other, as in FTL.
- **Bottom panels (y 297 to 380):** Reactor (power bars per system; click to add, right-click to take away), Weapons (a card per slot: name, charge bar, what it's doing), Aboard (you and the drone; later the crew list).
  - **The bars are kept from fight to fight (6 Dec).** Zachary: "i had 4 to weapons one to engine and every jump it reset back to defult". Each ship keeps how you last set its bars and which guns you'd switched off (`main.gd ship_power`, saved with the hangar, each player's own in co-op; `ship_battle.gd _keep_power`, `_restore_power`). A bar that's down only because its system is damaged or ionised keeps what you'd given it. The first flight's teaching fight starts as written. Not run in Godot.
- **Bottom row:** what's happening or what to do next, and Pause / Resume.

### 4.4 Arriving at a stop, and the event window
Built (21 Nov); mock-up `datapad_event_x2.png`. The stop is shown in a scope window at the top, the event in a panel below that grows with the text.
- **Arriving (Zachary, 21 Nov):** your ship jumps to the stop, the backdrop changes, and **a window comes up**, like FTL, instead of dialogue boxes.
- **The window:** a title, the text, then up to four choice buttons, and an outcome strip with resource icons and numbers.
- **Your ship in the scope (6 Dec):** the ship you're flying, from its own hull picture; it was always the first fighter (Zachary: "these events dont show your ship just the starter ship"). In co-op each game shows its own player's ship (`ship_event.gd _my_ship`). Not run in Godot.
- **Choice states:**
  - normal and hover;
  - **blue**: needs something you have (a crew member, a weapon, the drone);
  - **grey**: needs something you don't have.

### 4.5 The store window
Built (21 Nov); mock-up `datapad_store_x2.png`. Slots are 98 × 112 page pixels, with the 48 × 48 store picture.
- **Tabs:** Weapons, Systems, Crew, Drones & parts, Augments, and a Buy / Sell switch.
- **Item slots:** the 48 × 48 store picture, the name and the price. States: normal, hover, picked, empty.
- **Item details** on the right.
- **Bottom:** resources (fuel, missiles, drone parts), and hull repair (repair 1, repair all).

### 4.6 The ship screen (from the SHIP button)
Layout: `templates/ui_ship_screen_x2.png`.
- **Tabs:**
  - **Upgrades:** each system's bars, with an upgrade button and price; the reactor.
  - **Crew:** names, species, skills, and dismissing someone.
  - **Equipment:** swap weapons and drones in and out of slots; cargo.
- Upgrade bar segments use `power_bar.png` plus one more frame: **bought but not powered** (outlined).

### 4.7 The jump map
Built (21 Nov); mock-up `datapad_map_x2.png`. The map is drawn by the game with the zone colours in the datapad's scope, with the next stop and your ship's stores beside it. No art is needed; 12 × 12 stop icons could replace the dots later.

### 4.8 Backdrops: `art/ships/backdrops/<name>.png`
Zachary's Space Backgrounds pack (24 Nov; its new version 25 Nov), 640 x 360: `empty` (open space), `home` (home orbit), `ringed_planet` (inside the rings), `moons` (twin moons), `ice_moon` (fractured ice moon), `ocean_planet`, `asteroids` (asteroid belt), `ice_field` (drift ice field), `comet` (twin-tail comet), `nebula` (jade nebula), `ion_storm`, `eclipse` (eclipse passage); and three props in `props/` (`rust_planet`, `cratered_moon`, `belt_moon`).
- The originals are kept as they are. `tools/dev/backdrop_depth.py` writes darkened, duller copies to `far/` (Zachary's pick C, 24 Nov: less colour and contrast, toward deep navy, a touch of the scope's grey-green) so ships and effects never get confused with the scene behind them.
- The battles use `far/` (`ship_battle.gd`, the stop's backdrop from `main.gd _backdrop_for`), and since 25 Nov so do the story cutscenes' space panels (`story_scenes.gd`: the prologue's ambush, the Shepherd's storm, the vision). The ember planet revealed when the storm ends keeps its glow (the original `props/rust_planet.png`).
- The event window on arrival still draws the stop as plain shapes.
- New pack versions: copy the pack's `art/ships/backdrops/` over the repo's, then run `python3 -I tools/dev/backdrop_depth.py`.

---

## 5. Designing a ship

Copy the template below for each ship. Claude turns it into game data (`scripts/ship_data.gd`) and checks that the layout works: every room reachable, doors on shared edges, weapon mounts on the hull. Rules for each system and weapon are in file 6.

### The template
```
SHIP: <name>
Id: <short id, lowercase, no spaces, e.g. rabble_cutter>
Faction: Terran | Chernobog | Zaa'sh | Collective | Moogli | Scyldar | other
Used by: player | enemy | both (an enemy you can capture and fly)
How you get it: shipyard (price) | quest | capture | not flyable
Size: <cells across> x <cells down>        (player max 15 x 8, enemy max 10 x 6; nose pointing right)

Layout: one character per cell. "." = hull with no room. The same letter = one room
(its cells must touch). Use any letters you like and list them under Rooms.
  . . . .
  . . . .

Rooms:
  <letter> = <room name>, system: <shields | engines | weapons | oxygen | medbay | drone control |
             teleporter | cloak | cockpit | sensors | doors | repair drone bay | none>, crew can enter: yes/no
Doors: between cells, e.g. (2,1)-(3,1). Airlocks (doors to space): cell and edge, e.g. (0,2) left.
Weapon mounts: 1 = cell (x,y) top edge, 2 = ...      (one per weapon slot)
Engine flames: cell (x,y) left edge, ...

Hull: <points>                      (starter 12, Chernobog Cutter 8, Ivan 14)
Reactor: <bars>                     (starter 6)
Systems, max bars / starting bars:  e.g. Shields 4/2, Engines 3/1, Weapons 4/2, Oxygen 2/1
Subsystems:                         e.g. Cockpit 1, Sensors 1, Doors 1
Weapon slots: <n>    Starting weapons: <ids>
Drone slots: <n>     Starting drones: <ids>
Augment slots: <n>   Starting augments: <ids>
Crew: <how many>, <species>, <who stands where>
Quirk: <one line: what makes this ship different to fly or fight>

As an enemy:
  Behaviour: aggressive | careful | flees when hull is low | offers to surrender when hull is low
  Targets: what its guns go for first (e.g. your shields, your weapons, at random)
  Drops: Scrip, fuel, missiles, parts, items, chance of a weapon

Look: notes for the art (shape, colours, details)
```

### Example 1: the starter fighter (in the game now, on the new grid)
```
SHIP: Your fighter
Id: starter
Faction: Terran
Used by: player
How you get it: you crashed in it; Tikka repairs it
Size: 7 x 4

Layout:
  . W W W W . .
  . L D S S C .
  . L D S S C .
  . E E E E . .

Rooms:
  W = Weapons bay, system: weapons, crew can enter: no (the drone can)
  E = Engine bay, system: engines, crew can enter: no (drone)
  L = Life support, system: oxygen, crew can enter: no (drone)
  D = Drone bay, system: repair drone bay, crew can enter: no (drone's home)
  S = Shields, system: shields, crew can enter: no (drone)
  C = Cockpit, system: cockpit, crew can enter: yes (only you fit)
Doors: none for crew. Drone ducts link D to W, E, L and S. A hatch from C to S.
Weapon mounts: 1 = cell (4,0) right edge, 2 = cell (4,3) right edge
Engine flames: cell (1,0) left edge, cell (1,3) left edge

Hull: 12
Reactor: 6
Systems: Shields 2/2, Engines 2/1, Weapons 2/2, Oxygen 1/1
Subsystems: Cockpit 1, Repair drone bay 1
Weapon slots: 2    Starting weapons: burst_laser
Drone slots: 0
Augment slots: 1
Crew: you (cockpit) and the repair drone
Quirk: sealed bays, so the drone is the only one who can repair; nobody can board you, and you can't board anyone.

Look: the existing white-and-orange fighter. The interior is tight machinery bays, ducts and one seat.
```

### Example 2: a Chernobog Cutter (a proposal; the game uses an outline for it now)
```
SHIP: Chernobog Cutter
Id: rabble_cutter
Faction: Chernobog
Used by: both (capturable)
How you get it: capture contract
Size: 5 x 3

Layout:
  . W W W .
  E S C C P
  E O C C P

Rooms:
  W = Gun deck, system: weapons, crew can enter: yes
  E = Engines, system: engines, yes
  S = Shields, system: shields, yes
  O = Oxygen, system: oxygen, yes
  C = Crew deck, system: none, yes
  P = Cockpit, system: cockpit, yes
Doors: (0,1)-(1,1), (0,2)-(1,2), (1,1)-(2,1), (1,2)-(2,2), (2,0)-(2,1), (3,1)-(4,1). Airlock: (0,2) left.
Weapon mounts: 1 = cell (1,0) top edge, 2 = cell (3,0) top edge
Engine flames: cell (0,1) left edge, cell (0,2) left edge

Hull: 8
Reactor: 6
Systems: Shields 2/2, Engines 1/1, Weapons 2/2, Oxygen 1/1
Subsystems: Cockpit 1, Doors 1
Weapon slots: 2    Starting weapons: rabble_laser, rabble_laser
Crew: 3 rabble_pirate: one in the cockpit, one on the gun deck, one on shields
Quirk: cheap and nasty: two light lasers that fire close together to get past one shield layer.

As an enemy:
  Behaviour: aggressive; flees when hull is low (charges its fold drive)
  Targets: your shields first, then at random
  Drops: 30-50 Scrip, sometimes a hull plate or a missile

Look: rust and gunmetal, a welded-on gun deck, a red stripe, spikes on the bow.
```

---

## 6. Designing weapons, systems, drones, augments and crew, and how a fight works

Numbers in the game now are marked **(now)**; everything else is **(Claude)** until you decide. All of it is first guesses to tune in play.

### 6.1 Weapons

#### Template
```
WEAPON: <name>
Id: <short id>
Type: laser | ion | missile | beam | flak | bomb | special
Size: small (24 x 24 on the hull) | large (48 x 24)
Power: <bars it needs>          Charge time: <seconds>
Shots per volley: <n>           Damage per shot: <hull points>
Ammo: none | 1 missile per volley
Shield: stopped by a layer | pierces 1 layer | ignores shields
Extras (chance per hit): fire <%>, breach <%>, ion <seconds the room's system is locked>,
        crew damage <amount>, stun <seconds>
Price: <Scrip>     Where sold: stores | special merchant | quest | capture
Description: <one line for the store>
```

#### Kinds of weapon (Claude, after FTL)
| Type | How it plays |
|---|---|
| **Laser** | Bursts of shots. Each shot is stopped by a shield layer, so several shots strip shields and the rest get through. |
| **Ion** | Knocks off a shield layer and locks the system for a few seconds, but does no hull damage. **Needed for capture contracts.** |
| **Missile** | Uses a missile, but ignores shields. Good at starting fires and breaches. |
| **Beam** | Charges slowly, then sweeps a line across rooms. A shield layer cuts its damage by one. Strong once shields are down. |
| **Flak** | A cloud of shards. Each can be dodged; lots of hits on shields. |
| **Bomb** | Teleported into a room, ignoring shields. Needs a teleporter or a special weapon. |

#### Weapons in the game now
| Id | Type | Power | Charge (s) | Shots | Damage | Notes |
|---|---|---|---|---|---|---|
| `burst_laser` | laser | 2 | 9 | 2 | 1 | Yours |
| `rabble_laser` | laser | 1 | 11 | 1 | 1 | Chernobog |
| `heavy_laser` | laser | 1 | 14 | 1 | 2 | Ivan, Ana |
| `ivan_cannon` | special | 0 | 16 | 1 | 3 | Ivan's second phase; a hit on his weapons room drains it |
| `missile_launcher` | missile | 1 | 12 | 1 | 2 | Straight through shields; uses one of your missiles a shot (enemies have their own). Terran patrols carry one |
| `cutting_beam` | beam | 1 | 12 | 1 | 1 | Cuts a 40-px line across rooms; any shield stops it. Zaa'sh skiffs carry one |
| `heavy_beam` | beam | 3 | 16 | 1 | 2 | Cuts a 56-px line; each shield layer takes 1 off. Beams never knock shields down |

**Rare weapons with special effects** (Zachary, 21 Nov: "a couple more weapons with rare effects, like a load up two
shot missile that can shoot one or load up two, poison, ION, fire beam, and some others"). Marked `"rare"` for
special merchants and events; the Moogli trader carries them for now.

| Id | Kind | Power | Charge (s) | What it does |
|---|---|---|---|---|
| `twin_missile` | missile | 2 | 9 a load | Loads two missiles one after the other. Aim once one is in to fire it now, or aim before and it waits to fire both. One missile each |
| `ion_blast` | ion | 1 | 8 | No hull damage. Knocks a shield layer off and jams the shields for 4 s; with shields down, shuts the room's system off for 6 s (blue) |
| `toxin_dart` | poison | 1 | 11 | Fills the room with gas for 6 s that hurts the crew inside (12 health a second). Shields stop it; your suit keeps it off you |
| `fire_beam` | beam | 2 | 14 | Sets every room it cuts across on fire. Any shield stops it |
| `flak_cannon` | flak | 2 | 13 | Three 1-damage shards scattered over the rooms round the target: strips shields |
| `chain_laser` | laser | 2 | 12 | Two shots; each volley in a row charges 25% faster (twice at most), back to normal when unpowered |

**Fire:** a burning room loses a bar of its system every 3 s and hurts the crew in it (6 a second) for 12 s, or
less: their crew go and put it out (each one working there makes it burn out 4 times as fast), and on your ship the
repair drone does. **Gas** just hurts the crew in the room. **Ion** shows as a blue room, and the system's icon goes
blue on the room and the system bar.

**Weapon art (21 Nov, Claude):** `tools/dev/ship_art/weapons2x.py` draws every gun as a six-frame strip in
`art/ships/weapons/<id>.png` (idle, charging 1 and 2, ready glowing, firing with recoil and a muzzle flash, firing 2;
64 × 24 art px a frame with the mount at (6, 12); Ivan's cannon 96 × 32, mount (8, 16); redrawn with more detail
after Zachary's "models need detail": shaded housings, seams, rivets, vents, hoses, status and charge lights, banded
barrels, muzzle shrouds), the missile in `art/ships/shots/missile.png`, and 48 × 48 store
pictures in `art/ships/store/<id>.png`. The battle draws each gun on its mount in the frame that matches its
charge, mirrored with enemy ships; lasers fly as glowing bolts, missiles as the sprite nose-first, and beams as a
hot line from the gun with the cut glowing on the rooms it crosses. All of them are for sale at the Moogli trader.

### 6.2 Systems
**Main systems** take reactor power, one bar at a time. **Subsystems** don't: they work, or they don't, and their bars come from upgrades.

| System | Kind | What each bar does |
|---|---|---|
| **Shields** | main | Every 2 bars = 1 layer. A layer stops one shot, then recharges in 2.5 s **(now)**. |
| **Engines** | main | +5% evasion per bar **(now)**. The fold drive charges faster. |
| **Weapons** | main | Each weapon needs its own power to charge. |
| **Oxygen** | main | Refills the air in every room. At 0 the air drains. (Now: one air level for the whole ship. Later: each room on its own.) |
| **Medbay** | main | Heals crew standing in it; more bars heal faster. |
| **Drone control** | main | Powers drones; each drone needs its own power. |
| **Teleporter** | main | Sends up to 2 crew to board the enemy and brings them back. Recharges between uses. |
| **Cloak** | main | A few seconds where every shot at you misses. Your weapons pause while it lasts. |
| **Cockpit** | sub | Needs someone in it, or no evasion and no jump. +5% evasion when crewed **(now)**. |
| **Sensors** | sub | 1: see your own crew everywhere. 2: see inside the enemy. 3: see their weapons charging. |
| **Doors** | sub | Open and close doors from the screen (to vent fires, or let air out on boarders). More bars make doors tougher against boarders. |
| **Repair drone bay** | sub | The starter's drone works (when this bay is damaged, the drone works at half speed **(now)**). |
| **S.A.R.A. uplink** | special | No room. +1 shield layer while you're near the Landing (ring 1). Story fights use it **(now)**. |

#### Rooms and hazards (Claude)
- **Damage:** a hit on a room knocks bars off its system (shown red) until someone repairs it **(now)**. A blast
  (`art/ships/fx/hit.png`, 6 frames, about a cell wide) goes off where the shot lands. Consoles are smaller
since 22 Nov (`kit2x.CONSOLE_DEPTH`, `CONSOLE_ALONG`).
- **Air (now, 22 Nov):** every room has its own air, 0 to 1. Life support fills every room (0.04 a second for each
  bar; a ship without an oxygen system has scrubbers worth one bar); with it down, every room leaks 0.012 a second.
  An open door evens out the two rooms either side. Rooms with thin air turn red; below 0.15 crew choke (5 health a
  second). The OXYGEN readout is the whole ship's air; when the cockpit runs out you're on your suit, which holds 25
  seconds (the readout says SUIT AIR), then "Your suit runs out of air".
- **Airlocks (now, 22 Nov):** every ship has 1 airlock (6 rooms or fewer) or 2 (one on top, one underneath): a
  yellow-and-black striped hatch in an outside wall (`kit2x.pick_airlocks`; the ship's `"airlocks"` in
  `ship_data.gd`). Click one of yours to open it: the room's air streams out into space (0.35 a second). Never in the
  cockpit, never on a console's wall. Enemies vent a burning room with an airlock when none of their crew are in it
  or on the way, and shut it once the fire is out.
- **Fire (now):**
  - burns as three small fires in every cell of the room, with smoke rising (`art/ships/fx/fire.png`, `smoke.png`,
    4 frames of 24 × 24 each, at the ships' pixel size);
  - eats air (0.03 a second), hurts crew, and knocks a bar off the room's system every 3 seconds;
  - with air above 0.4 it reaches the next room every 8 seconds: through an open door, or a shut one 1 time in 3,
    never through an airlock;
  - crew put it out (spraying it), your drone puts it out, and below 0.12 air it chokes out five times as fast;
  - the first time your ship burns, S.A.R.A. explains the drone and the airlocks.
- A system knocked right out (every bar red) smokes too.
- **Breach:** a hole that lets the air out of the room until someone patches it.
- **Ion:** locks the room's system for a few seconds (blue).

### 6.3 Drones (Claude)
```
DRONE: <name>      Id: <id>      Power: <bars>      Price: <Scrip>
Kind: combat | defence | anti-boarder | repair | boarding
What it does: <one line>
```
Ideas:
- **combat drone:** a small laser that orbits the enemy;
- **defence drone:** shoots down missiles;
- **anti-boarder drone:** fights boarders inside your ship;
- **hull repair drone:** after a fight, patches a few hull points.

### 6.4 Augments: ship modifications (Claude)
```
AUGMENT: <name>    Id: <id>    Price: <Scrip>    Where: store | quest | special merchant
What it does: <one line>
```
Ideas with residents behind them:

| Augment | What it does | From |
|---|---|---|
| Bram's salvage arm | +15% Scrip from wrecks | Bram |
| Moogli price ledger | 10% off in stores | Moogli traders, Ooma |
| Tikka's coil tune | Weapons charge 10% faster | Tikka's quest |
| Zaa'sh prayer bell | Crew take 15% less damage | Tar'Besh |
| Precursor shard | Shields recharge 20% faster | the caverns |
| Freya's patch kit | Repairs 1 hull after every jump | Freya |
| Collective long-range scanner | See what's at the stops next to you before you jump | a convoy |

### 6.5 Crew

#### Species (Claude, for hired crew)
| Species | Strength | Weakness |
|---|---|---|
| Human | Learns skills twice as fast | none |
| Zaa'sh | +50% damage in fights | Repairs 25% slower |
| Arachnay | Four arms: repairs twice as fast | 20% less health |
| Moogli | +10% Scrip from fights and events | 20% weaker in fights |
| Ervani | Puts out fires twice as fast | none |
| Vuultam | Slowly heals others in the same room | Fights 25% weaker |
| Scyldar | Loses health far slower without air | Slower on foot |

#### Skills (Claude, after FTL)
- **The skills:** piloting, engines, shields, weapons, repair and combat. Each has three levels, and improves with use.
- **What a level gives:** a crew member at a station gives that system a bonus, larger as the skill rises. For example, a gunner at the weapons station makes weapons charge 10% faster, rising to 20%.

#### Health
- Crew have 100 health.
- At 0: **Freya and Ana** (named crew) leave the run and wake in the station's Medbay, a bit angry with you;
  **hired crew die** (Zachary, 22 Nov; replaces "knocked out, not killed").

#### Hiring
- At Eshu's Post & Privateer Dispatch once he arrives, and sometimes in stores and events.
- Freya and Ana can join at 6 hearts, with an extra bonus at 8.

### 6.6 How a fight works: what the game will do (Claude)
**Enemy crew:**
- Start at their stations (cockpit, weapons, shields, engines) and stay there. A manned station gives its bonus.
- **Damage:** when a room is damaged, the nearest crew member who isn't at a vital station walks there and repairs it. If nobody is free, the shields operator goes, then the gunner.
- **Fire:** the nearest crew put it out. If there's no one free, they vent the room by opening an airlock.
- **Boarders:** crew in the room fight. If they're losing, others come to help. Badly hurt crew walk to the medbay if there is one.
- **Low hull:** each enemy has a behaviour from its design. It may charge its fold drive and flee, or offer to surrender (Scrip, fuel or parts to let it go). Capture contracts want it beaten another way: knock out the crew and keep the ship.

**Your crew:**
- Stay where you put them. They repair the room they're in, fight boarders in it, and put out fire in it.
- A **"Return to stations"** button sends everyone back to their saved stations.
- The repair drone is the first lesson in this.

**Enemy targeting:**
- Each design says what an enemy aims for first, such as your shields or weapons.
- Smarter enemies switch targets to finish off a damaged system.

**Boarding (decided 22 Nov; full rules in `claude/echo-landing-boarding.md`):**
- **Boarding pods** instead of a teleporter: a room you install, only as big as its hatches (Zachary, 22 Nov): one
  launch hatch on every floor tile, and only crew standing on a hatch go. The covered fighter's is one cell, four
  hatches, so its pod carries 4; the cell beside it is a small crew deck. LAUNCH on the system bar, then click an enemy room: the pod flies across like a
  missile that always hits, and your crew appear in that room and fight. RECALL brings them back once the room has
  recharged. Tabs: `art/ui/ship/pod_tabs.png`; pods: `art/ships/shots/pod.png`, `pod_rabble.png`
  (`tools/dev/ship_art/pods2x.py`); icon `pods` (last in `icons_systems.png`).
- **Emergency tether** (an upgrade): a boarder who goes down over there reappears in your pod room at very low
  health.
- **Crew who go down:** Freya and Ana leave the run and wake in the station's Medbay, a bit angry with you; hired
  crew die.
- **Medbay:** a room you install where crew heal (a green cross on each cell's floor).
- The covered fighter's crew deck is now its pods room and its hold its medbay. Enemies with pods board you the
  same way. Knock out every enemy crew member and the ship is yours: a capture.
- **In battle now (22 Nov), tried with F6** in editor or debug builds: the covered fighter with you, Freya and two
  hired hands against a Chernobog cutter that boards back; each press flips the tether on or off. Click a crew member
  (on either ship, or their name in the Crew panel), then a room, to send them there. At home they repair, put out
  fires, heal in the medbay and man stations (shields, weapons, engines, and the cockpit for evasion); over there
  they knock a bar off the room's system every 4 seconds while nobody stops them. Anyone sharing a room with the
  other side fights. Their defenders come one for each of your boarders; their boarders wreck your systems room
  by room. The LAUNCH and RECALL tabs sit at the right of the Crew panel.
- **Getting other ships (Zachary, 22 Nov):** in the normal game, through Freya's quest (the covered fighter) and
  Eshu's capture contracts.

---

## 7. Making the space side more like FTL

Tick what you want. **Built** means it's in the game now; **Agreed** means you've asked for it and it's planned; **Suggested** is Claude's idea.

### Built
- [x] Real-time battle that pauses with Space; you give orders while paused
- [x] Reactor power moved between shields, engines, weapons and oxygen
- [x] Shield layers that recharge; evasion from engines and the cockpit
- [x] Aiming weapons at enemy rooms; hits damage the room's system
- [x] The repair drone as a crew member you send bay to bay
- [x] Fold drive charge and jump (not in story fights)
- [x] The jump map with five rings and four zones; the first flight's locked route
- [x] Losing wakes you in the Medbay; Freya repairs the ship
- [x] Ivan's and Ana's story fights; S.A.R.A.'s shield uplink near home

### Agreed (planned)
- [x] **Arriving at a stop:** the jump, the stop in a scope, then the **event window**, instead of dialogue boxes
- [x] **Store window** like FTL's: repairs, fuel, missiles, weapons, crew, drones and augments, to buy and sell
- [ ] Normal runs: random events and distress signals (you're writing them), stores, special sectors
- [ ] The Nest raid, then a smaller pirate stronghold each run; Ooma's ship as the special merchant
- [x] **Enemy crew at their stations**, walking off to repair (fires come later)
- [x] **The datapad look** for every ship screen, and the battle in two windows that fit each ship
- [ ] Bigger ships with crew decks; hired crew at Eshu's; Freya and Ana as crew
- [ ] **Boarding** and teleporters; capture contracts
- [ ] Ship art from your redrawn ships and interiors, and more ships, weapons and systems from your designs

### Suggested (Claude)
1. **Ship screen with upgrades.** Spend Scrip on system bars and reactor power between fights. This is FTL's main way of getting stronger, and a good Scrip sink.
2. **Crew skills** that improve with use, and bonuses for manning stations.
3. **Fires, breaches and oxygen per room.** Venting rooms by opening doors and airlocks.
4. **Sensors and doors** subsystems.
5. **More kinds of weapon:** ion, missiles with ammo, beams, flak, bombs.
6. **Drones:** combat, defence (shoots missiles), anti-boarder.
7. **Augments:** small ship modifications with residents behind them (Bram's salvage arm, Tikka's coil tune...).
8. **Surrender offers.** A beaten enemy offers Scrip or fuel to be let go, as in FTL. Capture contracts give a reason to refuse.
9. **Enemies that flee** by charging their fold drive, so you have to finish them quickly.
10. **Hazards at stops,** tied to zones:
    - asteroid fields: random hull hits;
    - near a star: solar flares start fires;
    - nebulae: sensors go dark;
    - ion storms: half your reactor.
11. **Selling** weapons and parts back at stores for half price.
12. **Blue event choices** that only appear with the right crew, weapon or drone (the event template already allows this).
13. **FTL-style keys:**
    - 1–4 for weapons;
    - drone keys;
    - "Return to stations" and "Save stations";
    - Tab to cycle crew;
    - autofire.
14. **Quest markers.** An event can reveal a special sector on the map ("reveal:" in the event template).
15. **Unlockable ships with different layouts,** each with a quirk, like FTL's ship variants. Sources:
    - the Forgemaster's shipyard;
    - captures;
    - Freya's covered fighter.
16. **Combat music and sounds:** weapon fire, shield hits, alarms for fire and breaches, the jump.
17. **A difficulty setting** for ship runs (enemy hull and damage, prices).

## 8. Salvage and relics (23 Nov)
- Time stands still in space. Coming home (folding back, losing the ship, the story landings) sets the clock to 8pm, or leaves it if you left later.
- A won fight on a run opens a **Salvage** window over the stop: Scrip, maybe fuel, missiles and drone parts, scrap every time, and a roll for each salvage item. **Every item can drop on every ring; rare ones get likelier further out** (Zachary, 23 Nov). Chances on rings 1 / 2 / 3 (`ShipRuns.SALVAGE`):

| Item | Ring 1 | Ring 2 | Ring 3 |
|---|---|---|---|
| Hull plate | 35% | 40% | 45% |
| Coil wire (1-2) | 30% | 35% | 40% |
| Circuit board | 12% | 18% | 24% |
| Lithium cell (1-2) | 12% | 17% | 22% |
| Rare earths (1-2) | 6% | 13% | 20% |
| Helium-3 | 4% | 10% | 16% |
| Cobalt-60 | 2% | 6% | 10% |
| Void sapphire | 1% | 4% | 7% |
| Pirate relic (Chernobog ships only) | 4% | 9% | 14% |

  The stronghold rolls as if two rings further out, always gives 2 hull plates and a circuit board, and always has a pirate relic while any are left.
- **Relics:** six pirate relics (Chernobog ships) and five from events (`relic: <name>`). You never get one twice; a repeat event relic is sold for 40 Scrip.
- **Museum, Stardew-style (`scripts/museum_donate.gd`):** talk to Tar'Besh in the museum with a relic (or use his desk) and pick "Choose a case". The camera pulls back over every case and your relics sit in a bar at the bottom. Click a relic to hold it, then click an empty case to put it in. Click one of your own relics to pick it up again (holding one swaps them), so you can group things. Tar'Besh's pieces can't be moved. Right-click drops what you hold; right-click again, Esc, E or Done closes. With no relics in your bag, his desk still offers "Arrange". Looking at a case shows your relic's text. Saved as `[museum] gifts`.
- **Art:** the relic pictures in `art/museum/<name>.png` (24x24) and their inventory icons (slots 38-48 of `art/items.png`) are placeholders drawn by `tools/dev/relic_art.py`; the brief for real art is `claude/echo-landing-relic-art.md` in the Project. Salvage icons (slots 31-37) are the artist's own from `art/items/`.

- **Bram's Moogli trade beacon** (his 8-heart reward, Zachary, 23 Nov; perk `moogli_trade_beacon`): on a free flight, once you're at a stop, the jump map's Ship panel shows **Call trader: 1 fuel** (SCRIP moves up beside FUEL to make room). It spends one fuel cell and the Ollo family trader (Bram's cousins: the Moogli trader's stock, `ShipData.STORES["moogli_trader"]`) comes alongside; it stays at that stop for the rest of the run, so the button then reads **Ollo trader** and opening it again is free (`ship_map.gd can_beacon`, `main.gd _call_trader`). Not run in Godot.

## 9. Ships, upgrades and crew (23 Nov)
- **Ship screen** (`scripts/ship_upgrades.gd`, mock-ups `upgrades_systems_x2.png` / `upgrades_hull_x2.png`): opens from **Freya's workbench** in the Shuttle Bay (once your first ship is repaired), from the **crew board**, and from the jump map's **Refit ship** button (a field refit: upgrade, but no switching ships or hiring).
  - **Systems:** each system's level up to its top (`ShipData.SYSTEM_UPGRADES`), for Scrip plus salvage (`system_cost`: coil wire, then circuit boards, rare earths, cobalt-60 at the top levels).
  - **Hull & tank:** reactor bars (+6 at most), hull plating (+2 hull a level, 4 levels), the fuel tank (rings 4 then 5 on runs, and 1 more fuel at launch each), the emergency tether (crewed ships), weapon mounts (shown only).
  - **Crew:** Freya and Ana (take them along at 6 hearts: Freya repairs 2x, 2.5x at 8; Ana adds 10 evasion in the cockpit, 15 at 8), hired hands (up to 4 on the books), and the board's hirelings.
  - **Ship selector:** once you own two ships, buttons along the top pick which one you're looking at; each keeps its own levels, hull and guns. "Fly this ship" (at the bench) makes it the one that launches.
  - Freya at 8 hearts: 20% off the Scrip.
- **Covered fighter** (Freya's quest, open after your first two flights): use the covered fighter in the bay; Freya restores it in three stages: 6 hull plates + 120 Scrip; 4 coil wire + 2 circuit boards + 150; 1 cobalt-60 + 2 lithium cells + 200 (`COVERED_REPAIRS` in main.gd). Then it's yours, with 3 crew seats, pods and a medbay. Boarding and enemy boarders (Chernobog ships) are on when you fly it.
- **Crew board** (stand-in picture: the star chart, by launch control in the booth): Eshu pins three hirelings every three days once he has arrived. Kinds and traits: `ShipData.HIRE_KINDS` (human steady; Zaa'sh fight 1.5x; Arachnay repair 1.6x; Moogli heal 1.6x; Vuultam, Ervani, Scyldar in between). Hired crew who go down without the tether don't come back; Freya or Ana knocked out go home and stop coming until you ask again.
- **Art needed:** the uncovered fighter in the bay (the tarp prop stays until then), and a real crew board prop (2 x 3 tiles).

## 10. Contracts, surrender, fleeing, hazards, augments, crew skills (23 Nov)
- **Eshu's contracts** (the courier, was Tally): a Contracts tab on the ship screen. At the crew board Eshu posts two every three days: a **bounty** (beat the wanted ship any way, 90 + 40 a ring) or a **capture** (down its crew with the hull whole, 180 + 60 a ring). Two at a time. A taken contract turns a beacon in its zone, near its ring, into a yellow **Wanted** stop on every run until it's done (`ShipRuns.place_contracts`). Pay comes in the salvage window.
- **Captures:** a fight won by downing the crew while the hull holds is a capture: boarders walk home, the result says "captured", and you strip the ship for a second helping of salvage. (Captured ships aren't kept yet.)
- **Surrender:** 40% of ordinary enemies offer Scrip (and maybe fuel or missiles) at 30% hull; "Let them go" ends the fight as spared and pays the offer. Strongholds and the Nest never do.
- **Fleeing:** half of the non-Chernobog ships (not wanted ships) charge their fold drive at half hull; a bar shows in their window; in 20 s they're gone. Knocking out their cockpit or engines stops it.
- **Hazards:** a quarter of beacons, distress signals and strongholds from ring 2 out sit in one, by zone (shown in the stop's text and the enemy window): Reach asteroids (random hull hits on either ship), Terran solar flares (fires on both), Zaa'sh nebulae (+10 evasion both), Collective ion storms (your reactor halved).
- **Augments** (`ShipData.AUGMENTS`, 3 at most, Augments tab at stores; sell back for half): Bram's salvage arm (+25% Scrip and scrap), Tikka's coil tune (weapons +10% charge), shield capacitor (shields back 20% faster), stealth plating (+5 evasion), fuel recycler (1 jump in 5 free), nano-patch swarm (+2 hull after each win).
- **Store Systems tab:** a system level for Scrip only, at 1.6x the parts' worth plus Freya's price.
- **Crew skills:** hired hands get up to +50% at repairing (2% a repair) and fighting (over 3 minutes of fights); shown on the Crew tab.
- **Freya and Ana cross:** knocked out on a run, the next time you talk to them (that day or the next) they're cross, -2 friendship, and they stay home until you ask again.
- **Two enemy ships (co-op runs only, 3 Dec, `89cc1f7`).** An ordinary fight on a co-op run sometimes brings a second ship of the same lot: 10% on ring 1, 30% on ring 2, 35% on ring 3, 50% on ring 4, 75% on the outermost ring the run reaches (`ShipRuns.PAIR_CHANCE`, `pick_wingman`). Their windows stack on the right; both fire every volley at both player ships; each of your guns aims at a room on either. A ship wrecked or with its crew down is out, and the fight is won when both are. No surrender, fleeing or boarding with two. Never a boss, story fight, contract or quest. Details: Project doc `echo-landing-coop.md`, section 9e.

## 11. Real sounds and battle music (23 Nov; to fetch)
The battle sounds are made-up placeholders (`tools/dev/ship_sounds.py`). A real sound replaces one by dropping `audio/sh_<name>.ogg` (or `.wav`) in; an `.ogg` wins over the placeholder `.wav`. Battle music: `audio/music/combat_1` and `combat_2` as `.mp3`, `.ogg` or `.wav`.
Suggested free sources (all CC0 unless noted): Kenney's Sci-fi Sounds, Impact Sounds and Digital Audio (kenney.nl); Freesound.org filtered to CC0 for the airlock and fire; music from OpenGameArt: "Interstellar Fleet 1" (Zane Little, CC0, looping), "Fast fight / battle music (looped)" (Ville Nousiainen, CC0), "8-bit Epic Space Shooter Music" (HydroGene, CC0, loops), "ZenoStar" (CC0).

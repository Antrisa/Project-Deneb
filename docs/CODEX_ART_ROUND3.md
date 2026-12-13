# Echo Landing art redo, round 3: the last 211 pictures (handoff, 13 Dec 2026)

For a new Codex chat. The ChatGPT chat doing the art redo ran out of room near the end. Everything it finished is installed on `art24`: batches 30-103 and 109-118 of its numbering, plus round 1 (01-18) and the floors (19-29). This pack holds only what's left. It's renumbered from **104**.

| Batches | What | Pictures |
| --- | --- | ---: |
| 104-105 | Item icons (dishes, honey, eel, crayfish, xeno-salve…) | 13 |
| 106-108 | Perk icons (the 30 that ChatGPT's own 106-108 would have been) | 30 |
| 109-111 | Rocks, ores and effects | 25 |
| 112-115 | Creatures (enemy sheets) and story figures | 32 |
| 116 | UI (station map, ship icons, hearts, panels, slot, tab) | 9 |
| 117-118 | Skies, prologue and cutscene pictures, title art | 14 |
| 119-127 | Animated machines (stills) | 88 |

`(artist's own art)` marks hand-painted pictures, which are optional to redo. `ui__title_art.png` is probably unused now: the title is the v3 pack in `title/v3/`. Check before you spend time on it.

## Files in the pack

- `README.md`: the full rules (style, palette, sizes, the 8 × 8 block method).
- `PROMPTS.md`: one prompt per picture, by batch.
- `INDEX.csv`: every picture, with its size, game path and atlas slot.
- `refs/`: each picture as it is now, enlarged on magenta.
- `palette/`: the master palette.
- `style/`: finished pictures to match.
- `DONE.md`: already done, leave alone.
- `SELF_CHECK.md`: the checks ChatGPT ran on every batch.

## Working in the repo (Codex can do the whole loop)

1. Draw each picture big, each art pixel an 8 × 8 block, on flat #FF00FF. Save it as `returns/<file name from PROMPTS.md>`.
2. Import into a scratch copy first, then check:
   - `cp -r art /tmp/ac && ALL_ART=/tmp/ac python3 tools/dev/art_handoff/all_import.py <returns dir>`
   - Every visible pixel must be on the palette.
   - The size must match.
   - The outline must stay within about 5% of the old one.
   - Icons and perks must change only their own slot in `art/items.png` / `art/perks.png`. Compare with alpha taken into account.
3. Import for real (`python3 tools/dev/art_handoff/all_import.py <dir>`). Add the keys to `tools/dev/art_handoff/done.txt`. Commit, then fetch and merge `art24`, then push to `art24`. No pull requests and no new branches. Never commit Godot's `.import` and `.uid` files.
4. Show Zachary an overview sheet (before and after) for every few batches. Flag every noticeable colour change.

## Lessons from round 2 (Zachary's calls)

- Keep each picture's colour family. Shifts he had to see and judge included:
  - teal to navy;
  - sage to grey;
  - glowing things losing their glow;
  - near-black openings turning navy.
- Zachary is happy for ChatGPT's art to replace the artist's own.
- Storefront panels and building facades are **not wanted**: they clash with the baked walls. The baked walls stay.
- Pictures that the importer would damage (animation strips, anything with partial alpha) go into `art/` as-is and are added to `art/hand_edited.txt` by hand.
- Floors and walls are baked into maps by `tools/build.py`.
- **Animated machines (119-127)** are asked for as one resting frame. The importer parks them in `art/_stills/`, and the game keeps playing the old loop in `art/lunar/anim/<name>.png` until someone builds a new strip from the still: the same frame size, with frames side by side. Image models can't keep frames consistent, so build the strip in code from the still (blinking lights, scrolling screens, flicker), then copy it into `art/lunar/anim/` and add it to `art/hand_edited.txt`. Until a strip is built, a redrawn still changes nothing on screen.

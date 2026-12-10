# The Gloaming Table: ChatGPT art handoff (9 Dec 2026)

Zachary: "art needs some work" (the playing cards, the patron pictures, the spell and shop tiles).

The Fae blackjack game in the arcade has stand-in art drawn by Claude's code. This pack is for redrawing it in ChatGPT, one picture at a time. ChatGPT draws; a script fixes what ChatGPT gets wrong (size, background, colours) and puts the pictures into the game.

**69 pictures** in 6 batches. **Do batch A first** (7 pictures, one of each kind) and check it in the game before doing the rest.

| Batch | Pictures |
|---|---|
| A (test set: check these in the game before the rest) | 7 |
| B (patron portraits) | 19 |
| C (card parts) | 14 |
| D (spell pictures) | 8 |
| E (charm pictures) | 14 |
| F (packs, wagers, the purse) | 7 |

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste, grouped in batches. Each heading is the file name to save it as. |
| `refs/` | The current stand-in for each patron and card part, enlarged. ChatGPT should match its subject and layout, and draw it better. The tile pictures have no reference: the game draws those from code today. |
| `palette/` | `gloaming_palette.png` (attach to every prompt) and `.hex`. |
| `look/` | The whole card sheet as it is now, to see how the parts are used. |
| `returns/` | Put ChatGPT's pictures here. |

## How to make each picture

1. Start a new ChatGPT chat for each batch, so the style doesn't drift.
2. Attach `palette/gloaming_palette.png`, and the picture's reference from `refs/` if the prompt names one.
3. Paste the prompt from `PROMPTS.md`.
4. Check it against the list below. If something is wrong, say what in one line and ask again.
5. Save it in `returns/` with the exact file name from the heading, for example `patron_fox.png`.
6. When a batch is done, zip `returns/` and send it to Claude, or run the import yourself.

## What to check before saving

- **No circles.** Round shapes are faceted: straight and 45-degree edges. Coins are diamonds or short stacks, eyes are squares, chips are eight-sided.
- **It has depth:** three or four tones for each colour, lit from the top left, a dark outline round the subject.
- **Readable when tiny.** A patron's portrait is shown 30 pixels wide on its card; a court figure is about 17 pixels wide on a playing card. One bold subject, no fine detail that matters.
- **No text,** letters, numbers, signature or frame.
- **Card parts are on flat magenta** with nothing else. Patron portraits and tile pictures fill the picture edge to edge on a dark ground.
- **Size doesn't matter.** The import shrinks every picture to fit.

## What ChatGPT doesn't draw

- The ranks (A, 2 to 10, J, Q, K), the paper of the cards, the shadow-card versions and the gilt frame: the card script makes those, and lays the marks and figures into all 104 faces.
- The dealers and their tables (not in this pack).
- The game's effects (sparks, coins, glows).

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it from the project folder:

```
python3 -I tools/dev/gloaming_handoff.py import returns/
```

For each picture it removes the magenta, crops to the subject, shrinks it to the size the game draws, snaps the colours to the palette, and writes it where the game looks:

| Picture | Goes to | Size |
|---|---|---|
| `patron_<id>.png` | `art/arcade/patrons/<id>_big.png` and `<id>.png` | 60 x 52 and 30 x 26 |
| `mark_<court>.png`, `folk_<who>_<court>.png`, `card_back.png` | `art/arcade/card_parts/`, then the card sheet `art/arcade/cards.png` is rebuilt | marks up to 17 x 19, figures 17 x 25, the back 30 x 42 |
| `tile_<kind>_<id>.png` | `art/arcade/tiles/<kind>_<id>.png` | 118 x 58 |

It lists what hasn't come back yet. Anything not returned keeps its stand-in.

## Remaking this pack

`python3 -I tools/dev/gloaming_handoff.py pack` rebuilds the zip; the references are whatever is in the game now.

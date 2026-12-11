# Glimmerjack: ChatGPT art handoff (9 Dec 2026; title and two-faced courts 10 Dec; the Queen, new items and the rules 11 Dec)

Zachary: "art needs some work" (the playing cards, the patron pictures, the spell and shop tiles), and on 10 Dec: "make a handoff for intro and rest of game art".

## The rules (for every picture)

These are Zachary's rules for the whole game. Check every picture against them before saving it.

1. **No circles, no curves.** Every round thing is faceted with straight and 45-degree edges: coins are diamonds or short stacks, chips are eight-sided, eyes are small squares, moons are faceted crescents.
2. **Stardew-style shading, not flat.** Three or four tones for each colour, lit from the top left, a dark outline round the subject. Round things (toadstools, heads, bells) must read as 3D.
3. **Only the palette's colours** (`palette/gloaming_palette.png`). The import snaps colours to it, but a picture drawn in the palette survives that far better.
4. **No text** of any kind, no letters, numbers, signature or frame. The one exception is the GLIMMERJACK logo. Fae runes as decoration are welcome, and they should be real Ogham (the old Irish tree letters), like the title's sigil, never made-up letters.
5. **Readable when tiny.** A patron portrait shows 30 pixels wide and a court end about 24 x 20. One bold subject, nothing important in fine detail.
6. **The setting:** a Fae casino in a twilight forest, with deep purples, fairy gold and lantern light. Spring, Summer, Autumn and Winter are the four courts (the suits). 3 and 7 are fae numbers, a nice touch where a number of things shows (three stars, seven petals).
7. **Faces of the Fair Folk:** long pointed ears on every Fae. A dealer's look matches their trick (the Thorn Queen's thorns, the Moth Queen's moth wings, the Piper's pipes).
8. **Courts are two-faced:** a Fae at the top end, and at the bottom a Fool (knaves), a Witch (queens) or a Goblin (kings).
9. **Same pose across a pair.** Queen Aurelith and the Shadow Queen must match in pose, size and head position, because the game swaps one for the other in place.
10. **One picture per chat batch, a new chat per batch,** so the style doesn't drift. If a picture breaks a rule, say which one in a line and ask again.

New on 11 Dec:
- **The final boss:** `dealer_queen` (Queen Aurelith, the Gilded Queen) and `dealer_shadow_queen` (the Shadow Queen), in batch G. The game draws her cracks, the burst between them, her petals and her smoke.
- **New patrons:** Bowerbird, Echo Bell, Hunt Horn, Reflecting Pool and the Fetch. **New spells:** Switch, Hush and Goldleaf. **New charms:** Fairy Ring, Royal Jelly, Gold Seal, Four-Leaf, Silver Thread and Bloom. **New wagers:** Two Crowns and Long Hand.
- **The logo has wings now:** `title_logo` asks for faceted fae wings either side of GLIMMERJACK (two lilac panes a side, thin gold edges). Until it comes back the game draws stand-in wings, and FAE CASINO under it in the same gold letters (the game writes the subtitle itself, so leave it out of the logo).
- **Dealer powers are portrait tiles:** each power shows as a small square cut from the face of the dealer it comes from (the 58 x 58 square at 204, 26 of the 466-wide dealer picture). **Keep every dealer's face inside that square** when redrawing them, or the tiles will show a chin or a hat.
- **New patrons:** Leprechaun, Cat Sith, Brownie and the Harper (batch B). **Batch K, the season patrons in motion:** the Spring Hare, Summer Bee, Autumn Fox and Winter Owl now run out across the felt when they go off (the Hare hops to your hand, the Bee loops round it, the Fox dashes off with your card, the Owl swoops on the dealer's). Each needs a side-view picture facing right on magenta; the game flips it, moves it and trails petals, pollen, leaves or snow behind it. Until they come back it flies the patron's portrait.
- The game draws the chip mountain, the shoe counter, the Grimoire's pages and the card effects (clover, silver edge, bloom) itself, so they aren't in this pack.

New on 10 Dec:
- **Batch H, the title screen:** the two ends of the Fae-and-Fool title card, the GLIMMERJACK logo, and the scene in layers (sky, the hollow hill, far trees, near trees). The game animates them: the camera pushes in, the cards fly out of the hill's door, the logo drops in on the beat.
- **Batch I, two-faced courts:** every knave, queen and king is double-ended, a Fae at one end and a Fool, Witch or Goblin at the other. Each end is one picture; the card script turns the second upside down and adds the slant, the frame and the corners.
- **Batch J, spell strips:** the background behind each spell's name. The game adds the shine sweep and the drifting motes.

The Fae blackjack game in the arcade has stand-in art drawn by Claude's code. This pack is for redrawing it in ChatGPT, one picture at a time. ChatGPT draws; a script fixes what ChatGPT gets wrong (size, background, colours) and puts the pictures into the game.

**138 pictures** in 11 batches. **Do batch A first** (12 pictures, one of each kind) and check it in the game before doing the rest.

| Batch | Pictures |
|---|---|
| A (test set: check these in the game before the rest) | 12 |
| B (patron portraits) | 30 |
| C (card parts) | 3 |
| D (spell pictures) | 11 |
| E (charm pictures) | 20 |
| F (packs, wagers, the purse) | 9 |
| G (the dealers) | 11 |
| H (the title screen) | 5 |
| I (two-faced courts) | 22 |
| J (spell strips) | 11 |
| K (season patrons in motion) | 4 |

## What's in the pack

| | |
|---|---|
| `README.md` | This file. |
| `PROMPTS.md` | One prompt per picture, ready to paste, grouped in batches. Each heading is the file name to save it as. |
| `refs/` | The current stand-in for each patron and card part, enlarged. ChatGPT should match its subject and layout, and draw it better. The tile pictures have no reference: the game draws those from code today. |
| `palette/` | `gloaming_palette.png` (attach to every prompt) and `.hex`. |
| `look/` | The whole card sheet as it is now, and each dealer's whole scene, to see how the parts are used. |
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
- **Card parts, the hill, the trees and the logo are on flat magenta** with nothing else. Patron portraits, tile pictures, court ends, the title card's ends, the sky and the spell strips fill the picture edge to edge.
- **Tree strips join at the sides** (the game repeats them across the screen).
- **Size doesn't matter.** The import shrinks every picture to fit.

## What ChatGPT doesn't draw

- The ranks (A, 2 to 10, J, Q, K), the paper of the cards, the shadow-card versions and the gilt frame: the card script makes those, and lays the marks and court ends into all 104 faces.
- The title's animation, glow, door light, sigil, lanterns, fireflies, mist and petals: the game draws those over the painted layers.
- The hall behind each dealer and the table in front of them: those stay the game's own layers, so the dealer can move between them.
- **Animation frames.** ChatGPT can't keep frames consistent, so it draws each dealer once, standing still. Claude then cuts that picture into the game's layers and redraws the moving pieces from it (see Animations below).
- The game's effects (sparks, coins, glows, the result stamp).

## Animations

What the game moves today, all from code and the stand-in layers:

| What | How it moves |
|---|---|
| The dealer | Breathes (a one-pixel rise and fall), leans in as each card is dealt, shudders on a bust |
| The dealer's face | Blinks every few seconds; smiles when you lose a game, frowns when you win one |
| Wings | Open and close slightly |
| Cards | Slide from the shoe; the hidden card turns over; your hand hops on a win, shakes and reddens on a bust, sinks and dims on a loss |
| Results | A word (WIN, BUST, PUSH, TWENTY-ONE!) stamps under your hand; coins fly between the dealer's stack and your gold; sparks and a flash |
| Spells | Sparks in the spell's colour and its symbol blooming over the table |

What finished art adds, after a dealer's picture comes back (Claude's job, not ChatGPT's):

1. Cut the figure into layers: wings, body, head, and the two hands resting on the table.
2. Redraw three small faces from the new head: eyes shut, a smile, a frown.
3. Later, if wanted: a dealing arm (two or three frames of a hand sliding a card out), a head tilt, hair and wing frames, and a dealer-specific flourish (the Piper lifting his pipes, the Weaver's extra arms, Puck's bells).

Until that pass is done, a returned dealer shows as one still figure that breathes and leans; the wings and the blinking face are switched off for that dealer so nothing mismatched is laid over the new art.

## Bringing the pictures in

Send the zipped `returns/` folder to Claude. Or run it from the project folder:

```
python3 -I tools/dev/gloaming_handoff.py import returns/
```

For each picture it removes the magenta, crops to the subject, shrinks it to the size the game draws, snaps the colours to the palette, and writes it where the game looks:

| Picture | Goes to | Size |
|---|---|---|
| `patron_<id>.png` | `art/arcade/patrons/<id>_big.png` and `<id>.png` | 60 x 52 and 30 x 26 |
| `mark_<court>.png`, `card_back.png` | `art/arcade/card_parts/`, then the card sheet `art/arcade/cards.png` is rebuilt | marks up to 17 x 19, the back 30 x 42 |
| `court_top_<who>_<court>.png`, `court_bottom_<who>_<court>.png` | `art/arcade/card_parts/court_<end>_<rank>_<court>.png`, then the card sheet is rebuilt | 24 x 20 each end |
| `title_fae.png`, `title_fool.png` | `art/arcade/title_parts/`, then `art/arcade/title_card.png` is rebuilt | 48 x 36 each end |
| `title_sky.png`, `title_hill.png`, `title_trees_back.png`, `title_trees_front.png`, `title_logo.png` | `art/arcade/title/` | the sky 636 x 336, the hill 300 wide, trees 636 wide, the logo up to 280 x 70 |
| `spell_<id>.png` | `art/arcade/spell_parts/`, then the 24-frame spell sheets are rebuilt | 132 x 19 |
| `tile_<kind>_<id>.png` | `art/arcade/tiles/<kind>_<id>.png` | 118 x 58 |
| `dealer_<id>.png` | `art/arcade/gloaming_<id>_dealer.png` (fitted where the stand-in figure and its wings stand) | within the 466 x 319 scene |

It lists what hasn't come back yet. Anything not returned keeps its stand-in.

## Remaking this pack

`python3 -I tools/dev/gloaming_handoff.py pack` rebuilds the zip; the references are whatever is in the game now.
